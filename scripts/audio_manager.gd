class_name AudioManager
extends Node

## 100% procedural, gentle, low-stimulus audio engine for Corrida dos Bichinhos.
## Synthesizes soft marimba/bell SFX, cute animal voice motifs, seamless toy-car
## engine purr, and calm looping music-box BGM per track with zero external files.

const MIX_RATE := 22050
const SFX_POOL_SIZE := 10
const SETTINGS_PATH := "user://settings.cfg"

var muted := false
var sfx_volume := 0.85
var bgm_volume := 0.45

var _sfx_bank: Dictionary = {}
var _voice_bank: Dictionary = {}
var _bgm_bank: Dictionary = {}

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx := 0
var _engine_player: AudioStreamPlayer
var _bgm_player: AudioStreamPlayer
var _current_bgm_track := -1
var _bgm_ducked := false
var _engine_vol_linear := 0.0
var _rng_state := 123456789

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_all_sounds()

	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_sfx_pool.append(p)

	_engine_player = AudioStreamPlayer.new()
	_engine_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_engine_player.stream = _build_engine_loop()
	_engine_player.volume_db = -80.0
	add_child(_engine_player)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_bgm_player.volume_db = -80.0
	add_child(_bgm_player)

	load_audio_settings()
	_apply_volumes()

func load_audio_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	muted = bool(cfg.get_value("audio", "muted", false))
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.85)), 0.0, 1.0)
	bgm_volume = clampf(float(cfg.get_value("audio", "bgm_volume", 0.45)), 0.0, 1.0)

func save_audio_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("audio", "muted", muted)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "bgm_volume", bgm_volume)
	cfg.save(SETTINGS_PATH)

func _randf_signed() -> float:
	_rng_state = int(((_rng_state * 1664525) + 1013904223) & 0x7FFFFFFF)
	return (float(_rng_state) / 1073741824.0) - 1.0

func _make_wav(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var n := samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var v := clampi(int(round(samples[i] * 32767.0)), -32768, 32767)
		bytes.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav

func _make_buf(dur_s: float) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(maxi(1, int(ceil(dur_s * float(MIX_RATE)))))
	buf.fill(0.0)
	return buf

func _normalize_soft(buf: PackedFloat32Array, peak := 0.78) -> void:
	var mx := 0.0001
	for i in range(buf.size()):
		var a := absf(buf[i])
		if a > mx:
			mx = a
	if mx > peak:
		var scale := peak / mx
		for i in range(buf.size()):
			buf[i] *= scale

func _add_tone(
	buf: PackedFloat32Array,
	start_s: float,
	dur_s: float,
	freq_start: float,
	freq_end: float,
	amp: float,
	wave_type := "marimba",
	attack_s := 0.008,
	lp_alpha := 0.18
) -> void:
	var i0 := maxi(0, int(start_s * float(MIX_RATE)))
	var count := int(dur_s * float(MIX_RATE))
	var i1 := mini(buf.size(), i0 + count)
	if i1 <= i0:
		return
	var phase := 0.0
	var lp := 0.0
	var inv_sr := 1.0 / float(MIX_RATE)
	var denom := maxf(1.0, float(count))
	for i in range(i0, i1):
		var local := float(i - i0)
		var t_s := local * inv_sr
		var u := local / denom
		var f := lerpf(freq_start, freq_end, u)
		phase += TAU * f * inv_sr

		var env := 1.0
		if t_s < attack_s and attack_s > 0.0:
			env = sin((t_s / attack_s) * PI * 0.5)
		else:
			var rem := maxf(0.0, 1.0 - (t_s - attack_s) / maxf(0.001, dur_s - attack_s))
			if wave_type == "bell":
				env = exp(-u * 4.2) * (0.25 + 0.75 * rem)
			elif wave_type == "marimba":
				env = exp(-u * 5.0) * (0.15 + 0.85 * rem)
			elif wave_type == "horn":
				env = sin(clampf(rem * 4.5, 0.0, 1.0) * PI * 0.5)
			else:
				env = rem * rem if wave_type == "noise" else pow(rem, 1.45)

		var s := 0.0
		match wave_type:
			"sine":
				s = sin(phase)
			"triangle":
				s = (2.0 / PI) * asin(sin(phase))
			"marimba":
				var h2 := sin(phase * 2.0) * 0.24 * exp(-u * 8.0)
				var h4 := sin(phase * 4.0) * 0.08 * exp(-u * 14.0)
				s = (sin(phase) + h2 + h4) * 0.85
			"bell":
				var b2 := sin(phase * 2.0) * 0.30 * exp(-u * 5.5)
				var b3 := sin(phase * 3.0) * 0.14 * exp(-u * 8.0)
				s = (sin(phase) + b2 + b3) * 0.76
			"horn":
				var tr := (2.0 / PI) * asin(sin(phase))
				s = (tr * 0.65 + sin(phase * 2.0) * 0.22 + sin(phase) * 0.28) * 0.85
			"noise":
				var n := _randf_signed()
				var alpha := clampf(lerpf(lp_alpha, lp_alpha * 2.4, u), 0.02, 0.65)
				lp += (n - lp) * alpha
				s = lp * 1.9
			_:
				s = sin(phase)
		buf[i] += s * amp * env

func _build_all_sounds() -> void:
	_build_sfx_bank()
	_build_voice_bank()
	_bgm_bank[1] = _build_bgm_track(1)
	_bgm_bank[2] = _build_bgm_track(2)
	_bgm_bank[3] = _build_bgm_track(3)

func _build_sfx_bank() -> void:
	# countdown_tick: warm marimba C5
	var b := _make_buf(0.28)
	_add_tone(b, 0.0, 0.26, 523.25, 523.25, 0.58, "marimba")
	_normalize_soft(b)
	_sfx_bank["countdown_tick"] = _make_wav(b)

	# countdown_go: cheerful C-major chord chime
	b = _make_buf(0.60)
	_add_tone(b, 0.00, 0.54, 523.25, 523.25, 0.36, "bell")
	_add_tone(b, 0.03, 0.52, 659.25, 659.25, 0.32, "bell")
	_add_tone(b, 0.06, 0.50, 783.99, 783.99, 0.32, "bell")
	_add_tone(b, 0.09, 0.50, 1046.5, 1046.5, 0.30, "bell")
	_normalize_soft(b)
	_sfx_bank["countdown_go"] = _make_wav(b)

	# star: bright 2-note bell plim
	b = _make_buf(0.32)
	_add_tone(b, 0.00, 0.14, 1046.5, 1046.5, 0.44, "bell")
	_add_tone(b, 0.07, 0.24, 1567.98, 1567.98, 0.42, "bell")
	_normalize_soft(b)
	_sfx_bank["star"] = _make_wav(b)

	# box: rising surprise arpeggio
	b = _make_buf(0.46)
	var box_notes := [523.25, 659.25, 783.99, 1046.5]
	for i in range(box_notes.size()):
		_add_tone(b, i * 0.065, 0.22, box_notes[i], box_notes[i], 0.38, "marimba")
	_add_tone(b, 0.195, 0.25, 1318.5, 1318.5, 0.24, "bell")
	_normalize_soft(b)
	_sfx_bank["box"] = _make_wav(b)

	# turbo: soft whoosh + gentle rising sine
	b = _make_buf(0.62)
	_add_tone(b, 0.0, 0.58, 0.0, 0.0, 0.42, "noise", 0.05, 0.09)
	_add_tone(b, 0.0, 0.56, 220.0, 540.0, 0.32, "sine", 0.04)
	_add_tone(b, 0.06, 0.44, 330.0, 680.0, 0.16, "triangle", 0.05)
	_normalize_soft(b)
	_sfx_bank["turbo"] = _make_wav(b)

	# super_turbo: joyful pentatonic sparkle glissando + chord shimmer
	b = _make_buf(0.95)
	var penta := [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5]
	for i in range(penta.size()):
		_add_tone(b, i * 0.055, 0.38, penta[i], penta[i] * 1.01, 0.30, "bell")
	_add_tone(b, 0.0, 0.72, 0.0, 0.0, 0.26, "noise", 0.06, 0.12)
	_add_tone(b, 0.28, 0.65, 523.25, 523.25, 0.22, "sine", 0.03)
	_add_tone(b, 0.28, 0.65, 659.25, 659.25, 0.20, "sine", 0.03)
	_add_tone(b, 0.28, 0.65, 783.99, 783.99, 0.20, "sine", 0.03)
	_add_tone(b, 0.28, 0.65, 1046.5, 1046.5, 0.22, "bell", 0.03)
	_normalize_soft(b)
	_sfx_bank["super_turbo"] = _make_wav(b)

	# puddle: bubbly water splash
	b = _make_buf(0.52)
	_add_tone(b, 0.00, 0.44, 0.0, 0.0, 0.46, "noise", 0.015, 0.22)
	_add_tone(b, 0.04, 0.14, 320.0, 640.0, 0.30, "sine", 0.008)
	_add_tone(b, 0.14, 0.15, 420.0, 780.0, 0.28, "sine", 0.008)
	_add_tone(b, 0.25, 0.16, 520.0, 920.0, 0.24, "sine", 0.008)
	_normalize_soft(b)
	_sfx_bank["puddle"] = _make_wav(b)

	# banana: playful cartoon boing / slide whistle
	b = _make_buf(0.52)
	_add_tone(b, 0.00, 0.15, 620.0, 340.0, 0.44, "sine", 0.008)
	_add_tone(b, 0.14, 0.16, 340.0, 540.0, 0.40, "sine", 0.008)
	_add_tone(b, 0.29, 0.20, 540.0, 380.0, 0.34, "triangle", 0.008)
	_normalize_soft(b)
	_sfx_bank["banana"] = _make_wav(b)

	# lap: cheerful double-ding bell
	b = _make_buf(0.52)
	_add_tone(b, 0.00, 0.28, 783.99, 783.99, 0.45, "bell")
	_add_tone(b, 0.16, 0.34, 1046.5, 1046.5, 0.48, "bell")
	_normalize_soft(b)
	_sfx_bank["lap"] = _make_wav(b)

	# finish: bright victory 3-note chime
	b = _make_buf(0.70)
	_add_tone(b, 0.00, 0.36, 783.99, 783.99, 0.38, "bell")
	_add_tone(b, 0.14, 0.40, 1046.5, 1046.5, 0.40, "bell")
	_add_tone(b, 0.28, 0.42, 1318.5, 1318.5, 0.42, "bell")
	_normalize_soft(b)
	_sfx_bank["finish"] = _make_wav(b)

	# podium: celebratory gentle fanfare + soft applause shimmer
	b = _make_buf(1.85)
	_add_tone(b, 0.00, 0.26, 523.25, 523.25, 0.34, "horn")
	_add_tone(b, 0.18, 0.26, 659.25, 659.25, 0.34, "horn")
	_add_tone(b, 0.36, 0.26, 783.99, 783.99, 0.36, "horn")
	_add_tone(b, 0.56, 1.00, 1046.5, 1046.5, 0.34, "bell")
	_add_tone(b, 0.56, 1.00, 523.25, 523.25, 0.24, "sine", 0.02)
	_add_tone(b, 0.56, 1.00, 659.25, 659.25, 0.22, "sine", 0.02)
	_add_tone(b, 0.56, 1.00, 783.99, 783.99, 0.22, "sine", 0.02)
	for ai in range(10):
		_add_tone(b, 0.50 + float(ai) * 0.11, 0.18, 0.0, 0.0, 0.14, "noise", 0.02, 0.16)
	_normalize_soft(b)
	_sfx_bank["podium"] = _make_wav(b)

	# ui_click: soft wooden pop
	b = _make_buf(0.07)
	_add_tone(b, 0.0, 0.06, 440.0, 660.0, 0.48, "marimba", 0.004)
	_normalize_soft(b)
	_sfx_bank["ui_click"] = _make_wav(b)

	# horn: cute toy-car double bi-bi!
	b = _make_buf(0.34)
	for st in [0.0, 0.16]:
		_add_tone(b, st, 0.11, 440.0, 440.0, 0.36, "horn", 0.01)
		_add_tone(b, st, 0.11, 554.37, 554.37, 0.28, "horn", 0.01)
	_normalize_soft(b)
	_sfx_bank["horn"] = _make_wav(b)

	# hint: soft gentle wooden tap for educational games (never harsh)
	b = _make_buf(0.12)
	_add_tone(b, 0.0, 0.11, 320.0, 260.0, 0.34, "marimba", 0.006)
	_normalize_soft(b, 0.55)
	_sfx_bank["hint"] = _make_wav(b)

	# flip: light card-flip tap
	b = _make_buf(0.09)
	_add_tone(b, 0.0, 0.08, 420.0, 580.0, 0.40, "sine", 0.005)
	_normalize_soft(b, 0.65)
	_sfx_bank["flip"] = _make_wav(b)

	# match: joyful 3-note bell triad
	b = _make_buf(0.48)
	_add_tone(b, 0.00, 0.34, 523.25, 523.25, 0.38, "bell")
	_add_tone(b, 0.07, 0.36, 659.25, 659.25, 0.38, "bell")
	_add_tone(b, 0.14, 0.34, 783.99, 783.99, 0.40, "bell")
	_normalize_soft(b)
	_sfx_bank["match"] = _make_wav(b)

	# note_0 .. note_7: warm marimba C5 major scale for Xylophone Musical
	var scale_freqs := [523.25, 587.33, 659.25, 698.46, 783.99, 880.00, 987.77, 1046.50]
	for ni in range(scale_freqs.size()):
		b = _make_buf(0.58)
		_add_tone(b, 0.0, 0.55, scale_freqs[ni], scale_freqs[ni], 0.56, "marimba", 0.006)
		_add_tone(b, 0.0, 0.42, scale_freqs[ni], scale_freqs[ni], 0.22, "bell", 0.008)
		_normalize_soft(b, 0.78)
		_sfx_bank["note_" + str(ni)] = _make_wav(b)

func _build_voice_bank() -> void:
	# Cute, gentle toy-instrument impressions for each of the 8 animals.
	var b := _make_buf(0.36)
	# dog: cheerful bark-boop pair
	_add_tone(b, 0.00, 0.11, 320.0, 440.0, 0.46, "horn", 0.008)
	_add_tone(b, 0.15, 0.13, 360.0, 490.0, 0.44, "horn", 0.008)
	_normalize_soft(b)
	_voice_bank["dog"] = _make_wav(b)

	# cat: sweet melodic meow glide
	b = _make_buf(0.42)
	_add_tone(b, 0.00, 0.22, 620.0, 920.0, 0.42, "sine", 0.02)
	_add_tone(b, 0.18, 0.22, 920.0, 720.0, 0.36, "sine", 0.01)
	_add_tone(b, 0.02, 0.34, 1240.0, 1440.0, 0.10, "sine", 0.03)
	_normalize_soft(b)
	_voice_bank["cat"] = _make_wav(b)

	# sheep: soft gentle vibrato baa
	b = _make_buf(0.42)
	var vib := 0.0
	for k in range(5):
		var st := float(k) * 0.068
		vib = 430.0 if k % 2 == 0 else 470.0
		_add_tone(b, st, 0.09, vib, vib * 0.96, 0.36, "triangle", 0.01)
	_normalize_soft(b)
	_voice_bank["sheep"] = _make_wav(b)

	# bunny: playful bouncy boing hops
	b = _make_buf(0.34)
	_add_tone(b, 0.00, 0.11, 680.0, 1080.0, 0.40, "sine", 0.006)
	_add_tone(b, 0.14, 0.12, 820.0, 1240.0, 0.38, "bell", 0.006)
	_normalize_soft(b)
	_voice_bank["bunny"] = _make_wav(b)

	# fox: cheeky bright yip-yip
	b = _make_buf(0.34)
	_add_tone(b, 0.00, 0.09, 760.0, 1120.0, 0.38, "triangle", 0.006)
	_add_tone(b, 0.13, 0.11, 880.0, 1260.0, 0.38, "triangle", 0.006)
	_normalize_soft(b)
	_voice_bank["fox"] = _make_wav(b)

	# panda: cozy warm bamboo marimba hum
	b = _make_buf(0.40)
	_add_tone(b, 0.00, 0.18, 240.0, 290.0, 0.48, "marimba", 0.012)
	_add_tone(b, 0.16, 0.22, 290.0, 260.0, 0.44, "marimba", 0.012)
	_normalize_soft(b)
	_voice_bank["panda"] = _make_wav(b)

	# turtle: relaxed gentle low water-bloop
	b = _make_buf(0.38)
	_add_tone(b, 0.00, 0.16, 220.0, 320.0, 0.44, "sine", 0.015)
	_add_tone(b, 0.15, 0.18, 293.66, 392.0, 0.42, "marimba", 0.012)
	_normalize_soft(b)
	_voice_bank["turtle"] = _make_wav(b)

	# monkey: cheerful giggling triplet
	b = _make_buf(0.40)
	_add_tone(b, 0.00, 0.09, 580.0, 820.0, 0.40, "sine", 0.006)
	_add_tone(b, 0.11, 0.09, 680.0, 940.0, 0.42, "sine", 0.006)
	_add_tone(b, 0.22, 0.11, 780.0, 1080.0, 0.44, "bell", 0.006)
	_normalize_soft(b)
	_voice_bank["monkey"] = _make_wav(b)

func _build_engine_loop() -> AudioStreamWAV:
	# Exact integer cycles over 1.0 second for click-free seamless looping.
	var n := MIX_RATE
	var buf := PackedFloat32Array()
	buf.resize(n)
	var inv_sr := 1.0 / float(MIX_RATE)
	for i in range(n):
		var t := float(i) * inv_sr
		var wobble := 0.85 + 0.15 * sin(TAU * 34.0 * t)
		var s := sin(TAU * 68.0 * t) * 0.42
		s += sin(TAU * 136.0 * t) * 0.22
		s += sin(TAU * 204.0 * t) * 0.09
		buf[i] = s * wobble * 0.55
	return _make_wav(buf, true)

func _build_bgm_track(track_idx: int) -> AudioStreamWAV:
	# Calm 8.0-second looping music-box / marimba melody + soft bass.
	var dur := 8.0
	var b := _make_buf(dur)
	var beat := 0.5 # 120 BPM quarter note = 0.5s, 16 beats = 8.0s

	var melody: Array = []
	var bass: Array = []
	var wave := "marimba"

	if track_idx == 2:
		# Track 2 (Jardim): relaxed F-major garden stroll
		wave = "marimba"
		melody = [
			349.23, 440.00, 523.25, 440.00,
			587.33, 523.25, 440.00, 0.0,
			392.00, 440.00, 466.16, 440.00,
			392.00, 349.23, 392.00, 0.0,
		]
		bass = [174.61, 174.61, 146.83, 146.83, 233.08, 233.08, 130.81, 130.81]
	elif track_idx == 3:
		# Track 3 (Neve): cozy G-major celesta/bell winter melody
		wave = "bell"
		melody = [
			587.33, 493.88, 392.00, 493.88,
			523.25, 587.33, 659.25, 0.0,
			783.99, 659.25, 587.33, 493.88,
			523.25, 493.88, 392.00, 0.0,
		]
		bass = [196.00, 196.00, 164.81, 164.81, 130.81, 130.81, 146.83, 146.83]
	else:
		# Track 1 (Vila): sunny C-major stroll melody
		wave = "marimba"
		melody = [
			523.25, 587.33, 659.25, 523.25,
			659.25, 783.99, 659.25, 0.0,
			587.33, 659.25, 783.99, 659.25,
			523.25, 440.00, 392.00, 0.0,
		]
		bass = [130.81, 130.81, 164.81, 164.81, 174.61, 174.61, 196.00, 196.00]

	for i in range(melody.size()):
		var freq: float = float(melody[i])
		if freq > 0.0:
			_add_tone(b, float(i) * beat, 0.44, freq, freq, 0.24, wave, 0.012)
	for bi in range(bass.size()):
		var bf: float = float(bass[bi])
		_add_tone(b, float(bi) * beat * 2.0, 0.88, bf, bf, 0.16, "sine", 0.03)

	_normalize_soft(b, 0.48)
	return _make_wav(b, true)

func play_sfx(name: String, pitch_scale := 1.0, vol_scale := 1.0) -> void:
	if muted or sfx_volume <= 0.001 or not _sfx_bank.has(name):
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = _sfx_bank[name]
	p.pitch_scale = clampf(pitch_scale, 0.5, 2.0)
	p.volume_db = linear_to_db(maxf(0.0001, sfx_volume * vol_scale))
	p.play()

func play_animal_voice(animal: String) -> void:
	if muted or sfx_volume <= 0.001 or not _voice_bank.has(animal):
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = _voice_bank[animal]
	p.pitch_scale = 1.0
	p.volume_db = linear_to_db(maxf(0.0001, sfx_volume * 0.92))
	p.play()

func update_engine(speed: float, max_speed: float, is_turbo: bool, active: bool, delta: float) -> void:
	if _engine_player == null:
		return
	var target_vol := 0.0
	if active and not muted and sfx_volume > 0.001:
		var spd_ratio := clampf(speed / maxf(1.0, max_speed), 0.0, 1.4)
		target_vol = sfx_volume * (0.09 + 0.14 * minf(spd_ratio, 1.2))
		var target_pitch := 0.72 + spd_ratio * 0.68 + (0.20 if is_turbo else 0.0)
		_engine_player.pitch_scale = lerpf(_engine_player.pitch_scale, clampf(target_pitch, 0.65, 1.85), clampf(delta * 8.0, 0.0, 1.0))
		if not _engine_player.playing:
			_engine_player.play()
	_engine_vol_linear = lerpf(_engine_vol_linear, target_vol, clampf(delta * 7.0, 0.0, 1.0))
	if _engine_vol_linear < 0.002:
		_engine_player.volume_db = -80.0
		if not active and _engine_player.playing:
			_engine_player.stop()
	else:
		_engine_player.volume_db = linear_to_db(_engine_vol_linear)

func set_bgm_track(track_idx: int) -> void:
	var idx := track_idx if _bgm_bank.has(track_idx) else 1
	if idx == _current_bgm_track and _bgm_player != null and _bgm_player.playing:
		_apply_volumes()
		return
	_current_bgm_track = idx
	if _bgm_player == null:
		return
	_bgm_player.stream = _bgm_bank[idx]
	_apply_volumes()
	if not muted and bgm_volume > 0.001:
		_bgm_player.play()

func set_bgm_ducked(ducked: bool) -> void:
	_bgm_ducked = ducked
	_apply_volumes()

func ensure_bgm_playing() -> void:
	if _bgm_player != null and _current_bgm_track != -1 and not muted and bgm_volume > 0.001 and not _bgm_player.playing:
		_bgm_player.play()

func stop_bgm() -> void:
	_current_bgm_track = -1
	if _bgm_player != null and _bgm_player.playing:
		_bgm_player.stop()

func play_note(idx: int) -> void:
	play_sfx("note_" + str(clampi(idx, 0, 7)), 1.0, 0.96)

func set_muted(m: bool) -> void:
	muted = m
	_apply_volumes()

func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()

func set_bgm_volume(v: float) -> void:
	bgm_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()

func _apply_volumes() -> void:
	if _bgm_player != null:
		if muted or bgm_volume <= 0.001:
			_bgm_player.volume_db = -80.0
		else:
			var duck := 0.35 if _bgm_ducked else 1.0
			_bgm_player.volume_db = linear_to_db(maxf(0.0001, bgm_volume * duck * 0.65))
			if _current_bgm_track != -1 and not _bgm_player.playing:
				_bgm_player.play()
	if _engine_player != null and (muted or sfx_volume <= 0.001):
		_engine_vol_linear = 0.0
		_engine_player.volume_db = -80.0
