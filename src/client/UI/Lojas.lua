-- Lojas.lua — painéis Loja (upgrades, gemas, renascer), Passes, Diário, Mapa e Viagem rápida
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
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
	T.botao({ Size = UDim2.fromOffset(170, 54), Position = UDim2.new(1, -180, 0, 10), Text = "R$ " .. prod.preco, ZIndex = 24, Parent = f }, T.cores.verde, function()
		invocar("ComprarProduto", prod.chave)
	end)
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
local mapa = T.painel(gui, "🗺️ Mapa do Mundo", UDim2.fromScale(0.66, 0.8), T.cores.verde)
T.paineis.Mapa = mapa
local mar = T.novo("Frame", { Size = UDim2.new(0.68, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(40, 130, 200), ZIndex = 22, Parent = mapa.conteudo })
T.canto(mar, 14)
T.gradiente(mar, Color3.fromRGB(70, 170, 230), Color3.fromRGB(30, 100, 180), 90)
local asp = Instance.new("UIAspectRatioConstraint")
asp.AspectRatio = 1
asp.Parent = mar
local lado = T.novo("Frame", { Size = UDim2.new(0.3, 0, 1, 0), Position = UDim2.fromScale(0.7, 0), BackgroundTransparency = 1, ZIndex = 22, Parent = mapa.conteudo })
local listaIlhas = T.lista(lado, 6)
local pontoJogador = T.novo("Frame", { Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = T.cores.vermelho, ZIndex = 26, Parent = mar })
T.canto(pontoJogador, 7)
T.borda(pontoJogador, T.cores.branco, 2)
local TAM = Ilhas.TAMANHO_OCEANO
local function paraMapa(x, z)
	return UDim2.fromScale(0.5 + x / TAM, 0.5 + z / TAM)
end
local marcadores = {}
for i, ilha in ipairs(Ilhas.lista) do
	local r = ilha.raio * 2 / TAM
	local f = T.novo("Frame", { Size = UDim2.fromScale(r, r), Position = paraMapa(ilha.centro.X, ilha.centro.Z), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = ilha.cor, ZIndex = 23, Parent = mar })
	T.canto(f, UDim.new(0.5, 0))
	T.borda(f, ilha.flutuante and T.cores.branco or Color3.fromRGB(240, 220, 160), 3)
	local nome = T.novo("TextLabel", { Size = UDim2.fromOffset(150, 22), Position = UDim2.new(0.5, 0, 1, 2), AnchorPoint = Vector2.new(0.5, 0), Text = ilha.icone .. " " .. ilha.nome, ZIndex = 25, Parent = f })
	T.limiteTexto(nome, 14)
	marcadores[ilha.id] = { f = f, nome = nome }

	local linha = T.novo("Frame", { Size = UDim2.new(1, -12, 0, 62), BackgroundColor3 = T.cores.fundo2, LayoutOrder = i, ZIndex = 23, Parent = listaIlhas })
	T.canto(linha, 10)
	T.novo("TextLabel", { Size = UDim2.new(1, -90, 0, 30), Position = UDim2.fromOffset(8, 4), Text = ilha.icone .. " " .. ilha.nome, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24, Parent = linha })
	local sub = T.novo("TextLabel", { Size = UDim2.new(1, -90, 0, 20), Position = UDim2.fromOffset(8, 36), Text = "Nv. " .. ilha.nivel, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(210, 200, 240), ZIndex = 24, Parent = linha })
	local bIr = T.botao({ Size = UDim2.fromOffset(74, 46), Position = UDim2.new(1, -80, 0, 8), Text = "Ir", ZIndex = 24, Parent = linha }, T.cores.verde, function()
		if invocar("ViajarPara", ilha.id) then
			mapa.fechar()
			N.mostrar("Viajando para " .. ilha.nome .. "...", "info")
		end
	end)
	marcadores[ilha.id].sub = sub
	marcadores[ilha.id].botao = bIr
end

local function atualizarMapa()
	local p = Estado.perfil
	if not p then return end
	for id, mk in pairs(marcadores) do
		local visitada = p.ilhasVisitadas[id]
		mk.f.BackgroundTransparency = visitada and 0 or 0.55
		mk.nome.Text = visitada and (Ilhas.porId[id].icone .. " " .. Ilhas.porId[id].nome) or "❓ ???"
		mk.botao.Visible = visitada == true and L.podeViajar == true
		mk.sub.Text = ("Nv. %d · %s%s"):format(Ilhas.porId[id].nivel, visitada and "descoberta" or "não descoberta", p.chefesDerrotados[id] and " · ☠️✅" or "")
	end
end
mapa.aoAbrir.Event:Connect(atualizarMapa)
RunService.RenderStepped:Connect(function()
	if not mapa.aberto then return end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then
		pontoJogador.Position = paraMapa(hrp.Position.X, hrp.Position.Z)
		pontoJogador.Rotation += 2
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
