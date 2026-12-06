-- Baus.lua — baús do tesouro que aparecem pelas ilhas (moedas e gemas)
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ilhas = require(Shared.Ilhas)
local Net = require(Shared.Net)
local Mapa = require(script.Parent.Mapa)
local Economia = require(script.Parent.Economia)
local Interacoes = require(script.Parent.Interacoes)

local Baus = {}
local pasta
local ativos = {}

local function criarBau(ilha, pos, dourado, semLimite)
	local m = Instance.new("Model")
	m.Name = dourado and "BauDourado" or "Bau"
	local cf = CFrame.new(pos + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, math.random() * 6, 0)
	local corMadeira = dourado and Color3.fromRGB(255, 200, 60) or Color3.fromRGB(140, 90, 50)
	local corMetal = dourado and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(255, 200, 60)
	local function b(tam, off, cor, mat, nome)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = tam
		p.CFrame = cf * CFrame.new(off)
		p.Color = cor
		p.Material = mat or Enum.Material.WoodPlanks
		p.Name = nome or "Parte"
		p.Parent = m
		return p
	end
	local base = b(Vector3.new(4, 2.4, 3), Vector3.new(0, 0, 0), corMadeira, nil, "Base")
	b(Vector3.new(4.1, 1.2, 3.1), Vector3.new(0, 1.8, 0), corMadeira, nil, "Tampa")
	b(Vector3.new(4.2, 0.3, 0.4), Vector3.new(0, 0.6, -1.4), corMetal, Enum.Material.Metal)
	b(Vector3.new(0.4, 3.6, 3.2), Vector3.new(-1.4, 0.6, 0), corMetal, Enum.Material.Metal)
	b(Vector3.new(0.4, 3.6, 3.2), Vector3.new(1.4, 0.6, 0), corMetal, Enum.Material.Metal)
	local fech = b(Vector3.new(0.7, 0.8, 0.3), Vector3.new(0, 1.2, -1.6), corMetal, Enum.Material.Neon, "Fechadura")
	m.PrimaryPart = base
	local luz = Instance.new("PointLight")
	luz.Color = dourado and Color3.fromRGB(255, 220, 90) or Color3.fromRGB(255, 190, 120)
	luz.Range = 14
	luz.Parent = fech
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Rate = dourado and 10 or 4
	pe.Lifetime = NumberRange.new(1, 1.5)
	pe.Speed = NumberRange.new(1, 3)
	pe.Size = NumberSequence.new(0.7, 0)
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120))
	pe.Parent = base
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Abrir baú"
	pp.ObjectText = dourado and "Baú Dourado" or "Baú do Tesouro"
	pp.HoldDuration = 1
	pp.MaxActivationDistance = 10
	pp.RequiresLineOfSight = false
	pp:SetAttribute("Acao", "Bau")
	pp.Parent = base
	m:SetAttribute("Ilha", ilha.id)
	m:SetAttribute("Dourado", dourado)
	m.Parent = pasta
	if not semLimite then ativos[ilha.id][m] = true end
	return m
end

function Baus.iniciar()
	pasta = Instance.new("Folder")
	pasta.Name = "Baus"
	pasta.Parent = workspace
	for _, ilha in ipairs(Ilhas.lista) do ativos[ilha.id] = {} end

	Interacoes.registrar("Bau", function(player, prompt)
		local m = prompt:FindFirstAncestorOfClass("Model")
		if not m or not m.Parent or m:GetAttribute("Aberto") then return end
		m:SetAttribute("Aberto", true)
		local ilha = Ilhas.porId[m:GetAttribute("Ilha")]
		local dourado = m:GetAttribute("Dourado")
		local base = math.floor(60 * 1.75 ^ (ilha.indice - 1))
		local moedas = Economia.dar(player, "Moedas", base * math.random(8, 14) / 10 * (dourado and 4 or 1))
		local gemas = Economia.dar(player, "Gemas", dourado and math.random(8, 15) or math.random(1, 3))
		Economia.aviso(player, ("Baú aberto! +%s moedas  +%d gemas"):format(require(Shared.Util).formatar(moedas), gemas), "sucesso")
		Net.get("Efeito"):FireAllClients("Bau", m.PrimaryPart.Position, dourado)
		ativos[ilha.id][m] = nil
		if m:GetAttribute("Castelo") then
			Economia.aviso(player, "🏰 Você pegou o tesouro do castelo! Ele volta em alguns minutos.", "sucesso")
		end
		local tampa = m:FindFirstChild("Tampa")
		if tampa then
			game:GetService("TweenService"):Create(tampa, TweenInfo.new(0.4, Enum.EasingStyle.Back), { CFrame = tampa.CFrame * CFrame.new(0, 0.8, 1.2) * CFrame.Angles(math.rad(-70), 0, 0) }):Play()
		end
		prompt.Enabled = false
		task.delay(2, function() m:Destroy() end)
	end)

	-- Baú Dourado no topo da torre central de cada castelo
	task.spawn(function()
		Mapa.esperarPronto()
		local bausCastelo = {}
		while true do
			for _, ilha in ipairs(Ilhas.lista) do
				local d = Mapa.dados[ilha.id]
				local b = bausCastelo[ilha.id]
				if d and d.castelo and not (b and b.Parent) then
					local novo = criarBau(ilha, d.castelo, true, true)
					novo:SetAttribute("Castelo", true)
					bausCastelo[ilha.id] = novo
				end
			end
			task.wait(Config.BAU_CASTELO_INTERVALO or 240)
		end
	end)

	task.spawn(function()
		Mapa.esperarPronto()
		while true do
			for _, ilha in ipairs(Ilhas.lista) do
				local n = 0
				for m in pairs(ativos[ilha.id]) do
					if m.Parent then n += 1 else ativos[ilha.id][m] = nil end
				end
				if n < Config.BAU_MAX_POR_ILHA then
					local pos = Mapa.pontoAleatorio(ilha, 0.25, 0.9)
					if pos then criarBau(ilha, pos, math.random() < 0.12) end
				end
			end
			task.wait(Config.BAU_INTERVALO)
		end
	end)
end

return Baus
