-- Hud.lua: tela do jogo (moedas, stats, TRAIN, botões de poder, barra do chefe).
-- Compacta: tudo usa a escala de Comum.tela(), e no celular os botões fogem do analógico e do pulo.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Guardioes = require(Shared.Guardioes)
local Net = require(Shared.Net)
local C = require(script.Parent.Comum)
local Estado = require(script.Parent.Parent.Estado)

local Hud = {}
Hud.botoes = {}
Hud.abrirMenu = function(_nome) end

local player = Players.LocalPlayer
local COR = C.COR

local function pilula(pai, icone, cor, ordem)
	local f = C.novo("Frame", { BackgroundColor3 = COR.fundo, BackgroundTransparency = 0.2, Size = UDim2.fromOffset(118, 34), LayoutOrder = ordem, Parent = pai })
	C.canto(f, 17)
	C.contorno(f, cor, 2, 0.2)
	C.texto({ Text = icone, Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(4, 3), SemSombra = true, Parent = f })
	local t = C.texto({ Text = "0", Size = UDim2.new(1, -40, 0, 22), Position = UDim2.fromOffset(34, 6), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = cor, Font = C.TITULO, Parent = f })
	return t, f
end

-- o mesmo cálculo do servidor, só para mostrar "+N" na hora
local function ganhoEstimado(p)
	local g = Formulas.multRenascer(p.renasc)
	local z = Hud.zonaAtual(p)
	if z then g *= z.mult end
	if Estado.tem("Treino2x") then g *= 2 end
	if (p.pocaoAte or 0) > os.time() then g *= 2 end
	local def = p.guardiao and Guardioes.get(p.guardiao.id)
	if def then
		g *= 1 + Formulas.RARIDADE[def.raridade].treino
		if p.guardiao.radiante then g *= 1.25 end
	end
	return g
end

function Hud.zonaAtual(p, qualquerStat)
	local ch = player.Character
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	if not r or not p then return nil end
	local melhor, bloqueada
	for _, z in ipairs(Config.ZONAS_TREINO) do
		local d = Vector3.new(r.Position.X - z.pos.X, 0, r.Position.Z - z.pos.Z).Magnitude
		if d <= z.raio and (qualquerStat or z.stat == p.statSel) then
			if Formulas.poder(p.stats) >= z.poderMin then
				if not melhor or z.mult > melhor.mult then melhor = z end
			else
				bloqueada = z
			end
		end
	end
	return melhor, bloqueada
end

function Hud.criar()
	local gui = C.tela()
	local celular = C.ehCelular()

	-------------------------------------------------------------------- topo esquerdo
	local topo = C.novo("Frame", { Name = "Topo", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(380, 34), Parent = gui })
	C.novo("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = topo })
	local tMoedas = pilula(topo, "🪙", COR.ouro, 1)
	local tGemas = pilula(topo, "💎", Color3.fromRGB(120, 220, 255), 2)
	local tPoder = pilula(topo, "⚡", Color3.fromRGB(255, 120, 200), 3)

	-- cartão dos stats (toque para escolher qual treinar)
	local cartao = C.novo("Frame", { Name = "Stats", BackgroundColor3 = COR.fundo, BackgroundTransparency = 0.2, Position = UDim2.fromOffset(10, 48), Size = UDim2.fromOffset(200, 156), Parent = gui })
	C.canto(cartao, 12)
	C.contorno(cartao, COR.borda, 2, 0.4)
	local linhas = {}
	for i, s in ipairs(Config.STATS) do
		local b = C.botao({ BackgroundColor3 = COR.fundo2, BackgroundTransparency = 0.3, Position = UDim2.fromOffset(6, 6 + (i - 1) * 30), Size = UDim2.new(1, -12, 0, 27), Raio = 8 }, function()
			Net.get("EscolherStat"):FireServer(s.id)
		end)
		b.Parent = cartao
		C.texto({ Text = s.icone .. " " .. s.nome, Size = UDim2.new(0.62, 0, 0, 17), Position = UDim2.fromOffset(6, 5), TextXAlignment = Enum.TextXAlignment.Left, Parent = b })
		local v = C.texto({ Text = "0", Size = UDim2.new(0.36, -6, 0, 17), Position = UDim2.new(0.62, 0, 0, 5), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = s.cor, Font = C.TITULO, Parent = b })
		local contorno = C.novo("UIStroke", { Color = s.cor, Thickness = 2, Transparency = 1, Parent = b })
		linhas[s.id] = { valor = v, contorno = contorno, botao = b }
	end
	local tZona = C.texto({ Text = "", Size = UDim2.new(1, -12, 0, 15), Position = UDim2.fromOffset(6, 128), TextColor3 = COR.ouro, Parent = cartao })
	local tPocao = C.texto({ Text = "", Size = UDim2.new(1, -12, 0, 12), Position = UDim2.fromOffset(6, 143), TextColor3 = Color3.fromRGB(150, 255, 180), Parent = cartao })
	cartao.Size = UDim2.fromOffset(200, 160)

	-------------------------------------------------------------------- menus (direita)
	local menu = C.novo("Frame", { Name = "Menu", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.42, 0), Size = UDim2.fromOffset(62, 330), Parent = gui })
	C.novo("UIListLayout", { Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = menu })
	local itens = {
		{ "Guardioes", "🔮", "Guardian", Color3.fromRGB(190, 110, 255) },
		{ "Loja", "🛒", "Shop", Color3.fromRGB(255, 190, 70) },
		{ "Passes", "👑", "Passes", Color3.fromRGB(255, 120, 170) },
		{ "Renascer", "♻️", "Rebirth", Color3.fromRGB(110, 230, 150) },
		{ "Codigos", "🎟️", "Codes", Color3.fromRGB(120, 200, 255) },
	}
	for i, it in ipairs(itens) do
		local b = C.botao({ Name = it[1], BackgroundColor3 = COR.fundo, BackgroundTransparency = 0.15, Size = UDim2.fromOffset(60, 56), LayoutOrder = i }, function()
			Hud.abrirMenu(it[1])
		end)
		b.Parent = menu
		C.contorno(b, it[4], 2, 0.15)
		C.texto({ Text = it[2], Size = UDim2.fromOffset(30, 30), Position = UDim2.new(0.5, -15, 0, 4), SemSombra = true, Parent = b })
		C.texto({ Text = it[3], Size = UDim2.new(1, -4, 0, 14), Position = UDim2.new(0, 2, 1, -18), TextColor3 = it[4], Parent = b })
		if it[1] == "Guardioes" then
			local bolinha = C.novo("Frame", { Name = "Alerta", BackgroundColor3 = COR.vermelho, Size = UDim2.fromOffset(18, 18), Position = UDim2.new(1, -14, 0, -4), Visible = false, Parent = b })
			C.canto(bolinha, 9)
			C.texto({ Name = "N", Text = "1", Parent = bolinha })
			Hud.alertaFragmento = bolinha
		end
	end

	-------------------------------------------------------------------- TRAIN (embaixo, no meio)
	local baixoY = celular and -14 or -18
	local treino = C.botao({ Name = "Treinar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, baixoY), Size = UDim2.fromOffset(190, 58), BackgroundColor3 = Color3.fromRGB(255, 90, 80), Raio = 16 })
	treino.Parent = gui
	C.contorno(treino, Color3.new(1, 1, 1), 2.5, 0.2)
	local gradTreino = C.novo("UIGradient", { Rotation = 90, Parent = treino })
	local tTreino = C.texto({ Text = "👊 TRAIN", Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(8, 6), Font = C.TITULO, Parent = treino })
	local tGanho = C.texto({ Text = "+1 Strength", Size = UDim2.new(1, -16, 0, 16), Position = UDim2.fromOffset(8, 36), TextColor3 = Color3.fromRGB(255, 240, 200), Parent = treino })
	local auto = C.botao({ Name = "Auto", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, 100, 1, baixoY - 8), Size = UDim2.fromOffset(62, 30), BackgroundColor3 = COR.fundo, Raio = 10 })
	auto.Parent = gui
	C.contorno(auto, COR.cinza, 2, 0.2)
	local tAuto = C.texto({ Text = "AUTO", Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), Font = C.TITULO, Parent = auto })
	Hud.autoLigado = false

	local function numeroVoando(txt, cor)
		local t = C.texto({ Text = txt, TextColor3 = cor, Font = C.TITULO, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(140, 26), Position = UDim2.new(0.5, math.random(-60, 60), 1, baixoY - 70), ZIndex = 20, Parent = gui })
		TweenService:Create(t, TweenInfo.new(0.8, Enum.EasingStyle.Quad), { Position = t.Position - UDim2.fromOffset(0, 60), TextTransparency = 1 }):Play()
		task.delay(0.85, function()
			t:Destroy()
		end)
	end

	function Hud.treinar()
		local p = Estado.perfil
		if not p then return end
		Net.get("Treinar"):FireServer()
		local s
		for _, x in ipairs(Config.STATS) do
			if x.id == p.statSel then s = x end
		end
		numeroVoando("+" .. Formulas.curto(math.max(1, ganhoEstimado(p))) .. " " .. (s and s.icone or ""), s and s.cor or COR.texto)
	end
	treino.Activated:Connect(Hud.treinar)
	auto.Activated:Connect(function()
		if not Estado.tem("AutoTreino") then
			C.aviso("Auto Train is a Game Pass! 🤖", COR.ouro)
			Hud.abrirMenu("Passes")
			return
		end
		Hud.autoLigado = not Hud.autoLigado
	end)
	task.spawn(function()
		while true do
			task.wait(Config.AUTO_TREINO_INTERVALO)
			if Hud.autoLigado and Estado.tem("AutoTreino") then Hud.treinar() end
		end
	end)

	-------------------------------------------------------------------- poderes (embaixo, direita)
	-- no celular sobe para não ficar em cima do botão de pulo do Roblox
	local cluster = C.novo("Frame", { Name = "Poderes", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, celular and -14 or -16, 1, celular and -150 or -16), Size = UDim2.fromOffset(250, 210), Parent = gui })
	local function botaoPoder(slot, tecla, pos, tam, cor)
		local b = C.botao({ Name = slot, BackgroundColor3 = COR.fundo, BackgroundTransparency = 0.1, Position = pos, Size = UDim2.fromOffset(tam, tam), Raio = tam / 2 })
		b.Parent = cluster
		C.contorno(b, cor, 2.5, 0.05)
		local nome = C.texto({ Name = "Nome", Text = "", Size = UDim2.new(1, -10, 0, tam * 0.22), Position = UDim2.new(0, 5, 0.5, -tam * 0.11), Font = C.TITULO, TextColor3 = Color3.new(1, 1, 1), ZIndex = 3, Parent = b })
		local sombra = C.novo("Frame", { Name = "Recarga", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ZIndex = 4, Parent = b })
		C.canto(sombra, tam / 2)
		local seg = C.texto({ Name = "Seg", Text = "", Size = UDim2.fromScale(0.6, 0.35), Position = UDim2.fromScale(0.2, 0.32), Font = C.TITULO, ZIndex = 5, Parent = b })
		if not celular then
			local k = C.novo("Frame", { BackgroundColor3 = cor, Size = UDim2.fromOffset(20, 20), Position = UDim2.new(0.5, -10, 0, -8), ZIndex = 6, Parent = b })
			C.canto(k, 6)
			C.texto({ Text = tecla, TextColor3 = Color3.new(0, 0, 0), ZIndex = 7, SemSombra = true, Parent = k })
		end
		Hud.botoes[slot] = { botao = b, nome = nome, sombra = sombra, seg = seg, fim = 0, total = 1 }
		return b
	end
	botaoPoder("Soco", "🖱", UDim2.fromOffset(150, 106), 96, Color3.fromRGB(255, 90, 80))
	botaoPoder("Z", "Z", UDim2.fromOffset(78, 136), 66, Color3.fromRGB(255, 160, 80))
	botaoPoder("E", "E", UDim2.fromOffset(88, 62), 66, Color3.fromRGB(110, 190, 255))
	botaoPoder("R", "R", UDim2.fromOffset(158, 30), 66, Color3.fromRGB(150, 255, 160))
	botaoPoder("F", "F", UDim2.fromOffset(16, 70), 60, COR.ouro)
	botaoPoder("Q", "Q", UDim2.fromOffset(196, 0), 48, Color3.fromRGB(200, 130, 255))
	Hud.botoes.Soco.nome.Text = "PUNCH"
	Hud.botoes.Z.nome.Text = "BARRAGE"
	Hud.botoes.Q.nome.Text = "SUMMON"
	-- energia do ULTIMATE
	local fBotao = Hud.botoes.F.botao
	local energia = C.novo("Frame", { Name = "Energia", BackgroundColor3 = COR.ouro, BackgroundTransparency = 0.45, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ZIndex = 2, Parent = fBotao })
	C.canto(energia, 30)
	local tGuard = C.texto({ Name = "NomeGuardiao", Text = "", AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(240, 18), Position = UDim2.new(1, 0, 0, -6), TextXAlignment = Enum.TextXAlignment.Right, Font = C.TITULO, Parent = cluster })

	function Hud.recarga(slot, seg)
		local b = Hud.botoes[slot]
		if not b then return end
		b.fim = os.clock() + seg
		b.total = math.max(seg, 0.01)
	end

	-------------------------------------------------------------------- topo central: chefe e zona
	local barraChefe = C.novo("Frame", { Name = "Chefe", BackgroundColor3 = COR.fundo, BackgroundTransparency = 0.15, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(420, 44), Visible = false, Parent = gui })
	C.canto(barraChefe, 10)
	C.contorno(barraChefe, COR.vermelho, 2)
	local tChefe = C.texto({ Text = "", Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 3), Font = C.TITULO, TextColor3 = Color3.fromRGB(255, 160, 160), Parent = barraChefe })
	local fundoVida = C.novo("Frame", { BackgroundColor3 = Color3.fromRGB(40, 20, 30), Size = UDim2.new(1, -16, 0, 14), Position = UDim2.fromOffset(8, 24), Parent = barraChefe })
	C.canto(fundoVida, 7)
	local vida = C.novo("Frame", { BackgroundColor3 = COR.vermelho, Size = UDim2.fromScale(1, 1), Parent = fundoVida })
	C.canto(vida, 7)
	C.gradiente(vida, Color3.fromRGB(255, 120, 120), Color3.fromRGB(200, 30, 60))
	local tVida = C.texto({ Text = "", ZIndex = 3, Parent = fundoVida })

	local faixa = C.texto({ Name = "Faixa", Text = "", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 58), Size = UDim2.fromOffset(420, 26), Font = C.TITULO, Parent = gui })

	-------------------------------------------------------------------- atualizar
	local function atualizar(p)
		tMoedas.Text = Formulas.curto(p.moedas)
		tGemas.Text = Formulas.curto(p.gemas)
		tPoder.Text = Formulas.curto(Formulas.poder(p.stats))
		for _, s in ipairs(Config.STATS) do
			local l = linhas[s.id]
			l.valor.Text = Formulas.curto(p.stats[s.id] or 0)
			l.contorno.Transparency = (p.statSel == s.id) and 0 or 1
			l.botao.BackgroundTransparency = (p.statSel == s.id) and 0.05 or 0.35
		end
		local s
		for _, x in ipairs(Config.STATS) do
			if x.id == p.statSel then s = x end
		end
		if s then
			tTreino.Text = s.icone .. " TRAIN"
			treino.BackgroundColor3 = s.cor
			gradTreino.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170))
		end
		local def = p.guardiao and Guardioes.get(p.guardiao.id)
		if def then
			local r = Formulas.RARIDADE[def.raridade]
			tGuard.Text = (p.guardiao.radiante and "✨ Radiant " or "") .. def.nome .. "  •  " .. r.nome
			tGuard.TextColor3 = p.guardiao.radiante and COR.ouro or r.cor
			Hud.botoes.E.nome.Text = def.E.nome
			Hud.botoes.R.nome.Text = def.R.nome
			Hud.botoes.F.nome.Text = def.F.nome
		else
			tGuard.Text = "No guardian yet"
			tGuard.TextColor3 = COR.cinza
			Hud.botoes.E.nome.Text = "-"
			Hud.botoes.R.nome.Text = "-"
			Hud.botoes.F.nome.Text = "ULT"
		end
		local nFrag = (p.fragmentos or 0) + (p.fragmentosSorte or 0)
		if Hud.alertaFragmento then
			Hud.alertaFragmento.Visible = nFrag > 0
			Hud.alertaFragmento.N.Text = tostring(math.min(nFrag, 99))
		end
	end
	Estado.aoMudar(atualizar)

	local acum = 0
	RunService.RenderStepped:Connect(function(dt)
		local agora = os.clock()
		for _, b in pairs(Hud.botoes) do
			local resta = b.fim - agora
			if resta > 0 then
				b.sombra.Size = UDim2.fromScale(1, resta / b.total)
				b.seg.Text = resta >= 1 and tostring(math.ceil(resta)) or string.format("%.1f", resta)
			elseif b.seg.Text ~= "" then
				b.sombra.Size = UDim2.fromScale(1, 0)
				b.seg.Text = ""
			end
		end
		local en = player:GetAttribute("Energia") or 0
		energia.Size = UDim2.fromScale(1, en / 100)
		Hud.botoes.F.botao.BackgroundColor3 = en >= 100 and Color3.fromRGB(120, 80, 10) or COR.fundo
		local inv = player:GetAttribute("Invocado")
		Hud.botoes.Q.nome.Text = inv and "HIDE" or "SUMMON"
		tAuto.Text = Hud.autoLigado and "AUTO ✓" or (Estado.tem("AutoTreino") and "AUTO" or "AUTO 🔒")
		auto.BackgroundColor3 = Hud.autoLigado and COR.verde or COR.fundo

		acum += dt
		if acum < 0.25 then return end
		acum = 0
		local p = Estado.perfil
		if p then
			tGanho.Text = "+" .. Formulas.curto(math.max(1, ganhoEstimado(p))) .. " per click"
			local z, bloq = Hud.zonaAtual(p)
			local zQualquer = Hud.zonaAtual(p, true)
			if z then
				tZona.Text = "🔥 " .. z.nome .. " x" .. z.mult .. "!"
			elseif bloq then
				tZona.Text = "🔒 Needs " .. Formulas.curto(bloq.poderMin) .. " Power"
			elseif zQualquer then
				tZona.Text = "Pick " .. zQualquer.stat .. " to use this zone"
				for _, x in ipairs(Config.STATS) do
					if x.id == zQualquer.stat then tZona.Text = "Pick " .. x.nome .. " here!" end
				end
			else
				tZona.Text = ""
			end
			local resta = (p.pocaoAte or 0) - os.time()
			tPocao.Text = resta > 0 and string.format("🧪 2x training %d:%02d", resta // 60, resta % 60) or ""
		end
		-- faixa do PvP
		local ch = player.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart")
		if r then
			local pv = Config.PVP
			local d = Vector3.new(r.Position.X - pv.centro.X, 0, r.Position.Z - pv.centro.Z).Magnitude
			if d <= pv.raio then
				faixa.Text = "⚔️ PVP ZONE - players can hit you!"
				faixa.TextColor3 = COR.vermelho
			else
				faixa.Text = ""
			end
		end
		-- barra do chefe mais perto
		local inimigos = Workspace:FindFirstChild("Inimigos")
		local melhor, md = nil, 70
		if inimigos and r then
			for _, m in ipairs(inimigos:GetChildren()) do
				if m:GetAttribute("Chefe") and m.PrimaryPart then
					local d = (m.PrimaryPart.Position - r.Position).Magnitude
					if d < md then melhor, md = m, d end
				end
			end
		end
		local h = melhor and melhor:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 then
			barraChefe.Visible = true
			tChefe.Text = "👹 " .. melhor.Name .. "  (rec. " .. Formulas.curto(melhor:GetAttribute("PoderRecomendado") or 0) .. " Power)"
			vida.Size = UDim2.fromScale(math.clamp(h.Health / h.MaxHealth, 0, 1), 1)
			tVida.Text = Formulas.curto(h.Health) .. " / " .. Formulas.curto(h.MaxHealth)
			faixa.Position = UDim2.new(0.5, 0, 0, 58)
		else
			barraChefe.Visible = false
		end
	end)
end

return Hud
