-- Missoes.lua (cliente) — cartão do DESTINO na tela (missão atual + seta + distância),
-- marcador no mundo, painel de Missões / Do Dia / Conquistas / Segredos e as faixas de "missão completa".
-- Fica escondido quando algum menu ou loja está aberto, para não atrapalhar.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local Shared = RS:WaitForChild("Shared")
local Util = require(Shared.Util)
local Ilhas = require(Shared.Ilhas)
local MD = require(Shared.Missoes)
local T = require(script.Parent.Tema)
local Hud = require(script.Parent.Hud)
local N = require(script.Parent.Notificacoes)

local Missoes = {}
local jogador = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remotes = RS:WaitForChild("Remotes")
local estado = nil

local gui = T.gui("Missoes", 2)

---------------------------------------------------------------------
-- CARTÃO DO DESTINO (embaixo do menu da esquerda)
---------------------------------------------------------------------
local cartao = T.botao({ Name = "CartaoDestino", Size = UDim2.fromOffset(230, 74), Text = "", Visible = false, Parent = gui }, T.cores.fundo2, function()
	Missoes.abrir()
end)
cartao.BackgroundTransparency = 0.1
local escCartao = Instance.new("UIScale")
escCartao.Parent = cartao
local cab = T.novo("TextLabel", { Size = UDim2.new(1, -46, 0, 18), Position = UDim2.fromOffset(10, 4), Text = "🧭 DESTINO", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.cores.amarelo, Parent = cartao })
local txt = T.novo("TextLabel", { Size = UDim2.new(1, -52, 0, 30), Position = UDim2.fromOffset(10, 22), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Parent = cartao })
T.limiteTexto(txt, 15)
local barraFundo = T.novo("Frame", { Size = UDim2.new(1, -60, 0, 10), Position = UDim2.fromOffset(10, 57), BackgroundColor3 = T.cores.escuro, Parent = cartao })
T.canto(barraFundo, 5)
local barra = T.novo("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.cores.verde, Parent = barraFundo })
T.canto(barra, 5)
local seta = T.novo("TextLabel", { Size = UDim2.fromOffset(40, 40), Position = UDim2.new(1, -46, 0, 8), Text = "⬆️", TextStrokeTransparency = 1, Parent = cartao })
local dist = T.novo("TextLabel", { Size = UDim2.fromOffset(46, 16), Position = UDim2.new(1, -49, 1, -20), Text = "", TextColor3 = T.cores.amarelo, Parent = cartao })
local bolinha = T.novo("Frame", { Size = UDim2.fromOffset(14, 14), Position = UDim2.new(1, -8, 0, -6), BackgroundColor3 = T.cores.vermelho, Visible = false, ZIndex = 5, Parent = cartao })
T.canto(bolinha, 7)
T.borda(bolinha, T.cores.branco, 2)

local function posicionar()
	local a = Hud.area or {}
	local e = a.escalaMenu or 1
	escCartao.Scale = math.clamp((a.escala or 1), 0.6, 1.1)
	local yMenu = (a.centroY or 300) + (64 * 3 + 16) / 2 * e
	cartao.Position = UDim2.fromOffset((a.esquerda or 0) + 10, yMenu + 10)
end
Hud.aoLayout.Event:Connect(posicionar)
posicionar()

---------------------------------------------------------------------
-- MARCADOR NO MUNDO (aparece em cima do lugar da missão)
---------------------------------------------------------------------
local ancora = Instance.new("Part")
ancora.Name = "MarcadorMissao"
ancora.Anchored = true
ancora.CanCollide = false
ancora.CanQuery = false
ancora.CanTouch = false
ancora.Transparency = 1
ancora.Size = Vector3.new(1, 1, 1)
ancora.Parent = workspace
local bb = Instance.new("BillboardGui")
bb.Size = UDim2.fromOffset(120, 70)
bb.AlwaysOnTop = true
bb.LightInfluence = 0
bb.StudsOffset = Vector3.new(0, 10, 0)
bb.Enabled = false
bb.Adornee = ancora
bb.Parent = gui
local bbIcone = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0.62, 0), Text = "🧭", TextStrokeTransparency = 1, Parent = bb })
local bbDist = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0.38, 0), Position = UDim2.fromScale(0, 0.62), Text = "", TextColor3 = T.cores.amarelo, Parent = bb })
T.flutuar(bbIcone, 6, 2)

---------------------------------------------------------------------
-- PAINEL
---------------------------------------------------------------------
local painel = T.painel(Hud.gui, "📜 Missões e Conquistas", UDim2.fromScale(0.62, 0.72), T.cores.amarelo)
T.paineis = T.paineis or {}
T.paineis.Missoes = painel
local abas = T.novo("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, ZIndex = 22, Parent = painel.conteudo })
local layAbas = Instance.new("UIListLayout")
layAbas.FillDirection = Enum.FillDirection.Horizontal
layAbas.Padding = UDim.new(0, 8)
layAbas.HorizontalAlignment = Enum.HorizontalAlignment.Center
layAbas.Parent = abas
local corpo = T.novo("Frame", { Size = UDim2.new(1, 0, 1, -48), Position = UDim2.fromOffset(0, 48), BackgroundTransparency = 1, ZIndex = 22, Parent = painel.conteudo })
local abaAtual = "Jornada"
local desenhar

local function botaoAba(nome, texto, cor)
	local b = T.botao({ Size = UDim2.fromOffset(150, 38), Text = texto, ZIndex = 23, Parent = abas }, cor, function()
		abaAtual = nome
		desenhar()
	end)
	return b
end
botaoAba("Jornada", "🧭 Destino", T.cores.azul)
botaoAba("Dia", "📅 Do dia", T.cores.verde)
botaoAba("Conquistas", "🏅 Conquistas", T.cores.roxo)
botaoAba("Segredos", "🔍 Segredos", T.cores.laranja)

local function linha(pai, ordem, texto, feito, qtd, cor, direita)
	local f = T.novo("Frame", { Size = UDim2.new(1, -16, 0, 56), BackgroundColor3 = T.cores.fundo3, LayoutOrder = ordem, ZIndex = 23, Parent = pai })
	T.canto(f, 12)
	local l = T.novo("TextLabel", { Size = UDim2.new(1, -150, 0, 26), Position = UDim2.fromOffset(12, 4), Text = texto, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24, Parent = f })
	T.limiteTexto(l, 20)
	local bf = T.novo("Frame", { Size = UDim2.new(1, -150, 0, 12), Position = UDim2.fromOffset(12, 36), BackgroundColor3 = T.cores.escuro, ZIndex = 24, Parent = f })
	T.canto(bf, 6)
	local frac = (qtd and qtd > 0) and math.clamp(feito / qtd, 0, 1) or 0
	local b = T.novo("Frame", { Size = UDim2.fromScale(frac, 1), BackgroundColor3 = cor or T.cores.verde, ZIndex = 25, Parent = bf })
	T.canto(b, 6)
	T.novo("TextLabel", { Size = UDim2.fromOffset(130, 40), Position = UDim2.new(1, -138, 0, 8), Text = direita or (Util.formatar(feito) .. "/" .. Util.formatar(qtd)), ZIndex = 24, Parent = f })
	return f
end

local function limpar()
	for _, c in ipairs(corpo:GetChildren()) do c:Destroy() end
end

desenhar = function()
	limpar()
	if not estado then
		T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 40), Text = "Carregando...", ZIndex = 23, Parent = corpo })
		return
	end
	local lista = T.lista(corpo, 8)
	if abaAtual == "Jornada" then
		local j = estado.jornada
		T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 30), Text = ("Seu destino: passo %d de %d"):format(math.min(j.passo, j.total), j.total), TextColor3 = T.cores.amarelo, LayoutOrder = 0, ZIndex = 23, Parent = lista })
		if j.texto then
			linha(lista, 1, "➡️ " .. j.texto, j.feito or 0, j.qtd or 1, T.cores.amarelo)
			if j.dica then
				T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 24), Text = "💡 " .. j.dica, TextColor3 = T.cores.gema, LayoutOrder = 2, ZIndex = 23, Parent = lista })
			end
		else
			T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 40), Text = "🌟 Você cumpriu todo o destino! Lenda!", LayoutOrder = 1, ZIndex = 23, Parent = lista })
		end
		T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 24), Text = "Próximos passos:", TextColor3 = T.cores.branco, LayoutOrder = 3, ZIndex = 23, Parent = lista })
		for k = 1, 4 do
			local passo = MD.JORNADA[j.passo + k]
			if passo then
				local f = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 26), Text = "🔒 " .. passo.texto, TextColor3 = Color3.fromRGB(190, 180, 220), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 3 + k, ZIndex = 23, Parent = lista })
				T.limiteTexto(f, 17)
			end
		end
		for k = math.max(1, j.passo - 3), j.passo - 1 do
			local passo = MD.JORNADA[k]
			if passo then
				local f = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 22), Text = "✅ " .. passo.texto, TextColor3 = T.cores.verde, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 20 + k, ZIndex = 23, Parent = lista })
				T.limiteTexto(f, 15)
			end
		end
	elseif abaAtual == "Dia" then
		local falta = math.max(0, (estado.fimDia or 0) - (os.time()))
		T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 28), Text = ("Novas missões em %dh %02dmin"):format(falta // 3600, (falta % 3600) // 60), TextColor3 = T.cores.amarelo, LayoutOrder = 0, ZIndex = 23, Parent = lista })
		for i, d in ipairs(estado.diarias or {}) do
			linha(lista, i, (d.ok and "✅ " or "📅 ") .. d.texto .. "  (+" .. d.gemas .. " 💎)", d.feito, d.qtd, d.ok and T.cores.verde or T.cores.azul)
		end
		T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 30), Text = estado.bonusDia and "🎉 Bônus do dia já ganho!" or ("🎁 Faça as 3 e ganhe +" .. MD.BONUS_DIA.gemas .. " 💎"), TextColor3 = T.cores.gema, LayoutOrder = 10, ZIndex = 23, Parent = lista })
	elseif abaAtual == "Conquistas" then
		for i, c in ipairs(estado.conquistas or {}) do
			local info
			for _, x in ipairs(MD.CONQUISTAS) do if x.id == c.id then info = x end end
			if info then
				local prox = info.niveis[c.nivel + 1]
				local estrelas = string.rep("⭐", c.nivel) .. string.rep("☆", #info.niveis - c.nivel)
				local v, alvo = c.valor, prox or info.niveis[#info.niveis]
				local txtDir
				if info.emHoras then
					txtDir = ("%dh/%dh"):format(v // 3600, alvo // 3600)
				else
					txtDir = Util.formatar(math.min(v, alvo)) .. "/" .. Util.formatar(alvo)
				end
				if not prox then txtDir = "COMPLETA" end
				linha(lista, i, info.icone .. " " .. info.nome .. "  " .. estrelas, math.min(v, alvo), alvo, prox and T.cores.roxo or T.cores.amarelo, txtDir)
			end
		end
	else
		local total, achados = 0, 0
		local i = 0
		for _, ilha in ipairs(Ilhas.lista) do
			local s = estado.segredosPorIlha and estado.segredosPorIlha[ilha.id]
			if s then
				i += 1
				total += s.total
				achados += s.achados
				linha(lista, i + 1, ilha.icone .. " " .. ilha.nome, s.achados, s.total, T.cores.laranja)
			end
		end
		T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 50), TextWrapped = true, Text = ("Achados: %d de %d. Dicas: suba nos mirantes, procure paredes com rachadura e cave no X com o Pincel (tecla G)!"):format(achados, total), TextColor3 = T.cores.amarelo, LayoutOrder = 0, ZIndex = 23, Parent = lista })
	end
end

function Missoes.abrir()
	desenhar()
	painel.abrir()
	bolinha.Visible = false
end
painel.aoAbrir.Event:Connect(desenhar)

UIS.InputBegan:Connect(function(input, processado)
	if processado then return end
	if input.KeyCode == Enum.KeyCode.J then painel.alternar() end
end)

---------------------------------------------------------------------
-- ESTADO DO SERVIDOR
---------------------------------------------------------------------
local function atualizarCartao()
	local j = estado and estado.jornada
	if not j then return end
	if j.texto then
		cab.Text = ("🧭 DESTINO %d/%d"):format(j.passo, j.total)
		txt.Text = j.dica and (j.dica .. " → " .. j.texto) or j.texto
		barra.Size = UDim2.fromScale(math.clamp((j.feito or 0) / math.max(1, j.qtd or 1), 0, 1), 1)
	else
		cab.Text = "🌟 DESTINO CUMPRIDO"
		txt.Text = "Veja as missões do dia e as conquistas!"
		barra.Size = UDim2.fromScale(1, 1)
	end
	if j.alvo then
		ancora.CFrame = CFrame.new(j.alvo)
	end
end

task.spawn(function()
remotes:WaitForChild("MissoesEstado").OnClientEvent:Connect(function(e)
	estado = e
	atualizarCartao()
	if painel.aberto then desenhar() end
	-- esconde as relíquias que você já achou
	for _, toque in ipairs(CollectionService:GetTagged("Segredo")) do
		local id = toque:GetAttribute("Id")
		local modelo = toque.Parent
		if id and modelo and e.segredos and e.segredos[id] then
			for _, d in ipairs(modelo:GetDescendants()) do
				if d:IsA("BasePart") and (d.Name == "Reliquia" or d.Name == "BaseReliquia") then
					d.LocalTransparencyModifier = 1
					local l = d:FindFirstChildOfClass("PointLight")
					if l then l.Enabled = false end
					local pe = d:FindFirstChildOfClass("ParticleEmitter")
					if pe then pe.Enabled = false end
				end
			end
		end
	end
end)

end)

local NOMES_TIPO = { jornada = "🧭 DESTINO CUMPRIDO!", diaria = "📅 MISSÃO DO DIA!", bonus = "🎉 BÔNUS DO DIA!", conquista = "🏅 CONQUISTA!" }
task.spawn(function()
remotes:WaitForChild("MissaoFeita").OnClientEvent:Connect(function(tipo, texto, moedas, gemas, icone)
	local premio = {}
	if moedas and moedas > 0 then table.insert(premio, "+" .. Util.formatar(moedas) .. " 💰") end
	if gemas and gemas > 0 then table.insert(premio, "+" .. Util.formatar(gemas) .. " 💎") end
	N.titulo((icone or "") .. " " .. (NOMES_TIPO[tipo] or "COMPLETO!"), texto .. "   " .. table.concat(premio, "  "), T.cores.amarelo, 3.5)
	T.som("sucesso", 0.5, 1.3)
	if tipo == "conquista" and not painel.aberto then bolinha.Visible = true end
end)
end)

task.spawn(function()
remotes:WaitForChild("SegredoAchado").OnClientEvent:Connect(function(id, nome, moedas, gemas, n, total)
	N.titulo("🔍 SEGREDO ENCONTRADO!", ("%s  (%d/%d)   +%s 💰  +%d 💎"):format(nome, n, total, Util.formatar(moedas), gemas), T.cores.laranja, 4)
	T.som("sucesso", 0.6, 0.9)
end)
end)

task.spawn(function()
	pcall(function() remotes:WaitForChild("MissoesPedir", 20):InvokeServer() end)
end)

---------------------------------------------------------------------
-- MOSTRAR / ESCONDER (some quando um menu, a loja ou os passes estão abertos)
---------------------------------------------------------------------
local hudVisivel = true
Hud.aoMostrar.Event:Connect(function(v) hudVisivel = v end)

local function algumPainelAberto()
	for _, p in pairs(T.paineis or {}) do
		if type(p) == "table" and p.aberto then return true end
	end
	for _, c in ipairs(Hud.gui:GetChildren()) do
		if c:IsA("GuiObject") and c.Visible and c.Name:sub(1, 7) == "Painel_" then return true end
	end
	return false
end

local acum = 0
RunService.RenderStepped:Connect(function(dt)
	acum += dt
	if acum < 0.1 then return end
	acum = 0
	local j = estado and estado.jornada
	local mostrar = hudVisivel and j ~= nil and not algumPainelAberto() and not jogador:GetAttribute("EmBatalha")
	cartao.Visible = mostrar
	local char = jogador.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if j and j.alvo and hrp and mostrar then
		local v = j.alvo - hrp.Position
		local m = math.floor(Vector3.new(v.X, 0, v.Z).Magnitude)
		dist.Text = m > 9999 and (math.floor(m / 1000) .. "k") or tostring(m)
		bbDist.Text = m .. " m"
		bb.Enabled = m > 25
		-- seta gira para onde o alvo está, em relação à câmera
		local olhar = camera.CFrame.LookVector
		local a1 = math.atan2(olhar.X, olhar.Z)
		local a2 = math.atan2(v.X, v.Z)
		seta.Text = "⬆️"
		seta.Rotation = math.deg(a1 - a2)
	else
		bb.Enabled = false
		dist.Text = ""
	end
end)

return Missoes
