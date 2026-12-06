-- Lojas.lua — painéis Loja (upgrades, gemas, renascer), Passes, Diário, Mapa e Viagem rápida
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Net = require(Shared.Net)
local Ilhas = require(Shared.Ilhas)
local T = require(script.Parent.Tema)
local Hud = require(script.Parent.Hud)
local N = require(script.Parent.Notificacoes)
local Estado = require(script.Parent.Parent.Estado)

local L = {}
local gui = Hud.gui
local player = Players.LocalPlayer

-- Preço de verdade (o que está no Creator Hub). Se o Roblox não responder, fica o preço do Config.
local function precoReal(id, tipo, botao, aindaVale)
	if not id or id == 0 then return end
	task.spawn(function()
		local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id, tipo)
		if ok and info and typeof(info.PriceInRobux) == "number" and (not aindaVale or aindaVale()) then
			botao.Text = "R$ " .. info.PriceInRobux
		end
	end)
end

local function invocar(nome, ...)
	local args = table.pack(...)
	local ok, r = pcall(function() return Net.get(nome):InvokeServer(table.unpack(args, 1, args.n)) end)
	return ok and r
end

---------------------------------------------------------------------
-- LOJA
---------------------------------------------------------------------
local loja = T.painel(gui, "🛒 Loja do Seu Clique", UDim2.fromScale(0.66, 0.74), T.cores.azul)
T.paineis.Loja = loja
local abas = T.novo("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, ZIndex = 22, Parent = loja.conteudo })
local corpo = T.novo("Frame", { Size = UDim2.new(1, 0, 1, -52), Position = UDim2.fromOffset(0, 52), BackgroundTransparency = 1, ZIndex = 22, Parent = loja.conteudo })
local paginas = {}
local function aba(nome, texto, x, cor)
	local pg = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 22, Parent = corpo })
	paginas[nome] = pg
	T.botao({ Size = UDim2.new(1 / 3, -8, 1, 0), Position = UDim2.new(x / 3, 4, 0, 0), Text = texto, ZIndex = 23, Parent = abas }, cor, function()
		for n, p in pairs(paginas) do p.Visible = (n == nome) end
	end)
	return pg
end
local pgUp = aba("Upgrades", "⬆️ Upgrades", 0, T.cores.azul)
local pgGemas = aba("Gemas", "💎 Gemas", 1, T.cores.gema)
local pgRen = aba("Renascer", "♻️ Renascer", 2, T.cores.roxo)
pgUp.Visible = true

-- upgrades
local listaUp = T.lista(pgUp, 8)
local linhasUp = {}
for i, u in ipairs(Config.UPGRADES) do
	local f = T.novo("Frame", { Size = UDim2.new(1, -16, 0, 74), BackgroundColor3 = T.cores.fundo2, LayoutOrder = i, ZIndex = 23, Parent = listaUp })
	T.canto(f, 12)
	T.borda(f, u.moeda == "Gemas" and T.cores.gema or T.cores.moeda, 2)
	T.novo("TextLabel", { Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(8, 7), Text = u.icone, ZIndex = 24, Parent = f })
	local nome = T.novo("TextLabel", { Size = UDim2.new(1, -260, 0, 30), Position = UDim2.fromOffset(76, 6), Text = u.nome, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24, Parent = f })
	local desc = T.novo("TextLabel", { Size = UDim2.new(1, -260, 0, 24), Position = UDim2.fromOffset(76, 40), Text = u.desc, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(210, 200, 240), ZIndex = 24, Parent = f })
	T.limiteTexto(desc, 18)
	local b = T.botao({ Size = UDim2.fromOffset(170, 54), Position = UDim2.new(1, -180, 0, 10), Text = "", ZIndex = 24, Parent = f }, u.moeda == "Gemas" and T.cores.azul or T.cores.verde, function()
		if invocar("ComprarUpgrade", u.chave) then
			T.som("sucesso", 0.5, 1.4)
			local esc = T.escala(f)
			esc.Scale = 1.04
			T.tween(esc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end)
	linhasUp[u.chave] = { nome = nome, botao = b, u = u }
end

-- asa delta (compra única com moedas)
local linhaAsa = T.novo("Frame", { Size = UDim2.new(1, -16, 0, 74), BackgroundColor3 = T.cores.fundo2, LayoutOrder = 0, ZIndex = 23, Parent = listaUp })
T.canto(linhaAsa, 12)
T.borda(linhaAsa, T.cores.amarelo, 2)
T.gradiente(linhaAsa, Color3.fromRGB(40, 90, 120), T.cores.fundo2, 0)
T.novo("TextLabel", { Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(8, 7), Text = "🪂", ZIndex = 24, Parent = linhaAsa })
T.novo("TextLabel", { Size = UDim2.new(1, -260, 0, 30), Position = UDim2.fromOffset(76, 6), Text = "Asa Delta", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24, Parent = linhaAsa })
local descAsa = T.novo("TextLabel", { Size = UDim2.new(1, -260, 0, 24), Position = UDim2.fromOffset(76, 40), Text = "Pule e aperte F (ou 🪂) no ar para planar entre as ilhas", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(210, 200, 240), ZIndex = 24, Parent = linhaAsa })
T.limiteTexto(descAsa, 18)
local botaoAsa = T.botao({ Size = UDim2.fromOffset(170, 54), Position = UDim2.new(1, -180, 0, 10), Text = "🪙 " .. Util.formatar(Config.ASA_DELTA_PRECO), ZIndex = 24, Parent = linhaAsa }, T.cores.verde, function()
	if invocar("ComprarAsaDelta") then
		T.som("sucesso", 0.5, 1.4)
		N.titulo("🪂 ASA DELTA!", "Pule e aperte F no ar", T.cores.azul, 3)
	end
end)

-- gemas (produtos)
local listaG = T.lista(pgGemas, 8)
for i, prod in ipairs(Config.PRODUTOS) do
	local f = T.novo("Frame", { Size = UDim2.new(1, -16, 0, 74), BackgroundColor3 = T.cores.fundo2, LayoutOrder = i, ZIndex = 23, Parent = listaG })
	T.canto(f, 12)
	T.borda(f, T.cores.gema, 2)
	T.novo("TextLabel", { Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(8, 7), Text = prod.icone, ZIndex = 24, Parent = f })
	T.novo("TextLabel", { Size = UDim2.new(1, -260, 0, 34), Position = UDim2.fromOffset(76, 6), Text = prod.nome, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24, Parent = f })
	T.novo("TextLabel", { Size = UDim2.new(1, -260, 0, 24), Position = UDim2.fromOffset(76, 42), Text = prod.gemas and ("+" .. prod.gemas .. " gemas") or "Dobra as moedas ganhas", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.cores.gema, ZIndex = 24, Parent = f })
	local bp = T.botao({ Size = UDim2.fromOffset(170, 54), Position = UDim2.new(1, -180, 0, 10), Text = "R$ " .. prod.preco, ZIndex = 24, Parent = f }, T.cores.verde, function()
		invocar("ComprarProduto", prod.chave)
	end)
	precoReal(prod.id, Enum.InfoType.Product, bp)
end

-- renascer
local renTexto = T.novo("TextLabel", { Size = UDim2.new(1, -20, 0.5, 0), Position = UDim2.fromOffset(10, 10), Text = "", TextWrapped = true, ZIndex = 23, Parent = pgRen })
T.limiteTexto(renTexto, 26)
local renBotao = T.botao({ Size = UDim2.fromOffset(280, 70), Position = UDim2.new(0.5, 0, 0.75, 0), AnchorPoint = Vector2.new(0.5, 0.5), Text = "♻️ RENASCER", ZIndex = 23, Parent = pgRen }, T.cores.roxo, function()
	if invocar("Renascer") then
		N.titulo("RENASCEU!", "Suas moedas agora rendem mais", T.cores.roxo, 3)
	end
end)

local function atualizarLoja(p)
	if p.asaDelta or player:GetAttribute("Passe_AsaDelta") then
		botaoAsa.Text = "✅ JÁ É SUA"
		botaoAsa.TextColor3 = T.cores.branco
	else
		botaoAsa.Text = "🪙 " .. Util.formatar(Config.ASA_DELTA_PRECO)
		botaoAsa.TextColor3 = p.moedas >= Config.ASA_DELTA_PRECO and T.cores.branco or Color3.fromRGB(255, 170, 170)
	end
	for chave, l in pairs(linhasUp) do
		local nivel = p.upgrades[chave] or 0
		l.nome.Text = ("%s  (Nv. %d/%d)"):format(l.u.nome, nivel, l.u.max)
		if nivel >= l.u.max then
			l.botao.Text = "MÁXIMO"
		else
			local custo = Config.custoUpgrade(l.u, nivel)
			local saldo = l.u.moeda == "Gemas" and p.gemas or p.moedas
			l.botao.Text = (l.u.moeda == "Gemas" and "💎 " or "🪙 ") .. Util.formatar(custo)
			l.botao.TextColor3 = saldo >= custo and T.cores.branco or Color3.fromRGB(255, 170, 170)
		end
	end
	local custo = Config.custoRenascer(p.renascimentos)
	renTexto.Text = ("Renascimentos: %d  (moedas +%d%%)\n\nRenascer zera suas moedas e upgrades de moedas, mas você ganha +%d%% de moedas para sempre e %d gemas.\nSeus monstros e gemas ficam com você!\n\nCusto: 🪙 %s"):format(
		p.renascimentos, p.renascimentos * Config.RENASCER_BONUS * 100, Config.RENASCER_BONUS * 100, Config.gemasRenascer(p.renascimentos), Util.formatar(custo))
	renBotao.TextColor3 = p.moedas >= custo and T.cores.branco or Color3.fromRGB(255, 170, 170)
end
Estado.mudou.Event:Connect(function(p) if loja.aberto then atualizarLoja(p) end end)
loja.aoAbrir.Event:Connect(function() if Estado.perfil then atualizarLoja(Estado.perfil) end end)

function L.abrirRenascer()
	loja.abrir()
	for n, pg in pairs(paginas) do pg.Visible = (n == "Renascer") end
end

---------------------------------------------------------------------
-- PASSES
---------------------------------------------------------------------
local passes = T.painel(gui, "👑 Game Passes", UDim2.fromScale(0.66, 0.74), T.cores.amarelo)
T.paineis.Passes = passes
local gradeP = T.grade(passes.conteudo, UDim2.fromOffset(250, 210))
local cartoesP = {}
for i, ps in ipairs(Config.PASSES) do
	local f = T.novo("Frame", { BackgroundColor3 = T.cores.fundo2, LayoutOrder = i, ZIndex = 23, Parent = gradeP })
	T.canto(f, 14)
	T.borda(f, T.cores.amarelo, 3)
	T.gradiente(f, Color3.fromRGB(90, 70, 30), T.cores.fundo2, 90)
	local ic = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromOffset(0, 8), Text = ps.icone, ZIndex = 24, Parent = f })
	T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 70), Text = ps.nome, TextColor3 = T.cores.amarelo, ZIndex = 24, Parent = f })
	local d = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 44), Position = UDim2.fromOffset(8, 102), Text = ps.desc, TextWrapped = true, ZIndex = 24, Parent = f })
	T.limiteTexto(d, 17)
	local b = T.botao({ Size = UDim2.new(1, -24, 0, 46), Position = UDim2.new(0, 12, 1, -56), Text = "R$ " .. ps.preco, ZIndex = 24, Parent = f }, T.cores.verde, function()
		invocar("ComprarPasse", ps.chave)
	end)
	cartoesP[ps.chave] = { botao = b, icone = ic }
	precoReal(ps.id, Enum.InfoType.GamePass, b, function() return not player:GetAttribute("Passe_" .. ps.chave) end)
end
local function atualizarPasses()
	for chave, cp in pairs(cartoesP) do
		if player:GetAttribute("Passe_" .. chave) then
			cp.botao.Text = player:GetAttribute("Dono") and "👑 Grátis (dono)" or "✅ Você tem!"
			cp.botao.BackgroundColor3 = T.cores.fundo3
		end
	end
end
passes.aoAbrir.Event:Connect(atualizarPasses)
player.AttributeChanged:Connect(function(a) if a:sub(1, 6) == "Passe_" then atualizarPasses() end end)
-- animação de brilho nos ícones
RunService.RenderStepped:Connect(function()
	if not passes.aberto then return end
	local t = os.clock()
	local i = 0
	for _, cp in pairs(cartoesP) do
		i += 1
		cp.icone.Rotation = math.sin(t * 2 + i) * 8
	end
end)

---------------------------------------------------------------------
-- DIÁRIO
---------------------------------------------------------------------
local diario = T.painel(gui, "🎁 Recompensa Diária", UDim2.fromScale(0.62, 0.55), T.cores.roxo)
T.paineis.Diario = diario
local diasFrame = T.novo("Frame", { Size = UDim2.new(1, 0, 0.55, 0), BackgroundTransparency = 1, ZIndex = 22, Parent = diario.conteudo })
local layoutD = Instance.new("UIListLayout")
layoutD.FillDirection = Enum.FillDirection.Horizontal
layoutD.HorizontalAlignment = Enum.HorizontalAlignment.Center
layoutD.Padding = UDim.new(0, 6)
layoutD.Parent = diasFrame
local diasCartoes = {}
for i, r in ipairs(Config.DIARIO) do
	local f = T.novo("Frame", { Size = UDim2.new(1 / #Config.DIARIO, -6, 1, 0), BackgroundColor3 = T.cores.fundo2, ZIndex = 23, Parent = diasFrame })
	T.canto(f, 10)
	local borda = T.borda(f, T.cores.roxo, 2)
	T.novo("TextLabel", { Size = UDim2.new(1, 0, 0.25, 0), Text = "Dia " .. i, ZIndex = 24, Parent = f })
	T.novo("TextLabel", { Size = UDim2.new(1, -6, 0.3, 0), Position = UDim2.new(0, 3, 0.3, 0), Text = "🪙" .. Util.formatar(r.moedas), TextColor3 = T.cores.moeda, ZIndex = 24, Parent = f })
	T.novo("TextLabel", { Size = UDim2.new(1, -6, 0.3, 0), Position = UDim2.new(0, 3, 0.62, 0), Text = "💎" .. r.gemas, TextColor3 = T.cores.gema, ZIndex = 24, Parent = f })
	diasCartoes[i] = { f = f, borda = borda }
end
local diarioTexto = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 0.58, 0), Text = "", ZIndex = 22, Parent = diario.conteudo })
T.botao({ Size = UDim2.fromOffset(260, 60), Position = UDim2.new(0.5, 0, 1, -36), AnchorPoint = Vector2.new(0.5, 0.5), Text = "PEGAR!", ZIndex = 22, Parent = diario.conteudo }, T.cores.verde, function()
	local r = invocar("PegarDiario")
	if r and r.ok then
		N.titulo("+" .. Util.formatar(r.moedas) .. " 🪙  +" .. r.gemas .. " 💎", "Dia " .. r.sequencia .. " seguido!", T.cores.amarelo, 2.5)
		T.som("sucesso", 0.6, 1.2)
	elseif r then
		N.mostrar("Volte em " .. Util.tempo(r.falta) .. " para a próxima recompensa!", "info")
	end
end)
diario.aoAbrir.Event:Connect(function()
	local p = Estado.perfil
	if not p then return end
	local seq = p.diario.sequencia or 0
	for i, dc in ipairs(diasCartoes) do
		dc.borda.Color = (i <= seq) and T.cores.verde or T.cores.roxo
		dc.f.BackgroundColor3 = (i == math.min(seq + 1, #Config.DIARIO)) and T.cores.fundo3 or T.cores.fundo2
	end
	diarioTexto.Text = "Sequência atual: " .. seq .. " dia(s). Volte todo dia para ganhar mais!"
end)

---------------------------------------------------------------------
-- MAPA (mundo visto de cima) + VIAGEM RÁPIDA
---------------------------------------------------------------------
local Castelos = require(Shared.Castelos)
local mapa = T.painel(gui, "🗺️ Mapa das Ilhas", UDim2.fromScale(0.72, 0.84), T.cores.verde)
T.paineis.Mapa = mapa
-- esquerda: o mar visto de cima, com as ilhas em blocos quadrados
local mar = T.novo("Frame", { Size = UDim2.new(0.6, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(40, 130, 200), ClipsDescendants = true, ZIndex = 22, Parent = mapa.conteudo })
T.canto(mar, 10)
T.borda(mar, Color3.fromRGB(20, 70, 130), 4)
T.gradiente(mar, Color3.fromRGB(70, 175, 235), Color3.fromRGB(25, 95, 175), 90)
local asp = Instance.new("UIAspectRatioConstraint")
asp.AspectRatio = 1
asp.Parent = mar
-- quadriculado bem leve no mar (visual de blocos)
for i = 1, 11 do
	T.novo("Frame", { Size = UDim2.new(0, 2, 1, 0), Position = UDim2.fromScale(i / 12, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.88, ZIndex = 22, Parent = mar })
	T.novo("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.fromScale(0, i / 12), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.88, ZIndex = 22, Parent = mar })
end
local pontoJogador = T.novo("TextLabel", { Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(0.5, 0.5), Text = "📍", ZIndex = 28, Parent = mar })

-- direita: cartão da ilha escolhida + lista
local lado = T.novo("Frame", { Size = UDim2.new(0.38, 0, 1, 0), Position = UDim2.fromScale(0.62, 0), BackgroundTransparency = 1, ZIndex = 22, Parent = mapa.conteudo })
local cartao = T.novo("Frame", { Size = UDim2.new(1, 0, 0.5, -4), BackgroundColor3 = T.cores.fundo2, ZIndex = 23, Parent = lado })
T.canto(cartao, 12)
local bordaCartao = T.borda(cartao, T.cores.verde, 3)
local faixaCor = T.novo("Frame", { Size = UDim2.new(1, 0, 0, 10), BackgroundColor3 = T.cores.verde, ZIndex = 24, Parent = cartao })
T.canto(faixaCor, 12)
local cIcone = T.novo("TextLabel", { Size = UDim2.fromOffset(58, 58), Position = UDim2.fromOffset(8, 16), Text = "🌼", ZIndex = 24, Parent = cartao })
local cNome = T.novo("TextLabel", { Size = UDim2.new(1, -76, 0, 30), Position = UDim2.fromOffset(70, 16), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24, Parent = cartao })
T.limiteTexto(cNome, 26)
local cNivel = T.novo("TextLabel", { Size = UDim2.fromOffset(150, 24), Position = UDim2.fromOffset(70, 48), Text = "", BackgroundTransparency = 0, BackgroundColor3 = T.cores.verde, ZIndex = 24, Parent = cartao })
T.canto(cNivel, 8)
T.limiteTexto(cNivel, 18)
local cDesc = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, 80), Text = "", Font = T.FONTE2, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(215, 205, 245), ZIndex = 24, Parent = cartao })
T.limiteTexto(cDesc, 15)
local cInfos = {}
for i = 1, 3 do
	local l = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 116 + (i - 1) * 22), Text = "", Font = T.FONTE2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24, Parent = cartao })
	T.limiteTexto(l, 16)
	cInfos[i] = l
end
local cAviso = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 20), Position = UDim2.new(0, 8, 1, -76), Text = "", Font = T.FONTE2, TextColor3 = T.cores.amarelo, ZIndex = 24, Parent = cartao })
T.limiteTexto(cAviso, 15)
local selecionada = "Prado"
local bViajar = T.botao({ Size = UDim2.new(1, -16, 0, 46), Position = UDim2.new(0, 8, 1, -52), Text = "⛵ VIAJAR", ZIndex = 24, Parent = cartao }, T.cores.verde, function()
	local ilha = Ilhas.porId[selecionada]
	if ilha and invocar("ViajarPara", ilha.id) then
		mapa.fechar()
		N.mostrar("Viajando para " .. ilha.nome .. "...", "info")
	end
end)
local listaIlhas = T.lista(T.novo("Frame", { Size = UDim2.new(1, 0, 0.5, -4), Position = UDim2.new(0, 0, 0.5, 4), BackgroundTransparency = 1, ZIndex = 22, Parent = lado }), 5)

local TAM = Ilhas.TAMANHO_OCEANO
local function paraMapa(x, z)
	return UDim2.fromScale(0.5 + x / TAM, 0.5 + z / TAM)
end
local function nivelLider()
	local p = Estado.perfil
	local m = p and p.lider and p.monstros and p.monstros[p.lider]
	return m and m.nivel or 1
end
local marcadores = {}
local atualizarMapa
local function selecionar(id)
	selecionada = id
	atualizarMapa()
end
for i, ilha in ipairs(Ilhas.lista) do
	local r = math.max(ilha.raio * 2 / TAM, 0.07)
	local f = T.novo("TextButton", { Size = UDim2.fromScale(r, r), Position = paraMapa(ilha.centro.X, ilha.centro.Z), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = ilha.cor, BackgroundTransparency = 0, Text = "", ZIndex = 23, Parent = mar })
	T.canto(f, UDim.new(0.18, 0)) -- quadradinho (ilha de blocos)
	local borda = T.borda(f, ilha.flutuante and T.cores.branco or Color3.fromRGB(240, 220, 160), 3)
	local icone = T.novo("TextLabel", { Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.15, 0.1), Text = ilha.icone, ZIndex = 25, Parent = f })
	local nome = T.novo("TextLabel", { Size = UDim2.fromOffset(150, 20), Position = UDim2.new(0.5, 0, 1, 2), AnchorPoint = Vector2.new(0.5, 0), Text = ilha.nome, ZIndex = 26, Parent = f })
	T.limiteTexto(nome, 13)
	local esc = T.escala(f)
	f.MouseEnter:Connect(function() T.tween(esc, 0.12, { Scale = 1.12 }, Enum.EasingStyle.Back) end)
	f.MouseLeave:Connect(function() T.tween(esc, 0.12, { Scale = 1 }) end)
	f.Activated:Connect(function() T.som("botao", 0.3, 1.3) selecionar(ilha.id) end)

	-- linha da lista
	local linha = T.novo("TextButton", { Size = UDim2.new(1, -12, 0, 44), BackgroundColor3 = T.cores.fundo2, BackgroundTransparency = 0, Text = "", LayoutOrder = i, ZIndex = 23, Parent = listaIlhas })
	T.canto(linha, 8)
	local bLinha = T.borda(linha, T.cores.fundo3, 2)
	local tira = T.novo("Frame", { Size = UDim2.new(0, 8, 1, 0), BackgroundColor3 = ilha.cor, ZIndex = 24, Parent = linha })
	T.canto(tira, 6)
	local tNome = T.novo("TextLabel", { Size = UDim2.new(1, -110, 0, 24), Position = UDim2.fromOffset(16, 3), Text = ilha.icone .. " " .. ilha.nome, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24, Parent = linha })
	T.limiteTexto(tNome, 18)
	local tSub = T.novo("TextLabel", { Size = UDim2.new(1, -110, 0, 15), Position = UDim2.fromOffset(16, 26), Text = "", Font = T.FONTE2, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(200, 190, 235), ZIndex = 24, Parent = linha })
	T.limiteTexto(tSub, 12)
	local tStatus = T.novo("TextLabel", { Size = UDim2.fromOffset(90, 30), Position = UDim2.new(1, -96, 0.5, -15), Text = "", TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 24, Parent = linha })
	T.limiteTexto(tStatus, 20)
	linha.Activated:Connect(function() T.som("botao", 0.3, 1.2) selecionar(ilha.id) end)
	marcadores[ilha.id] = { f = f, nome = nome, icone = icone, borda = borda, linha = linha, bLinha = bLinha, tNome = tNome, tSub = tSub, tStatus = tStatus }
end

function atualizarMapa()
	local p = Estado.perfil
	if not p then return end
	local aqui = player:GetAttribute("IlhaAtual")
	local nv = nivelLider()
	for id, mk in pairs(marcadores) do
		local ilha = Ilhas.porId[id]
		local visitada = p.ilhasVisitadas[id] == true
		local chefe = p.chefesDerrotados and p.chefesDerrotados[id]
		mk.f.BackgroundTransparency = visitada and 0 or 0.5
		mk.icone.Text = visitada and ilha.icone or "❓"
		mk.nome.Text = visitada and ilha.nome or "???"
		mk.borda.Color = (id == selecionada) and T.cores.amarelo or (ilha.flutuante and T.cores.branco or Color3.fromRGB(240, 220, 160))
		mk.borda.Thickness = (id == selecionada) and 5 or 3
		mk.tNome.Text = visitada and (ilha.icone .. " " .. ilha.nome) or "🔒 Ilha misteriosa"
		mk.tSub.Text = ("Nv. %d%s"):format(ilha.nivel, id == aqui and " · 📍 você está aqui" or "")
		mk.tStatus.Text = (visitada and "✅" or "🔒") .. (chefe and "☠️" or "") .. (Castelos.TEMAS[id] and "🏰" or "")
		mk.linha.BackgroundColor3 = (id == selecionada) and T.cores.fundo3 or T.cores.fundo2
		mk.bLinha.Color = (id == selecionada) and T.cores.amarelo or T.cores.fundo3
	end
	-- cartão
	local ilha = Ilhas.porId[selecionada] or Ilhas.lista[1]
	local visitada = p.ilhasVisitadas[ilha.id] == true
	local chefe = p.chefesDerrotados and p.chefesDerrotados[ilha.id]
	faixaCor.BackgroundColor3 = ilha.cor
	bordaCartao.Color = ilha.cor:Lerp(Color3.new(1, 1, 1), 0.3)
	cIcone.Text = visitada and ilha.icone or "❓"
	cNome.Text = visitada and ilha.nome or "Ilha misteriosa"
	cNivel.Text = "Nível " .. ilha.nivel
	cNivel.BackgroundColor3 = (nv >= ilha.nivel) and T.cores.verde or ((nv >= ilha.nivel - 8) and T.cores.laranja or T.cores.vermelho)
	cDesc.Text = visitada and (ilha.desc or ("Monstros de " .. ilha.nome .. " esperam por você!")) or "Vá de barco (ou pelo lançador) para descobrir esta ilha."
	local tema = Castelos.TEMAS[ilha.id]
	cInfos[1].Text = (chefe and "☠️ Chefe derrotado ✅" or "☠️ Chefe: ainda não derrotado")
	cInfos[2].Text = tema and ("🏰 " .. tema[7] .. " (baú dourado no topo!)") or "🚀 Base espacial e parkour de asteroides"
	cInfos[3].Text = ilha.id == aqui and "📍 Você está aqui agora" or (visitada and "✅ Ilha descoberta" or "🔒 Ainda não descoberta")
	bViajar.Visible = visitada and L.podeViajar == true and ilha.id ~= aqui
	if not visitada then
		cAviso.Text = "Descubra primeiro: barco no porto ⚓"
	elseif ilha.id == aqui then
		cAviso.Text = ""
	elseif not L.podeViajar then
		cAviso.Text = "Fale com o barqueiro de um porto ⚓ para viajar"
	else
		cAviso.Text = ""
	end
	if nv < ilha.nivel then
		cAviso.Text = (cAviso.Text ~= "" and cAviso.Text .. "  ·  " or "") .. "⚠️ Monstros fortes!"
	end
end
mapa.aoAbrir.Event:Connect(function()
	selecionada = player:GetAttribute("IlhaAtual") or selecionada
	if not Ilhas.porId[selecionada] then selecionada = "Prado" end
	atualizarMapa()
end)
RunService.RenderStepped:Connect(function()
	if not mapa.aberto then return end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then
		pontoJogador.Position = paraMapa(hrp.Position.X, hrp.Position.Z) - UDim2.fromOffset(0, 10 + math.abs(math.sin(os.clock() * 4)) * 6)
	end
end)

-- viagem: o menu Mapa mostra os botões "Ir" só no porto (prompt "Viagem rápida")
L.podeViajar = false
function L.abrirViagem()
	L.podeViajar = true
	mapa.abrir()
	atualizarMapa()
end
mapa.frame:GetPropertyChangedSignal("Visible"):Connect(function()
	if not mapa.frame.Visible then L.podeViajar = false end
end)

return L
