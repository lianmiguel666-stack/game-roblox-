-- Aventura.lua — moedinhas e troféus de parkour, asa delta e o passe Tênis Turbo
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ilhas = require(Shared.Ilhas)
local Net = require(Shared.Net)
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)

local Aventura = {}

local function jogadorDe(hit)
	local char = hit and hit:FindFirstAncestorOfClass("Model")
	local pl = char and Players:GetPlayerFromCharacter(char)
	if not pl then return nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	return pl
end

---------------------------------------------------------------------
-- PARKOUR
---------------------------------------------------------------------
local pegas = {} -- [player] = { [idMoeda] = os.clock() }
local topos = {} -- [player] = { [ilhaId] = os.clock() }

local function ligarMoeda(moeda)
	moeda.Touched:Connect(function(hit)
		local pl = jogadorDe(hit)
		if not pl or not Dados.perfil(pl) then return end
		local id = moeda:GetAttribute("Id") or 0
		pegas[pl] = pegas[pl] or {}
		local ultimo = pegas[pl][id]
		if ultimo and os.clock() - ultimo < Config.PARKOUR_RECARGA then return end
		pegas[pl][id] = os.clock()
		local ganho = Economia.dar(pl, "Moedas", moeda:GetAttribute("Valor") or 10)
		Net.get("MoedaPega"):FireClient(pl, moeda, ganho, Config.PARKOUR_RECARGA)
	end)
end

local function ligarTopo(toque)
	toque.Touched:Connect(function(hit)
		local pl = jogadorDe(hit)
		if not pl or not Dados.perfil(pl) then return end
		local ilhaId = toque:GetAttribute("Ilha") or "Prado"
		topos[pl] = topos[pl] or {}
		local ultimo = topos[pl][ilhaId]
		if ultimo and os.clock() - ultimo < Config.PARKOUR_TOPO_RECARGA then return end
		topos[pl][ilhaId] = os.clock()
		local ilha = Ilhas.porId[ilhaId]
		local i = ilha and ilha.indice or 1
		local moedas = Economia.dar(pl, "Moedas", 25 * Config.PARKOUR_MOEDA_BASE * 1.8 ^ (i - 1))
		local gemas = Economia.dar(pl, "Gemas", 4 + i * 2)
		Economia.aviso(pl, ("🏆 Top of the parkour! +%d coins and +%d gems"):format(moedas, gemas), "especial")
		Net.get("Efeito"):FireAllClients("Confete", pl)
	end)
end

---------------------------------------------------------------------
-- ASA DELTA
---------------------------------------------------------------------
local function temAsa(pl)
	local p = Dados.perfil(pl)
	return (p and p.asaDelta) or Economia.temPasse(pl, "AsaDelta")
end

local function construirAsa(torso, arcoIris)
	local m = Instance.new("Model")
	m.Name = "AsaDelta"
	local cf = torso.CFrame
	local cores = arcoIris and { Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 200, 40), Color3.fromRGB(80, 200, 255) }
		or { Color3.fromRGB(255, 140, 40), Color3.fromRGB(250, 245, 235), Color3.fromRGB(255, 140, 40) }
	local function peca(nome, tam, off, cor, mat)
		local p = Instance.new("Part")
		p.Name = nome
		p.Size = tam
		p.CFrame = cf * off
		p.Color = cor
		p.Material = mat or Enum.Material.Fabric
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.Anchored = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		local w = Instance.new("WeldConstraint")
		w.Part0 = torso
		w.Part1 = p
		w.Parent = p
		p.Parent = m
		return p
	end
	-- vela em "V" (asa delta) acima da cabeça
	local altura = 3.6
	local quilha = peca("Quilha", Vector3.new(1.2, 0.3, 7), CFrame.new(0, altura, 0.6), cores[2])
	local asaE = peca("AsaE", Vector3.new(8, 0.25, 3.6), CFrame.new(-3.9, altura - 0.2, 1.3) * CFrame.Angles(0, math.rad(-28), math.rad(6)), cores[1])
	local asaD = peca("AsaD", Vector3.new(8, 0.25, 3.6), CFrame.new(3.9, altura - 0.2, 1.3) * CFrame.Angles(0, math.rad(28), math.rad(-6)), cores[3])
	peca("Faixa", Vector3.new(1.3, 0.32, 1.2), CFrame.new(0, altura + 0.02, -2.2), cores[1], Enum.Material.Neon)
	-- barra de controle e hastes
	local metal = Color3.fromRGB(70, 70, 80)
	peca("Barra", Vector3.new(3.4, 0.2, 0.2), CFrame.new(0, 0.6, -1.4), metal, Enum.Material.Metal)
	peca("HasteE", Vector3.new(0.18, 3.2, 0.18), CFrame.new(-1.2, 2.1, -0.9) * CFrame.Angles(0.3, 0, -0.35), metal, Enum.Material.Metal)
	peca("HasteD", Vector3.new(0.18, 3.2, 0.18), CFrame.new(1.2, 2.1, -0.9) * CFrame.Angles(0.3, 0, 0.35), metal, Enum.Material.Metal)
	-- pontas (rastros das animações)
	local pe = Instance.new("Attachment"); pe.Name = "PontaE"; pe.Position = Vector3.new(-4, 0, 1.2); pe.Parent = asaE
	local pd = Instance.new("Attachment"); pd.Name = "PontaD"; pd.Position = Vector3.new(4, 0, 1.2); pd.Parent = asaD
	m.PrimaryPart = quilha
	return m
end

local function fecharAsa(pl)
	local char = pl.Character
	if not char then return end
	local asa = char:FindFirstChild("AsaDelta")
	if asa then asa:Destroy() end
	char:SetAttribute("Planando", false)
end

local function abrirAsa(pl)
	local char = pl.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or hum.SeatPart or pl:GetAttribute("EmBatalha") then return end
	if not temAsa(pl) then return end
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	if not torso then return end
	if char:FindFirstChild("AsaDelta") then return end
	local asa = construirAsa(torso, Economia.temPasse(pl, "AsaDelta"))
	asa.Parent = char
	char:SetAttribute("Planando", true)
end

---------------------------------------------------------------------
-- TÊNIS TURBO (passe) — velocidade
---------------------------------------------------------------------
local function aplicarVelocidade(pl, char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if Economia.temPasse(pl, "Velocidade") then
		hum.WalkSpeed = 16 * 1.35
		if hum.UseJumpPower then hum.JumpPower = 60 else hum.JumpHeight = 9 end
	end
end

function Aventura.iniciar()
	CollectionService:GetInstanceAddedSignal("MoedaParkour"):Connect(ligarMoeda)
	for _, m in ipairs(CollectionService:GetTagged("MoedaParkour")) do ligarMoeda(m) end
	CollectionService:GetInstanceAddedSignal("FimParkour"):Connect(ligarTopo)
	for _, t in ipairs(CollectionService:GetTagged("FimParkour")) do ligarTopo(t) end

	Net.get("ComprarAsaDelta").OnServerInvoke = function(pl)
		local p = Dados.perfil(pl)
		if not p then return false end
		if temAsa(pl) then
			Economia.aviso(pl, "You already have the hang glider! Jump and press F in the air.", "info")
			return false
		end
		if not Economia.gastar(pl, "Moedas", Config.ASA_DELTA_PRECO) then
			Economia.aviso(pl, "Not enough coins for the hang glider.", "erro")
			return false
		end
		p.asaDelta = true
		Dados.sujo(pl)
		Economia.aviso(pl, "🪂 Hang glider bought! Jump and press F (or the 🪂 button) in the air.", "sucesso")
		Net.get("Efeito"):FireAllClients("Confete", pl)
		return true
	end

	Net.get("AsaDelta").OnServerEvent:Connect(function(pl, abrir)
		if abrir == true then abrirAsa(pl) else fecharAsa(pl) end
	end)

	local function entrou(pl)
		pl.CharacterAdded:Connect(function(char)
			char:SetAttribute("Planando", false)
			task.wait(0.5)
			aplicarVelocidade(pl, char)
		end)
		pl:GetAttributeChangedSignal("Passe_Velocidade"):Connect(function()
			aplicarVelocidade(pl, pl.Character)
		end)
		pl:GetAttributeChangedSignal("EmBatalha"):Connect(function()
			if pl:GetAttribute("EmBatalha") then fecharAsa(pl) end
		end)
	end
	Players.PlayerAdded:Connect(entrou)
	for _, pl in ipairs(Players:GetPlayers()) do entrou(pl) end

	Players.PlayerRemoving:Connect(function(pl)
		pegas[pl] = nil
		topos[pl] = nil
	end)
end

Aventura.temAsa = temAsa
return Aventura
