-- MonsterAnimations.client.lua
-- Anima automaticamente todo monstro que aparecer no mundo
-- (tag "Monstro" ou atributo "Locomocao") e escuta as animações que o servidor manda.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Animations = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Animations")
local Config = require(Animations:WaitForChild("Config"))
local MonsterAnimator = require(Animations:WaitForChild("MonsterAnimator"))
local AnimationNet = require(Animations:WaitForChild("AnimationNet"))

AnimationNet.init()

local TAG = Config.Monster.Tag
local pending = {}

local function isMonster(model)
	return CollectionService:HasTag(model, TAG) or model:GetAttribute("Locomocao") ~= nil
end

local function tryBind(model)
	if not model:IsA("Model") or pending[model] or MonsterAnimator.get(model) then
		return
	end
	if not isMonster(model) then
		return
	end
	pending[model] = true
	task.spawn(function()
		-- espera a Raiz chegar (StreamingEnabled) e dá um tempinho para os Motor6D replicarem
		local t0 = os.clock()
		while model.Parent and not (model.PrimaryPart or model:FindFirstChild("Raiz")) and os.clock() - t0 < 10 do
			task.wait(0.1)
		end
		task.wait(0.1)
		pending[model] = nil
		if model.Parent then
			MonsterAnimator.new(model)
		end
	end)
end

for _, m in ipairs(CollectionService:GetTagged(TAG)) do
	tryBind(m)
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(tryBind)

for _, d in ipairs(Workspace:GetDescendants()) do
	if d:IsA("Model") then
		tryBind(d)
	end
end
Workspace.DescendantAdded:Connect(function(d)
	if d:IsA("Model") then
		tryBind(d)
	end
end)
