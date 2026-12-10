# ✨ Aura Guardians (jogo novo, separado do Monster CLICK)

Simulador de **guardiões espirituais** que lutam do seu lado. Abra um **Spirit Shard** para ganhar um guardião
aleatório, treine seus stats, bata em bonecos e monstros, derrote chefes e lute no ringue de PvP.
Tudo é original (nomes, visuais e poderes próprios). Os textos do jogo estão em inglês.

## O que tem

- **12 guardiões** com visual e poderes próprios, em 5 raridades (Common, Rare, Epic, Legendary, Mythic) e
  versão **Radiante** dourada (1 em 40, +25% de dano). Lista em `src/shared/Guardioes.lua`.
- **Controles** — PC: clique = soco (combo de 4), **Z** = rajada de socos, **E** e **R** = poderes, **F** = ULTIMATE
  (enche batendo nos inimigos), **Q** = chamar/guardar o guardião, **T** = altar/loja. Celular: botões redondos.
- **Poderes**: tiros, explosões, investidas, raios, teleporte atrás do inimigo, barreira, cura, **voltar o tempo**,
  **parar o tempo** (a tela fica cinza para quem foi parado), buraco negro que puxa, chuva de meteoros/raios.
- **Treino**: escolha o stat (Strength = dano, Durability = vida, Agility = velocidade, Spirit = recarga) e aperte
  TRAIN. Dentro das **zonas de treino** o ganho é x3 ou x10 (as x10 pedem 2.500 de poder).
- **Renascer (Rebirth)**: zera os stats e o treino fica mais forte para sempre.
- **Mapa gerado por script**: praça com o Altar dos Espíritos e a loja, 8 zonas de treino, campo de bonecos
  (dão moedas), Floresta Oca com 12 monstros, 3 arenas de chefes e o ringue de PvP (só lá dentro dá para bater em jogador).
- **3 chefes** (Gravemaw, Frostbound Titan, Abyssal Sovereign) com aviso vermelho no chão antes do golpe, investida e
  ajudantes. Todo mundo que ajudou ganha moedas, gemas e chance de fragmento.
- **Loja**, armazém de guardiões (3 vagas), coleção (Index), códigos (`RELEASE`, `AURA`, `GUARDIAN`),
  5 Game Passes e 2 pacotes de gemas (coloque os ids em `src/shared/Config.lua`; o dono do jogo ganha os passes de graça).
- **Comandos de admin** no chat (só o dono): `/coins 1000`, `/gems 50`, `/shards 5`, `/lucky 2`, `/power 5000`,
  `/guardian VoidMonarch radiant`, `/cmds`.
- Salva o progresso no DataStore (`AuraGuardians_v1`).

## Como abrir no Roblox Studio (passo a passo)

1. No GitHub, baixe o ZIP do repositório (botão verde **Code** > **Download ZIP**) e descompacte.
2. Entre na pasta **`aura-guardians`** (dentro da pasta do repositório).
3. Copie o seu **`rojo.exe`** para dentro dessa pasta `aura-guardians`.
4. Clique na barra de endereço da pasta, digite `cmd` e aperte Enter. No cmd, digite:

       rojo serve

5. Abra o Roblox Studio, crie um jogo novo com o modelo **Baseplate** (o script apaga o chão padrão e monta o mapa).
6. No plugin do Rojo, clique em **Connect**. Depois aperte **Play**.
7. Para salvar o progresso: publique o jogo e ligue **Game Settings > Security > Enable Studio Access to API Services**.

Importante: é um jogo **separado**. Use outro arquivo/lugar no Studio, não o do Monster CLICK.

## Onde mexer

| O quê | Arquivo |
|---|---|
| Preços, chances, zonas, chefes, códigos, passes | `src/shared/Config.lua` |
| Guardiões e poderes | `src/shared/Guardioes.lua` |
| Visual dos guardiões e inimigos | `src/shared/Modelos.lua` |
| Dano, poderes, PvP | `src/server/Servicos/Combate.lua` |
| Treino, loja, fragmentos, renascer, admin | `src/server/Servicos/Jogadores.lua` |
| Monstros e chefes (IA) | `src/server/Servicos/Inimigos.lua` |
| Mapa | `src/server/Servicos/Mapa.lua` |
| Tela, menus, efeitos | `src/client/` |

Testes fora do Studio: `tools/LEIAME.md`. Não foi testado dentro do Roblox Studio ainda.
