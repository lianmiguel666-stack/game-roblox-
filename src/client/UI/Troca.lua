-- Troca.lua (cliente) — convite e tela de troca entre jogadores.
-- O servidor decide tudo; aqui só mostramos o estado e mandamos as ações.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Net = require(Shared.Net)
local Monstros = require(Shared.MonstrosAdapter)
local T = require(script.Parent.Tema)
local Hud = require(script.Parent.Hud)
local N = require(script.Parent.Notificacoes)
local Estado = require(script.Parent.Parent.Estado)

local player = Players.LocalPlayer
local gui = Hud.gui
local Troca = {}
local estado = nil

local function acao(nome, valor)
	Net.get("TrocaAcao"):FireServer(nome, valor)
end

---------------------------------------------------------------------
-- PAINEL
---------------------------------------------------------------------
local painel = T.painel(gui, "🤝 Troca", UDim2.fromScale(0.82, 0.86), T.cores.verde)
T.paineis.Troca = painel
local c = painel.conteudo

local function coluna(x, titulo, cor)
	local f = T.novo("Frame", { Size = UDim2.new(0.5, -6, 0.5, -6), Position = UDim2.new(x, x > 0 and 6 or 0, 0, 0), BackgroundColor3 = T.cores.fundo3, ZIndex = 22, Parent = c })
	T.canto(f, 14)
	local borda = T.borda(f, cor, 3)
	local t = T.novo("TextLabel", { Size = UDim2.new(1, -120, 0, 28), Position = UDim2.fromOffset(10, 6), Text = titulo, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23, Parent = f })
	T.limiteTexto(t, 22)
	local status = T.novo("TextLabel", { Size = UDim2.fromOffset(120, 26), Position = UDim2.new(1, -126, 0, 7), Text = "", TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 23, Parent = f })
	T.limiteTexto(status, 18)
	local area = T.novo("Frame", { Size = UDim2.new(1, -12, 1, -82), Position = UDim2.fromOffset(6, 38), BackgroundTransparency = 1, ZIndex = 22, Parent = f })
	local grade = T.grade(area, UDim2.fromOffset(84, 96), UDim2.fromOffset(6, 6))
	local vazio = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromScale(0, 0.4), Text = "Nada ainda...", TextColor3 = Color3.fromRGB(170, 160, 200), ZIndex = 23, Parent = area })
	T.limiteTexto(vazio, 18)
	local rodape = T.novo("Frame", { Size = UDim2.new(1, -12, 0, 36), Position = UDim2.new(0, 6, 1, -42), BackgroundTransparency = 1, ZIndex = 23, Parent = f })
	return { frame = f, borda = borda, titulo = t, status = status, grade = grade, vazio = vazio, rodape = rodape, cartoes = {} }
end

local meu = coluna(0, "Você oferece", T.cores.azul)
local dele = coluna(0.5, "Ele oferece", T.cores.rosa)

-- campos de moedas/gemas (os meus são editáveis, os dele só mostram)
local function campo(col, x, icone, editavel, aoMudar)
	local f = T.novo("Frame", { Size = UDim2.new(0.5, -4, 1, 0), Position = UDim2.new(x, x > 0 and 4 or 0, 0, 0), BackgroundColor3 = T.cores.escuro, ZIndex = 24, Parent = col.rodape })
	T.canto(f, 10)
	T.novo("TextLabel", { Size = UDim2.new(0, 30, 1, -6), Position = UDim2.fromOffset(6, 3), Text = icone, ZIndex = 25, Parent = f })
	local caixa
	if editavel then
		caixa = T.novo("TextBox", { Size = UDim2.new(1, -44, 1, -8), Position = UDim2.fromOffset(38, 4), Text = "0", PlaceholderText = "0", ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 25, Parent = f })
		caixa.FocusLost:Connect(function()
			local n = tonumber((caixa.Text:gsub("[^%d]", ""))) or 0
			aoMudar(n)
		end)
	else
		caixa = T.novo("TextLabel", { Size = UDim2.new(1, -44, 1, -8), Position = UDim2.fromOffset(38, 4), Text = "0", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 25, Parent = f })
	end
	T.limiteTexto(caixa, 20)
	return caixa
end
local minhasMoedas = campo(meu, 0, "🪙", true, function(n) acao("moedas", n) end)
local minhasGemas = campo(meu, 0.5, "💎", true, function(n) acao("gemas", n) end)
local delasMoedas = campo(dele, 0, "🪙", false)
local delasGemas = campo(dele, 0.5, "💎", false)

-- meus monstros (clique para colocar na troca)
local inv = T.novo("Frame", { Size = UDim2.new(0.66, -6, 0.5, -70), Position = UDim2.new(0, 0, 0.5, 6), BackgroundColor3 = T.cores.fundo2, ZIndex = 22, Parent = c })
T.canto(inv, 14)
T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 24), Position = UDim2.fromOffset(10, 4), Text = "Seus monstros (clique para oferecer)", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(220, 210, 255), ZIndex = 23, Parent = inv })
local invArea = T.novo("Frame", { Size = UDim2.new(1, -12, 1, -34), Position = UDim2.fromOffset(6, 30), BackgroundTransparency = 1, ZIndex = 22, Parent = inv })
local invGrade = T.grade(invArea, UDim2.fromOffset(84, 96), UDim2.fromOffset(6, 6))
local invCartoes = {}

-- dicas de segurança + botões
local lado = T.novo("Frame", { Size = UDim2.new(0.34, -6, 0.5, -70), Position = UDim2.new(0.66, 6, 0.5, 6), BackgroundColor3 = T.cores.fundo2, ZIndex = 22, Parent = c })
T.canto(lado, 14)
local dica = T.novo("TextLabel", { Size = UDim2.new(1, -16, 1, -12), Position = UDim2.fromOffset(8, 6), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23, Parent = lado,
	Text = "🛡️ Troca segura\n• Se alguém mudar a oferta, os dois precisam marcar Pronto de novo.\n• Depois do Pronto, o Confirmar libera em " .. Config.TROCA.CONTAGEM .. "s para dar tempo de conferir.\n• Confira o nível e o ✨ antes de confirmar!", TextColor3 = Color3.fromRGB(230, 225, 255) })
T.limiteTexto(dica, 17)

local barra = T.novo("Frame", { Size = UDim2.new(1, 0, 0, 56), Position = UDim2.new(0, 0, 1, -56), BackgroundTransparency = 1, ZIndex = 22, Parent = c })
local aviso = T.novo("TextLabel", { Size = UDim2.new(0.4, -10, 1, 0), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.cores.amarelo, ZIndex = 23, Parent = barra })
T.limiteTexto(aviso, 22)
local bCancelar = T.botao({ Size = UDim2.new(0.18, -6, 1, -4), Position = UDim2.new(0.42, 0, 0, 2), Text = "Cancelar", ZIndex = 23, Parent = barra }, T.cores.vermelho, function()
	acao("cancelar")
end)
local bPronto = T.botao({ Size = UDim2.new(0.2, -6, 1, -4), Position = UDim2.new(0.6, 0, 0, 2), Text = "Pronto", ZIndex = 23, Parent = barra }, T.cores.azul, function()
	if not estado then return end
	acao("pronto", not estado.eu.pronto)
end)
local bConfirmar = T.botao({ Size = UDim2.new(0.2, -6, 1, -4), Position = UDim2.new(0.8, 0, 0, 2), Text = "Confirmar", ZIndex = 23, Parent = barra }, T.cores.verde, function()
	if not estado or estado.fase ~= "conferindo" then return end
	acao("confirmar", estado.versao)
end)
for _, b in ipairs({ bCancelar, bPronto, bConfirmar }) do T.limiteTexto(b, 24) end

---------------------------------------------------------------------
-- CARTÕES
---------------------------------------------------------------------
local function cartao(m, aoClicar, marcado)
	local info = Monstros.info(m.id)
	local rar = Config.RARIDADES[info.raridade] or Config.RARIDADES.Comum
	local el = Config.ELEMENTOS[info.elemento] or { icone = "❔" }
	local b = T.novo("TextButton", { BackgroundTransparency = 0, BackgroundColor3 = T.cores.fundo2, Text = "", AutoButtonColor = false, ZIndex = 24 })
	T.canto(b, 10)
	T.borda(b, rar.cor, 2)
	T.gradiente(b, rar.cor:Lerp(T.cores.fundo2, 0.6), T.cores.fundo2, 90)
	T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 4), Text = el.icone, ZIndex = 25, Parent = b })
	local n = T.novo("TextLabel", { Size = UDim2.new(1, -6, 0, 30), Position = UDim2.fromOffset(3, 40), Text = (m.brilhante and "✨" or "") .. Monstros.nome(m.id, m.estagio), TextWrapped = true, ZIndex = 25, Parent = b })
	T.limiteTexto(n, 13)
	T.novo("TextLabel", { Size = UDim2.new(1, -6, 0, 16), Position = UDim2.fromOffset(3, 74), Text = "Nv. " .. m.nivel .. " " .. string.rep("★", m.estagio or 1), TextColor3 = rar.cor, ZIndex = 25, Parent = b })
	if marcado then
		b.BackgroundTransparency = 0.5
		T.novo("TextLabel", { Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, -26, 0, 2), Text = "✅", ZIndex = 26, Parent = b })
	end
	b.LayoutOrder = -(rar.ordem or 1) * 1000 - (m.nivel or 1)
	if aoClicar then
		b.Activated:Connect(function()
			T.som("botao", 0.3, 1.3)
			aoClicar()
		end)
	end
	return b
end

local function limpar(lista)
	for _, b in ipairs(lista) do b:Destroy() end
	table.clear(lista)
end

local function desenharLado(col, dados, meuLado)
	limpar(col.cartoes)
	for _, m in ipairs(dados.monstros) do
		local b = cartao(m, meuLado and function() acao("tirar", m.uid) end or nil)
		b.Parent = col.grade
		table.insert(col.cartoes, b)
	end
	col.vazio.Visible = #dados.monstros == 0
	if dados.confirmado then
		col.status.Text = "🔒 Confirmou"
		col.status.TextColor3 = T.cores.verde
		col.borda.Color = T.cores.verde
	elseif dados.pronto then
		col.status.Text = "✅ Pronto"
		col.status.TextColor3 = T.cores.verde
		col.borda.Color = T.cores.verde
	else
		col.status.Text = "✏️ Montando"
		col.status.TextColor3 = Color3.fromRGB(220, 210, 255)
		col.borda.Color = meuLado and T.cores.azul or T.cores.rosa
	end
end

local function desenharInventario()
	limpar(invCartoes)
	local p = Estado.perfil
	if not p or not estado then return end
	local ofertados = {}
	for _, m in ipairs(estado.eu.monstros) do ofertados[m.uid] = true end
	for uid, m in pairs(p.monstros) do
		local dados = { uid = uid, id = m.id, nivel = m.nivel, estagio = m.estagio, brilhante = m.brilhante }
		local b = cartao(dados, function()
			if ofertados[uid] then acao("tirar", uid) else acao("adicionar", uid) end
		end, ofertados[uid])
		b.Parent = invGrade
		table.insert(invCartoes, b)
	end
end

local fimContagem = 0
local function atualizar()
	if not estado then return end
	desenharLado(meu, estado.eu, true)
	desenharLado(dele, estado.outro, false)
	dele.titulo.Text = estado.outro.nome .. " oferece"
	if not minhasMoedas:IsFocused() then minhasMoedas.Text = Util.formatar(estado.eu.moedas) end
	if not minhasGemas:IsFocused() then minhasGemas.Text = tostring(estado.eu.gemas) end
	delasMoedas.Text = Util.formatar(estado.outro.moedas)
	delasGemas.Text = tostring(estado.outro.gemas)
	bPronto.Text = estado.eu.pronto and "Tirar pronto" or "Pronto"
	fimContagem = os.clock() + (estado.falta or 0)
	desenharInventario()
end

-- texto do aviso e botão confirmar (com contagem)
RunService.RenderStepped:Connect(function()
	if not painel.aberto or not estado then return end
	if estado.fase == "conferindo" then
		local falta = math.ceil(fimContagem - os.clock())
		if estado.eu.confirmado then
			aviso.Text = "Esperando " .. estado.outro.nome .. " confirmar..."
			bConfirmar.Text = "🔒 Confirmado"
			bConfirmar.BackgroundColor3 = T.cores.fundo3
		elseif falta > 0 then
			aviso.Text = "Confira tudo com calma!"
			bConfirmar.Text = "Confirmar (" .. falta .. ")"
			bConfirmar.BackgroundColor3 = T.cores.fundo3
		else
			aviso.Text = "Tudo certo? Confirme a troca!"
			bConfirmar.Text = "Confirmar"
			bConfirmar.BackgroundColor3 = T.cores.verde
		end
	else
		bConfirmar.Text = "Confirmar"
		bConfirmar.BackgroundColor3 = T.cores.fundo3
		if estado.eu.pronto then
			aviso.Text = "Esperando " .. estado.outro.nome .. " ficar pronto..."
		else
			aviso.Text = "Escolha o que oferecer e aperte Pronto."
		end
	end
end)

Net.get("TrocaEstado").OnClientEvent:Connect(function(novo)
	estado = novo
	if not novo then
		if painel.aberto then painel.fechar() end
		return
	end
	if not painel.aberto then painel.abrir() end
	atualizar()
end)
Estado.mudou.Event:Connect(function()
	if estado and painel.aberto then desenharInventario() end
end)
-- fechar no X = cancelar a troca
for _, b in ipairs(painel.barra:GetChildren()) do
	if b:IsA("TextButton") and b.Text == "X" then
		b.Activated:Connect(function() if estado then acao("cancelar") end end)
	end
end
-- se outro painel fechar a troca sem querer, ela volta a aparecer
painel.frame:GetPropertyChangedSignal("Visible"):Connect(function()
	if not painel.frame.Visible and estado then
		task.delay(0.3, function() if estado and not painel.aberto then painel.abrir(); atualizar() end end)
	end
end)

---------------------------------------------------------------------
-- CONVITE
---------------------------------------------------------------------
Net.get("TrocaConvite").OnClientEvent:Connect(function(de, tempo)
	if typeof(de) ~= "Instance" then return end
	local f = T.novo("Frame", { Size = UDim2.fromOffset(380, 150), Position = UDim2.new(0.5, 0, 0, 120), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = T.cores.fundo, ZIndex = 40, Parent = gui })
	T.canto(f, 16)
	T.borda(f, T.cores.verde, 4)
	T.novo("TextLabel", { Size = UDim2.new(1, -20, 0, 44), Position = UDim2.fromOffset(10, 8), Text = "🤝 " .. de.DisplayName .. " quer trocar!", ZIndex = 41, Parent = f })
	local txt = T.novo("TextLabel", { Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 52), Text = "", TextColor3 = Color3.fromRGB(220, 210, 255), ZIndex = 41, Parent = f })
	local respondeu = false
	local function responder(sim)
		if respondeu then return end
		respondeu = true
		Net.get("TrocaResponder"):FireServer(sim)
		f:Destroy()
	end
	T.botao({ Size = UDim2.new(0.5, -15, 0, 50), Position = UDim2.new(0, 10, 1, -60), Text = "Aceitar", ZIndex = 41, Parent = f }, T.cores.verde, function() responder(true) end)
	T.botao({ Size = UDim2.new(0.5, -15, 0, 50), Position = UDim2.new(0.5, 5, 1, -60), Text = "Recusar", ZIndex = 41, Parent = f }, T.cores.vermelho, function() responder(false) end)
	local esc = T.escala(f)
	esc.Scale = 0.4
	T.tween(esc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	for s = tempo or 20, 1, -1 do
		if respondeu then return end
		txt.Text = "Responda em " .. s .. "s"
		task.wait(1)
	end
	if not respondeu then
		respondeu = true
		f:Destroy()
	end
end)

return Troca
