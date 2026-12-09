# Prévia da interface (fora do Studio)

Gera fotos da interface de verdade (PlayerGui) usando o mock do tools/checar.

1. Compile o lr (tools/checar/lr) e rode, dentro de tools/checar:
   `lr boot.lua mock.lua mock_extra.lua smoke_mock.lua ../previa-ui/cenas_ui.lua fim.lua > out.txt`
2. Desenhe as telas:
   `node tools/previa-ui/render.js out.txt pasta-das-fotos [fundo.png] [largura] [altura]`

É só uma aproximação: o visual no Roblox pode mudar um pouco.

## Novidades (eventos ao vivo e fusão)

    echo 'CENAS_PAINEIS = {}' > /tmp/pre.lua
    tools/checar/lr/target/release/lr tools/checar/boot.lua tools/teste-monstros/mock.lua tools/preview/mock_extra.lua \
      tools/checar/smoke_mock.lua /tmp/pre.lua tools/previa-ui/pre_bindable.lua tools/previa-ui/cenas_ui.lua \
      tools/previa-ui/cenas_novidades.lua tools/checar/fim.lua > out.txt
    node tools/previa-ui/render.js out.txt fotos fundo.png

`pre_bindable.lua` faz os BindableEvent funcionarem no teste (sem ele os painéis abrem vazios).

## Torre dos Desafios, Roda da Sorte, ranking da Torre e bônus da equipe

    echo 'CENAS_PAINEIS = {}' > /tmp/pre.lua
    tools/checar/lr/target/release/lr tools/checar/boot.lua tools/teste-monstros/mock.lua tools/preview/mock_extra.lua \
      tools/checar/smoke_mock.lua /tmp/pre.lua tools/previa-ui/pre_bindable.lua tools/previa-ui/cenas_ui.lua \
      tools/previa-ui/cenas_torre_roda.lua tools/checar/fim.lua > out.txt
    node tools/previa-ui/render.js out.txt fotos fundo.png

A prévia agora desenha `Rotation` das peças (a roda gira). No Roblox cada peça gira em volta do
próprio meio, igual à prévia.
