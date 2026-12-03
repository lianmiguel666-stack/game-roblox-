-- CharacterFx.lua
-- Atalhos para outros sistemas (pulo duplo, dash, aterrissagem) dispararem
-- as animações/efeitos do personagem. Chame no CLIENTE.
--
--   local CharacterFx = require(ReplicatedStorage.Shared.Animations.CharacterFx)
--   CharacterFx.playDoubleJump(character)
--   CharacterFx.playDash(character, direcaoOpcional)   -- Vector3 no mundo
--   CharacterFx.playLanding(character, intensidade)    -- 1 = normal, 2+ = forte
--   CharacterFx.startGlide(character, modeloAsaDelta)  -- abriu a asa delta
--   CharacterFx.stopGlide(character)                   -- fechou / pousou

local CharacterAnimator = require(script.Parent.CharacterAnimator)
local Players = game:GetService("Players")

local CharacterFx = {}

local function getAnimator(character)
	if not character then
		return nil
	end
	local anim = CharacterAnimator.get(character)
	if not anim then
		local player = Players:GetPlayerFromCharacter(character)
		anim = CharacterAnimator.new(character, player ~= nil and player == Players.LocalPlayer)
	end
	return anim
end

function CharacterFx.playDoubleJump(character)
	local anim = getAnimator(character)
	if anim then
		anim:PlayDoubleJump()
	end
end

function CharacterFx.playDash(character, direction)
	local anim = getAnimator(character)
	if anim then
		anim:PlayDash(direction)
	end
end

function CharacterFx.playLanding(character, intensity)
	local anim = getAnimator(character)
	if anim then
		anim:PlayLanding(intensity)
	end
end

function CharacterFx.startGlide(character, gliderModel)
	local anim = getAnimator(character)
	if anim then
		anim:StartGlide(gliderModel)
	end
end

function CharacterFx.stopGlide(character)
	local anim = CharacterAnimator.get(character)
	if anim then
		anim:StopGlide()
	end
end

return CharacterFx
