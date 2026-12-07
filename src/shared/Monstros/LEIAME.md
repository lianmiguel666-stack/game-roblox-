# Monstros e Chefes

Tudo aqui vira `ReplicatedStorage.Shared.Monstros` (ModuleScript com filhos). Servidor e cliente podem usar.

```lua
local Monstros = require(game.ReplicatedStorage.Shared.Monstros)
```

| Arquivo | O que tem |
|---|---|
| `init.lua` | API (funções abaixo) e validação automática dos dados |
| `MonsterData.lua` | 90 monstros, raridades, elementos, 14 ilhas (2 no espaço), evolução |
| `MonstrosNovos.lua` | Monstros, chefes e enfeites das ilhas Baía Banguela e Vale Brigadeiro (entram sozinhos no MonsterData/BossData) |
| `Habilidades.lua` | 172 golpes de batalha com efeitos (queimar, congelar, cura...) |
| `BossData.lua` | 14 chefes (1 por ilha), 3 fases cada, ataques de área |
| `MonsterBuilder.lua` | Monta o modelo quadrado do monstro com juntas para animação |
| `BossBuilder.lua` | Monta o chefe gigante e troca o visual a cada fase |

## Monstros

- **76 monstros selvagens** (4 a 7 por ilha) + **14 exclusivos de chefe** (`spawnavel = false`, só caem como prêmio).
- Cada um tem **3 estágios de evolução** com nome próprio. Evolui no nível 15 (estágio 2) e 35 (estágio 3), pagando moedas/gemas (`Monstros.podeEvoluir`).
- Ao evoluir: status x1,6 / x2,5, o modelo cresce (x1,35 / x1,8), ganha enfeites novos e libera golpes novos.
- **Raridades**: Comum, Incomum, Raro, Épico, Lendário, Mítico, Secreto. Lendário pra cima tem aura brilhante.
- **Brilhante (shiny)**: chance 1/250, cores trocadas + brilhinhos, status x1,5.
- **Elementos**: Fogo, Agua, Planta, Gelo, Eletrico, Sombra, Terra, Normal. Vantagem = dano x1,5, desvantagem = x0,75.

| Ilha | Monstros (raridade) | Chefe |
|---|---|---|
| Prado | Torradinho (C), Batatão (C), Vaquinha Patinete (I), Abacaxi Tenor (R), Pudim Tremilique (E), Minhocão de Pijama (I), Galinha Despertador (R) | Rei Torradão |
| Praia | Siri Cafezinho (C), Tubarão de Chinelo (I), Coqueiro Sunguinha (R), Polvo DJ (E), Gaivota Ladra (C), Estrela-do-Mar Cantora (R) | Almirante Caranguejão |
| Floresta | Sapo Sanfoneiro (C), Esquilo Turbina (I), Cogumelo Sonolento (R), Árvore Tiozão (E), Coruja Wi-Fi (L), Joaninha Tanque (R) | Mãe Raiz |
| Pântano | Mosquito Motoboy (C), Jacaré de Bota (I), Lesma Influencer (R), Panela Bruxa (E), Pato de Borracha (I) | Sapo-Rei Engasgado |
| Deserto | Cacto Abraçador (C), Camelo Wi-Fi (R), Pirâmide Dançante (E), Escorpião Contador (L), Tatu Bola de Boliche (I) | Faraó Sem Sinal |
| Vulcão | Pimentinha Furiosa (C), Churrasqueira Ambulante (I), Gato de Lava (R), Dragão Marmita (L), Marshmallow Tostado (E) | Grelhador Supremo |
| Gelo | Pinguim Geladeira (C), Boneco de Neve Fofoqueiro (I), Picolé Ninja (R), Mamute de Sorvete (L), Urso de Pantufa (E) | Freezer Ancestral |
| Cidade | Hidrante Raivoso (C), Geladeira Gamer (R), Ônibus Lagarta (E), TV Fantasma (L), Semáforo Indeciso (I) | Prefeito Robô Buzina |
| Céu | Pombo Executivo (I), Nuvem Pipoqueira (R), Avião de Papel Sincero (E), Fênix de Algodão Doce (M), Balão Murcho (C) | Pombo Imperador |
| Abismo | Lula Lanterna (R), Peixe Boleto (E), Cubo Infinito (M), Errinho 404 (Secreto) | O Grande Bug |
| Lua (espaço) | Queijinho Lunar (C), Astro-Batata (I), ET Fofoqueiro (R), Foguete Apressado (E), Satélite Fofoqueiro (L) | Imperatriz do Queijo |
| Nebulosa (espaço) | Estrelinha Cadente (C), Cometa Atrasado (R), Polvo Galáctico (E), Ovni Taxista (L), Buraco Negro (M), Planetinha Anelado (Secreto) | O Grande Vácuo |
| Baía Banguela (Pirata) | Peixe Tapa-Olho (C), Papagaio Fofoqueiro (C), Rato Mão-de-Vaca (I), Âncora Ranzinza (R), Tartaruga Canhão (E), Baú Mordedor (L) | Capitão Barba-Coral |
| Vale Brigadeiro (Doce) | Brigadeirinho (C), Jujuba Pula-Pula (C), Pirulito Tonto (I), Cupcake Vulcânico (R), Donut Xerife (E), Chiclete Esticadão (L) | Rainha Confeita |

## Captura (clicar nos pontos certos)

`Monstros.pontosDeCaptura(id)` devolve quantos pontos clicar, o tempo, o tamanho do alvo, se os alvos andam, quantos erros pode e a lista de pontos `{parte = "Cabeca", offset = Vector3}`. Quanto mais raro, mais pontos, alvos menores e menos erros:

| Raridade | Pontos | Tempo | Alvo | Andam | Erros |
|---|---|---|---|---|---|
| Comum | 3 | 6s | 100% | não | 3 |
| Incomum | 4 | 6s | 90% | não | 2 |
| Raro | 5 | 6s | 80% | sim | 2 |
| Épico | 6 | 6,5s | 70% | sim | 1 |
| Lendário | 7 | 7s | 60% | sim | 1 |
| Mítico | 8 | 7s | 50% | sim | 0 |
| Secreto | 10 | 8s | 45% | sim | 0 |

Para pôr o alvo no lugar: `parte.CFrame * CFrame.new(offset * parte.Size)`.

## Batalha

- `Monstros.habilidadesDisponiveis(id, estagio)`: 2 golpes no estágio 1, 3 no 2, 4 no 3.
- Golpe: `poder`, `recarga` (segundos), `precisao`, `alvo`, `animacao`, `efeito`.
- `Monstros.calcularDano(golpe, atacante, defensor)` já aplica elemento e bônus do mesmo elemento.

## Chefes

Cada chefe tem 3 fases (100%, 60%, 25% de vida). A cada fase: golpes mais fortes, ataques mais rápidos, novos ataques de área com aviso no chão (círculo, alvo no jogador, chuva, investida em linha, onda pra pular), pontos fracos para clicar (dano x3/x4), invocação de monstros e, na fase 3, um escudo que precisa de X cliques. Na fase 3 o chefe cresce, os olhos brilham e pega fogo.

```lua
local chefe = Monstros.BossBuilder.build("ReiTorradao", CFrame.new(0, 0, 0))
local fase = Monstros.BossBuilder.faseParaVida("ReiTorradao", vida, vidaMax)
Monstros.BossBuilder.aplicarFase(chefe, fase)
```

## Modelos (para animação)

`Monstros.Builder.build(id, estagio, cframe, {brilhante, escala, pai, ancorado, semAura})`

- O `cframe` é o ponto no chão; a frente é o -Z.
- `Raiz` (invisível, ancorada) → Motor6D `Corpo` → Motor6D `Cabeca`, `BracoE`, `BracoD`, `PernaE`, `PernaD`, e quando existir `AsaE`, `AsaD`, `Cauda`.
- Voadores têm asas no lugar de braços; peixes têm nadadeiras (`BracoE/BracoD`) e `Cauda`, sem pernas.
- Olhos: `OlhoE/OlhoD`, íris `PupilaCorE/D`, pupilas `PupilaE/PupilaD` e brilhos `PupilaBrilho` (tudo que começa com Olho/Pupila encolhe quando pisca).
- **Traços de monstro** (`Builder.tracos(id)`): cada monstro sorteia, sempre igual pelo id, garras, presas, olhos de fenda, terceiro olho, espinhos nas costas, chifres, cicatriz e proporções do corpo. Ao evoluir a cabeça fica menor, os braços mais grossos, os olhos brilham e aparecem espigões nas ombreiras.
- Visual: cabeça grande estilo chibi, bochechas, cílios, bordas claras/escuras, mãos e pés em outro tom, dedos, narinas, reflexo de brinquedo no rosto, textura em pixels nas laterais e cinto na cor da raridade (Raro pra cima; brilha do Lendário pra cima). Estágio 2 ganha listras; estágio 3 ganha ombreiras e um emblema do elemento nas costas.
- Atributos: `MonstroId`, `Estagio`, `Raridade`, `Elemento`, `Locomocao` (anda/voa/nada/pula), `Forma`, `Brilhante`, `Tamanho`, `Escala`.

## Como balancear

Mexa só nos números de `MonsterData.lua` (raridades, evolução) e `BossData.lua` (vida, recompensas). O `init.lua` confere tudo quando o jogo liga e avisa se algum golpe, ataque de chefe ou monstro estiver com nome errado (enfeites errados aparecem como aviso no Output).

## Chefes com corpo de bicho, feras e chefes do mar
- `Anatomia.lua`: kit de criaturas em blocos (planos: quadrupede, dragao, caranguejo, escorpiao, abelha, ave, sapo, gorila, peixe, serpente, polvo, manta, tartaruga). Cadeias `Extra*` com atributo `Onda` balançam em onda no MonsterAnimator.
- `CorposChefes.lua`: qual bicho é cada chefe de ilha. `BossBuilder.build(..., {anatomico=false})` volta ao modelo antigo.
- `MonstrosFeras.lua`: 16 feras (mar, ar, fogo), 13 golpes e enfeites. Entram no MonsterData e nas Habilidades.
- `DetalhesElemento.lua`: no estágio 2 e 3 o monstro ganha detalhes do elemento (barbatanas, chamas, folhas, cristais...). `opts.detalhesElemento=false` desliga.
- `ChefesMar.lua`: Polvo Tsunami, Baleia Ginórmica, Serpente do Oceano e Megalodonte + sorteio do Ovo do Mar. O servidor é `Servicos/RaidMar.lua` (`RaidMar.invocar(id)` para comandos de admin).
