# Sistema de animações

Todas as animações são **procedurais**: feitas em código (Luau), sem precisar criar
assets de animação no Studio. Elas rodam no **cliente** e por isso ficam suaves. O servidor
só avisa o que deve acontecer.

## Arquivos

| Arquivo | O que faz |
|---|---|
| `src/shared/Animations/Config.lua` | Todas as opções (sprint, pulo duplo, água, cores dos elementos) |
| `src/shared/Animations/Util.lua` | Molas, easing, busca de juntas |
| `src/shared/Animations/Effects.lua` | Efeitos blocky: poeira, anéis, ondas de choque, splash, bolhas, faíscas, projéteis, flash, tremida de câmera |
| `src/shared/Animations/WaterDetector.lua` | Diz se um ponto está na água (Terrain ou Part) |
| `src/shared/Animations/CharacterAnimator.lua` | Animações do personagem |
| `src/shared/Animations/CharacterFx.lua` | Atalhos para pulo duplo, dash e aterrissagem |
| `src/shared/Animations/MonsterAnimator.lua` | Animações de monstros e chefes |
| `src/shared/Animations/AnimationNet.lua` | Servidor manda animações para os clientes |
| `src/shared/Animations/Demo.lua` | Arena de teste |
| `src/client/Animations/*.client.lua` | Liga tudo automaticamente no cliente |
| `src/server/Animations/AnimacoesServer.server.lua` | Cria o RemoteEvent e roda a demo se ela estiver ligada |

## Como testar no Studio

1. `rojo serve` e conecte o plugin.
2. No Workspace, crie o atributo booleano **`DemoAnimacoes` = true**. Se quiser mudar
   onde a arena aparece, crie também o atributo `DemoAnimacoesPos` (Vector3).
3. Dê Play. Aparecem dois monstros lutando com os 7 ataques, um voador e um andarilho
   patrulhando, um chefe trocando de fase e uma piscina funda com um monstro nadador.
4. Teste o personagem: corra com **Shift**, pule de lugares altos, entre na piscina,
   segure **Ctrl** ou **C** para mergulhar e use **Espaço** para subir ou sair da água.

## Personagem (automático)

O script `CharacterAnimations.client.lua` liga em todos os jogadores:

- **Corrida**: o corpo inclina para frente e para os lados nas curvas (com molas), solta
  poeira nos pés e, com Shift, ganha um rastro e o FOV aumenta.
- **Pulo**: impulso com poeira; na aterrissagem o corpo agacha e solta poeira. Em quedas
  altas aparece uma onda de choque e a câmera treme.
- **Pulo duplo**: mortal para frente, rastro e anel de ar. A mecânica é da thread principal,
  e essa thread chama `CharacterFx.playDoubleJump(character)`. Os outros jogadores veem o
  mortal automaticamente.
- **Dash**: `CharacterFx.playDash(character, direcao)` mostra imagens fantasma, inclinação
  forte, rastro e anel.
- **Água**: splash ao cair (proporcional à velocidade), ondinhas ao andar ou nadar, espirros
  ao correr na água rasa, bolhas quando a cabeça está submersa e gotas pingando por 2,5 s
  depois de sair.
- **Natação**:
  - **Água do Terrain**: o Roblox já nada sozinho e o sistema adiciona os efeitos.
  - **Água feita de Part**: a Part precisa ter a tag `Agua`, ou o atributo `Agua = true`,
    ou um nome com "agua", "water", "lago"... Se a profundidade for maior que
    `Config.Water.MinSwimDepth` (4,5 studs), o personagem flutua na superfície e usa a
    animação de nado. Ctrl/C mergulha e Espaço sobe ou sai. Em água mais rasa ele anda
    dentro da água com os efeitos.

```lua
local CharacterFx = require(game.ReplicatedStorage.Shared.Animations.CharacterFx)
CharacterFx.playDoubleJump(character)
CharacterFx.playDash(character, humanoidRootPart.CFrame.LookVector)
CharacterFx.playLanding(character, 2) -- 1 = normal, 2+ = forte
```

## Monstros

### Como o modelo precisa ser

- PrimaryPart **`Raiz`**, ancorada.
- Motor6D com estes nomes: `Corpo` (Raiz→Corpo), `Cabeca`, `BracoE`, `BracoD`, `PernaE`,
  `PernaD` e, se tiver, `Cauda`, `AsaE`, `AsaD`, `Extra1..N`. Os nomes em inglês também
  funcionam.
- O C0/C1 de cada Motor6D deve ficar no **ponto da articulação** (ombro, quadril, pescoço,
  base da asa), com a frente do monstro em -Z. Assim os membros giram no lugar certo.
- Atributos: `Locomocao` = `anda` | `voa` | `nada` | `pula`, `Tamanho` (número),
  `Elemento` (cor dos efeitos), `Fase` (chefes). Também pode ter a tag `Monstro`.
- Modelos antigos só com WeldConstraint também funcionam: o modelo inteiro pula, inclina e
  gira, mas os membros não se mexem separados.

Todo modelo com a tag `Monstro` ou com o atributo `Locomocao` é animado sozinho no cliente:

- **Parado**: respira, olha em volta, mexe a cauda e as asas. Com `SetBattle(true)` fica em
  pose de luta.
- **Andando/correndo**: o estado é detectado pelo movimento da Raiz, então basta o servidor
  mover a Raiz. Cada tipo anda de um jeito: `anda` balança braços e pernas, `pula` vai aos
  pulinhos, `voa` bate as asas inclinado e `nada` ondula com a cauda e solta ondinhas na
  água. Para forçar um estado, use o atributo `AnimState` = `Idle` | `Walk` | `Run` |
  `Battle`.

### Disparar pelo servidor (batalha, captura, evolução)

```lua
local Animations = game.ReplicatedStorage.Shared.Animations
local AnimationNet = require(Animations.AnimationNet)
local MonsterAnimator = require(Animations.MonsterAnimator)

-- Batalha: o campo `animacao` da habilidade vira o tipo do ataque
AnimationNet.monster(atacante, "SetBattle", true)
AnimationNet.monster(atacante, "Attack", habilidade.animacao, alvo)
task.wait(AnimationNet.timing(habilidade.animacao).impact) -- momento do golpe
aplicarDano(alvo)            -- o alvo já toca a animação de dano sozinho no cliente
-- quando o HP chega a 0:
AnimationNet.monster(alvo, "Faint")
AnimationNet.monster(atacante, "Celebrate")

-- Captura: cada clique nos pontos certos
AnimationNet.monsterFor(jogador, monstro, "ClickReact", "perfeito", posicaoDoPonto) -- "bom" / "errou"
-- resultado final
AnimationNet.monster(monstro, "CaptureSequence", sucesso)
-- se der certo, destrua o modelo depois de ~4 s (ele já fica invisível no cliente)

-- Evolução
AnimationNet.monster(modelo, "Evolve")
task.wait(MonsterAnimator.EVOLVE_SWAP_TIME)   -- 2,2 s: momento do flash
modelo:Destroy()
local novo = construirMonstroEvoluido(...)
AnimationNet.monster(novo, "PopIn")

-- Chefe: só mudar o atributo; o cliente toca o rugido e a aura sozinho
chefe:SetAttribute("Fase", 2)
```

### Golpes (`animacao`) e tempos

| Tipo | O que faz | Impacto (s) | Total (s) |
|---|---|---|---|
| `soco` | prepara, avança e soca com o braço direito | 0,42 | 0,95 |
| `investida` | agacha, dispara levantando poeira, bate e quica | 0,62 | 1,25 |
| `sopro` | inspira (partículas sugadas) e solta um jato da boca | 0,85 | 1,60 |
| `giro` | sobe e gira 3,5 voltas até o alvo, com anéis | 0,70 | 1,30 |
| `pulo_esmagador` | pulo em arco e esmagada com onda de choque e tremida | 0,80 | 1,50 |
| `grito` | rugido com anéis de som e tremida (sem dano visual) | 0,55 | 1,40 |
| `rajada` | socos alternados disparando várias esferas | 0,50 | 1,70 |
| `cura` | flutua de braços erguidos e brilho verde no alvo (ou em si mesmo) | 0,80 | 1,40 |
| `danca` | rebola, gira e solta brilhos (buff) | 1,00 | 1,60 |

Os nomes em inglês também funcionam: Punch, Bash, Breath, Spin, Slam, Roar, Barrage, Heal, Dance.

Os monstros também piscam sozinhos se tiverem as partes `OlhoE`/`OlhoD`/`PupilaE`/`PupilaD`.

### Outros métodos

`Hit(origem, {strong})`, `Faint()`, `Revive()`, `Celebrate()`, `PopIn()`,
`Evolve(novoModelo?)`, `ClickReact(qualidade, pos)`, `CaptureSequence(sucesso, {wobbles, color, orbPosition})`,
`PhaseChange(fase)`, `SetState(estado)`, `SetBattle(bool)`.

Para usar só no cliente (sem servidor): `MonsterAnimator.new(modelo):Attack("giro", alvo, {onImpact = fn})`.

## Desempenho

- Um único loop atualiza todos os monstros e personagens.
- Monstros a mais de 320 studs da câmera não são atualizados.
- No máximo 450 partículas vivas ao mesmo tempo.
- Com StreamingEnabled, use `ModelStreamingMode = Atomic` nos monstros para as juntas
  chegarem junto com a Raiz.

## Mundo (automático)

O script `src/client/Animations/WorldAnimations.client.lua` liga o `WorldAnimator` quando o
mapa fica pronto (atributo `MapaPronto` do Workspace). Tudo roda só no cliente:

- **Árvores**: os modelos do mapa `Arvore`, `Bananeira`, `BananeiraGigante`, `Palmeira`,
  `Pinheiro` e `Cogumelo` balançam com o vento. O tronco mexe pouco e a copa mais, com
  rajadas. Só as árvores a menos de 280 studs da câmera são animadas. Para balançar
  qualquer outro modelo, use a tag `Balancar`.
- **Nuvens**: os modelos `Nuvem` que não dá para pisar andam com o vento e dão a volta no
  mapa. As nuvens de chão do Céu ficam paradas. Para fazer outro modelo andar como nuvem,
  use a tag `NuvemMovel`. O vento global (`Workspace.GlobalWind`) também move as nuvens
  dinâmicas do Terrain.
- **Ondas**: cristas de espuma quadradinhas nascem no mar e correm até a praia das ilhas
  perto da câmera (usando `Ilhas.lista`), e estouram em espuma na beira. No mar aberto,
  perto da câmera, aparecem espuminhas. As ondas da água do Terrain também ficam um pouco
  maiores.

Os ajustes (distâncias, velocidade das nuvens, intervalo das ondas, direção do vento)
ficam em `WorldAnimator.Settings`.

## Asa delta

A mecânica e o modelo são da thread principal. Para animar:

```lua
CharacterFx.startGlide(character, modeloAsaDelta) -- ao abrir
CharacterFx.stopGlide(character)                  -- ao fechar ou pousar
```

- O corpo deita, os braços sobem segurando a barra e as pernas esticam para trás. O
  personagem inclina forte nas curvas e mergulha mais quando cai rápido.
- Aparecem rastros nas pontas das asas (Attachments `PontaE`/`PontaD` no modelo; sem eles,
  os rastros saem das laterais do corpo) e linhas de vento passando, e o FOV aumenta com a
  velocidade.
- Solde o modelo da asa com WeldConstraint no `UpperTorso` (R15) ou no `Torso` (R6) para ele
  inclinar junto com o corpo.
- Para os **outros jogadores** também verem, o servidor pode marcar o atributo
  `Planando = true` no personagem. Se a asa se chamar `AsaDelta`, ela é achada sozinha.

## Estilos próprios de cada monstro (MonsterStyles.lua)

O andar, o "parado" e as manias agora vêm de `src/shared/Animations/MonsterStyles.lua`,
escolhidos pela forma (Forma), locomoção (Locomocao), elemento e um sorteio fixo pelo id:

- bípede: passo normal, marcha, gingado ou fofinho · quadrúpede: trote (galope correndo; "pesado" balança de lado)
- blob: bamboleia arrastando os pés (não pula) · objeto: anda de pinguim
- voa: bate asas, plana (3 batidas + planar) ou zumbe como inseto; inclina nas curvas
- peixe que nada: nada no ar em "S" · peixe que anda: rasteja como cobra
- "pula": só pula quando anda; parado fica quietinho
- manias por forma (sentar, farejar, coçar a orelha, acenar, bocejar, girar, tampa pulando, looping, bolhas...)
  e por elemento (Fogo espirra, Gelo treme, Elétrico solta faísca, Planta toma sol, Água se sacode, Sombra afunda, Terra bate o pé)
- `anim:PlayMania("acenar")` toca uma mania pelo nome.

Correção importante: o MonsterBuilder grava `Tamanho` como altura em studs; o `Util.modelScale`
agora converte para fator (altura / 7). Antes tudo ficava ~7x maior e os monstros pareciam pular o tempo todo.
