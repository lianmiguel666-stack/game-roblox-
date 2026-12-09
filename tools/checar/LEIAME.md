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

Acrescente `tools/checar/teste_raid.lua` (chefes do mar), `tools/checar/teste_blocos.lua` (pintar/quebrar/juntar peças), `tools/checar/teste_lanc.lua` (lançador do Céu) ou `tools/checar/teste_audio.lua` (músicas e sons) antes do `fim.lua`.
Para testar o salvamento: coloque `tools/checar/teste_salvar_pre.lua` ANTES do `smoke_srv.lua` e `tools/checar/teste_salvar.lua` depois dele.
As imitações do Roblox são simples: um erro pode ser falta da imitação, confira no código.
O aviso "[TelaInicio] transição demorou" é esperado aqui (o relógio de teste não é o de verdade).

Comandos de admin, itens de admin e o botão TREINAR sumindo com menus: acrescente `tools/checar/teste_admin.lua` antes do `fim.lua`.
## 3) Missões, segredos, Zona dos Ovos e paredões

    tools/checar/lr/target/release/lr tools/checar/boot.lua tools/teste-monstros/mock.lua \
      tools/preview/mock_extra.lua tools/checar/smoke_mock.lua tools/checar/toque_mock.lua \
      tools/checar/smoke_srv.lua tools/checar/teste_colunas.lua tools/checar/teste_missoes.lua tools/checar/fim.lua

`teste_colunas.lua` acusa ilha no alto em cima de outra ilha (a grade de blocos tem 1 coluna
por quadradinho, então as duas viram um paredão). Tem que dar 0.
`toque_mock.lua` faz o evento Touched funcionar no teste.

## 4) Torre dos Desafios e Roda da Sorte

Acrescente `tools/checar/teste_torre.lua` antes do `fim.lua` (depois do `smoke_srv.lua`).
Sobe 6 andares com uma equipe superforte, foge, confere recorde/moedas/gemas/recarga e testa os giros da roda.
