# Layout do projeto (Rojo)

| Pasta | Vira no Roblox | O que tem |
|---|---|---|
| `src/shared` | `ReplicatedStorage.Shared` | Config, Ilhas, Net, Util, MonstrosAdapter |
| `src/shared/Monstros` | `ReplicatedStorage.Shared.Monstros` | 52 monstros, golpes, chefes e construtores de modelo (ver `LEIAME.md` lá dentro) |
| `src/shared/Animations` | `ReplicatedStorage.Shared.Animations` | Animações procedurais (ver `docs/ANIMACOES.md`) |
| `src/server` | `ServerScriptService.Server` | `Main.server.lua` + `Servicos/*` (dados, clique, mapa, batalhas...) |
| `src/server/Animations` | `ServerScriptService.Server.Animations` | RemoteEvent das animações |
| `src/client` | `StarterPlayer.StarterPlayerScripts.Client` | `Main.client.lua` + `UI/*` + `Controladores/*` |
| `src/client/Animations` | `...Client.Animations` | Liga as animações do personagem e dos monstros |

Áreas/ilhas (ids): Prado, Praia, Floresta, Pantano, Deserto, Vulcao, Gelo, Cidade, Ceu, Abismo
Elementos: Fogo, Agua, Planta, Gelo, Eletrico, Sombra, Terra, Normal
