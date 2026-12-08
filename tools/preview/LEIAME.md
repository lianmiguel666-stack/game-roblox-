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

## Animações dos monstros (vídeo) e modelos caprichados (ovo, baú, casas)

```bash
# vídeo: roda o MonsterAnimator de verdade, quadro a quadro (ANIM_CENA = "andando" ou "parado")
printf 'ANIM_SEG = 6\nANIM_CENA = "andando"\n' > /tmp/pre.lua
CENA_PRE=/tmp/pre.lua python3 tools/preview/cena.py tools/preview/cenas_anim.lua /tmp/anim.json
node tools/preview/anim.js /tmp/anim.json /tmp/quadros
ffmpeg -framerate 24 -i /tmp/quadros/q%04d.png -pix_fmt yuv420p animacoes.mp4
# fotos dos modelos novos e da vila do Prado
python3 tools/preview/cena.py tools/preview/cenas_modelos.lua /tmp/mod.json && node tools/preview/render.js /tmp/mod.json /tmp/pm 3 640 520
python3 tools/preview/cena.py tools/preview/cenas_prado_casas.lua /tmp/prado.json && node tools/preview/render.js /tmp/prado.json /tmp/pp 3
```

## Itens de admin

```bash
python3 tools/preview/cena.py tools/preview/cenas_admin.lua /tmp/admin.json   # Tapa Kick, Tapa Voador, Varinha de Gelo e a mão gigante
node tools/preview/render.js /tmp/admin.json /tmp/previa-admin 2
```

## Chefes do mar, feras e poderes animados
- `cenas_chefes_anatomicos.lua` (render 4 520 520), `cenas_chefes_mar.lua` (render 2 960 720), `cenas_feras.lua`, `cenas_poderes_animados.lua` (render 3; os tweens param no meio, FRACAO).
- Imagens em docs/previa-chefes-mar.
## Construções novas, desafios, segredos, Zona dos Ovos e Pé de Feijão

```bash
python3 tools/preview/cena.py tools/preview/cenas_estruturas.lua /tmp/est.json
node tools/preview/render.js /tmp/est.json /tmp/prev-est 1
# só algumas cenas: printf 'SO_CENAS = { ["prado-zona-ovos"]=true }\n' > /tmp/pre.lua; CENA_PRE=/tmp/pre.lua python3 ...
```

## Torre dos Desafios (Prado) e Guardião

```bash
python3 tools/preview/cena.py tools/preview/cenas_torre.lua /tmp/torre.json && node tools/preview/render.js /tmp/torre.json /tmp/prev-torre 2
```
(se o three novo reclamar de "exports", passe THREE_JS=caminho/para/three/build/three.min.js)
