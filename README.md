# 🏁 Corrida dos Bichinhos — versão Windows

Corrida 3D calma para crianças de 3 anos, feita em **Godot 4.7.2**.
Bichinhos de kart (cachorro, gatinha e carneirinho para escolher; coelhinha,
raposa, panda, tartaruga e macaquinho como rivais), pista larga de verdade,
modo assistir e manete.

> Personagens originais, criados com formas do Godot. Não usa nenhum
> modelo, imagem ou personagem da Patrulha Canina — só a referência de
> estilo (kart detalhado, asfalto com textura, zebras vermelho/branco,
> árvores e casinhas coloridas, céu azul).

## Direção de arte — vila de brinquedos

Os bichinhos organizaram a própria corrida numa vila de brinquedos:
karts colecionáveis de pintura acetinada, pilotos macios como bonecos
de pelúcia, circuito por casinhas e jardins. Tudo é procedural, feito
com formas do Godot. O único pacote externo é o Road Generator da
pista 2, em `addons/road-generator/` (código-fonte no repositório;
os arquivos binários dele — `.glb`, `.png` etc. — não vão no push
pelo GitHub e precisam ser instalados pela Asset Library do Godot:
procure por "Road Generator" e instale).

- **Foto principal:** o Cachorro no kart, visto pela câmera de corrida,
  aproximando-se da primeira curva — dá para reconhecer o bichinho, ver
  para onde a pista vai e avistar o balão ao longe.
- **Pilotos reconhecíveis de costas:** Cachorro pelas orelhas caídas
  (que balançam de leve nas curvas), Gatinha pelas orelhas triangulares
  e a cauda curva, Carneirinho pelo contorno ondulado da lã. Cada kart
  tem um emblema grande na traseira (pata, orelhas, nuvem de lã).
- **Redesign de karts e bichinhos (esta rodada):** o kart agora é um
  CARRO de verdade — carroceria retangular longa com capô inclinado,
  grade escura, dois faróis redondos grandes, para-choques branco,
  4 pneus pretos bem separados da carroceria com calota branca,
  retrovisores, aerofólio com aletas e placa traseira branca com o
  número em preto (separada do emblema, que ficou menor no aerofólio
  para não esconder o piloto). Os bichinhos cresceram: cabeça maior,
  orelhas enormes (cachorro: caídas até o queixo; gata: triangulares
  com interior rosa; carneirinho: nuvem de lã com rostinho escuro no
  meio) e rabos que sobem atrás do kart, então a silhueta de costas
  já diz qual é o bichinho. A câmera chegou um pouco mais perto
  (8,2 m atrás, depois 9,2 m para caber o kart inteiro).
- **Circuito memorável:** largada na pracinha da vila (casinhas,
  fonte e canteiros), curva do pomar (macieiras, cerca e placas com
  setas grandes) e reta do balão (o balão aparece ao longe antes dela).
- **Luz e materiais:** luz suave de manhã, sombra de contato sob os
  pneus, borracha fosca, pintura acetinada, lã macia e asfalto com
  desgaste — texturas suaves para não cintilar com a câmera em movimento.
- **Interface com a mesma identidade:** emblemas e cores dos pilotos
  na seleção (com prévia grande e iluminada do kart em três quartos,
  para escolher pelo rosto, e botões tingidos com a cor de cada kart)
  e no pódio (linhas grandes por lugar, com medalha, emblema, nome e
  um chip da cor do kart; confete suave em 3D sobre o kart do jogador);
  posição, volta e minimapa legíveis sem cobrir a próxima curva;
  estrelas, caixas, bananas e poças reconhecíveis pelo formato, não
  só pela cor — estrela dourada com contorno, caixa maior com "?" grande,
  banana em par, poça com dois anéis de onda, turbo com setas brancas
  grandes. As placas de seta da curva do pomar são amarelas com setas
  azul-marinho grandes na face voltada para quem se aproxima.

## O que o jogo tem

- **Ritmo calmo, baixo estímulo:** velocidade de cruzeiro baixa, aceleração
  e freio suaves, direção mansa, sem luz piscando nem susto. Na tela inicial
  há um aviso aos pais sobre o ritmo calmo.
- **Modo assistir (padrão):** a corrida rola sozinha para a criança só
  assistir. Qualquer toque no manete ou nas setas do teclado passa o
  controle para o Bruno; Espaço (ou o botão X do manete) volta a assistir.
  Se ninguém guiar por 8 segundos, volta a assistir sozinho.
- **Pista larga, sem sobreposição:** circuito fechado de ~531 m em formato
  de retângulo arredondado (raio de curva 40 m, pista de 14 m de largura).
  Verificado por cálculo: os trechos mais próximos que não são vizinhos
  estão a 79,5 m um do outro — a pista nunca se cruza.
- **Duas pistas — escolha na tela inicial:** na tela de escolha do
  bichinho há dois botões coloridos, **🏁 Pista 1 — Vila** (laranja, a
  pista original, padrão) e **🌳 Pista 2 — Jardim** (verde, a pista de
  teste feita com Road Generator). O botão da pista escolhida fica com
  a cor cheia; trocar de pista recria o cenário atrás do menu, então
  já dá para ver a pista nova antes de começar. As duas pistas usam os
  mesmos karts, bichinhos, controles, modo assistir, itens, HUD,
  minimapa e corrida de 2 voltas com 8 corredores.
- **Câmera por trás e de cima:** kart no centro, com bastante
  pista visível à frente, como nos jogos de corrida.
- **8 corredores, 2 voltas,** caixas surpresa, estrelas para coletar,
  poças e bananas que só deixam o kart mais devagar (sem girar nem
  capotar), pistas de turbo, minimapa, posição e volta no HUD,
  pódio com confete suave no final.
- **Pilotos reconhecíveis:** sem capacete fechado — só uma faixinha na
  testa. Dá para ver rosto, focinho, orelhas, lã e rabinho de cada bichinho.

## Controles

| Ação | Teclado | Manete |
| --- | --- | --- |
| Guiar (esquerda / direita) | ← → | analógico esquerdo |
| Acelerar | ↑ | botão A |
| Frear | ↓ | botão B |
| Assistir / Guiar | Espaço | botão X |
| Pausa | Esc | Start |

## Como gerar o .exe no Windows

### 1. Instalar o Godot (uma vez só)

1. Baixe o **Godot 4.7.2** para Windows em
   <https://godotengine.org/download> — escolha
   `Godot_v4.7.2-stable_win64.exe` (o editor, ~100 MB).
2. Rode o arquivo baixado. Não precisa instalar: ele abre direto.
3. Dentro do Godot, vá em **Editor → Manage Export Templates → Download
   and Install** e aguarde baixar os templates (é o que permite
   exportar o .exe).

### 2. Abrir o projeto

1. Clone este repositório (ou baixe o ZIP e extraia):
   `git clone https://github.com/brunoportess/corrida-dos-bichinhos.git`
2. No Godot, clique em **Import**, escolha a pasta do projeto e abra
   `project.godot`.
3. Na primeira abertura o Godot importa os arquivos — aguarde terminar.
   Se aparecer algum aviso de script, feche e reabra o projeto.

### 3. Exportar o .exe

1. No Godot, vá em **Project → Export…**
2. O preset **“Windows Desktop”** já está configurado (vem no arquivo
   `export_presets.cfg`).
3. Clique em **Export Project** e salve em
   `export/CorridaDosBichinhos.exe`.
4. O Godot gera o `.exe` e um arquivo `.pck` ao lado dele — **os dois
   precisam ficar juntos na mesma pasta** para o jogo abrir.
5. Para jogar, é só dar dois cliques no
   `CorridaDosBichinhos.exe`. Não precisa instalar nada.

> Dica: para rodar direto do editor sem exportar, aperte **F5** (ou o
> botão ▶ no topo).

## Pista 2 — Jardim (teste com Road Generator)

A segunda pista é um teste do addon **Road Generator**
(<https://github.com/TheDuckCow/godot-road-generator>, licença MIT,
em `addons/road-generator/` junto com sua `LICENSE`). O código do
addon está no repositório, mas os arquivos binários dele (`.glb`,
`.png` etc.) não vão no push pelo GitHub — instale o Road Generator
pela Asset Library do Godot para restaurá-los.
O addon gera a malha de asfalto em tempo de execução a partir de
pontos de controle; o resto do cenário (meio-fio, faixas, placas de
seta, casinhas, árvores, lago e balões) continua sendo feito com as
mesmas formas do Godot da pista 1.

- **Formato:** circuito fechado de ~481 m com 10 pontos de controle —
  reta sul na pracinha da vila, varredura leste no jardim de flores,
  mergulho norte na curva do lago (com lago no miolo e placas de seta)
  e bojo oeste com casinhas. Dois balões no céu para guiar o olhar.
- **Sem sobreposição:** os trechos mais próximos que não são vizinhos
  estão a 52,2 m um do outro (limite 28 m para uma pista de 14 m) —
  verificado por cálculo e confirmado no jogo.
- **Limitação encontrada no teste:** os UVs do addon são fatiados por
  faixa (cada faixa usa 1/8 da textura), então a nossa textura de
  asfalto com faixas de desgaste virou listras escuras e cintilantes.
  Por isso o asfalto da pista 2 usa um cinza liso, sem textura — a
  mesma cor base do asfalto da pista 1 — e o detalhe fica por conta do
  meio-fio, das faixas e das linhas amarelas. A linha central do
  addon bate com a do jogo (desvio máximo 0,68 m, médio 0,11 m
  medido nos pontos gerados), então karts, itens e minimapa ficam
  exatamente sobre o asfalto.

## Estrutura do projeto

```
project.godot            # Godot 4.7.2, Forward+, base 1280x720, abre maximizado
export_presets.cfg       # preset Windows Desktop -> export/CorridaDosBichinhos.exe
scenes/main.tscn         # cena principal (o resto é criado por código)
scripts/main.gd          # estados do jogo, corrida, HUD, menus, pódio, câmera, escolha de pista
scripts/track.gd         # Pista 1 (retângulo arredondado, sem sobreposição) + asfalto
scripts/track2.gd        # Pista 2 (Jardim): pontos de controle + malha via Road Generator
scripts/kart_factory.gd  # karts e bichinhos (só formas do Godot, sem assets externos)
scripts/toy_materials.gd # materiais "de brinquedo": pintura clearcoat, pelúcia, cromo, vidro, texturas de asfalto/grama
scripts/world.gd         # grama, árvores, casinhas, pórtico, nuvens, balão (+ cenário da pista 2)
scripts/minimap.gd       # minimapa
addons/road-generator/   # addon Road Generator (MIT, ver addons/road-generator/LICENSE)
```

## Testado

- Importação e checagem de sintaxe com o Godot 4.7.2 no Linux.
- Exportação Windows testada neste ambiente (ver `export/` se presente).
- Geometria das pistas verificada por script (sem auto-intersecção).
- Pista 2: corrida completa no modo assistir com 8 corredores (pódio
  aberto, 6 chegaram ao fim; os outros 2 estavam na volta 2), asfalto
  do Road Generator com 10 segmentos e malha gerada, capturas de tela
  da câmera de corrida, da curva do lago e do menu com a escolha de
  pista em `shots/` (fora do git). Pista 1 retestada depois das
  mudanças e continua igual.

## Salto gráfico (estilo Patrulha Canina, sem copiar nada dela)

O gráfico era igual ao do navegador porque tudo era cor chapada com
rugosidade alta e sem resposta à luz. Esta rodada muda isso dentro
do Godot (`scripts/toy_materials.gd`):

- **Pintura acetinada com clearcoat** nos karts (brilho do sol na
  carroceria), carroceria arredondada e brilhante, para-brisa de
  vidro azul, friso cromado, rodas com aro branco e cubo cromado —
  e as rodas **giram** com a distância percorrida.
- **Pelúcia texturizada** nos bichinhos (ruído fino na pelagem) e
  olhos brilhantes.
- **Luz:** SSAO + SSIL ligados, sol mais forte (1.55) com sombra
  suave, céu mais azul, saturação/contraste levemente maiores,
  névoa mais fina. (SSAO/SSIL só existem no Forward+ do Windows —
  no Linux de teste, que cai para OpenGL, eles não aparecem.)
- **Texturas:** asfalto com granulado, rachaduras e faixas de
  desgaste; grama com manchas e grama em tufos nas bordas.
- **Cenário:** casinhas com chaminé, moldura de janela e floreira,
  árvores em dois tons de verde, balão listrado, câmera mais
  próxima (7.6/4.6, FOV 50) e que acompanha o kart mais rápido.
- **Modelos externos avaliados e NÃO usados:** o download da Kenney
  (Toy Car Kit / Car Kit, CC0) é bloqueado a partir desta máquina
  (403 no endereço de download) e os carros são fechados, sem lugar
  para o piloto; os animais da Quaternius são quadrúpedes, não
  pilotos sentados, e vêm por Google Drive/itch.io. Nenhum asset
  da Patrulha Canina ou do Mario foi usado — personagens originais.

## O que ainda pode melhorar

- Sons suaves (motor, estrelinha, torcida) — hoje o jogo é silencioso.
- Capturas de referência desta rodada ficam em `shots/` (fora do git).
- Modelos 3D externos mais detalhados para karts e bichinhos
  continuam sendo uma opção futura, não uma necessidade.
- Menu verificado em 1280x720: os botões "Começar a corrida" e
  "Só assistir" cabem na tela (antes o menu tinha ~920 px de altura
  e eles caíam para fora da janela).
