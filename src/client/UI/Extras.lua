-- Extras.lua — coisas que deixam o jogo mais chamativo e fazem o jogador voltar:
-- combo de cliques, moedas voando, presentes grátis por tempo, códigos, ranking,
-- dica para quem acabou de entrar, diário abrindo sozinho e oferta de passe.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Net = require(Shared.Net)
local T = require(script.Parent.Tema)
local N = require(script.Parent.Notificacoes)
local Hud = require(script.Parent.Hud)
local Estado = require(script.Parent.Parent.Estado)

local Extras = {}
local player = Players.LocalPlayer
local gui = Hud.gui
local fx = T.gui("ExtrasFx", 46) -- moedas voando ficam por cima do HUD

local function invocar(nome, ...)
	local args = table.pack(...)
	local ok, r = pcall(function() return Net.get(nome):InvokeServer(table.unpack(args, 1, args.n)) end)
	return ok and r
end

local function textoPremio(r)
	local partes = {}
	if r.moedas then table.insert(partes, "🪙 " .. Util.formatar(r.moedas)) end
	if r.gemas then table.insert(partes, "💎 " .. Util.formatar(r.gemas)) end
	if r.boost then table.insert(partes, "⚡ 2x Coins " .. (r.boostMin or 10) .. "min") end
	return table.concat(partes, "  ")
end

---------------------------------------------------------------------
-- COLUNA DA DIREITA: 🎁 Presentes, 🎟️ Códigos, 🏆 Ranking, 🎡 Roda da Sorte (UI/Roda.lua)
---------------------------------------------------------------------
local coluna = T.novo("Frame", { Size = UDim2.fromOffset(64, 64 * 4 + 8 * 3), Position = UDim2.new(1, -10, 0.45, 0), AnchorPoint = Vector2.new(1, 0.5), BackgroundTransparency = 1, Parent = gui })
local layoutCol = Instance.new("UIListLayout")
layoutCol.Padding = UDim.new(0, 8)
layoutCol.VerticalAlignment = Enum.VerticalAlignment.Center
layoutCol.SortOrder = Enum.SortOrder.LayoutOrder
layoutCol.Parent = coluna
local escCol = T.escala(coluna)
-- segue o mesmo tamanho e as mesmas margens do menu da esquerda (Hud.aplicarLayout)
local function posicionarColuna(area)
	escCol.Scale = area.escalaMenu or 1
	local larg = area.tela and area.tela.X or workspace.CurrentCamera.ViewportSize.X
	coluna.Position = UDim2.fromOffset(larg - (area.direita or 0) - 10, area.centroY or 300)
end
Hud.aoLayout.Event:Connect(posicionarColuna)
if Hud.area and Hud.area.tela then posicionarColuna(Hud.area) end

local function botaoCol(icone, texto, cor, painel, ordem)
	-- moldura sem corte: o brilho corta o que passa da borda do botão, e o selinho fica para fora
	local moldura = T.novo("Frame", { Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1, LayoutOrder = ordem, Parent = coluna })
	local b = T.botao({ Size = UDim2.fromScale(1, 1), Text = "", Parent = moldura }, cor, function()
		local p = T.paineis[painel]
		if p then p.alternar() end
	end)
	T.canto(b, 14)
	local ic = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0.58, 0), Position = UDim2.fromScale(0, 0.06), Text = icone, TextStrokeTransparency = 1, Parent = b })
	local l = T.novo("TextLabel", { Size = UDim2.new(1, -6, 0.26, 0), Position = UDim2.new(0, 3, 0.66, 0), Text = texto, Parent = b })
	T.limiteTexto(l, 13)
	local dot = T.novo("TextLabel", { Size = UDim2.fromOffset(20, 20), Position = UDim2.new(1, -12, 0, -8), BackgroundColor3 = T.cores.vermelho, BackgroundTransparency = 0, Text = "!", Visible = false, ZIndex = 3, Parent = moldura })
	T.canto(dot, 11)
	T.borda(dot, T.cores.branco, 2)
	return b, l, dot, ic
end
local bPresentes, lPresentes, dotPresentes, icPresentes = botaoCol("🎁", "Gifts", T.cores.verde, "Presentes", 1)
botaoCol("🎟️", "Codes", T.cores.rosa, "Codigos", 2)
botaoCol("🏆", "Ranking", T.cores.amarelo, "Ranking", 3)
local bRoda, _, dotRoda = botaoCol("🎡", "Spin", T.cores.roxo, "Roda", 4)
Extras.botaoRoda, Extras.dotRoda = bRoda, dotRoda
T.brilho(bPresentes, 3)

Hud.aoMostrar.Event:Connect(function(v) coluna.Visible = v end)

-- o botão de Passes do menu fica brilhando para chamar atenção
if Hud.botoesPorPainel.Passes then T.brilho(Hud.botoesPorPainel.Passes, 2.2) end

---------------------------------------------------------------------
-- PRESENTES GRÁTIS (por tempo jogado nesta sessão)
---------------------------------------------------------------------
local presentes = T.painel(gui, "🎁 Free Gifts", UDim2.fromScale(0.62, 0.66), T.cores.verde)
T.paineis.Presentes = presentes
local dicaP = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 26), Text = "Stay in the game to open them all! They come back every time you join.", TextColor3 = Color3.fromRGB(210, 255, 220), ZIndex = 22, Parent = presentes.conteudo })
T.limiteTexto(dicaP, 20)
local areaP = T.novo("Frame", { Size = UDim2.new(1, 0, 1, -32), Position = UDim2.fromOffset(0, 32), BackgroundTransparency = 1, ZIndex = 22, Parent = presentes.conteudo })
local gradeP = T.grade(areaP, UDim2.fromOffset(150, 160), UDim2.fromOffset(12, 12))
local cartoesP = {}

local function pegos()
	local ok, lista = pcall(HttpService.JSONDecode, HttpService, player:GetAttribute("PresentesPegos") or "[]")
	local set = {}
	if ok then for _, i in ipairs(lista) do set[i] = true end end
	return set
end

local function falta(i)
	local inicio = player:GetAttribute("SessaoInicio")
	if not inicio then return math.huge end
	return inicio + Config.PRESENTES[i].minutos * 60 - Estado.agora()
end

for i, r in ipairs(Config.PRESENTES) do
	local f = T.novo("Frame", { BackgroundColor3 = T.cores.fundo2, LayoutOrder = i, ZIndex = 23, Parent = gradeP })
	T.canto(f, 14)
	local borda = T.borda(f, T.cores.verde, 3)
	T.gradiente(f, Color3.fromRGB(40, 90, 60), T.cores.fundo2, 90)
	local caixa = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 6), Text = r.boost and "⚡" or (r.gemas and not r.moedas and "💎" or "🎁"), ZIndex = 24, Parent = f })
	local premio = T.novo("TextLabel", { Size = UDim2.new(1, -10, 0, 40), Position = UDim2.fromOffset(5, 62), Text = textoPremio(r), TextWrapped = true, TextColor3 = T.cores.amarelo, ZIndex = 24, Parent = f })
	T.limiteTexto(premio, 20)
	local b = T.botao({ Size = UDim2.new(1, -20, 0, 42), Position = UDim2.new(0, 10, 1, -50), Text = "...", ZIndex = 24, Parent = f }, T.cores.fundo3, function()
		local res = invocar("PegarPresente", i)
		if res and res.ok then
			T.som("sucesso", 0.6, 1.3)
			N.titulo("🎁 " .. textoPremio(res), "Gift " .. i .. " of " .. #Config.PRESENTES, T.cores.verde, 2)
		elseif res and res.falta then
			N.mostrar("" .. Util.tempo(res.falta) .. " left for this gift!", "info")
		elseif res and res.motivo then
			N.mostrar(res.motivo, "erro")
		end
	end)
	cartoesP[i] = { f = f, b = b, borda = borda, caixa = caixa }
end

-- atualiza os relógios dos presentes e o selinho do botão
task.spawn(function()
	while true do
		local set = pegos()
		local prontos, proximo = 0, math.huge
		for i, c in ipairs(cartoesP) do
			local resta = falta(i)
			if set[i] then
				c.b.Text = "✅ Claimed"
				c.b.BackgroundColor3 = T.cores.fundo3
				c.borda.Color = T.cores.fundo3
			elseif resta <= 0 then
				prontos += 1
				c.b.Text = "CLAIM!"
				c.b.BackgroundColor3 = T.cores.verde
				c.borda.Color = T.cores.amarelo
				c.caixa.Rotation = math.sin(os.clock() * 8 + i) * 12
			else
				proximo = math.min(proximo, resta)
				c.b.Text = "⏳ " .. Util.tempo(resta)
				c.b.BackgroundColor3 = T.cores.fundo3
				c.borda.Color = T.cores.verde
				c.caixa.Rotation = 0
			end
		end
		dotPresentes.Visible = prontos > 0
		dotPresentes.Text = tostring(prontos)
		if prontos > 0 then
			lPresentes.Text = "CLAIM!"
			icPresentes.Rotation = math.sin(os.clock() * 10) * 15
		elseif proximo < math.huge then
			lPresentes.Text = Util.tempo(proximo)
			icPresentes.Rotation = 0
		else
			lPresentes.Text = "Gifts"
			icPresentes.Rotation = 0
		end
		task.wait(prontos > 0 and 0.1 or 1)
	end
end)

---------------------------------------------------------------------
-- CÓDIGOS
---------------------------------------------------------------------
local codigos = T.painel(gui, "🎟️ Codes", UDim2.fromScale(0.46, 0.46), T.cores.rosa)
T.paineis.Codigos = codigos
local txtC = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 50), Text = "Type a code to win prizes!\nFind new codes in the game description.", TextWrapped = true, ZIndex = 22, Parent = codigos.conteudo })
T.limiteTexto(txtC, 22)
local caixaC = T.novo("TextBox", {
	Size = UDim2.new(1, -20, 0, 60), Position = UDim2.new(0.5, 0, 0, 64), AnchorPoint = Vector2.new(0.5, 0),
	BackgroundTransparency = 0, BackgroundColor3 = T.cores.escuro, PlaceholderText = "CODE HERE", PlaceholderColor3 = Color3.fromRGB(140, 120, 170),
	Text = "", ClearTextOnFocus = false, ZIndex = 23, Parent = codigos.conteudo,
})
T.canto(caixaC, 12)
T.borda(caixaC, T.cores.rosa, 3)
T.limiteTexto(caixaC, 34)
local function resgatar()
	local texto = caixaC.Text
	if texto:gsub("%s", "") == "" then return end
	local r = invocar("UsarCodigo", texto)
	if r and r.ok then
		caixaC.Text = ""
		T.som("sucesso", 0.7, 1.1)
		N.titulo("🎟️ " .. r.codigo .. "!", textoPremio(r), T.cores.rosa, 2.5)
	elseif r then
		N.mostrar(r.motivo or "That didn't work.", "erro")
		for k = 1, 4 do
			caixaC.Rotation = (k % 2 == 0) and 3 or -3
			task.wait(0.04)
		end
		caixaC.Rotation = 0
	end
end
local bResgatar = T.botao({ Size = UDim2.fromOffset(240, 58), Position = UDim2.new(0.5, 0, 1, -36), AnchorPoint = Vector2.new(0.5, 0.5), Text = "REDEEM", ZIndex = 23, Parent = codigos.conteudo }, T.cores.verde, resgatar)
T.brilho(bResgatar, 2)
caixaC.FocusLost:Connect(function(enter) if enter then resgatar() end end)

---------------------------------------------------------------------
-- RANKING
---------------------------------------------------------------------
local ranking = T.painel(gui, "🏆 World Ranking", UDim2.fromScale(0.5, 0.72), T.cores.amarelo)
T.paineis.Ranking = ranking
local abaRank = "Cliques" -- "Cliques" ou "Torre"
local desenharRanking
local abasR = {}
local function abaR(chave, texto, x)
	abasR[chave] = T.botao({ Size = UDim2.new(0.5, -4, 0, 34), Position = UDim2.new(x, x > 0 and 4 or 0, 0, 0), Text = texto, ZIndex = 23, Parent = ranking.conteudo }, T.cores.fundo3, function()
		abaRank = chave
		desenharRanking()
	end)
end
abaR("Cliques", "👆 Top Clickers", 0)
abaR("Torre", "🗼 Trial Tower", 0.5)
local listaR = T.novo("Frame", { Size = UDim2.new(1, 0, 1, -100), Position = UDim2.fromOffset(0, 40), BackgroundTransparency = 1, ZIndex = 22, Parent = ranking.conteudo })
local layR = Instance.new("UIListLayout")
layR.Padding = UDim.new(0, 5)
layR.SortOrder = Enum.SortOrder.LayoutOrder
layR.Parent = listaR
local voce = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 1, -48), BackgroundTransparency = 0, BackgroundColor3 = T.cores.fundo3, Text = "", ZIndex = 23, Parent = ranking.conteudo })
T.canto(voce, 12)
T.borda(voce, T.cores.rosa, 2)
local MEDALHAS = { "🥇", "🥈", "🥉" }
local CORES_R = { T.cores.amarelo, Color3.fromRGB(210, 220, 235), Color3.fromRGB(230, 140, 70) }
desenharRanking = function()
	for _, f in ipairs(listaR:GetChildren()) do
		if f:IsA("Frame") then f:Destroy() end
	end
	local torre = abaRank == "Torre"
	for chave, b in pairs(abasR) do b.BackgroundColor3 = chave == abaRank and T.cores.amarelo or T.cores.fundo3 end
	local ok, lista = pcall(HttpService.JSONDecode, HttpService, RS:GetAttribute(torre and "RankingTorre" or "RankingCliques") or "[]")
	if not ok then lista = {} end
	for i = 1, 10 do
		local e = lista[i]
		local f = T.novo("Frame", { Size = UDim2.new(1, 0, 0.1, -5), BackgroundColor3 = (i % 2 == 0) and T.cores.fundo2 or T.cores.fundo3, LayoutOrder = i, ZIndex = 23, Parent = listaR })
		T.canto(f, 10)
		local cor = CORES_R[i] or T.cores.branco
		T.novo("TextLabel", { Size = UDim2.new(0.14, 0, 0.8, 0), Position = UDim2.fromScale(0.01, 0.1), Text = MEDALHAS[i] or ("#" .. i), TextColor3 = cor, ZIndex = 24, Parent = f })
		T.novo("TextLabel", { Size = UDim2.new(0.5, 0, 0.7, 0), Position = UDim2.fromScale(0.16, 0.15), Text = e and e.n or "—", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = cor, ZIndex = 24, Parent = f })
		T.novo("TextLabel", { Size = UDim2.new(0.32, 0, 0.7, 0), Position = UDim2.fromScale(0.66, 0.15), Text = e and ((torre and "🗼 Floor " or "👆 ") .. Util.formatar(e.v)) or "", TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.cores.amarelo, ZIndex = 24, Parent = f })
	end
	local p = Estado.perfil
	if torre then
		local melhor = p and p.torre and p.torre.melhor or 0
		voce.Text = melhor > 0 and ("You: 🗼 best floor " .. melhor .. " — climb higher at the Trial Tower!") or "Enter the 🗼 Trial Tower in the Meadow to get on this list!"
	else
		voce.Text = p and ("You: 👆 " .. Util.formatar(p.stats.cliques) .. " clicks — click more to make the top list!") or ""
	end
end
ranking.aoAbrir.Event:Connect(desenharRanking)
RS:GetAttributeChangedSignal("RankingCliques"):Connect(function() if ranking.aberto then desenharRanking() end end)
RS:GetAttributeChangedSignal("RankingTorre"):Connect(function() if ranking.aberto then desenharRanking() end end)

---------------------------------------------------------------------
-- COMBO DE CLIQUES + MOEDAS VOANDO + TREMIDA NO CRÍTICO
---------------------------------------------------------------------
-- fica em cima do cartão do monstro, para não brigar com os números que sobem do botão
local comboF = T.novo("Frame", { Size = UDim2.fromOffset(180, 54), Position = UDim2.new(0, 131, 0, 4), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Visible = false, Parent = Hud.base })
local comboL = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0.65, 0), Text = "COMBO x1", TextColor3 = T.cores.amarelo, TextStrokeTransparency = 0, Parent = comboF })
local comboB = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0.35, 0), Position = UDim2.fromScale(0, 0.65), Text = "", TextColor3 = T.cores.branco, TextStrokeTransparency = 0, Parent = comboF })
local barraComboF = T.novo("Frame", { Size = UDim2.new(0.8, 0, 0, 6), Position = UDim2.new(0.1, 0, 1, 2), BackgroundColor3 = T.cores.escuro, Parent = comboF })
T.canto(barraComboF, 3)
local barraCombo = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.cores.amarelo, Parent = barraComboF })
T.canto(barraCombo, 3)
local escCombo = T.escala(comboF)
local ultimoCombo = 0
local marcos = {}
for _, m in ipairs(Config.COMBO_MARCOS) do marcos[m] = true end

local function corCombo(n)
	if n >= 100 then return Color3.fromHSV((os.clock() * 0.8) % 1, 0.8, 1) end -- arco-íris
	if n >= 50 then return T.cores.rosa end
	if n >= 25 then return T.cores.laranja end
	return T.cores.amarelo
end

local camera = workspace.CurrentCamera
local tremer = 0
RunService:BindToRenderStep("TremidaExtras", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if tremer > 0 then
		tremer = math.max(0, tremer - dt)
		local f = tremer * 1.6
		camera.CFrame *= CFrame.new((math.random() - 0.5) * f, (math.random() - 0.5) * f, 0)
	end
	if comboF.Visible then
		local resta = Config.COMBO_JANELA - (os.clock() - ultimoCombo)
		barraCombo.Size = UDim2.fromScale(math.clamp(resta / Config.COMBO_JANELA, 0, 1), 1)
		comboL.TextColor3 = corCombo(tonumber(comboL:GetAttribute("n")) or 0)
		barraCombo.BackgroundColor3 = comboL.TextColor3
		if resta <= 0 then
			comboF.Visible = false
		end
	end
end)

local function moedaVoando(origem)
	local alvoF = Hud.fMoedas
	if not alvoF or not alvoF.Parent then return end
	local alvo = alvoF.AbsolutePosition + Vector2.new(alvoF.AbsoluteSize.Y / 2, alvoF.AbsoluteSize.Y / 2)
	local e = Hud.area.escala or 1
	local l = T.novo("TextLabel", { Size = UDim2.fromOffset(34 * e, 34 * e), Position = UDim2.fromOffset(origem.X, origem.Y), AnchorPoint = Vector2.new(0.5, 0.5), Text = "🪙", Parent = fx })
	-- sobe um pouco para o lado e depois voa até o contador
	local meio = origem + Vector2.new(math.random(-70, 70), -math.random(40, 90))
	local t1 = T.tween(l, 0.22, { Position = UDim2.fromOffset(meio.X, meio.Y), Rotation = math.random(-90, 90) }, Enum.EasingStyle.Quad)
	t1.Completed:Once(function()
		local t2 = T.tween(l, 0.42, { Position = UDim2.fromOffset(alvo.X, alvo.Y), Size = UDim2.fromOffset(20, 20) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		t2.Completed:Once(function() l:Destroy() end)
	end)
end

Net.get("CliqueFx").OnClientEvent:Connect(function(moedas, crit, xp, combo)
	combo = combo or 0
	-- moedas voando do botão até o contador
	local b = Hud.botaoTreinar
	if b and b.Parent and b.AbsoluteSize.X > 0 then
		local origem = b.AbsolutePosition + b.AbsoluteSize / 2
		for _ = 1, (crit and 5 or (combo >= 25 and 2 or 1)) do moedaVoando(origem) end
	end
	if crit then
		tremer = 0.18
		T.som("rbxasset://sounds/electronicpingshort.wav", 0.5, 0.7)
	end
	-- combo
	if combo >= 3 then
		ultimoCombo = os.clock()
		comboF.Visible = true
		comboL:SetAttribute("n", combo)
		comboL.Text = "COMBO x" .. combo
		local bonus = math.floor((Config.multCombo(combo) - 1) * 100 + 0.5)
		comboB.Text = bonus > 0 and ("+" .. bonus .. "% 🪙") or "keep clicking!"
		escCombo.Scale = 1.25
		T.tween(escCombo, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
		if marcos[combo] then
			T.som("sucesso", 0.6, 0.9 + math.min(combo, 200) / 200)
			N.titulo("COMBO " .. combo .. "!", bonus > 0 and ("+" .. bonus .. "% coins") or nil, corCombo(combo), 1.2)
			tremer = 0.25
		end
	end
end)

---------------------------------------------------------------------
-- BOAS-VINDAS: dica "CLIQUE AQUI" para quem acabou de chegar
---------------------------------------------------------------------
local dica = T.novo("Frame", { Size = UDim2.fromOffset(200, 72), Position = UDim2.new(1, -52, 0, -12), AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = T.cores.fundo, Visible = false, Parent = Hud.base })
T.canto(dica, 16)
T.borda(dica, T.cores.amarelo, 3)
local dicaT = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0.55, 0), Position = UDim2.fromOffset(8, 4), Text = "CLICK HERE! 👇", TextColor3 = T.cores.amarelo, Parent = dica })
local dicaS = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0.38, 0), Position = UDim2.new(0, 8, 0.58, 0), Text = "", Parent = dica })
local dicaBase = dica.Position
local dicaLigada = false

local function atualizarDica(p)
	local feitos = p.stats and p.stats.cliques or 0
	local precisa = Config.BOAS_VINDAS_CLIQUES
	local ligar = dicaLigada and not p.boasVindas and feitos < precisa
	dica.Visible = ligar
	if ligar then dicaS.Text = ("%d/%d clicks = 🎁 gift!"):format(feitos, precisa) end
end
Estado.mudou.Event:Connect(atualizarDica)
RunService.RenderStepped:Connect(function()
	if dica.Visible then
		dica.Position = dicaBase + UDim2.fromOffset(0, -math.abs(math.sin(os.clock() * 4)) * 10)
	end
end)

---------------------------------------------------------------------
-- OFERTA DE PASSE (aparece 1 vez por sessão, depois de alguns minutos)
---------------------------------------------------------------------
local function oferta()
	if player:GetAttribute("Dono") or player:GetAttribute("Passe_VIP") then return end
	local vip = Config.passe("VIP")
	if not vip then return end
	local f = T.novo("Frame", { Size = UDim2.fromOffset(330, 100), Position = UDim2.new(0, -360, 1, -20), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = T.cores.fundo, Parent = gui })
	T.canto(f, 16)
	T.borda(f, T.cores.amarelo, 4)
	T.gradiente(f, Color3.fromRGB(110, 80, 20), T.cores.fundo, 0)
	T.escala(f).Scale = Hud.area.escala or 1
	T.novo("TextLabel", { Size = UDim2.fromOffset(70, 70), Position = UDim2.fromOffset(10, 15), Text = "👑", Parent = f })
	T.novo("TextLabel", { Size = UDim2.new(1, -190, 0, 34), Position = UDim2.fromOffset(84, 12), Text = "Go VIP!", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.cores.amarelo, Parent = f })
	local d = T.novo("TextLabel", { Size = UDim2.new(1, -190, 0, 40), Position = UDim2.fromOffset(84, 48), Text = ("Only R$ %d! +50%% coins, +25%% gems and VIP tag"):format(vip.preco), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Parent = f })
	T.limiteTexto(d, 16)
	if vip.id and vip.id ~= 0 then
		-- mostra o preço de verdade do Creator Hub (se for diferente do Config)
		task.spawn(function()
			local mps = game:GetService("MarketplaceService")
			local ok, info = pcall(mps.GetProductInfo, mps, vip.id, Enum.InfoType.GamePass)
			if ok and info and typeof(info.PriceInRobux) == "number" and d.Parent then
				d.Text = ("Only R$ %d! +50%% coins, +25%% gems and VIP tag"):format(info.PriceInRobux)
			end
		end)
	end
	local ver = T.botao({ Size = UDim2.fromOffset(90, 50), Position = UDim2.new(1, -100, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), Text = "VIEW", Parent = f }, T.cores.verde, function()
		if T.paineis.Passes then T.paineis.Passes.abrir() end
		f:Destroy()
	end)
	T.brilho(ver, 1.5)
	local x = T.botao({ Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -14, 0, -10), Text = "X", Parent = f }, T.cores.vermelho, function() f:Destroy() end)
	x.ZIndex = 3
	T.som("abrir", 0.4)
	T.tween(f, 0.5, { Position = UDim2.new(0, 12, 1, -20) }, Enum.EasingStyle.Back)
	task.delay(18, function()
		if f.Parent then
			local tw = T.tween(f, 0.4, { Position = UDim2.new(0, -360, 1, -20) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			tw.Completed:Once(function() f:Destroy() end)
		end
	end)
end

---------------------------------------------------------------------
-- QUANDO O JOGADOR ENTRA NO JOGO (tela de início fechou)
---------------------------------------------------------------------
local entrou = false
local function aoEntrar()
	if entrou then return end
	entrou = true
	dicaLigada = true
	local p = Estado.perfil
	if p then atualizarDica(p) end
	-- diário: abre sozinho se estiver disponível (só para quem já passou da dica inicial)
	task.delay(2.5, function()
		local perfil = Estado.perfil
		if not perfil or not perfil.boasVindas then return end
		local dia = Estado.agora() // 86400
		local ultimo = perfil.diario and perfil.diario.ultimo or 0
		if (ultimo == 0 or ultimo // 86400 ~= dia) and T.paineis.Diario and not T.paineis.Diario.aberto then
			T.paineis.Diario.abrir()
		end
	end)
	task.delay(6 * 60, oferta)
end
Hud.aoEntrar.Event:Connect(aoEntrar)
-- se a tela de início não aparecer por algum motivo, liga mesmo assim
task.delay(20, function()
	if Hud.gui.Enabled then aoEntrar() end
end)

-- presente de boas-vindas chegou
Net.get("Efeito").OnClientEvent:Connect(function(tipo, a, b)
	if tipo ~= "BoasVindas" then return end
	dica.Visible = false
	T.som("sucesso", 0.8, 1)
	N.titulo("🎉 WELCOME GIFT!", "+" .. Util.formatar(a) .. " 🪙   +" .. Util.formatar(b) .. " 💎", T.cores.amarelo, 3)
	tremer = 0.3
	task.delay(3.5, function()
		N.mostrar("Open the free 🎁 Gifts on the right and check the 🎟️ Codes!", "especial", 7)
	end)
end)

return Extras
