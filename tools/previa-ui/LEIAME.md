# Prévia da interface (fora do Studio)

Gera fotos da interface de verdade (PlayerGui) usando o mock do tools/checar.

1. Compile o lr (tools/checar/lr) e rode, dentro de tools/checar:
   `lr boot.lua mock.lua mock_extra.lua smoke_mock.lua ../previa-ui/cenas_ui.lua fim.lua > out.txt`
2. Desenhe as telas:
   `node tools/previa-ui/render.js out.txt pasta-das-fotos [fundo.png] [largura] [altura]`

É só uma aproximação: o visual no Roblox pode mudar um pouco.
