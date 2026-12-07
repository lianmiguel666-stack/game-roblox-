-- Atracoes.lua (cliente) — "chão proibido" dos desafios de parkour (lava, gosma, chocolate...):
-- quem encosta volta para o começo do desafio (não morre).
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local jogador = Players.LocalPlayer
local ultimo = 0

local function ligar(chao)
	if not chao:IsA("BasePart") then return end
	chao.Touched:Connect(function(hit)
		local char = jogador.Character
		if not char or not hit:IsDescendantOf(char) then return end
		if os.clock() - ultimo < 1 then return end
		local voltar = chao:GetAttribute("Voltar")
		if typeof(voltar) ~= "Vector3" then return end
		ultimo = os.clock()
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then hrp.AssemblyLinearVelocity = Vector3.zero end
		char:PivotTo(CFrame.new(voltar))
	end)
end

for _, c in ipairs(CollectionService:GetTagged("ChaoProibido")) do ligar(c) end
CollectionService:GetInstanceAddedSignal("ChaoProibido"):Connect(ligar)

return {}
