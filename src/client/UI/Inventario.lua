-- Inventario.lua — painel "Monstros" (equipe, líder, soltar) e painel "Coleção"
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Net = require(Shared.Net)
local Monstros = require(Shared.MonstrosAdapter)
local BonusEquipe = require(Shared.BonusEquipe)
local T = require(script.Parent.Tema)
local Hud = require(script.Parent.Hud)
local Estado = require(script.Parent.Parent.Estado)

local Inv = {}
local gui = Hud.gui

---------------------------------------------------------------------
-- PAINEL MONSTROS
---------------------------------------------------------------------
local painel = T.painel(gui, "🐾 My Monsters", UDim2.fromScale(0.72, 0.78), T.cores.rosa)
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
local detNome = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 30), Position = UDim2.new(0, 8, 0.42, 14), Text = "Pick a monster", ZIndex = 23, Parent = det })
local detInfo = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 22), Position = UDim2.new(0, 8, 0.42, 46), Text = "", TextColor3 = Color3.fromRGB(220, 210, 255), ZIndex = 23, Parent = det })
local detStats = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 56), Position = UDim2.new(0, 8, 0.42, 70), Text = "", TextWrapped = true, TextColor3 = Color3.fromRGB(255, 240, 200), ZIndex = 23, Parent = det })
local botoes = T.novo("Frame", { Size = UDim2.new(1, -16, 0, 96), Position = UDim2.new(0, 8, 1, -104), BackgroundTransparency = 1, ZIndex = 23, Parent = det })
local selecionado

local function invocar(nome, ...)
	local ok, r = pcall(function(...) return Net.get(nome):InvokeServer(...) end, ...)
	return ok and r
end

local bEquipar = T.botao({ Size = UDim2.new(0.5, -4, 0, 44), Text = "Equip", ZIndex = 24, Parent = botoes }, T.cores.verde, function()
	local p = Estado.perfil
	if not selecionado or not p then return end
	invocar("Equipar", selecionado, not table.find(p.equipe, selecionado))
end)
local bLider = T.botao({ Size = UDim2.new(0.5, -4, 0, 44), Position = UDim2.new(0.5, 4, 0, 0), Text = "⭐ Leader", ZIndex = 24, Parent = botoes }, T.cores.amarelo, function()
	if selecionado then invocar("DefinirLider", selecionado) end
end)
local confirmando = false
local bSoltar
bSoltar = T.botao({ Size = UDim2.new(0.5, -4, 0, 44), Position = UDim2.new(0.5, 4, 0, 52), Text = "Release (sell)", ZIndex = 24, Parent = botoes }, T.cores.vermelho, function()
	if not selecionado then return end
	if not confirmando then
		confirmando = true
		bSoltar.Text = "Sure? Click again"
		task.delay(3, function() confirmando = false; bSoltar.Text = "Release (sell)" end)
		return
	end
	confirmando = false
	bSoltar.Text = "Release (sell)"
	if invocar("Soltar", selecionado) then selecionado = nil end
end)

---------------------------------------------------------------------
-- FUSÃO (o servidor confere tudo: Equipe.lua, remote "Fundir")
---------------------------------------------------------------------
local F = Config.FUSAO
-- mesmas regras do servidor: mesma espécie, fora da equipe, não é o líder, não é brilhante
local function copias(p, uid)
	local alvo = p.monstros[uid]
	local n = 0
	for u, m in pairs(p.monstros) do
		if u ~= uid and m.id == alvo.id and not m.brilhante and not table.find(p.equipe, u) and u ~= p.lider then n += 1 end
	end
	return n
end
local function precoFusao(m)
	return math.floor(m.nivel * F.PRECO_POR_NIVEL * ((tonumber(m.estrelas) or 0) + 1))
end
local N = require(script.Parent.Notificacoes)
local bFundir
bFundir = T.botao({ Size = UDim2.new(0.5, -4, 0, 44), Position = UDim2.fromOffset(0, 52), Text = "🧬 Fuse", ZIndex = 24, Parent = botoes }, T.cores.roxo, function()
	local p = Estado.perfil
	if not selecionado or not p or not p.monstros[selecionado] then return end
	local m = p.monstros[selecionado]
	if (tonumber(m.estrelas) or 0) >= F.ESTRELAS_MAX then
		N.mostrar("This monster already has the max fusion level!", "erro", 3)
		return
	end
	local tem = copias(p, selecionado)
	if tem < F.COPIAS then
		N.mostrar(("🧬 Fusion: you need %d copies of %s that are NOT on your team (you have %d). Catch more!"):format(F.COPIAS, Monstros.nome(m.id, 1), tem), "info", 5)
		return
	end
	local r = invocar("Fundir", selecionado)
	if r and r.ok then
		T.som("sucesso", 0.7, 0.9)
		local sub = ("Lv. %d → Lv. %d   ·   Fusion +%d"):format(r.nivelAntes, r.nivel, r.estrelas)
		N.titulo("🧬 FUSION!", sub, T.cores.roxo, 3)
		if r.brilhante then
			task.delay(1.2, function() N.titulo("✨ IT BECAME SHINY! ✨", "Lucky fusion!", T.cores.amarelo, 3) end)
		end
		-- clarão roxo no retrato do monstro
		local flash = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.cores.roxo, BackgroundTransparency = 0.1, ZIndex = 30, Parent = vpHolder })
		T.canto(flash, 12)
		T.tween(flash, 0.8, { BackgroundTransparency = 1 })
		task.delay(0.9, function() flash:Destroy() end)
	end
end)
local function atualizarFundir(p, uid)
	local m = p and uid and p.monstros[uid]
	if not m then bFundir.Text = "🧬 Fuse" return end
	if (tonumber(m.estrelas) or 0) >= F.ESTRELAS_MAX then
		bFundir.Text = "🧬 MAX"
		return
	end
	local tem = math.min(copias(p, uid), F.COPIAS)
	if tem < F.COPIAS then
		bFundir.Text = ("🧬 Fuse (%d/%d)"):format(tem, F.COPIAS)
	else
		bFundir.Text = "🧬 Fuse " .. Util.formatar(precoFusao(m)) .. "🪙"
	end
end

local function mostrarDetalhe(uid)
	local p = Estado.perfil
	local m = p and p.monstros[uid]
	if not m then
		detNome.Text = "Pick a monster"
		detInfo.Text, detStats.Text = "", ""
		atualizarFundir(nil, nil)
		vp.definir(nil)
		return
	end
	local info = Monstros.info(m.id)
	local rar = Config.RARIDADES[info.raridade]
	local el = Config.ELEMENTOS[info.elemento]
	detNome.Text = (m.brilhante and "✨ " or "") .. (m.apelido or Monstros.nome(m.id, m.estagio))
	detNome.TextColor3 = m.brilhante and T.cores.amarelo or T.cores.branco
	detInfo.Text = ("%s %s · %s · Lv. %d · %s"):format(el.icone, el.nome or info.elemento, rar.nome, m.nivel, string.rep("★", m.estagio))
	local s = Monstros.stats(m.id, m.nivel, m.estagio)
	detStats.Text = ("❤️ %s   ⚔️ %s   🛡️ %s   💨 %s"):format(Util.formatar(s.vida), Util.formatar(s.ataque), Util.formatar(s.defesa), Util.formatar(s.velocidade))
	local est = tonumber(m.estrelas) or 0
	if est > 0 then
		detStats.Text ..= ("\n🧬 Fusion +%d: +%d%% click coins as leader"):format(est, math.floor(est * F.BONUS_ESTRELA * 100 + 0.5))
	elseif p.lider ~= uid then
		local pct = (BonusEquipe.POR_RARIDADE[info.raridade] or 0.02) * (m.brilhante and BonusEquipe.MULT_BRILHANTE or 1)
		detStats.Text ..= ("\n🐾 On your team: +%d%% click coins"):format(math.floor(pct * 100 + 0.5))
	end
	atualizarFundir(p, uid)
	detBorda.Color = rar.cor
	bEquipar.Text = table.find(p.equipe, uid) and "Unequip" or "Equip"
	bLider.Text = (p.lider == uid) and "⭐ Is the leader" or "⭐ Leader"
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
	T.novo("TextLabel", { Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 96), Text = "Lv. " .. m.nivel .. " " .. string.rep("★", m.estagio), TextColor3 = rar.cor, ZIndex = 24, Parent = b })
	local est = tonumber(m.estrelas) or 0
	if est > 0 then
		local selo = T.novo("TextLabel", { Size = UDim2.fromOffset(34, 22), Position = UDim2.new(1, -38, 0, 4), Text = "+" .. est, BackgroundTransparency = 0, BackgroundColor3 = T.cores.roxo, ZIndex = 25, Parent = b })
		T.canto(selo, 8)
	end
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
	topoInfo.Text = ("Monsters: %d/%d   ·   Team: %d/%d   ·   ⭐ = leader   ·   %s"):format(n, Config.INVENTARIO_MAX, #p.equipe, maxEquipe, BonusEquipe.texto(p, Monstros.info))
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
		for uid, m in pairs(p.monstros) do assinatura ..= uid .. m.nivel .. m.estagio .. (m.apelido or "") .. tostring(m.estrelas) .. tostring(m.brilhante) end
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
local col = T.painel(gui, "📖 Monster Collection", UDim2.fromScale(0.7, 0.75), T.cores.laranja)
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
	colTopo.Text = ("You've found %d of %d monsters! Catch monsters or hatch eggs to complete it."):format(tem, total)
end)

return Inv
