-- CharacterAnimations.client.lua
-- Liga as animações procedurais (corrida, pulo, água, natação) em todos os personagens.
-- O jogador local também ganha sprint (Shift) e mergulho (Ctrl / C) na água.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Animations = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Animations")
local CharacterAnimator = require(Animations:WaitForChild("CharacterAnimator"))

CharacterAnimator.bindAllPlayers()
