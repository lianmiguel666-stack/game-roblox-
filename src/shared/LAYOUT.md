# Layout do projeto (Rojo)

| Pasta             | Vai para no Roblox                              | Dono               |
|-------------------|-------------------------------------------------|--------------------|
| src/shared        | ReplicatedStorage.Shared                         | todos              |
| src/shared/Monstros | ReplicatedStorage.Shared.Monstros (roster, builders) | thread Monstros |
| src/shared/Animations | ReplicatedStorage.Shared.Animations (MonsterAnimator) | thread Animações |
| src/client/Animations | animações do personagem local                | thread Animações   |
| src/server        | ServerScriptService.Server (serviços)            | thread principal   |
| src/client        | StarterPlayerScripts.Client (UI, controles)      | thread principal   |

Áreas/ilhas (ids): Prado, Praia, Floresta, Vulcao, Gelo, Deserto, Pantano, Cidade, Ceu, Abismo
Elementos: Fogo, Agua, Planta, Gelo, Eletrico, Sombra, Terra, Normal
