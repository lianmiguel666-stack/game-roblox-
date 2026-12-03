-- Inventario.lua — painel "Monstros" (equipe, líder, soltar) e painel "Coleção"
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Net = require(Shared.Net)
local Monstros = require(Shared.MonstrosAdapter)
local T = require(script.Parent.Tema)
local Hud = require(script.Parent.Hud)
local Estado = require(script.Parent.Parent.Estado)

local Inv = {}
local gui = Hud.gui

---------------------------------------------------------------------
-- PAINEL MONSTROS
---------------------------------------------------------------------
local painel = T.painel(gui, "🐾 Meus Monstros", UDim2.fromScale(0.72, 0.78), T.cores.rosa)
T.paineis.Inventario = painel
local c = painel.conteudo

local topoInfo = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 26), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22, Parent = c })
local area = T.novo("Frame", { Size = UDim2.new(0.6, -6, 1, -32), Position = UDim2.fromOffset(0, 32), BackgroundTransparency = 1, ZIndex = 22, Parent = c })
local grade = T.grade(area, UDim2.fromOffset(112, 128))

-- detalhe à direita
local det = T.novo("Frame", { Size = UDim2.new(0.4, -6, 1, -32), Position = UDim2.new(0.6, 6, 0, 32), BackgroundColor3 = T.cores.fundo3, ZIndex = 22, Parent = c })
T.canto(det, 14)
local detBorda = T.borda(det, T.cores.roxo, 3)
local vpHolder = T.novo("Frame", { Size = UDim2.new(1, -16, 0.42, 0), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = T.cores.escuro, ZIndex = 23, Parent = det })
T.canto(vpHolder, 12)
local vp = T.viewport(vpHolder, nil, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 24 })
local detNome = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 30), Position = UDim2.new(0, 8, 0.42, 14), Text = "Escolha um monstro", ZIndex = 23, Parent = det })
local detInfo = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 22), Position = UDim2.new(0, 8, 0.42, 46), Text = "", TextColor3 = Color3.fromRGB(220, 210, 255), ZIndex = 23, Parent = det })
local detStats = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 44), Position = UDim2.new(0, 8, 0.42, 70), Text = "", TextWrapped = true, TextColor3 = Color3.fromRGB(255, 240, 200), ZIndex = 23, Parent = det })
local botoes = T.novo("Frame", { Size = UDim2.new(1, -16, 0, 96), Position = UDim2.new(0, 8, 1, -104), BackgroundTransparency = 1, ZIndex = 23, Parent = det })
local selecionado

local function invocar(nome, ...)
	local ok, r = pcall(function(...) return Net.get(nome):InvokeServer(...) end, ...)
	return ok and r
end

local bEquipar = T.botao({ Size = UDim2.new(0.5, -4, 0, 44), Text = "Equipar", ZIndex = 24, Parent = botoes }, T.cores.verde, function()
	local p = Estado.perfil
	if not selecionado or not p then return end
	invocar("Equipar", selecionado, not table.find(p.equipe, selecionado))
end)
local bLider = T.botao({ Size = UDim2.new(0.5, -4, 0, 44), Position = UDim2.new(0.5, 4, 0, 0), Text = "⭐ Líder", ZIndex = 24, Parent = botoes }, T.cores.amarelo, function()
	if selecionado then invocar("DefinirLider", selecionado) end
end)
local confirmando = false
local bSoltar
bSoltar = T.botao({ Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 52), Text = "Soltar (vender)", ZIndex = 24, Parent = botoes }, T.cores.vermelho, function()
	if not selecionado then return end
	if not confirmando then
		confirmando = true
		bSoltar.Text = "Tem certeza? Clique de novo"
		task.delay(3, function() confirmando = false; bSoltar.Text = "Soltar (vender)" end)
		return
	end
	confirmando = false
	bSoltar.Text = "Soltar (vender)"
	if invocar("Soltar", selecionado) then selecionado = nil end
end)

local function mostrarDetalhe(uid)
	local p = Estado.perfil
	local m = p and p.monstros[uid]
	if not m then
		detNome.Text = "Escolha um monstro"
		detInfo.Text, detStats.Text = "", ""
		vp.definir(nil)
		return
	end
	local info = Monstros.info(m.id)
	local rar = Config.RARIDADES[info.raridade]
	local el = Config.ELEMENTOS[info.elemento]
	detNome.Text = (m.brilhante and "✨ " or "") .. (m.apelido or Monstros.nome(m.id, m.estagio))
	detNome.TextColor3 = m.brilhante and T.cores.amarelo or T.cores.branco
	detInfo.Text = ("%s %s · %s · Nv. %d · %s"):format(el.icone, info.elemento, rar.nome, m.nivel, string.rep("★", m.estagio))
	local s = Monstros.stats(m.id, m.nivel, m.estagio)
	detStats.Text = ("❤️ %s   ⚔️ %s   🛡️ %s   💨 %s"):format(Util.formatar(s.vida), Util.formatar(s.ataque), Util.formatar(s.defesa), Util.formatar(s.velocidade))
	detBorda.Color = rar.cor
	bEquipar.Text = table.find(p.equipe, uid) and "Desequipar" or "Equipar"
	bLider.Text = (p.lider == uid) and "⭐ É o líder" or "⭐ Líder"
	local ok, modelo = pcall(Monstros.construir, m.id, m.estagio, CFrame.new(), { brilhante = m.brilhante })
	vp.definir(ok and modelo or nil)
end

RunService.RenderStepped:Connect(function(dt)
	if painel.aberto then vp.girar(dt) end
end)

local cartoes = {}
local function cartao(uid, m, p)
	local info = Monstros.info(m.id)
	local rar = Config.RARIDADES[info.raridade]
	local el = Config.ELEMENTOS[info.elemento]
	local naEquipe = table.find(p.equipe, uid)
	local b = T.novo("TextButton", { BackgroundTransparency = 0, BackgroundColor3 = T.cores.fundo2, Text = "", AutoButtonColor = false, ZIndex = 23 })
	T.canto(b, 12)
	T.borda(b, rar.cor, naEquipe and 4 or 2)
	T.gradiente(b, rar.cor:Lerp(T.cores.fundo2, 0.65), T.cores.fundo2, 90)
	T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 8), Text = el.icone, ZIndex = 24, Parent = b })
	local n = T.novo("TextLabel", { Size = UDim2.new(1, -8, 0, 34), Position = UDim2.fromOffset(4, 58), Text = (m.brilhante and "✨" or "") .. (m.apelido or Monstros.nome(m.id, m.estagio)), TextWrapped = true, ZIndex = 24, Parent = b })
	T.limiteTexto(n, 16)
	T.novo("TextLabel", { Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 96), Text = "Nv. " .. m.nivel .. " " .. string.rep("★", m.estagio), TextColor3 = rar.cor, ZIndex = 24, Parent = b })
	if p.lider == uid then
		T.novo("TextLabel", { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(4, 4), Text = "⭐", ZIndex = 25, Parent = b })
	elseif naEquipe then
		T.novo("TextLabel", { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(4, 4), Text = "✅", ZIndex = 25, Parent = b })
	end
	local esc = T.escala(b)
	b.MouseEnter:Connect(function() T.tween(esc, 0.1, { Scale = 1.05 }) end)
	b.MouseLeave:Connect(function() T.tween(esc, 0.1, { Scale = 1 }) end)
	b.Activated:Connect(function()
		selecionado = uid
		T.som("botao", 0.3, 1.4)
		mostrarDetalhe(uid)
	end)
	-- ordem: líder, equipe, raridade, nível
	local ordem = (p.lider == uid and 0 or (naEquipe and 1 or 2)) * 1e6 - rar.ordem * 1e4 - m.nivel
	b.LayoutOrder = ordem
	return b
end

local function recarregar()
	local p = Estado.perfil
	if not p then return end
	for _, b in ipairs(cartoes) do b:Destroy() end
	table.clear(cartoes)
	local n = 0
	for uid, m in pairs(p.monstros) do
		n += 1
		local b = cartao(uid, m, p)
		b.Parent = grade
		table.insert(cartoes, b)
	end
	local maxEquipe = (game.Players.LocalPlayer:GetAttribute("Passe_EquipeExtra") and Config.EQUIPE_MAX_PASSE or Config.EQUIPE_MAX)
	topoInfo.Text = ("Monstros: %d/%d   ·   Equipe: %d/%d   ·   ⭐ = líder (ganha mais XP e dá poder ao clique)"):format(n, Config.INVENTARIO_MAX, #p.equipe, maxEquipe)
	if selecionado and not p.monstros[selecionado] then selecionado = nil end
	mostrarDetalhe(selecionado or p.lider)
	selecionado = selecionado or p.lider
end

painel.aoAbrir.Event:Connect(recarregar)
Estado.mudou.Event:Connect(function()
	if painel.aberto then
		-- evita recriar a grade a cada clique de treino: só se mudou a lista
		local p = Estado.perfil
		local assinatura = ""
		for uid, m in pairs(p.monstros) do assinatura ..= uid .. m.nivel .. m.estagio .. (m.apelido or "") end
		assinatura ..= table.concat(p.equipe, ",") .. tostring(p.lider)
		if assinatura ~= Inv._assinatura then
			Inv._assinatura = assinatura
			recarregar()
		end
	end
end)

---------------------------------------------------------------------
-- PAINEL COLEÇÃO (monstrodex)
---------------------------------------------------------------------
local col = T.painel(gui, "📖 Coleção de Monstros", UDim2.fromScale(0.7, 0.75), T.cores.laranja)
T.paineis.Colecao = col
local colTopo = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 26), Text = "", ZIndex = 22, Parent = col.conteudo })
local colArea = T.novo("Frame", { Size = UDim2.new(1, 0, 1, -32), Position = UDim2.fromOffset(0, 32), BackgroundTransparency = 1, ZIndex = 22, Parent = col.conteudo })
local colGrade = T.grade(colArea, UDim2.fromOffset(120, 120))
local colCartoes = {}

col.aoAbrir.Event:Connect(function()
	local p = Estado.perfil
	if not p then return end
	for _, b in ipairs(colCartoes) do b:Destroy() end
	table.clear(colCartoes)
	local tem, total = 0, 0
	for i, id in ipairs(Monstros.lista()) do
		total += 1
		local info = Monstros.info(id)
		local rar = Config.RARIDADES[info.raridade]
		local visto = p.colecao[id]
		if visto then tem += 1 end
		local f = T.novo("Frame", { BackgroundColor3 = visto and T.cores.fundo2 or T.cores.escuro, LayoutOrder = i, ZIndex = 23, Parent = colGrade })
		T.canto(f, 12)
		T.borda(f, visto and rar.cor or Color3.fromRGB(70, 70, 80), 2)
		T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromOffset(0, 8), Text = visto and Config.ELEMENTOS[info.elemento].icone or "❓", ZIndex = 24, Parent = f })
		local n = T.novo("TextLabel", { Size = UDim2.new(1, -8, 0, 30), Position = UDim2.fromOffset(4, 60), Text = visto and info.nome or "???", TextWrapped = true, ZIndex = 24, Parent = f })
		T.limiteTexto(n, 16)
		local ilhaNome = (require(Shared.Ilhas).porId[info.area] or {}).nome or info.area
		T.novo("TextLabel", { Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(4, 94), Text = rar.nome .. " · " .. ilhaNome, TextColor3 = rar.cor, ZIndex = 24, Parent = f })
		table.insert(colCartoes, f)
	end
	colTopo.Text = ("Você já encontrou %d de %d monstros! Capture ou choque ovos para completar."):format(tem, total)
end)

return Inv
