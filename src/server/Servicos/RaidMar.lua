-- RaidMar.lua — chefes gigantes que sobem do meio do mar de tempos em tempos (raid).
-- Polvo Tsunami, Baleia Ginórmica, Serpente do Oceano e Megalodonte (Shared.Monstros.ChefesMar).
--
-- Como funciona:
--   * A cada INTERVALO segundos (se tiver gente no servidor) um chefe sobe num ponto do mar
--     longe das ilhas. Todo mundo recebe um aviso.
--   * Os jogadores chegam de barco, voando ou nadando e CLICAM no chefe (ClickDetector).
--     Cada clique tira o poder do monstro líder (e conta como clique normal: dá moedas e XP).
--   * O chefe solta ataques de área com aviso: tsunami (anel que empurra), chuva de jatos
--     e rodamoinho (puxa para perto). Com menos vida ele fica mais bravo e mais rápido.
--   * Quando cai: todo mundo que ajudou ganha moedas, gemas e um OVO DO MAR que choca na hora.
--     Os 3 que mais bateram têm mais sorte no ovo.
--   * Se o tempo acabar, ele mergulha e foge.
--
-- Para outros scripts (ex.: comando de admin): RaidMar.invocar("PolvoTsunami") / RaidMar.ativo()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Ilhas = require(Shared.Ilhas)
local MonstrosAdapter = require(Shared.MonstrosAdapter)
local ChefesMar = require(Shared.Monstros:WaitForChild("ChefesMar"))
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)
local Equipe = require(script.Parent.Equipe)

local okAnim, AnimationNet = pcall(function()
	return require(Shared:WaitForChild("Animations", 5):WaitForChild("AnimationNet", 5))
end)
if not okAnim then AnimationNet = nil end

local RaidMar = {}

RaidMar.INTERVALO = 8 * 60       -- segundos entre um chefe e outro
RaidMar.PRIMEIRO = 3 * 60        -- o primeiro aparece 3 minutos depois do servidor abrir
RaidMar.DANO_MIN_PREMIO = 0.01   -- precisa ter tirado 1% da vida para ganhar prêmio
RaidMar.NIVEL_OVO = 12           -- nível do monstro que nasce do Ovo do Mar
RaidMar.CLIQUES_POR_SEG = 12     -- limite de cliques por segundo por jogador
RaidMar.DANO_ATAQUE = 18         -- dano dos ataques no personagem (vida 100)

local pasta = workspace:FindFirstChild("ChefesDoMar") or Instance.new("Folder")
pasta.Name = "ChefesDoMar"
pasta.Parent = workspace

local atual = nil -- { id, def, modelo, vida, vidaMax, danos = {[player]=n}, fim, fase, barra... }
local ultimoClique = {} -- [player] = { t, n }

local function avisarTodos(texto, tipo)
	for _, pl in ipairs(Players:GetPlayers()) do
		Economia.aviso(pl, texto, tipo or "info")
	end
end

local function animar(modelo, metodo, ...)
	if AnimationNet and modelo and modelo.Parent then
		pcall(AnimationNet.monster, modelo, metodo, ...)
	end
end

local function efeito(nome, ...)
	if AnimationNet then pcall(AnimationNet.effect, nome, ...) end
end

---------------------------------------------------------------------
-- ONDE APARECE: ponto do mar longe de todas as ilhas, de preferência perto de alguém
---------------------------------------------------------------------
local function longeDasIlhas(p, folga)
	for _, ilha in ipairs(Ilhas.lista or {}) do
		if not ilha.espacial and ilha.centro.Y < 100 then
			local d = Vector3.new(p.X - ilha.centro.X, 0, p.Z - ilha.centro.Z).Magnitude
			if d < ilha.raio + folga then return false end
		end
	end
	return true
end

function RaidMar.escolherPonto()
	local rng = Random.new()
	local jogadores = Players:GetPlayers()
	local melhor, melhorD = nil, math.huge
	for _ = 1, 160 do
		local p = Vector3.new(rng:NextNumber(-3600, 3800), 0, rng:NextNumber(-3000, 3200))
		if longeDasIlhas(p, 260) then
			local d = 0
			if #jogadores > 0 then
				local alvo = jogadores[rng:NextInteger(1, #jogadores)]
				local hrp = alvo.Character and alvo.Character:FindFirstChild("HumanoidRootPart")
				if hrp then d = (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - p).Magnitude end
			end
			if d < melhorD then melhor, melhorD = p, d end
		end
	end
	return melhor or Vector3.new(1030, 0, -150) -- entre o Prado e a Praia
end

---------------------------------------------------------------------
-- BARRA DE VIDA em cima do chefe (BillboardGui no próprio modelo)
---------------------------------------------------------------------
local function criarBarra(modelo, def)
	local alvo = modelo:FindFirstChild("Cabeca") or modelo.PrimaryPart
	local bb = Instance.new("BillboardGui")
	bb.Name = "BarraChefeMar"
	bb.Size = UDim2.fromOffset(420, 90)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 14 * def.escala / 5, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 1500
	bb.LightInfluence = 0
	bb.Parent = alvo
	local nome = Instance.new("TextLabel")
	nome.Size = UDim2.new(1, 0, 0, 34)
	nome.BackgroundTransparency = 1
	nome.Font = Enum.Font.FredokaOne
	nome.TextScaled = true
	nome.TextColor3 = Color3.fromRGB(255, 235, 120)
	nome.TextStrokeTransparency = 0
	nome.Text = "🌊 " .. def.nome .. " · " .. def.titulo
	nome.Parent = bb
	local fundo = Instance.new("Frame")
	fundo.Size = UDim2.new(1, 0, 0, 30)
	fundo.Position = UDim2.fromOffset(0, 40)
	fundo.BackgroundColor3 = Color3.fromRGB(30, 20, 40)
	fundo.BorderSizePixel = 0
	fundo.Parent = bb
	local canto = Instance.new("UICorner"); canto.CornerRadius = UDim.new(0, 10); canto.Parent = fundo
	local borda = Instance.new("UIStroke"); borda.Thickness = 3; borda.Color = Color3.fromRGB(15, 10, 20); borda.Parent = fundo
	local barra = Instance.new("Frame")
	barra.Name = "Vida"
	barra.Size = UDim2.fromScale(1, 1)
	barra.BackgroundColor3 = Color3.fromRGB(255, 70, 90)
	barra.BorderSizePixel = 0
	barra.Parent = fundo
	local canto2 = Instance.new("UICorner"); canto2.CornerRadius = UDim.new(0, 10); canto2.Parent = barra
	local texto = Instance.new("TextLabel")
	texto.Name = "Texto"
	texto.Size = UDim2.fromScale(1, 1)
	texto.BackgroundTransparency = 1
	texto.Font = Enum.Font.FredokaOne
	texto.TextScaled = true
	texto.TextColor3 = Color3.new(1, 1, 1)
	texto.TextStrokeTransparency = 0.2
	texto.ZIndex = 2
	texto.Parent = fundo
	return barra, texto
end

local function atualizarBarra()
	if not atual or not atual.barra then return end
	local f = math.clamp(atual.vida / atual.vidaMax, 0, 1)
	atual.barra.Size = UDim2.fromScale(f, 1)
	atual.texto.Text = string.format("%d / %d   ⏱ %ds", math.ceil(atual.vida), atual.vidaMax, math.max(0, math.ceil(atual.fim - os.clock())))
end

---------------------------------------------------------------------
-- ATAQUES (com aviso no mar)
---------------------------------------------------------------------
local function parteFx(props)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = pasta
	return p
end

local function disco(centro, raio, cor, transp)
	return parteFx({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, raio * 2, raio * 2),
		CFrame = CFrame.new(centro + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Neon, Color = cor, Transparency = transp or 0.6 })
end

local function personagensPerto(centro, raio)
	local lista = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		local c = pl.Character
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if hrp and hum and hum.Health > 0 and not pl:GetAttribute("EmBatalha") then
			local d = Vector3.new(hrp.Position.X - centro.X, 0, hrp.Position.Z - centro.Z).Magnitude
			if d <= raio and hrp.Position.Y < centro.Y + 60 then table.insert(lista, { pl = pl, hrp = hrp, hum = hum, d = d }) end
		end
	end
	return lista
end

local function acertar(alvo, empurrao, dano)
	alvo.hrp.AssemblyLinearVelocity = empurrao
	alvo.hum:TakeDamage(dano or RaidMar.DANO_ATAQUE)
end

local ATAQUE = {}

-- anel de água que cresce a partir do chefe: pule ou fique longe!
function ATAQUE.onda(a, centro)
	local aviso = disco(centro, a.raio, Color3.fromRGB(255, 60, 60), 0.75)
	TweenService:Create(aviso, TweenInfo.new(a.aviso), { Transparency = 0.45 }):Play()
	task.wait(a.aviso)
	aviso:Destroy()
	local onda = parteFx({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(10, 8, 8), CFrame = CFrame.new(centro + Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Glass, Color = a.cor, Transparency = 0.35 })
	TweenService:Create(onda, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(14, a.raio * 2, a.raio * 2), Transparency = 0.9 }):Play()
	Debris:AddItem(onda, 1.2)
	efeito("splash", centro + Vector3.new(0, 2, 0), 4)
	for _, alvo in ipairs(personagensPerto(centro, a.raio)) do
		if alvo.hrp.Position.Y < centro.Y + 12 then -- quem pulou alto escapa
			local dir = Vector3.new(alvo.hrp.Position.X - centro.X, 0, alvo.hrp.Position.Z - centro.Z)
			dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(1, 0, 0)
			acertar(alvo, dir * a.forca + Vector3.new(0, 45, 0))
		end
	end
end

-- jatos que caem em cima dos jogadores (e em volta)
function ATAQUE.chuva(a, centro)
	local alvos = personagensPerto(centro, 260)
	local pontos = {}
	for _, alvo in ipairs(alvos) do table.insert(pontos, Vector3.new(alvo.hrp.Position.X, 0, alvo.hrp.Position.Z)) end
	local rng = Random.new()
	while #pontos < a.quantidade do
		local ang, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(20, 120)
		table.insert(pontos, centro + Vector3.new(math.cos(ang) * r, 0, math.sin(ang) * r))
	end
	local avisos = {}
	for _, p in ipairs(pontos) do table.insert(avisos, disco(p, a.raio, Color3.fromRGB(255, 60, 60), 0.5)) end
	task.wait(a.aviso)
	for i, p in ipairs(pontos) do
		avisos[i]:Destroy()
		local jato = parteFx({ Size = Vector3.new(a.raio * 1.2, 70, a.raio * 1.2), CFrame = CFrame.new(p + Vector3.new(0, 35, 0)),
			Material = Enum.Material.Neon, Color = a.cor, Transparency = 0.3 })
		TweenService:Create(jato, TweenInfo.new(0.6), { Transparency = 1, Size = Vector3.new(a.raio * 1.6, 90, a.raio * 1.6) }):Play()
		Debris:AddItem(jato, 0.7)
		efeito("splash", p + Vector3.new(0, 1, 0), 2.5)
		for _, alvo in ipairs(personagensPerto(p, a.raio)) do
			acertar(alvo, Vector3.new(0, a.forca * 0.8, 0) + alvo.hrp.AssemblyLinearVelocity * 0.2)
		end
	end
end

-- rodamoinho: puxa todo mundo para perto do chefe por 2 segundos
function ATAQUE.puxao(a, centro)
	local aviso = disco(centro, a.raio, a.cor, 0.7)
	local giro = TweenService:Create(aviso, TweenInfo.new(a.aviso + 2, Enum.EasingStyle.Linear), { CFrame = aviso.CFrame * CFrame.Angles(math.rad(720), 0, 0) })
	giro:Play()
	task.wait(a.aviso)
	local fim = os.clock() + 2
	while os.clock() < fim do
		for _, alvo in ipairs(personagensPerto(centro, a.raio)) do
			local dir = Vector3.new(centro.X - alvo.hrp.Position.X, 0, centro.Z - alvo.hrp.Position.Z)
			if dir.Magnitude > 6 then
				local lado = Vector3.new(-dir.Z, 0, dir.X).Unit
				alvo.hrp.AssemblyLinearVelocity = dir.Unit * a.forca * 0.45 + lado * 18 + Vector3.new(0, alvo.hrp.AssemblyLinearVelocity.Y, 0)
			end
		end
		task.wait(0.15)
	end
	aviso:Destroy()
	for _, alvo in ipairs(personagensPerto(centro, 30)) do
		acertar(alvo, Vector3.new(0, 70, 0))
	end
end

local function atacar()
	if not atual or not atual.modelo.Parent then return end
	local def = atual.def
	local id = def.ataques[math.random(1, #def.ataques)]
	local a = ChefesMar.ATAQUES[id]
	if not a then return end
	local centro = atual.centro
	for _, pl in ipairs(personagensPerto(centro, 400)) do
		Economia.aviso(pl.pl, "⚠️ " .. def.nome .. ": " .. a.nome, "erro")
	end
	animar(atual.modelo, "Attack", (a.tipo == "onda") and "pulo_esmagador" or ((a.tipo == "chuva") and "grito" or "giro"))
	local f = ATAQUE[a.tipo]
	if f then
		local ok, err = pcall(f, a, centro)
		if not ok then warn("[RaidMar] ataque: " .. tostring(err)) end
	end
end

---------------------------------------------------------------------
-- CLIQUE NO CHEFE
---------------------------------------------------------------------
local function danoDoClique(player)
	local dano = Equipe.poderLider(player)
	if Economia.temPasse(player, "Cliques2x") then dano *= 2 end
	return math.max(1, dano)
end

local Clique = nil
local function clicou(player)
	if not atual or atual.vida <= 0 then return end
	if player:GetAttribute("EmBatalha") then return end
	local agora = os.clock()
	local r = ultimoClique[player]
	if not r or agora - r.t > 1 then r = { t = agora, n = 0 } ultimoClique[player] = r end
	r.n += 1
	if r.n > RaidMar.CLIQUES_POR_SEG then return end
	local dano = danoDoClique(player)
	atual.vida = math.max(0, atual.vida - dano)
	atual.danos[player] = (atual.danos[player] or 0) + dano
	-- também conta como clique de treino (moedas e XP)
	if Clique then pcall(Clique.aplicar, player, 1, true, 0) end
	if math.random() < 0.15 then animar(atual.modelo, "Hit", player.Character and player.Character:FindFirstChild("HumanoidRootPart") and player.Character.HumanoidRootPart.Position) end
	local f = atual.vida / atual.vidaMax
	local fase = (f <= 0.25) and 3 or ((f <= 0.6) and 2 or 1)
	if fase ~= atual.fase then
		atual.fase = fase
		ChefesMar.aplicarFase(atual.modelo, fase)
		avisarTodos(fase == 3 and ("🔥 " .. atual.def.nome .. " está FURIOSO!") or ("💢 " .. atual.def.nome .. " ficou bravo!"), "erro")
	end
	atualizarBarra()
	if atual.vida <= 0 then RaidMar._derrotado() end
end

---------------------------------------------------------------------
-- APARECER / SUMIR
---------------------------------------------------------------------
local function moverRaiz(modelo, cfFinal, tempo)
	local raiz = modelo.PrimaryPart
	if not raiz then return end
	local t = TweenService:Create(raiz, TweenInfo.new(tempo, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = cfFinal })
	t:Play()
	return t
end

function RaidMar.ativo()
	return atual ~= nil
end

-- só para testes
function RaidMar._estado()
	return atual
end

function RaidMar.invocar(id)
	if atual then return false, "Já tem um chefe do mar no mapa." end
	local def = id and ChefesMar.get(id) or ChefesMar.LISTA[math.random(1, #ChefesMar.LISTA)]
	if not def then return false, "Chefe do mar inexistente." end
	local pos = RaidMar.escolherPonto()
	local cfFinal = CFrame.new(pos) * CFrame.Angles(0, math.rad(math.random(0, 359)), 0)
	local modelo = ChefesMar.construir(def.id, cfFinal * CFrame.new(0, -12 * def.escala, 0), { pai = pasta, ancorado = true })
	local n = math.max(1, #Players:GetPlayers())
	atual = {
		id = def.id, def = def, modelo = modelo, centro = pos,
		vidaMax = def.vidaBase + def.vidaPorJogador * (n - 1), danos = {}, fase = 1,
		fim = os.clock() + def.tempoLimite,
	}
	atual.vida = atual.vidaMax
	atual.barra, atual.texto = criarBarra(modelo, def)
	atualizarBarra()
	-- clique em qualquer parte do chefe
	local cd = Instance.new("ClickDetector")
	cd.MaxActivationDistance = 450
	cd.CursorIcon = ""
	cd.Parent = modelo
	cd.MouseClick:Connect(clicou)
	-- sobe do fundo do mar
	moverRaiz(modelo, cfFinal, 4)
	efeito("splash", pos + Vector3.new(0, 2, 0), 6)
	task.delay(1.5, function() animar(modelo, "Attack", "grito") end)
	avisarTodos("🌊 " .. def.nome .. " apareceu no meio do mar! Vá até lá e clique nele para ganhar um OVO DO MAR!", "sucesso")
	-- marca no mapa para outros scripts (bússola, mapa, setas)
	workspace:SetAttribute("ChefeMarAtivo", def.id)
	workspace:SetAttribute("ChefeMarPosicao", pos)
	-- laço de ataques e tempo
	task.spawn(function()
		local meu = atual
		task.wait(6)
		while atual == meu and meu.vida > 0 do
			if os.clock() >= meu.fim then RaidMar._fugiu() break end
			atacar()
			local mult = (meu.fase == 3) and 0.55 or ((meu.fase == 2) and 0.75 or 1)
			local espera = def.intervaloAtaque * mult
			local t0 = os.clock()
			while os.clock() - t0 < espera and atual == meu and meu.vida > 0 do
				atualizarBarra()
				if os.clock() >= meu.fim then break end
				task.wait(1)
			end
		end
	end)
	return true
end

local function sumir(modelo, tempo)
	if not modelo or not modelo.Parent then return end
	local raiz = modelo.PrimaryPart
	if raiz then moverRaiz(modelo, raiz.CFrame * CFrame.new(0, -60, 0) * CFrame.Angles(-0.4, 0, 0), tempo) end
	local barra = modelo:FindFirstChild("BarraChefeMar", true)
	if barra then barra:Destroy() end
	Debris:AddItem(modelo, tempo + 0.5)
end

local function limpar()
	atual = nil
	ultimoClique = {}
	workspace:SetAttribute("ChefeMarAtivo", nil)
	workspace:SetAttribute("ChefeMarPosicao", nil)
end

function RaidMar._fugiu()
	if not atual then return end
	avisarTodos("💨 " .. atual.def.nome .. " mergulhou e fugiu! Fiquem atentos, ele volta...", "erro")
	sumir(atual.modelo, 4)
	limpar()
end

function RaidMar._derrotado()
	if not atual then return end
	local r = atual
	limpar()
	animar(r.modelo, "Faint")
	efeito("confetti", r.centro + Vector3.new(0, 20, 0), 3)
	task.delay(2.5, function() sumir(r.modelo, 5) end)
	-- ranking de dano
	local lista = {}
	for pl, dano in pairs(r.danos) do
		if pl.Parent then table.insert(lista, { pl = pl, dano = dano }) end
	end
	table.sort(lista, function(a, b) return a.dano > b.dano end)
	local nomes = {}
	for i = 1, math.min(3, #lista) do table.insert(nomes, i .. "º " .. lista[i].pl.DisplayName) end
	avisarTodos("🏆 " .. r.def.nome .. " foi derrotado! " .. table.concat(nomes, "  "), "sucesso")
	local rec = r.def.recompensas
	for i, it in ipairs(lista) do
		local parte = it.dano / r.vidaMax
		if parte >= RaidMar.DANO_MIN_PREMIO then
			local pl = it.pl
			local k = math.clamp(0.4 + parte * 2, 0.4, 1.5)
			local m = Economia.dar(pl, "Moedas", rec.moedas * k)
			local g = Economia.dar(pl, "Gemas", math.max(5, rec.gemas * k))
			if Equipe.darXP then
				local _, uid = Equipe.lider(pl)
				if uid then pcall(Equipe.darXP, pl, uid, math.floor(rec.xp * k)) end
			end
			-- OVO DO MAR (choca na hora)
			local p = Dados.perfil(pl)
			local sorte = (ChefesMar.OVO.sorteTop[i] or 1) * (1 + ((p and p.upgrades.Sorte) or 0) * 0.05)
			if Economia.temPasse(pl, "SorteDupla") then sorte *= 2 end
			local id = ChefesMar.sortearOvo(sorte)
			local brilhante = MonstrosAdapter.brilhante(3)
			local uid, novo = Equipe.adicionar(pl, id, RaidMar.NIVEL_OVO, brilhante)
			local nome = MonstrosAdapter.nome(id, MonstrosAdapter.estagioPorNivel(RaidMar.NIVEL_OVO))
			if uid then
				Economia.aviso(pl, string.format("🥚 O Ovo do Mar chocou: %s%s%s!  +%d moedas  +%d gemas", brilhante and "✨ " or "", nome, novo and " (NOVO!)" or "", m, g), "sucesso")
				Net.get("Efeito"):FireClient(pl, "Confete", r.centro)
				if p then p.stats.ovos = (p.stats.ovos or 0) + 1 end
			else
				Economia.aviso(pl, string.format("+%d moedas  +%d gemas (inventário cheio: o ovo não coube!)", m, g), "erro")
			end
			if p then
				p.stats.chefesMar = (p.stats.chefesMar or 0) + 1
				Dados.sujo(pl)
			end
		else
			Economia.aviso(it.pl, "Bata mais no chefe do mar da próxima vez para ganhar o ovo!", "info")
		end
	end
end

---------------------------------------------------------------------
function RaidMar.iniciar()
	local okC, mod = pcall(require, script.Parent:WaitForChild("Clique"))
	if okC then Clique = mod end
	Players.PlayerRemoving:Connect(function(pl)
		ultimoClique[pl] = nil
		if atual then atual.danos[pl] = nil end
	end)
	task.spawn(function()
		task.wait(RaidMar.PRIMEIRO)
		while true do
			if not atual and #Players:GetPlayers() > 0 then
				local ok, err = pcall(RaidMar.invocar)
				if not ok then warn("[RaidMar] " .. tostring(err)) end
			end
			task.wait(RaidMar.INTERVALO)
		end
	end)
end

return RaidMar
