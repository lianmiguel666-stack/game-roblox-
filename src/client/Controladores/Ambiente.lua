-- Ambiente.lua — tela de carregamento, faixa com o nome da ilha (estilo aventura)
-- e clima/cores diferentes em cada ilha.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ilhas = require(Shared.Ilhas)
local Net = require(Shared.Net)
local T = require(script.Parent.Parent.UI.Tema)
local N = require(script.Parent.Parent.UI.Notificacoes)

local player = Players.LocalPlayer
local Amb = {}

---------------------------------------------------------------------
-- CARREGANDO
---------------------------------------------------------------------
local guiCarregar = T.gui("Carregando", 100)
local fundo = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.cores.fundo, Parent = guiCarregar })
T.gradiente(fundo, Color3.fromRGB(120, 0, 25), Color3.fromRGB(45, 8, 80), 45)
local tituloC = T.novo("TextLabel", { Size = UDim2.fromScale(0.8, 0.18), Position = UDim2.fromScale(0.5, 0.38), AnchorPoint = Vector2.new(0.5, 0.5), Text = Config.NOME_JOGO:upper(), Font = Enum.Font.Creepster, TextColor3 = Color3.fromRGB(255, 70, 85), TextStrokeTransparency = 0, Parent = fundo })
T.limiteTexto(tituloC, 110)
local subC = T.novo("TextLabel", { Size = UDim2.fromScale(0.8, 0.06), Position = UDim2.fromScale(0.5, 0.52), AnchorPoint = Vector2.new(0.5, 0.5), Text = "Gerando as ilhas...", Parent = fundo })
local blocos = {}
for i = 1, 5 do
	local q = T.novo("Frame", { Size = UDim2.fromOffset(34, 34), Position = UDim2.new(0.5, (i - 3) * 48, 0.65, 0), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(170, 70, 255) or Color3.fromRGB(255, 50, 70), Parent = fundo })
	T.canto(q, 8)
	blocos[i] = q
end
local dicas = {
	"Clique no botão TREINAR para evoluir seus monstros!",
	"Pegue um barco no porto para explorar outras ilhas.",
	"Monstros raros pedem mais pontos certos na captura.",
	"Aperte espaço no ar para dar um pulo duplo e Q para o dash!",
	"Baús do tesouro aparecem pelas ilhas. Fique de olho!",
	"Os chefes ficam nas arenas. Vença para ganhar muitas gemas!",
}
local dicaC = T.novo("TextLabel", { Size = UDim2.fromScale(0.8, 0.05), Position = UDim2.fromScale(0.5, 0.8), AnchorPoint = Vector2.new(0.5, 0.5), Text = dicas[math.random(1, #dicas)], TextColor3 = Color3.fromRGB(255, 240, 200), Parent = fundo })
local con = RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for i, q in ipairs(blocos) do
		q.Position = UDim2.new(0.5, (i - 3) * 48, 0.65, math.sin(t * 6 + i * 0.7) * -18)
		q.Rotation = math.sin(t * 3 + i) * 20
	end
	tituloC.Rotation = math.sin(t * 1.5) * 2
end)
task.spawn(function()
	local t = 0
	while not workspace:GetAttribute("MapaPronto") and t < 60 do
		t += task.wait(0.5)
		if math.floor(t) % 4 == 0 then dicaC.Text = dicas[math.random(1, #dicas)] end
	end
	repeat task.wait(0.2) until player.Character or t > 70
	subC.Text = "Pronto!"
	task.wait(0.4)
	T.tween(fundo, 0.6, { BackgroundTransparency = 1 })
	for _, d in ipairs(fundo:GetDescendants()) do
		if d:IsA("TextLabel") then T.tween(d, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 }) end
		if d:IsA("Frame") then T.tween(d, 0.5, { BackgroundTransparency = 1 }) end
		if d:IsA("UIGradient") then d.Enabled = false end
	end
	task.wait(0.7)
	con:Disconnect()
	guiCarregar:Destroy()
end)

---------------------------------------------------------------------
-- CLIMA POR ILHA
---------------------------------------------------------------------
local PRESETS = {
	dia = { atm = Color3.fromRGB(200, 220, 255), dens = 0.28, tint = Color3.fromRGB(255, 255, 255), sat = 0.18 },
	tarde = { atm = Color3.fromRGB(255, 210, 160), dens = 0.32, tint = Color3.fromRGB(255, 240, 220), sat = 0.2 },
	nublado = { atm = Color3.fromRGB(170, 190, 160), dens = 0.42, tint = Color3.fromRGB(225, 240, 220), sat = 0.05 },
	frio = { atm = Color3.fromRGB(220, 240, 255), dens = 0.38, tint = Color3.fromRGB(230, 245, 255), sat = 0.05 },
	fogo = { atm = Color3.fromRGB(255, 140, 90), dens = 0.4, tint = Color3.fromRGB(255, 225, 205), sat = 0.25 },
	noite = { atm = Color3.fromRGB(120, 100, 200), dens = 0.3, tint = Color3.fromRGB(230, 220, 255), sat = 0.3 },
	sombrio = { atm = Color3.fromRGB(90, 50, 130), dens = 0.48, tint = Color3.fromRGB(220, 200, 255), sat = 0.1 },
	ceu = { atm = Color3.fromRGB(255, 230, 250), dens = 0.2, tint = Color3.fromRGB(255, 250, 255), sat = 0.25 },
	mar = { atm = Color3.fromRGB(180, 215, 255), dens = 0.3, tint = Color3.fromRGB(245, 250, 255), sat = 0.15 },
	espaco = { atm = Color3.fromRGB(30, 25, 60), dens = 0.05, tint = Color3.fromRGB(235, 230, 255), sat = 0.3 },
	nebulosa = { atm = Color3.fromRGB(90, 30, 120), dens = 0.12, tint = Color3.fromRGB(255, 225, 255), sat = 0.45 },
}

local function aplicarClima(nome)
	local p = PRESETS[nome] or PRESETS.dia
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if atm then T.tween(atm, 2, { Color = p.atm, Density = p.dens }) end
	if cc then T.tween(cc, 2, { TintColor = p.tint, Saturation = p.sat }) end
end

---------------------------------------------------------------------
-- FAIXA DA ILHA
---------------------------------------------------------------------
local guiFaixa = T.gui("FaixaIlha", 40)
local function faixa(ilha, nova)
	local f = T.novo("Frame", { Size = UDim2.new(0.7, 0, 0, 110), Position = UDim2.fromScale(0.5, 0.2), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Parent = guiFaixa })
	local linha1 = T.novo("Frame", { Size = UDim2.new(0, 0, 0, 4), Position = UDim2.new(0.5, 0, 0, 0), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = T.cores.branco, Parent = f })
	local linha2 = T.novo("Frame", { Size = UDim2.new(0, 0, 0, 4), Position = UDim2.new(0.5, 0, 1, -4), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = T.cores.branco, Parent = f })
	local nome = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0.6, 0), Position = UDim2.fromScale(0, 0.08), Text = ilha.icone .. "  " .. ilha.nome:upper() .. "  " .. ilha.icone, TextTransparency = 1, TextStrokeTransparency = 1, Parent = f })
	T.limiteTexto(nome, 64)
	local sub = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0.26, 0), Position = UDim2.fromScale(0, 0.7), Text = (nova and "✨ NOVA ILHA DESCOBERTA! ✨   " or "") .. "Nível recomendado " .. ilha.nivel, TextColor3 = nova and T.cores.amarelo or Color3.fromRGB(230, 230, 230), TextTransparency = 1, TextStrokeTransparency = 1, Parent = f })
	T.tween(linha1, 0.5, { Size = UDim2.new(1, 0, 0, 4) })
	T.tween(linha2, 0.5, { Size = UDim2.new(1, 0, 0, 4) })
	task.wait(0.25)
	T.tween(nome, 0.5, { TextTransparency = 0, TextStrokeTransparency = 0 })
	T.tween(sub, 0.5, { TextTransparency = 0, TextStrokeTransparency = 0.3 })
	nome.Position = UDim2.fromScale(-0.05, 0.08)
	T.tween(nome, 3.5, { Position = UDim2.fromScale(0.05, 0.08) }, Enum.EasingStyle.Linear)
	task.wait(3)
	T.tween(nome, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
	T.tween(sub, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
	T.tween(linha1, 0.5, { Size = UDim2.new(0, 0, 0, 4) })
	T.tween(linha2, 0.5, { Size = UDim2.new(0, 0, 0, 4) })
	task.wait(0.6)
	f:Destroy()
end

local ultimaIlha
player:GetAttributeChangedSignal("IlhaAtual"):Connect(function()
	local id = player:GetAttribute("IlhaAtual")
	if id == "Mar" then
		aplicarClima("mar")
		return
	end
	local ilha = Ilhas.porId[id]
	if not ilha then return end
	aplicarClima(ilha.ceu)
	if ultimaIlha ~= id then
		ultimaIlha = id
		task.spawn(faixa, ilha, false)
	end
end)

Net.get("IlhaNova").OnClientEvent:Connect(function(id, gemas)
	local ilha = Ilhas.porId[id]
	if not ilha then return end
	N.mostrar(("Nova ilha: %s! +%d gemas 💎"):format(ilha.nome, gemas), "especial", 5)
end)

return Amb
