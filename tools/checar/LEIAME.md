# Checagem automática do jogo (fora do Studio)

Roda na raiz do repositório.

## 1) Lint (variáveis que não existem, funções erradas)

    cargo install selene --locked
    cp tools/checar/rbx.yml tools/checar/selene.toml . && selene src; rm rbx.yml selene.toml

## 2) Jogo inteiro num Luau de teste (servidor + cliente juntos)

Liga o servidor (Main.server), gera o mapa, entra um jogador, carrega o cliente (Main.client)
e aperta todos os botões da tela. Mostra todo `warn` e erro de script.

    (cd tools/checar/lr && cargo build --release)
    tools/checar/lr/target/release/lr tools/checar/boot.lua tools/teste-monstros/mock.lua \
      tools/preview/mock_extra.lua tools/checar/smoke_mock.lua tools/checar/smoke_srv.lua tools/checar/fim.lua

Acrescente `tools/checar/teste_blocos.lua` (pintar/quebrar/juntar peças) ou `tools/checar/teste_lanc.lua` (lançador do Céu) antes do `fim.lua`.
Para testar o salvamento: coloque `tools/checar/teste_salvar_pre.lua` ANTES do `smoke_srv.lua` e `tools/checar/teste_salvar.lua` depois dele.
As imitações do Roblox são simples: um erro pode ser falta da imitação, confira no código.
O aviso "[TelaInicio] transição demorou" é esperado aqui (o relógio de teste não é o de verdade).
