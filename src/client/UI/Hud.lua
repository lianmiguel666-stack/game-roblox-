-- Hud.lua — moedas/gemas no topo, menu lateral, cartão do monstro líder e o botão TREINAR
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Net = require(Shared.Net)
local Monstros = require(Shared.MonstrosAdapter)
local T = require(script.Parent.Tema)
local N = require(script.Parent.Notificacoes)
local Estado = require(script.Parent.Parent.Estado)

local Hud = {}
local player = Players.LocalPlayer
local gui = T.gui("Hud", 5)
Hud.gui = gui
T.paineis = T.paineis or {}

local mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

---------------------------------------------------------------------
-- MOEDAS E GEMAS
---------------------------------------------------------------------
local topo = T.novo("Frame", { Size = UDim2.fromOffset(460, 54), Position = UDim2.new(0.5, 0, 0, 10), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, Parent = gui })
local layoutTopo = Instance.new("UIListLayout")
layoutTopo.FillDirection = Enum.FillDirection.Horizontal
layoutTopo.HorizontalAlignment = Enum.HorizontalAlignment.Center
layoutTopo.Padding = UDim.new(0, 12)
layoutTopo.Parent = topo

local function moedaBox(icone, cor, ordem)
	local f = T.novo("Frame", { Size = UDim2.fromOffset(200, 50), BackgroundColor3 = T.cores.fundo, LayoutOrder = ordem, Parent = topo })
	T.canto(f, 25)
	T.borda(f, cor, 3)
	local ic = T.novo("TextLabel", { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(2, 2), Text = icone, Parent = f })
	local l = T.novo("TextLabel", { Size = UDim2.new(1, -60, 1, -12), Position = UDim2.fromOffset(50, 6), Text = "0", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = cor, Parent = f })
	return f, l, ic
end
local fMoedas, lMoedas, icMoeda = moedaBox("🪙", T.cores.moeda, 1)
local fGemas, lGemas, icGema = moedaBox("💎", T.cores.gema, 2)
Hud.fMoedas, Hud.fGemas = fMoedas, fGemas
local cMoedas = T.contador(lMoedas, Util.formatar)
local cGemas = T.contador(lGemas, Util.formatar)
local ultimoMoedas, ultimoGemas = nil, nil

local boostLabel = T.novo("TextLabel", { Size = UDim2.fromOffset(300, 24), Position = UDim2.new(0.5, 0, 0, 66), AnchorPoint = Vector2.new(0.5, 0), Text = "", TextColor3 = T.cores.amarelo, Parent = gui })

local function pulsar(f)
	local esc = T.escala(f)
	esc.Scale = 1.15
	T.tween(esc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
end

---------------------------------------------------------------------
-- MENU LATERAL
---------------------------------------------------------------------
local menu = T.novo("Frame", { Size = UDim2.fromOffset(84, 480), Position = UDim2.new(0, 12, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundTransparency = 1, Parent = gui })
local layoutMenu = Instance.new("UIListLayout")
layoutMenu.Padding = UDim.new(0, 10)
layoutMenu.VerticalAlignment = Enum.VerticalAlignment.Center
layoutMenu.SortOrder = Enum.SortOrder.LayoutOrder
layoutMenu.Parent = menu
local bolinhas = {}
local botoesMenu = {}
Hud.botoesPorPainel = {}

local function botaoMenu(icone, texto, cor, painel, ordem)
	local b = T.botao({ Size = UDim2.fromOffset(78, 70), Text = "", LayoutOrder = ordem, Parent = menu }, cor, function()
		local p = T.paineis[painel]
		if p then p.alternar() end
	end)
	T.novo("TextLabel", { Size = UDim2.new(1, 0, 0.6, 0), Position = UDim2.fromScale(0, 0.04), Text = icone, Parent = b })
	local l = T.novo("TextLabel", { Size = UDim2.new(1, -6, 0.3, 0), Position = UDim2.new(0, 3, 0.66, 0), Text = texto, Parent = b })
	T.limiteTexto(l, 16)
	local dot = T.novo("Frame", { Size = UDim2.fromOffset(18, 18), Position = UDim2.new(1, -10, 0, -6), BackgroundColor3 = T.cores.vermelho, Visible = false, Parent = b })
	T.canto(dot, 9)
	T.borda(dot, T.cores.branco, 2)
	bolinhas[painel] = dot
	botoesMenu[#botoesMenu + 1] = b
	Hud.botoesPorPainel[painel] = b
	return b
end
botaoMenu("🐾", "Monstros", T.cores.rosa, "Inventario", 1)
botaoMenu("🛒", "Loja", T.cores.azul, "Loja", 2)
botaoMenu("👑", "Passes", T.cores.amarelo, "Passes", 3)
botaoMenu("🗺️", "Mapa", T.cores.verde, "Mapa", 4)
botaoMenu("🎁", "Diário", T.cores.roxo, "Diario", 5)
botaoMenu("📖", "Coleção", T.cores.laranja, "Colecao", 6)

function Hud.marcar(painel, ligado)
	if bolinhas[painel] then bolinhas[painel].Visible = ligado end
end

---------------------------------------------------------------------
-- CARTÃO DO LÍDER + BOTÃO TREINAR
---------------------------------------------------------------------
local base = T.novo("Frame", { Size = UDim2.fromOffset(520, 150), Position = UDim2.new(0.5, 0, 1, -14), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Parent = gui })
local cartao = T.novo("Frame", { Size = UDim2.fromOffset(330, 110), Position = UDim2.new(0, 0, 1, 0), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = T.cores.fundo, Parent = base })
T.canto(cartao, 16)
local bordaCartao = T.borda(cartao, T.cores.rosa, 3)
T.gradiente(cartao, T.cores.fundo2, T.cores.fundo, 90)
local nomeLider = T.novo("TextLabel", { Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(12, 6), Text = "...", TextXAlignment = Enum.TextXAlignment.Left, Parent = cartao })
local infoLider = T.novo("TextLabel", { Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(12, 34), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(220, 210, 255), Parent = cartao })
local barraFundo = T.novo("Frame", { Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 58), BackgroundColor3 = T.cores.escuro, Parent = cartao })
T.canto(barraFundo, 11)
local barra = T.novo("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.cores.verde, Parent = barraFundo })
T.canto(barra, 11)
T.gradiente(barra, Color3.fromRGB(140, 255, 140), Color3.fromRGB(40, 180, 80), 90)
local textoXP = T.novo("TextLabel", { Size = UDim2.fromScale(1, 1), Text = "XP", ZIndex = 3, Parent = barraFundo })
local evoLabel = T.novo("TextLabel", { Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(12, 84), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.cores.amarelo, Parent = cartao })

local botaoTreinar = T.novo("TextButton", {
	Size = UDim2.fromOffset(150, 150), Position = UDim2.new(1, 0, 1, 0), AnchorPoint = Vector2.new(1, 1),
	BackgroundColor3 = T.cores.rosa, BackgroundTransparency = 0, Text = "", AutoButtonColor = false, Parent = base,
})
T.canto(botaoTreinar, UDim.new(0.5, 0))
T.borda(botaoTreinar, T.cores.branco, 5)
T.gradiente(botaoTreinar, Color3.fromRGB(255, 140, 200), Color3.fromRGB(220, 40, 120), 90)
local maoTreinar = T.novo("TextLabel", { Size = UDim2.fromScale(0.7, 0.4), Position = UDim2.fromScale(0.15, 0.14), Text = "👆", Parent = botaoTreinar })
T.novo("TextLabel", { Size = UDim2.fromScale(0.8, 0.25), Position = UDim2.fromScale(0.1, 0.56), Text = "TREINAR", Parent = botaoTreinar })
local escTreinar = T.escala(botaoTreinar)
Hud.botaoTreinar, Hud.base = botaoTreinar, base
local anel = T.novo("Frame", { Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Parent = botaoTreinar })
T.canto(anel, UDim.new(0.5, 0))
local anelBorda = T.borda(anel, T.cores.amarelo, 4, 1)

if mobile then
	base.Size = UDim2.fromOffset(440, 130)
	botaoTreinar.Size = UDim2.fromOffset(130, 130)
	cartao.Size = UDim2.fromOffset(290, 100)
	menu.Size = UDim2.fromOffset(70, 420)
	local escMenu = T.escala(menu)
	escMenu.Scale = 0.8
end

-- clique de treino (o servidor responde com CliqueFx)
local ultimoClique = 0
function Hud.treinar(posTela)
	if player:GetAttribute("EmBatalha") then return end
	local agora = os.clock()
	if agora - ultimoClique < 1 / Config.CLIQUES_POR_SEGUNDO_MAX then return end
	ultimoClique = agora
	Net.get("Clique"):FireServer()
	T.som("clique", 0.25, 1 + math.random() * 0.3)
	escTreinar.Scale = 0.86
	T.tween(escTreinar, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	anel.Size = UDim2.fromScale(1, 1)
	anelBorda.Transparency = 0
	T.tween(anel, 0.35, { Size = UDim2.fromScale(1.6, 1.6) })
	T.tween(anelBorda, 0.35, { Transparency = 1 })
	Hud.ultimaPosClique = posTela
end
botaoTreinar.Activated:Connect(function() Hud.treinar(nil) end)

Net.get("CliqueFx").OnClientEvent:Connect(function(moedas, crit, xp)
	local pos = Hud.ultimaPosClique
	local alvo = pos and UDim2.fromOffset(pos.X, pos.Y) or (UDim2.new(0.5, 260 - 75, 1, -170 - math.random(0, 30)))
	if crit then
		N.flutuante("CRÍTICO! +" .. Util.formatar(moedas), alvo, T.cores.laranja, 230)
	else
		N.flutuante("+" .. Util.formatar(moedas) .. " 🪙", alvo, T.cores.amarelo, 150)
	end
	Hud.ultimaPosClique = nil
end)

---------------------------------------------------------------------
-- ATUALIZAÇÃO COM O PERFIL
---------------------------------------------------------------------
local function atualizar(p)
	if ultimoMoedas and p.moedas > ultimoMoedas + 0.5 then pulsar(fMoedas) end
	if ultimoGemas and p.gemas > ultimoGemas then pulsar(fGemas) end
	cMoedas.definir(p.moedas, ultimoMoedas == nil)
	cGemas.definir(p.gemas, ultimoGemas == nil)
	ultimoMoedas, ultimoGemas = p.moedas, p.gemas

	local m = p.lider and p.monstros[p.lider]
	if m then
		local info = Monstros.info(m.id)
		local rar = Config.RARIDADES[info.raridade]
		local el = Config.ELEMENTOS[info.elemento]
		nomeLider.Text = (m.brilhante and "✨ " or "") .. (m.apelido or Monstros.nome(m.id, m.estagio))
		nomeLider.TextColor3 = m.brilhante and T.cores.amarelo or T.cores.branco
		infoLider.Text = ("%s %s · %s · Nv. %d · %s"):format(el.icone, info.elemento, rar.nome, m.nivel, string.rep("★", m.estagio))
		bordaCartao.Color = rar.cor
		local precisa = Config.xpParaNivel(m.nivel)
		local frac = m.nivel >= Config.NIVEL_MAX and 1 or math.clamp(m.xp / precisa, 0, 1)
		T.tween(barra, 0.2, { Size = UDim2.fromScale(frac, 1) })
		textoXP.Text = m.nivel >= Config.NIVEL_MAX and "NÍVEL MÁXIMO" or ("XP %s / %s"):format(Util.formatar(m.xp), Util.formatar(precisa))
		local proximo
		for est = m.estagio + 1, Monstros.ESTAGIO_MAX do
			if Monstros.NIVEL_EVOLUCAO[est] then proximo = Monstros.NIVEL_EVOLUCAO[est] break end
		end
		evoLabel.Text = proximo and ("⚡ Evolui no nível " .. proximo .. "  (treine clicando!)") or "🌟 Forma final!"
	end

	local textos = {}
	for nome, fim in pairs(p.boosts or {}) do
		local resta = fim - Estado.agora()
		if resta > 0 then table.insert(textos, (nome == "Moedas2x" and "⚡ 2x Moedas " or nome .. " ") .. Util.tempo(resta)) end
	end
	boostLabel.Text = table.concat(textos, "   ")

	-- diário disponível?
	local dia = Estado.agora() // 86400
	Hud.marcar("Diario", (p.diario.ultimo or 0) // 86400 ~= dia or (p.diario.ultimo or 0) == 0)
end
Estado.quandoPronto(atualizar)

task.spawn(function()
	while true do
		task.wait(1)
		if Estado.perfil then
			local p = Estado.perfil
			local textos = {}
			for nome, fim in pairs(p.boosts or {}) do
				local resta = fim - Estado.agora()
				if resta > 0 then table.insert(textos, (nome == "Moedas2x" and "⚡ 2x Moedas " or nome .. " ") .. Util.tempo(resta)) end
			end
			boostLabel.Text = table.concat(textos, "   ")
		end
	end
end)

---------------------------------------------------------------------
-- ANIMAÇÕES DO HUD
---------------------------------------------------------------------
-- ícones vivos: moeda gira de leve, gema brilha, mãozinha do TREINAR chama o clique
task.spawn(function()
	local RunService = game:GetService("RunService")
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		icMoeda.Rotation = math.sin(t * 2) * 12
		icGema.Rotation = math.sin(t * 2.4 + 1) * 8
		maoTreinar.Position = UDim2.fromScale(0.15, 0.14 + math.abs(math.sin(t * 3)) * -0.05)
		maoTreinar.Rotation = math.sin(t * 3) * 6
	end)
end)

-- entrada do HUD quando a tela de início fecha: menu desliza, moedas caem do topo
Hud.aoEntrar = Instance.new("BindableEvent")
function Hud.entrada(atraso)
	atraso = atraso or 0.45
	task.delay(atraso, function() Hud.aoEntrar:Fire() end)
	local escs = {}
	for i, b in ipairs(botoesMenu) do
		escs[i] = T.escala(b)
		escs[i].Scale = 0
	end
	topo.Position = UDim2.new(0.5, 0, 0, -80)
	base.Position = UDim2.new(0.5, 0, 1, 200)
	task.delay(atraso, function()
		for i, esc in ipairs(escs) do
			task.delay(0.08 * i, function()
				T.tween(esc, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
			end)
		end
		T.tween(topo, 0.7, { Position = UDim2.new(0.5, 0, 0, 10) }, Enum.EasingStyle.Bounce)
		task.delay(0.3, function()
			T.tween(base, 0.55, { Position = UDim2.new(0.5, 0, 1, -14) }, Enum.EasingStyle.Back)
		end)
	end)
end

-- esconde o HUD durante batalha/captura
Hud.aoMostrar = Instance.new("BindableEvent")
function Hud.mostrar(visivel)
	base.Visible = visivel
	menu.Visible = visivel
	Hud.aoMostrar:Fire(visivel)
end

Net.get("SubiuNivel").OnClientEvent:Connect(function(uid, nivel)
	local p = Estado.perfil
	local m = p and p.monstros[uid]
	if p and uid == p.lider then
		N.flutuante("NÍVEL " .. nivel .. "!", UDim2.new(0.5, -95, 1, -180), T.cores.verde, 220)
		T.som("sucesso", 0.4, 1.5)
	end
end)

return Hud
