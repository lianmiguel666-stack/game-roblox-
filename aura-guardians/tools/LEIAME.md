# Testes do Aura Guardians (fora do Studio)

Rode na raiz do repositório. Usa as imitações do Roblox que já existem em `tools/` do Monster CLICK.

    (cd tools/checar/lr && cargo build --release)
    echo 'RAIZ_SRC = "aura-guardians/src"' > /tmp/pre.lua
    tools/checar/lr/target/release/lr /tmp/pre.lua tools/checar/boot.lua tools/teste-monstros/mock.lua \
      tools/preview/mock_extra.lua tools/checar/smoke_mock.lua aura-guardians/tools/mock_ag.lua \
      tools/checar/smoke_srv.lua aura-guardians/tools/teste_ag.lua tools/checar/fim.lua

Tem que terminar com `total erros: 0`. O teste usa todos os poderes dos 12 guardiões, compra na loja,
usa código, abre fragmentos, equipa/vende do armazém, renasce e confere as chances do sorteio.

Lint: `cp tools/checar/rbx.yml tools/checar/selene.toml aura-guardians/ && (cd aura-guardians && selene src)`.

Fotos dos guardiões: copie `tools/preview/cena.py`, troque o `RAIZ_SRC` para `aura-guardians/src` e rode
com `aura-guardians/tools/cenas_ag.lua`; depois `node tools/preview/render.js saida.json fotos 2`.
