# Teste dos monstros fora do Studio

Roda os módulos de `src/shared/Monstros` num Lua 5.4 com imitações da API do Roblox,
monta todos os monstros (3 estágios) e chefes (3 fases) e confere se nada quebra.

```bash
pip install lupa pillow numpy
python3 tools/teste-monstros/run.py src/shared/Monstros      # testes (tem que terminar com "FALHAS: 0")
python3 tools/teste-monstros/render.py docs/monstros          # gera as imagens de prévia
```
