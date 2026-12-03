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
