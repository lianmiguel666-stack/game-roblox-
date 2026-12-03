# 🌼 Ilhas Brainrot

Jogo de Roblox de **clicar, capturar, evoluir e batalhar com monstros quadradões e malucos**, num mundo
de ilhas para explorar de barco. Todo o código fica aqui no GitHub e vai para o Roblox Studio pelo **Rojo**.

## O que tem no jogo

- **Clicker de monstros**: aperte **TREINAR** (ou clique no seu monstro) para ganhar moedas e XP. O monstro sobe de nível e
  **evolui sozinho** no nível 15 e no 35, com uma cena de evolução animada.
- **52 monstros originais** no estilo "brainrot" (Torradinho, Tubarão de Chinelo, Geladeira Gamer, Errinho 404...), todos
  feitos de blocos, com 3 formas cada, 7 raridades e versão **brilhante** ✨.
- **Mapa grande**: oceano de verdade com **10 ilhas** (Prado, Praia, Floresta, Pântano, Deserto, Vulcão, Geleira, Cidade,
  Abismo e uma ilha no **Céu** que você alcança por um lançador). Cada ilha tem bioma, clima e cores próprios, porto,
  arena de chefe, treinadores, ovo e baús do tesouro. O mapa é gerado por script quando o servidor liga.
- **Barcos** para navegar entre as ilhas (WASD / analógico) e **viagem rápida** no porto para ilhas já descobertas.
- **Captura**: chegue perto de um monstro selvagem e aperte **E** (ou clique nele). Aparecem pontos no corpo do monstro:
  clique quando o anel encostar no círculo. Quanto mais raro, mais pontos, menores e mais rápidos.
- **Batalhas em tempo real**: contra treinadores, contra o **chefe** de cada ilha e **PvP** (chegue perto de outro jogador e
  aperte **G**). Os monstros atacam sozinhos, você **clica para dar golpes extras**, enche a energia e solta o **ESPECIAL**.
  Câmera de cinema, números de dano, projéteis e animações de golpe.
- **Movimento**: corrida com **Shift**, **pulo duplo** com mortal (espaço no ar), **dash** com **Q** e natação com efeitos.
- **Economia**: 🪙 moedas e 💎 gemas, loja de upgrades, ovos por ilha (com animação de chocar), renascer (rebirth),
  recompensa diária, baús e coleção de monstros.
- **Game Passes** e **produtos** (gemas e boost 2x moedas) prontos, é só colocar os ids.

## 1. Instalar o Rojo (uma vez só)

1. Instale o **Roblox Studio**.
2. Instale o **Rojo** (escolha um jeito):
   - **Aftman** (recomendado): instale o [Aftman](https://github.com/LPGhatguy/aftman/releases), abra um terminal na pasta
     do projeto e rode `aftman install`. O arquivo `aftman.toml` já pede o Rojo certo.
   - **Ou** baixe o `rojo` direto em [github.com/rojo-rbx/rojo/releases](https://github.com/rojo-rbx/rojo/releases) e coloque
     numa pasta do seu PATH.
   - **Ou** instale a extensão **Rojo** no VS Code (ela instala tudo sozinha).
3. Instale o **plugin do Rojo** no Studio: rode `rojo plugin install` no terminal (ou procure "Rojo" na loja de plugins do
   Studio).

## 2. Baixar o projeto e ligar no Studio

```bash
git clone https://github.com/lianmiguel666-stack/game-roblox-.git
cd game-roblox-
rojo serve
```

1. Abra o Roblox Studio com uma **Baseplate** nova (ou o seu jogo).
2. Na aba **Plugins**, clique em **Rojo** → **Connect**. O código aparece em `ServerScriptService.Server`,
   `ReplicatedStorage.Shared` e `StarterPlayer.StarterPlayerScripts.Client`.
3. Aperte **Play**. O servidor gera o mapa (leva alguns segundos, aparece uma tela "Gerando as ilhas...").
4. Enquanto o `rojo serve` estiver rodando, qualquer mudança nos arquivos vai direto para o Studio.

Para gerar um arquivo de lugar sem o Studio aberto: `rojo build -o IlhasBrainrot.rbxl`.

### Salvar o progresso (DataStore)

No Studio vá em **Home → Game Settings → Security** e ligue **Enable Studio Access to API Services**
(o jogo precisa estar publicado). Sem isso o jogo funciona, mas o progresso não salva no Studio.

### Publicar

**File → Publish to Roblox**. Depois de publicado, configure os passes abaixo.

## 3. Game Passes e produtos (onde colocar os ids)

Todos os ids ficam em **`src/shared/Config.lua`**, nas tabelas `Config.PASSES` e `Config.PRODUTOS`. Enquanto o id for `0`,
o botão avisa que o item ainda não foi configurado.

### Criar um Game Pass

1. Publique o jogo e abra o [Creator Hub](https://create.roblox.com/dashboard/creations).
2. Clique no seu jogo → **Monetização** → **Passes** → **Criar um passe**.
3. Dê nome, imagem e descrição (use os textos do `Config.lua` se quiser) e salve.
4. Abra o passe → **Vendas** → ative **Item à venda** e escolha o preço em Robux.
5. Copie o **ID do passe** (aparece na URL e no menu "⋯" → *Copiar ID do ativo*).
6. Cole no `Config.lua`:

```lua
{ chave = "VIP", id = 123456789, nome = "VIP", ... },
```

Passes que já existem no código:

| chave | O que faz |
|---|---|
| `VIP` | +50% moedas, +25% gemas, barco turbo e tag 👑 VIP |
| `Cliques2x` | Cada clique vale o dobro de moedas e XP |
| `AutoClique` | +4 cliques automáticos por segundo |
| `EquipeExtra` | Equipe com 5 monstros em vez de 3 |
| `CapturaFacil` | Alvos maiores e mais tempo na captura |
| `SorteDupla` | 2x chance de brilhante e de raros nos ovos |

### Criar um produto (gemas, boost)

Mesmo caminho, mas em **Monetização → Produtos de desenvolvedor → Criar**. Copie o **ID do produto** e cole em
`Config.PRODUTOS` (`Gemas100`, `Gemas550`, `Gemas1500`, `Boost2x`). A entrega é feita em `Servicos/Passes.lua`
(`ProcessReceipt`), que guarda o recibo para nunca dar o item duas vezes.

## 4. Controles

| Ação | PC | Celular |
|---|---|---|
| Treinar (clicar) | botão TREINAR ou clicar no seu monstro | tocar no botão |
| Capturar / interagir | **E** ou clicar no monstro | botão do prompt |
| Desafiar jogador | **G** perto dele | botão do prompt |
| Pulo duplo | Espaço no ar | pular no ar |
| Dash | **Q** | botão "Dash" |
| Correr | **Shift** | — |
| Especial na batalha | botão ESPECIAL, Espaço ou **R** | botão |
| Barco | WASD | analógico |

## 5. Como mexer no jogo

| Quero mudar... | Arquivo |
|---|---|
| Preços, upgrades, XP, ovos, renascer, passes, batalha | `src/shared/Config.lua` |
| Ilhas (nome, posição, tamanho, nível, bioma) | `src/shared/Ilhas.lua` |
| Monstros, raridades, golpes, chefes | `src/shared/Monstros/` (veja o `LEIAME.md` de lá) |
| Animações (sprint, pulo, golpes) | `src/shared/Animations/` (veja `docs/ANIMACOES.md`) |
| Construção do mapa e decoração | `src/server/Servicos/Mapa.lua` |
| Sons dos botões | `T.SONS` em `src/client/UI/Tema.lua` |

Mapa das pastas: [`docs/LAYOUT.md`](docs/LAYOUT.md).

## Sobre o modelo antigo

O protótipo `roblox game asmodeus.rbxl` foi usado como base de ideias: o ciclo de clicar no monstro para evoluir,
os upgrades (Clique Forte, Treino, Auto-clique, Crítico), moedas + gemas, pacotes de gemas, chefes por arena e o visual
da interface (fonte Fredoka, roxo e rosa). Os scripts foram reescritos do zero, organizados em serviços e muito ampliados.
