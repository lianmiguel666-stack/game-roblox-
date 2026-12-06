# Prévias 3D (fora do Studio)

Monta os modelos (monstros, chefes, NPCs, construções) num Lua 5.4 com imitações do Roblox
e tira fotos com three.js num Chromium sem tela.

```bash
pip install lupa
npm i three@0.160.0 playwright
python3 tools/preview/cena.py tools/preview/cenas.lua /tmp/cenas.json       # NPCs, monstros novos e maquetes das ilhas novas
python3 tools/preview/cena.py tools/preview/cenas_todos.lua /tmp/todos.json # todos os monstros e chefes
python3 tools/preview/cena.py tools/preview/cenas_mapa.lua /tmp/mapa.json   # treinadores e decoração
node tools/preview/render.js /tmp/cenas.json docs/previa 4
```

Nas maquetes das ilhas o chão é feito de colunas de blocos só para a foto; no jogo é Terrain.

## Chão de blocos, castelos e mobs com articulações

```bash
python3 tools/preview/cena.py tools/preview/cenas_blocos.lua /tmp/blocos.json  # roda o Mapa.lua de verdade (Prado, Doce, Gelo, Vulcão, Céu, Lua) + todos os castelos
python3 tools/preview/cena.py tools/preview/cenas_mobs.lua /tmp/mobs.json      # monstros com joelho/cotovelo em 3 poses
node tools/preview/render.js /tmp/blocos.json docs/previa-blocos 3
```
`mock_extra.lua` completa as imitações do Roblox (CFrame.lookAt, Enum, serviços, Random com limites).

## Ilhas com cara própria, barcos, mobs novos e NPCs

```bash
python3 tools/preview/cena.py tools/preview/cenas_novidades.lua /tmp/nov.json   # ilhas, barcos, 19 mobs novos, antes×depois, NPCs, porto e mascote
node tools/preview/render.js /tmp/nov.json /tmp/prev 2
```

## Monstros companheiros e poderes

```bash
python3 tools/preview/cena.py tools/preview/cenas_poderes.lua /tmp/poderes.json   # monstros do lado do jogador + os 9 poderes
node tools/preview/render.js /tmp/poderes.json docs/previa-poderes 2
```
