-- AnimationNet.lua
-- Ponte servidor -> clientes para as animações.
-- O servidor decide (batalha, captura, evolução) e TODOS os clientes animam localmente,
-- o que fica muito mais suave do que animar no servidor.
--
-- SERVIDOR:
--   local AnimationNet = require(ReplicatedStorage.Shared.Animations.AnimationNet)
--   AnimationNet.monster(modelo, "Attack", "soco", modeloAlvo)
--   task.wait(AnimationNet.timing("soco").impact)   -- aplica o dano aqui
--   AnimationNet.monsterFor(jogador, modelo, "ClickReact", "perfeito", posicao)  -- só para um jogador
--   AnimationNet.effect("shockwave", posicao, 1.5)   -- qualquer função de Effects
--
-- CLIENTE: chamar as mesmas funções toca só localmente (útil para UI/captura no cliente).
-- O RemoteEvent só vai do servidor para os clientes (o cliente nunca envia nada).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MonsterAnimator = require(script.Parent.MonsterAnimator)
local Effects = require(script.Parent.Effects)

local AnimationNet = {}

local REMOTE_NAME = "AnimacoesRemote"
local IS_SERVER = RunService:IsServer()

-- Efeitos que podem ser disparados remotamente
local EFFECT_WHITELIST = {
	dust = true,
	landing = true,
	shockwave = true,
	impact = true,
	splash = true,
	ripple = true,
	sparkles = true,
	confetti = true,
	capturePoint = true,
	glow = true,
	ring = true,
	burst = true,
	beam = true,
	cubeFlash = true,
	cameraShake = true,
	cameraShakeAt = true,
	flash = true,
}

local remote
local function getRemote()
	if remote and remote.Parent then
		return remote
	end
	if IS_SERVER then
		remote = ReplicatedStorage:FindFirstChild(REMOTE_NAME)
		if not remote then
			remote = Instance.new("RemoteEvent")
			remote.Name = REMOTE_NAME
			remote.Parent = ReplicatedStorage
		end
	else
		remote = ReplicatedStorage:WaitForChild(REMOTE_NAME, 30)
	end
	return remote
end

function AnimationNet.timing(kind)
	kind = MonsterAnimator.Aliases[kind] or kind
	return MonsterAnimator.Timings[kind] or MonsterAnimator.Timings.soco
end

local function playMonsterLocal(model, method, ...)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return
	end
	if not MonsterAnimator.RemoteMethods[method] then
		warn("[AnimationNet] método não permitido: " .. tostring(method))
		return
	end
	local anim = MonsterAnimator.get(model) or MonsterAnimator.new(model)
	if anim then
		anim[method](anim, ...)
	end
end

local function playEffectLocal(name, ...)
	if EFFECT_WHITELIST[name] and Effects[name] then
		Effects[name](...)
	end
end

-- Toca uma animação de monstro em todos os clientes (ou local, se chamado no cliente)
function AnimationNet.monster(model, method, ...)
	if IS_SERVER then
		getRemote():FireAllClients("monster", model, method, ...)
	else
		playMonsterLocal(model, method, ...)
	end
end

-- Só para um jogador (ex.: captura que só ele vê)
function AnimationNet.monsterFor(player, model, method, ...)
	if IS_SERVER then
		getRemote():FireClient(player, "monster", model, method, ...)
	else
		playMonsterLocal(model, method, ...)
	end
end

function AnimationNet.effect(name, ...)
	if IS_SERVER then
		getRemote():FireAllClients("effect", name, ...)
	else
		playEffectLocal(name, ...)
	end
end

function AnimationNet.effectFor(player, name, ...)
	if IS_SERVER then
		getRemote():FireClient(player, "effect", name, ...)
	else
		playEffectLocal(name, ...)
	end
end

-- Servidor: cria o RemoteEvent cedo. Cliente: começa a escutar.
function AnimationNet.init()
	if AnimationNet._initialized then
		return
	end
	AnimationNet._initialized = true
	local r = getRemote()
	if not IS_SERVER and r then
		r.OnClientEvent:Connect(function(kind, a, b, ...)
			if kind == "monster" then
				playMonsterLocal(a, b, ...)
			elseif kind == "effect" then
				playEffectLocal(a, b, ...)
			end
		end)
	end
end

return AnimationNet
