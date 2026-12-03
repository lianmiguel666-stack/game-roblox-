-- Transporte.lua — barcos, viagem rápida entre ilhas, lançador para o céu e descoberta de ilhas
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ilhas = require(Shared.Ilhas)
local Net = require(Shared.Net)
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)
local Mapa = require(script.Parent.Mapa)
local Interacoes = require(script.Parent.Interacoes)

local Transporte = {}
local barcos = {}
local pastaBarcos

---------------------------------------------------------------------
-- BARCO
---------------------------------------------------------------------
local function construirBarco(cf, vip)
	local m = Instance.new("Model")
	m.Name = "Barco"
	local corCasco = vip and Color3.fromRGB(255, 200, 60) or Color3.fromRGB(150, 95, 55)
	local corVela = vip and Color3.fromRGB(150, 60, 220) or Color3.fromRGB(250, 245, 235)
	local raiz = Instance.new("Part")
	raiz.Name = "Casco"
	raiz.Size = Vector3.new(10, 2, 20)
	raiz.CFrame = cf
	raiz.Color = corCasco
	raiz.Material = Enum.Material.WoodPlanks
	raiz.CustomPhysicalProperties = PhysicalProperties.new(0.3, 0.3, 0, 1, 1)
	raiz.Parent = m
	m.PrimaryPart = raiz
	local function solda(p)
		p.Anchored = false
		p.Massless = true
		p.Parent = m
		local w = Instance.new("WeldConstraint")
		w.Part0 = raiz
		w.Part1 = p
		w.Parent = p
		return p
	end
	local function b(tam, off, cor, mat, nome)
		local p = Instance.new("Part")
		p.Size = tam
		p.CFrame = cf * CFrame.new(off)
		p.Color = cor
		p.Material = mat or Enum.Material.WoodPlanks
		p.Name = nome or "Parte"
		return solda(p)
	end
	b(Vector3.new(1, 3, 20), Vector3.new(-5, 1.5, 0), corCasco)
	b(Vector3.new(1, 3, 20), Vector3.new(5, 1.5, 0), corCasco)
	b(Vector3.new(10, 3, 1), Vector3.new(0, 1.5, 10), corCasco)
	local proa = Instance.new("WedgePart")
	proa.Size = Vector3.new(10, 3, 6)
	proa.CFrame = cf * CFrame.new(0, 1.5, -13) * CFrame.Angles(0, math.pi, 0)
	proa.Color = corCasco
	proa.Material = Enum.Material.WoodPlanks
	solda(proa)
	b(Vector3.new(0.8, 16, 0.8), Vector3.new(0, 9, -2), Color3.fromRGB(100, 65, 40), Enum.Material.Wood, "Mastro")
	local vela = b(Vector3.new(8, 9, 0.3), Vector3.new(0, 10, -1.4), corVela, Enum.Material.Fabric, "Vela")
	vela.CanCollide = false
	local bandeira = b(Vector3.new(2.5, 1.5, 0.2), Vector3.new(1.3, 16.5, -2), Color3.fromRGB(230, 50, 60), Enum.Material.Fabric, "Bandeira")
	bandeira.CanCollide = false
	local banco = Instance.new("VehicleSeat")
	banco.Name = "Leme"
	banco.HeadsUpDisplay = false
	banco.MaxSpeed = 0
	banco.Size = Vector3.new(3, 1, 3)
	banco.CFrame = cf * CFrame.new(0, 1.5, 6)
	banco.Color = Color3.fromRGB(90, 60, 40)
	banco.Material = Enum.Material.Wood
	solda(banco)
	local roda = b(Vector3.new(0.4, 3, 3), Vector3.new(0, 3.5, 3.6), Color3.fromRGB(110, 70, 40), Enum.Material.Wood, "Roda")
	roda.CanCollide = false
	-- rastro de espuma
	local att0 = Instance.new("Attachment"); att0.Position = Vector3.new(-4, -0.8, 10); att0.Parent = raiz
	local att1 = Instance.new("Attachment"); att1.Position = Vector3.new(4, -0.8, 10); att1.Parent = raiz
	local trail = Instance.new("Trail")
	trail.Attachment0 = att0
	trail.Attachment1 = att1
	trail.Lifetime = 1.2
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new(0.3, 1)
	trail.Parent = raiz
	-- física: o piloto controla a velocidade (o cliente dono simula)
	local att = Instance.new("Attachment")
	att.Name = "Controle"
	att.Parent = raiz
	local lv = Instance.new("LinearVelocity")
	lv.Name = "Velocidade"
	lv.Attachment0 = att
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.MaxForce = 1e7
	lv.VectorVelocity = Vector3.zero
	lv.Parent = raiz
	local ao = Instance.new("AlignOrientation")
	ao.Name = "Direcao"
	ao.Attachment0 = att
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.MaxTorque = 1e8
	ao.Responsiveness = 25
	ao.CFrame = cf - cf.Position
	ao.Parent = raiz
	m:SetAttribute("Velocidade", vip and Config.BARCO_VELOCIDADE_VIP or Config.BARCO_VELOCIDADE)
	return m, banco
end

local function removerBarco(player)
	local b = barcos[player]
	if b then
		barcos[player] = nil
		if b.Parent then b:Destroy() end
	end
end

local function pegarBarco(player, ilhaId)
	local d = Mapa.dados[ilhaId]
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not d or not d.porto or not hum or player:GetAttribute("EmBatalha") then return end
	removerBarco(player)
	local vip = Economia.temPasse(player, "VIP")
	local cfBase = d.porto.barco
	local barco, banco = construirBarco(cfBase, vip)
	barco:SetAttribute("Dono", player.UserId)
	barco.Parent = pastaBarcos
	barcos[player] = barco
	pcall(function() barco.PrimaryPart:SetNetworkOwner(player) end)
	task.wait(0.1)
	banco:Sit(hum)
	Net.get("BarcoControle"):FireClient(player, barco)
	-- some sozinho se ficar abandonado
	task.spawn(function()
		local vazio = 0
		while barco.Parent do
			task.wait(2)
			if banco.Occupant == nil then vazio += 2 else vazio = 0 end
			if vazio >= 20 then removerBarco(player) break end
		end
	end)
end

---------------------------------------------------------------------
-- VIAGEM RÁPIDA
---------------------------------------------------------------------
local function teleportar(player, pos)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp then return false end
	if hum and hum.SeatPart then hum.Sit = false; task.wait(0.1) end
	char:PivotTo(CFrame.new(pos + Vector3.new(0, 4, 0)))
	return true
end

function Transporte.pracaDe(ilha)
	return Vector3.new(ilha.centro.X, (ilha.flutuante and ilha.centro.Y or 6) + 1, ilha.centro.Z + 18)
end

---------------------------------------------------------------------
-- DESCOBERTA DE ILHAS
---------------------------------------------------------------------
local function verificarIlhas()
	for _, pl in ipairs(Players:GetPlayers()) do
		local p = Dados.perfil(pl)
		local char = pl.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if p and hrp then
			local ilha = Ilhas.naPosicao(hrp.Position)
			local id = ilha and ilha.id or "Mar"
			if pl:GetAttribute("IlhaAtual") ~= id then
				pl:SetAttribute("IlhaAtual", id)
			end
			if ilha and not p.ilhasVisitadas[ilha.id] then
				p.ilhasVisitadas[ilha.id] = true
				local gemas = Economia.dar(pl, "Gemas", 5 + ilha.indice * 2, true)
				Net.get("IlhaNova"):FireClient(pl, ilha.id, gemas)
				Dados.sujo(pl)
			end
		end
	end
end

function Transporte.iniciar()
	pastaBarcos = Instance.new("Folder")
	pastaBarcos.Name = "Barcos"
	pastaBarcos.Parent = workspace

	Interacoes.registrar("Barco", function(player, prompt)
		pegarBarco(player, prompt:GetAttribute("Ilha"))
	end)
	Net.get("PegarBarco").OnServerInvoke = function(player, ilhaId)
		if type(ilhaId) ~= "string" then return false end
		pegarBarco(player, ilhaId)
		return true
	end

	Net.get("ViajarPara").OnServerInvoke = function(player, ilhaId)
		local p = Dados.perfil(player)
		local ilha = type(ilhaId) == "string" and Ilhas.porId[ilhaId]
		if not p or not ilha then return false end
		if player:GetAttribute("EmBatalha") then return false end
		if not p.ilhasVisitadas[ilhaId] then
			Economia.aviso(player, "Você ainda não descobriu essa ilha! Vá de barco primeiro.", "erro")
			return false
		end
		removerBarco(player)
		return teleportar(player, Transporte.pracaDe(ilha))
	end

	-- lançadores
	local cooldown = {}
	local function ligarLancador(pad)
		pad.Touched:Connect(function(hit)
			local char = hit:FindFirstAncestorOfClass("Model")
			local pl = char and Players:GetPlayerFromCharacter(char)
			if not pl or (cooldown[pl] and os.clock() - cooldown[pl] < 4) then return end
			cooldown[pl] = os.clock()
			local ilha = Ilhas.porId[pad:GetAttribute("Destino") or "Ceu"]
			if ilha then
				Net.get("Lancar"):FireClient(pl, Transporte.pracaDe(ilha), ilha.id)
			end
		end)
	end
	CollectionService:GetInstanceAddedSignal("Lancador"):Connect(ligarLancador)
	for _, pad in ipairs(CollectionService:GetTagged("Lancador")) do ligarLancador(pad) end

	Players.PlayerRemoving:Connect(function(pl)
		removerBarco(pl)
		cooldown[pl] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(1.5)
			verificarIlhas()
		end
	end)
end

Transporte.teleportar = teleportar
return Transporte
