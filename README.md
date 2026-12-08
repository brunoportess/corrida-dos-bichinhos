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
com formas do Godot — **nenhum recurso da Asset Library é necessário**,
não instale pacotes externos para esta versão.

- **Foto principal:** o Cachorro no kart, visto pela câmera de corrida,
  aproximando-se da primeira curva — dá para reconhecer o bichinho, ver
  para onde a pista vai e avistar o balão ao longe.
- **Pilotos reconhecíveis de costas:** Cachorro pelas orelhas caídas
  (que balançam de leve nas curvas), Gatinha pelas orelhas triangulares
  e a cauda curva, Carneirinho pelo contorno ondulado da lã. Cada kart
  tem um emblema grande na traseira (pata, orelhas, nuvem de lã).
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

## Estrutura do projeto

```
project.godot            # Godot 4.7.2, Forward+, base 1280x720, abre maximizado
export_presets.cfg       # preset Windows Desktop -> export/CorridaDosBichinhos.exe
scenes/main.tscn         # cena principal (o resto é criado por código)
scripts/main.gd          # estados do jogo, corrida, HUD, menus, pódio, câmera
scripts/track.gd         # circuito (retângulo arredondado, sem sobreposição) + asfalto
scripts/kart_factory.gd  # karts e bichinhos (só formas do Godot, sem assets externos)
scripts/world.gd         # grama, árvores, casinhas, pórtico, nuvens, balão
scripts/minimap.gd       # minimapa
```

## Testado

- Importação e checagem de sintaxe com o Godot 4.7.2 no Linux.
- Exportação Windows testada neste ambiente (ver `export/` se presente).
- Geometria da pista verificada por script (sem auto-intersecção).

## O que ainda pode melhorar

- Sons suaves (motor, estrelinha, torcida) — hoje o jogo é silencioso.
- Capturas de referência desta rodada ficam em `shots/` (fora do git).
- Modelos 3D externos mais detalhados para karts e bichinhos.
- Mais pistas / escolha de pista na tela inicial.
