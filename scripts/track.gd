class_name RaceTrack
extends RefCounted

## Closed circuit built as a rounded rectangle.
## Verified by script (see README): length ~531 m, nearest far-apart
## sections 79.5 m apart, corner radius 40 m — with a 14 m wide track
## the ribbon can never overlap itself. No hairpins, no S-chicanes.

const WIDTH := 14.0
const HALF_A := 95.0   # half length (x)
const HALF_B := 55.0   # half width (z)
const CORNER_R := 40.0

var samples: PackedVector3Array = PackedVector3Array()
var cumulative: PackedFloat32Array = PackedFloat32Array()
var total_length := 0.0

func _init() -> void:
    _build_samples()

func _build_samples() -> void:
    var pts: Array[Vector3] = []
    var straight_x := HALF_A - CORNER_R   # 55
    var straight_z := HALF_B - CORNER_R   # 15
    # Top straight (z = -B), west -> east
    for k in range(60):
        pts.append(Vector3(-straight_x + 2.0 * straight_x * k / 60.0, 0, -HALF_B))
    # Top-right arc, centre (55, -15), -90deg -> 0deg
    _arc(pts, Vector3(straight_x, 0, -straight_z), -PI / 2.0, 0.0, 40)
    # Right straight (x = +A), north -> south
    for k in range(20):
        pts.append(Vector3(HALF_A, 0, -straight_z + 2.0 * straight_z * k / 20.0))
    # Bottom-right arc, centre (55, 15), 0 -> 90deg
    _arc(pts, Vector3(straight_x, 0, straight_z), 0.0, PI / 2.0, 40)
    # Bottom straight (z = +B), east -> west
    for k in range(60):
        pts.append(Vector3(straight_x - 2.0 * straight_x * k / 60.0, 0, HALF_B))
    # Bottom-left arc, centre (-55, 15), 90 -> 180deg
    _arc(pts, Vector3(-straight_x, 0, straight_z), PI / 2.0, PI, 40)
    # Left straight (x = -A), south -> north
    for k in range(20):
        pts.append(Vector3(-HALF_A, 0, straight_z - 2.0 * straight_z * k / 20.0))
    # Top-left arc, centre (-55, -15), 180 -> 270deg
    _arc(pts, Vector3(-straight_x, 0, -straight_z), PI, 3.0 * PI / 2.0, 40)
    samples = PackedVector3Array(pts)
    cumulative.resize(samples.size())
    var acc := 0.0
    for i in range(samples.size()):
        if i > 0:
            acc += samples[i].distance_to(samples[i - 1])
        cumulative[i] = acc
    total_length = acc + samples[0].distance_to(samples[samples.size() - 1])

func _arc(pts: Array[Vector3], centre: Vector3, a0: float, a1: float, n: int) -> void:
    for k in range(n):
        var a := a0 + (a1 - a0) * float(k) / float(n)
        pts.append(Vector3(centre.x + CORNER_R * cos(a), 0, centre.z + CORNER_R * sin(a)))

func point_at(d: float) -> Vector3:
    var dd := fposmod(d, total_length)
    var lo := 0
    var hi := samples.size() - 1
    while lo < hi:
        var mid := (lo + hi + 1) / 2
        if cumulative[mid] <= dd:
            lo = mid
        else:
            hi = mid - 1
    var i0 := lo
    var i1 := (lo + 1) % samples.size()
    var seg_len := cumulative[i1] - cumulative[i0] if i1 > i0 else total_length - cumulative[i0]
    var t := 0.0
    if seg_len > 0.001:
        t = clamp((dd - cumulative[i0]) / seg_len, 0.0, 1.0)
    return samples[i0].lerp(samples[i1], t)

func tangent_at(d: float) -> Vector3:
    var a := point_at(d)
    var b := point_at(d + 1.5)
    var t := b - a
    if t.length() < 0.001:
        return Vector3.FORWARD
    return t.normalized()

func lateral_at(d: float) -> Vector3:
    # Right-hand side of the direction of travel.
    var tan := tangent_at(d)
    return Vector3(tan.z, 0, -tan.x).normalized()

func check_no_overlap() -> Dictionary:
    # Nearest distance between centreline samples far apart along the track.
    var mind := 1e9
    var n := samples.size()
    for i in range(n):
        for j in range(i + 60, n - 60):
            var dist := samples[i].distance_to(samples[j])
            if dist < mind:
                mind = dist
    return {"min_far_distance": mind, "width": WIDTH, "ok": mind > WIDTH * 2.0,
            "length": total_length}

# ---------------------------------------------------------------- meshes

func _asphalt_texture() -> Texture2D:
    # Smooth, low-frequency asphalt: noise averaged in 8x8 blocks
    # (no per-pixel speckle, no sine streaks) so the ribbon does not
    # shimmer / band when the camera moves. Two darker wear bands
    # where the tyres run (texture x runs across the track).
    var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
    var rng := RandomNumberGenerator.new()
    rng.seed = 1234
    var block: Array = []
    for by in range(32):
        var row: Array = []
        for bx in range(32):
            row.append(rng.randf_range(-0.02, 0.02))
        block.append(row)
    for y in range(256):
        for x in range(256):
            var v := 0.23 + float(block[y / 8][x / 8])
            var across := float(x) / 256.0
            if (across > 0.22 and across < 0.38) or (across > 0.62 and across < 0.78):
                v -= 0.025  # tyre wear bands
            img.set_pixel(x, y, Color(v, v, v + 0.01))
    img.generate_mipmaps()
    return ImageTexture.create_from_image(img)

func _mat(color: Color, rough := 0.9, metallic := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = rough
    m.metallic = metallic
    return m

func build(parent: Node3D) -> void:
    var asphalt := _mat(Color(0.24, 0.24, 0.26), 0.95)
    asphalt.albedo_texture = _asphalt_texture()
    asphalt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    asphalt.uv1_scale = Vector3(1, 1, 1)
    # --- asphalt ribbon -------------------------------------------------
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var n := samples.size()
    for i in range(n):
        var d := cumulative[i]
        var c := samples[i]
        var lat := lateral_at(d)
        var l := c - lat * WIDTH * 0.5 + Vector3(0, 0.03, 0)
        var r := c + lat * WIDTH * 0.5 + Vector3(0, 0.03, 0)
        var u := d / 8.0
        st.set_uv(Vector2(0, u))
        st.add_vertex(l)
        st.set_uv(Vector2(1, u))
        st.add_vertex(r)
    for i in range(n):
        var i2 := (i + 1) % n
        var a := i * 2
        var b := i * 2 + 1
        var c2 := i2 * 2
        var d2 := i2 * 2 + 1
        st.add_index(a); st.add_index(b); st.add_index(c2)
        st.add_index(b); st.add_index(d2); st.add_index(c2)
    st.generate_normals()
    var ribbon := MeshInstance3D.new()
    ribbon.mesh = st.commit()
    ribbon.material_override = asphalt
    parent.add_child(ribbon)
    # --- red/white kerbs + yellow edge lines ---------------------------
    var kerb_red := _mat(Color(0.78, 0.28, 0.28), 0.8)
    var kerb_white := _mat(Color(0.93, 0.93, 0.9), 0.8)
    var yellow := _mat(Color(0.95, 0.8, 0.1), 0.85)
    var box := BoxMesh.new()
    box.size = Vector3(1.1, 0.10, 2.6)
    var step := 6.0
    var d := 0.0
    var idx := 0
    while d < total_length:
        var c := point_at(d)
        var lat := lateral_at(d)
        var tan := tangent_at(d)
        var yaw := atan2(-tan.x, -tan.z)
        for side in [-1.0, 1.0]:
            var k := MeshInstance3D.new()
            k.mesh = box
            k.material_override = kerb_red if (idx % 2 == 0) else kerb_white
            k.position = c + lat * side * (WIDTH * 0.5 + 0.55)
            k.rotation.y = yaw
            parent.add_child(k)
        # centre dashed line (white, short dashes)
        if int(d / step) % 2 == 0:
            var dash := MeshInstance3D.new()
            var dm := BoxMesh.new()
            dm.size = Vector3(0.35, 0.05, 2.2)
            dash.mesh = dm
            dash.material_override = _mat(Color(0.95, 0.95, 0.9), 0.85)
            dash.position = c + Vector3(0, 0.06, 0)
            dash.rotation.y = yaw
            parent.add_child(dash)
        # yellow lines near the edges
        for side in [-1.0, 1.0]:
            var yl := MeshInstance3D.new()
            var ym := BoxMesh.new()
            ym.size = Vector3(0.25, 0.05, 3.0)
            yl.mesh = ym
            yl.material_override = yellow
            yl.position = c + lat * side * (WIDTH * 0.5 - 0.8) + Vector3(0, 0.06, 0)
            yl.rotation.y = yaw
            parent.add_child(yl)
        d += step
        idx += 1
    # --- checkered start line ------------------------------------------
    var sq := 1.75
    for row in range(2):
        for col in range(8):
            var s := MeshInstance3D.new()
            var sm := BoxMesh.new()
            sm.size = Vector3(sq, 0.08, sq)
            s.mesh = sm
            s.material_override = _mat(Color(0.08, 0.08, 0.1), 0.85) if (row + col) % 2 == 0 else _mat(Color(0.95, 0.95, 0.95), 0.85)
            var c0 := point_at(0.0)
            var lat0 := lateral_at(0.0)
            var tan0 := tangent_at(0.0)
            s.position = c0 + lat0 * (-WIDTH * 0.5 + sq * (col + 0.5)) + tan0 * (row * sq - sq * 0.5) + Vector3(0, 0.07, 0)
            s.rotation.y = atan2(-tan0.x, -tan0.z)
            parent.add_child(s)
