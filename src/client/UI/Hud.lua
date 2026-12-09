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

local GuiService = game:GetService("GuiService")
local camera = workspace.CurrentCamera

-- Tudo do HUD cresce/encolhe com a tela. Hud.area guarda as margens livres
-- (fora da barra do Roblox, do entalhe do celular e do botão de pulo).
Hud.area = { escala = 1, escalaMenu = 1, esquerda = 0, direita = 0, topo = 0, baixo = 0, centroY = 300 }
Hud.aoLayout = Instance.new("BindableEvent")

---------------------------------------------------------------------
-- MOEDAS E GEMAS (pílulas pequenas na faixa de cima, ao lado dos botões do Roblox)
---------------------------------------------------------------------
local topo = T.novo("Frame", { Size = UDim2.fromOffset(280, 40), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(200, 30), BackgroundTransparency = 1, Parent = gui })
local layoutTopo = Instance.new("UIListLayout")
layoutTopo.FillDirection = Enum.FillDirection.Horizontal
layoutTopo.VerticalAlignment = Enum.VerticalAlignment.Center
layoutTopo.SortOrder = Enum.SortOrder.LayoutOrder
layoutTopo.Padding = UDim.new(0, 8)
layoutTopo.Parent = topo

local function moedaBox(icone, cor, ordem)
	local f = T.novo("Frame", { Size = UDim2.fromOffset(136, 40), BackgroundColor3 = T.cores.fundo, BackgroundTransparency = 0.1, LayoutOrder = ordem, Parent = topo })
	T.canto(f, UDim.new(0.5, 0))
	T.borda(f, cor, 2.5)
	T.gradiente(f, T.cores.fundo2, T.cores.fundo, 90)
	-- bolinha colorida com o ícone, encostada na esquerda
	local bola = T.novo("Frame", { Size = UDim2.new(1, -6, 1, -6), SizeConstraint = Enum.SizeConstraint.RelativeYY, Position = UDim2.new(0, 3, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = cor, BackgroundTransparency = 0.75, Parent = f })
	T.canto(bola, UDim.new(0.5, 0))
	local ic = T.novo("TextLabel", { Size = UDim2.fromScale(0.86, 0.86), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Text = icone, TextStrokeTransparency = 1, Parent = bola })
	local l = T.novo("TextLabel", { Size = UDim2.new(1, -10, 0.62, 0), Position = UDim2.new(1, -10, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5), Text = "0", TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = cor, Parent = f })
	return f, l, ic, bola
end
local fMoedas, lMoedas, icMoeda, bolaMoeda = moedaBox("🪙", T.cores.moeda, 1)
local fGemas, lGemas, icGema, bolaGema = moedaBox("💎", T.cores.gema, 2)
Hud.fMoedas, Hud.fGemas = fMoedas, fGemas
local cMoedas = T.contador(lMoedas, Util.formatar)
local cGemas = T.contador(lGemas, Util.formatar)
local ultimoMoedas, ultimoGemas = nil, nil

local boostLabel = T.novo("TextLabel", { Size = UDim2.fromOffset(260, 20), AnchorPoint = Vector2.new(0.5, 0), Text = "", TextColor3 = T.cores.amarelo, Parent = gui })

local function pulsar(f)
	local esc = T.escala(f)
	esc.Scale = 1.15
	T.tween(esc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
end

---------------------------------------------------------------------
-- MENU (grade 2 x 3 de botões quadrados, na esquerda)
---------------------------------------------------------------------
local CELULA, ESPACO = 64, 8
local menu = T.novo("Frame", { Size = UDim2.fromOffset(CELULA * 2 + ESPACO, CELULA * 3 + ESPACO * 2), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), BackgroundTransparency = 1, Parent = gui })
local gradeMenu = Instance.new("UIGridLayout")
gradeMenu.CellSize = UDim2.fromOffset(CELULA, CELULA)
gradeMenu.CellPadding = UDim2.fromOffset(ESPACO, ESPACO)
gradeMenu.FillDirectionMaxCells = 2
gradeMenu.SortOrder = Enum.SortOrder.LayoutOrder
gradeMenu.Parent = menu
local escMenu = Instance.new("UIScale")
escMenu.Parent = menu
local bolinhas = {}
local botoesMenu = {}
Hud.botoesPorPainel = {}

local function botaoMenu(icone, texto, cor, painel, ordem)
	local b = T.botao({ Size = UDim2.fromOffset(CELULA, CELULA), Text = "", LayoutOrder = ordem, Parent = menu }, cor, function()
		local p = T.paineis[painel]
		if p then p.alternar() end
	end)
	T.canto(b, 14)
	T.novo("TextLabel", { Size = UDim2.new(1, 0, 0.58, 0), Position = UDim2.fromScale(0, 0.06), Text = icone, TextStrokeTransparency = 1, Parent = b })
	local l = T.novo("TextLabel", { Size = UDim2.new(1, -6, 0.26, 0), Position = UDim2.new(0, 3, 0.66, 0), Text = texto, Parent = b })
	T.limiteTexto(l, 13)
	local dot = T.novo("Frame", { Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -10, 0, -6), BackgroundColor3 = T.cores.vermelho, Visible = false, ZIndex = 3, Parent = b })
	T.canto(dot, 8)
	T.borda(dot, T.cores.branco, 2)
	bolinhas[painel] = dot
	botoesMenu[#botoesMenu + 1] = b
	Hud.botoesPorPainel[painel] = b
	return b
end
botaoMenu("🐾", "Monsters", T.cores.rosa, "Inventario", 1)
botaoMenu("🛒", "Shop", T.cores.azul, "Loja", 2)
botaoMenu("👑", "Passes", T.cores.amarelo, "Passes", 3)
botaoMenu("🗺️", "Map", T.cores.verde, "Mapa", 4)
botaoMenu("🎁", "Daily", T.cores.roxo, "Diario", 5)
botaoMenu("📖", "Collection", T.cores.laranja, "Colecao", 6)

function Hud.marcar(painel, ligado)
	if bolinhas[painel] then bolinhas[painel].Visible = ligado end
end

---------------------------------------------------------------------
-- CARTÃO DO LÍDER + BOTÃO TREINAR (bloco único, embaixo no meio)
---------------------------------------------------------------------
local BASE_L, BASE_A, BOTAO, CARTAO_L, CARTAO_A = 340, 104, 104, 262, 76
local base = T.novo("Frame", { Size = UDim2.fromOffset(BASE_L, BASE_A), Position = UDim2.new(0.5, 0, 1, -10), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Parent = gui })
local escBase = Instance.new("UIScale")
escBase.Parent = base
local cartao = T.novo("Frame", { Size = UDim2.fromOffset(CARTAO_L, CARTAO_A), Position = UDim2.new(0, 0, 1, -14), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = T.cores.fundo, BackgroundTransparency = 0.08, Parent = base })
T.canto(cartao, 16)
local bordaCartao = T.borda(cartao, T.cores.rosa, 2.5)
T.gradiente(cartao, T.cores.fundo2, T.cores.fundo, 90)
-- o texto para antes do botão redondo (que fica por cima da ponta direita do cartão)
local LIVRE = -(CARTAO_L - (BASE_L - BOTAO) + 8) -- quanto o botão cobre do cartão, mais uma folga
local nomeLider = T.novo("TextLabel", { Size = UDim2.new(1, LIVRE - 12, 0, 22), Position = UDim2.fromOffset(12, 6), Text = "...", TextXAlignment = Enum.TextXAlignment.Left, Parent = cartao })
local infoLider = T.novo("TextLabel", { Size = UDim2.new(1, LIVRE - 12, 0, 15), Position = UDim2.fromOffset(12, 29), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(220, 210, 255), TextStrokeTransparency = 0.6, Parent = cartao })
local barraFundo = T.novo("Frame", { Size = UDim2.new(1, LIVRE - 12, 0, 18), Position = UDim2.fromOffset(12, 50), BackgroundColor3 = T.cores.escuro, Parent = cartao })
T.canto(barraFundo, 9)
local barra = T.novo("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.cores.verde, Parent = barraFundo })
T.canto(barra, 9)
T.gradiente(barra, Color3.fromRGB(140, 255, 140), Color3.fromRGB(40, 180, 80), 90)
local textoXP = T.novo("TextLabel", { Size = UDim2.new(0.55, -8, 1, -4), Position = UDim2.new(0, 8, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), Text = "XP", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = barraFundo })
local evoLabel = T.novo("TextLabel", { Size = UDim2.new(0.45, -8, 1, -4), Position = UDim2.new(1, -8, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5), Text = "", TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.cores.amarelo, ZIndex = 3, Parent = barraFundo })

local botaoTreinar = T.novo("TextButton", {
	Size = UDim2.fromOffset(BOTAO, BOTAO), Position = UDim2.new(1, 0, 1, 0), AnchorPoint = Vector2.new(1, 1),
	BackgroundColor3 = T.cores.rosa, BackgroundTransparency = 0, Text = "", AutoButtonColor = false, ZIndex = 2, Parent = base,
})
T.canto(botaoTreinar, UDim.new(0.5, 0))
T.borda(botaoTreinar, T.cores.branco, 4)
T.gradiente(botaoTreinar, Color3.fromRGB(255, 140, 200), Color3.fromRGB(220, 40, 120), 90)
-- brilho de vidro na parte de cima do botão
local vidro = T.novo("Frame", { Size = UDim2.fromScale(0.7, 0.32), Position = UDim2.fromScale(0.5, 0.08), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = T.cores.branco, BackgroundTransparency = 0.82, Parent = botaoTreinar })
T.canto(vidro, UDim.new(0.5, 0))
local maoTreinar = T.novo("TextLabel", { Size = UDim2.fromScale(0.56, 0.4), Position = UDim2.fromScale(0.22, 0.13), Text = "👆", TextStrokeTransparency = 1, Parent = botaoTreinar })
T.novo("TextLabel", { Size = UDim2.fromScale(0.78, 0.22), Position = UDim2.fromScale(0.11, 0.58), Text = "TRAIN", Parent = botaoTreinar })
local escTreinar = T.escala(botaoTreinar)
Hud.botaoTreinar, Hud.base, Hud.cartao = botaoTreinar, base, cartao
local anel = T.novo("Frame", { Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Parent = botaoTreinar })
T.canto(anel, UDim.new(0.5, 0))
local anelBorda = T.borda(anel, T.cores.amarelo, 4, 1)

---------------------------------------------------------------------
-- LAYOUT QUE SE AJUSTA À TELA
---------------------------------------------------------------------
-- tela "sonda" invisível: mede a área segura do aparelho (entalhe / barrinha do iPhone)
local sonda = Instance.new("ScreenGui")
sonda.Name = "HudSonda"
sonda.ResetOnSpawn = false
pcall(function() sonda.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets end)
sonda.Parent = player:WaitForChild("PlayerGui")

local posTopo, posBase = topo.Position, base.Position
local function aplicarLayout()
	local vp = camera.ViewportSize
	if vp.X < 50 or vp.Y < 50 then return end
	local insetTopo = GuiService:GetGuiInset().Y -- altura da barra do Roblox (0 se não tiver)

	-- margens do entalhe (o resto da largura que a área segura não usa)
	local margemX, margemBaixo = 0, 0
	local ok, tam = pcall(function() return sonda.AbsoluteSize end)
	if ok and tam and tam.X > 0 and tam.Y > 0 then
		margemX = math.clamp((vp.X - tam.X) / 2, 0, 80)
		margemBaixo = math.clamp(vp.Y - tam.Y, 0, 40)
	end

	-- escala: 1 numa tela de computador, menor no celular (com um mínimo para dar para tocar)
	local s = math.min(vp.Y / 760, vp.X / 1200)
	local escalaMenu = math.clamp(s, 0.62, 1)
	local escala = math.clamp(s, 0.7, 1)

	-- moedas e gemas: dentro da faixa de cima, à direita dos botões do Roblox
	local okB, faixa = pcall(function() return GuiService.TopbarInset end)
	local temFaixa = okB and faixa and faixa.Height > 0 and faixa.Width > 0
	local altFaixa = temFaixa and faixa.Height or math.max(insetTopo, 44)
	local hp = math.floor(math.clamp(altFaixa - 14, 28, 42))
	local wp = math.floor(hp * 3.3)
	local total = wp * 2 + 8
	local esq = vp.X / 2 - total / 2
	local cy = (temFaixa and faixa.Min.Y or 0) + altFaixa / 2
	if temFaixa then
		esq = math.max(esq, faixa.Min.X + 8)
		if esq + total > faixa.Max.X - 4 then
			-- não coube na faixa: desce para logo abaixo dela, no meio
			esq = vp.X / 2 - total / 2
			cy = insetTopo + 6 + hp / 2
		end
	end
	fMoedas.Size = UDim2.fromOffset(wp, hp)
	fGemas.Size = UDim2.fromOffset(wp, hp)
	topo.Size = UDim2.fromOffset(total, hp)
	posTopo = UDim2.fromOffset(math.floor(esq), math.floor(cy))
	topo.Position = posTopo
	local baixoTopo = cy + hp / 2
	boostLabel.Size = UDim2.fromOffset(260 * escala, 20 * escala)
	boostLabel.Position = UDim2.fromOffset(vp.X / 2, baixoTopo + 4)

	-- área livre para o resto do HUD
	local areaTopo = math.max(insetTopo, baixoTopo) + 8
	local areaBaixo = vp.Y - margemBaixo
	local centroY = areaTopo + (areaBaixo - areaTopo) * 0.45

	escMenu.Scale = escalaMenu
	menu.Position = UDim2.fromOffset(margemX + 10, centroY)

	escBase.Scale = escala
	posBase = UDim2.fromOffset(vp.X / 2, areaBaixo - 10)
	if not Hud.botaoEscondido then base.Position = posBase end

	Hud.area = {
		escala = escala, escalaMenu = escalaMenu, esquerda = margemX, direita = margemX,
		topo = areaTopo, baixo = areaBaixo, centroY = centroY, tela = vp,
	}
	Hud.aoLayout:Fire(Hud.area)
end
Hud.aplicarLayout = aplicarLayout
camera:GetPropertyChangedSignal("ViewportSize"):Connect(aplicarLayout)
sonda:GetPropertyChangedSignal("AbsoluteSize"):Connect(aplicarLayout)
pcall(function() GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(aplicarLayout) end)
aplicarLayout()
task.delay(1, aplicarLayout) -- a barra do Roblox às vezes chega depois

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
	local alvo
	if pos then
		alvo = UDim2.fromOffset(pos.X, pos.Y)
	else
		-- logo acima do botão TREINAR
		local bp, bt = botaoTreinar.AbsolutePosition, botaoTreinar.AbsoluteSize
		alvo = UDim2.fromOffset(bp.X + bt.X / 2 + math.random(-20, 20), bp.Y - 16 - math.random(0, 24))
	end
	local e = Hud.area.escala or 1
	if crit then
		N.flutuante("CRITICAL! +" .. Util.formatar(moedas), alvo, T.cores.laranja, 200 * e)
	else
		N.flutuante("+" .. Util.formatar(moedas) .. " 🪙", alvo, T.cores.amarelo, 130 * e)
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
		infoLider.Text = ("%s %s · %s · Lv. %d · %s"):format(el.icone, el.nome or info.elemento, rar.nome, m.nivel, string.rep("★", m.estagio))
		bordaCartao.Color = rar.cor
		local precisa = Config.xpParaNivel(m.nivel)
		local frac = m.nivel >= Config.NIVEL_MAX and 1 or math.clamp(m.xp / precisa, 0, 1)
		T.tween(barra, 0.2, { Size = UDim2.fromScale(frac, 1) })
		textoXP.Text = m.nivel >= Config.NIVEL_MAX and "MAX LEVEL" or ("XP %s/%s"):format(Util.formatar(m.xp), Util.formatar(precisa))
		local proximo
		for est = m.estagio + 1, Monstros.ESTAGIO_MAX do
			if Monstros.NIVEL_EVOLUCAO[est] then proximo = Monstros.NIVEL_EVOLUCAO[est] break end
		end
		evoLabel.Text = proximo and ("⚡ evolves at Lv. " .. proximo) or "🌟 final form"
	end

	local textos = {}
	for nome, fim in pairs(p.boosts or {}) do
		local resta = fim - Estado.agora()
		if resta > 0 then table.insert(textos, (nome == "Moedas2x" and "⚡ 2x Coins " or (nome == "Sorte2x" and "🍀 2x Luck " or nome .. " ")) .. Util.tempo(resta)) end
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
				if resta > 0 then table.insert(textos, (nome == "Moedas2x" and "⚡ 2x Coins " or (nome == "Sorte2x" and "🍀 2x Luck " or nome .. " ")) .. Util.tempo(resta)) end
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
		maoTreinar.Position = UDim2.fromScale(0.22, 0.13 + math.abs(math.sin(t * 3)) * -0.05)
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
	topo.Position = posTopo - UDim2.fromOffset(0, 120)
	if not Hud.botaoEscondido then base.Position = posBase + UDim2.fromOffset(0, 260) end
	task.delay(atraso, function()
		for i, esc in ipairs(escs) do
			task.delay(0.08 * i, function()
				T.tween(esc, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
			end)
		end
		T.tween(topo, 0.7, { Position = posTopo }, Enum.EasingStyle.Bounce)
		task.delay(0.3, function()
			if not Hud.botaoEscondido then T.tween(base, 0.55, { Position = posBase }, Enum.EasingStyle.Back) end
		end)
	end)
end

-- QUANDO O HUD SOME E VOLTA
-- O botão TREINAR (com o cartão do líder) fica SEMPRE na tela, menos quando:
--   • "cena": batalha, captura, abrir ovo... (Hud.mostrar(false)) — some o HUD todo
--   • "painel": um menu está aberto (Monstros, Loja, Game Passes...) — o botão desce
--     para fora da tela e volta sozinho quando o menu fecha; o menu da esquerda fica.
-- Hud.aoMostrar(visivel) avisa a coluna da direita (presentes/códigos/ranking).
Hud.aoMostrar = Instance.new("BindableEvent")
local motivos = {}
local baseFora = false
local tweenBase
local function atualizarVisivel()
	local cena = motivos.cena == true
	local esconderBotao = cena or next(motivos) ~= nil
	menu.Visible = not cena
	if esconderBotao and not baseFora then
		baseFora = true
		Hud.botaoEscondido = true
		if tweenBase then tweenBase:Cancel() end
		if cena then
			base.Visible = false
		else
			-- desce rapidinho para baixo da tela
			tweenBase = T.tween(base, 0.18, { Position = posBase + UDim2.fromOffset(0, 260) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tweenBase.Completed:Once(function()
				if baseFora then base.Visible = false end
			end)
		end
	elseif not esconderBotao and baseFora then
		baseFora = false
		Hud.botaoEscondido = false
		if tweenBase then tweenBase:Cancel() end
		base.Visible = true
		base.Position = posBase + UDim2.fromOffset(0, 260)
		tweenBase = T.tween(base, 0.3, { Position = posBase }, Enum.EasingStyle.Back)
	elseif cena then
		base.Visible = false
	end
	Hud.aoMostrar:Fire(not esconderBotao)
end

function Hud.esconder(motivo, sim)
	motivos[motivo] = sim and true or nil
	atualizarVisivel()
end

-- compatível com o código antigo: Hud.mostrar(false) = esconder tudo (batalha/captura)
function Hud.mostrar(visivel)
	Hud.esconder("cena", not visivel)
end

-- menu aberto (qualquer painel feito com T.painel) esconde o botão TREINAR
T.aoPainel.Event:Connect(function(aberto) Hud.esconder("painel", aberto) end)
-- segurança: se por algum motivo o painel fechou sem avisar, o botão volta
task.spawn(function()
	while true do
		task.wait(2)
		if motivos.painel and not T.algumPainelAberto() then Hud.esconder("painel", false) end
	end
end)

Net.get("SubiuNivel").OnClientEvent:Connect(function(uid, nivel)
	local p = Estado.perfil
	local m = p and p.monstros[uid]
	if p and uid == p.lider then
		local cp, ct = cartao.AbsolutePosition, cartao.AbsoluteSize
		N.flutuante("LEVEL " .. nivel .. "!", UDim2.fromOffset(cp.X + ct.X / 2, cp.Y - 24), T.cores.verde, 190 * (Hud.area.escala or 1))
		T.som("sucesso", 0.4, 1.5)
	end
end)

return Hud
