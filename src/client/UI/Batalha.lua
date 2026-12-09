-- Batalha.lua (cliente) — mostra a batalha: monstros, câmera cinematográfica, barras de vida,
-- clique para atacar, especial, números de dano, projéteis e tela de vitória/derrota.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Net = require(Shared.Net)
local Monstros = require(Shared.MonstrosAdapter)
local T = require(script.Parent.Tema)
local Hud = require(script.Parent.Hud)
local N = require(script.Parent.Notificacoes)

local Batalha = {}
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local gui = T.gui("Batalha", 25)
gui.Enabled = false

local b -- batalha atual (estado do cliente)

---------------------------------------------------------------------
-- INTERFACE
---------------------------------------------------------------------
local areaClique = T.novo("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Parent = gui })

local function barraLado(esquerda)
	local f = T.novo("Frame", { Size = UDim2.fromOffset(360, 96), Position = esquerda and UDim2.fromOffset(16, 16) or UDim2.new(1, -16, 0, 16), AnchorPoint = esquerda and Vector2.new(0, 0) or Vector2.new(1, 0), BackgroundColor3 = T.cores.fundo, Parent = gui })
	T.canto(f, 14)
	local borda = T.borda(f, esquerda and T.cores.azul or T.cores.vermelho, 4)
	local nome = T.novo("TextLabel", { Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 4), Text = "", TextXAlignment = esquerda and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right, Parent = f })
	local fundo = T.novo("Frame", { Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 38), BackgroundColor3 = T.cores.escuro, Parent = f })
	T.canto(fundo, 12)
	local atraso = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 240, 200), Parent = fundo })
	T.canto(atraso, 12)
	local vida = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.cores.verde, ZIndex = 2, Parent = fundo })
	T.canto(vida, 12)
	T.gradiente(vida, Color3.fromRGB(150, 255, 150), Color3.fromRGB(40, 190, 80), 90)
	local texto = T.novo("TextLabel", { Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 3, Parent = fundo })
	local equipe = T.novo("Frame", { Size = UDim2.new(1, -20, 0, 18), Position = UDim2.fromOffset(10, 68), BackgroundTransparency = 1, Parent = f })
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.HorizontalAlignment = esquerda and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Right
	l.Padding = UDim.new(0, 6)
	l.Parent = equipe
	return { f = f, borda = borda, nome = nome, vida = vida, atraso = atraso, texto = texto, equipe = equipe }
end
local uiMeu = barraLado(true)
local uiOutro = barraLado(false)
local golpeTexto = T.novo("TextLabel", { Size = UDim2.fromOffset(600, 40), Position = UDim2.new(0.5, 0, 0, 120), AnchorPoint = Vector2.new(0.5, 0), Text = "", TextTransparency = 1, Parent = gui })
local vs = T.novo("TextLabel", { Size = UDim2.fromOffset(120, 70), Position = UDim2.new(0.5, 0, 0, 30), AnchorPoint = Vector2.new(0.5, 0), Text = "VS", TextColor3 = T.cores.amarelo, Parent = gui })

local baixo = T.novo("Frame", { Size = UDim2.fromOffset(560, 120), Position = UDim2.new(0.5, 0, 1, -16), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Parent = gui })
local energiaFundo = T.novo("Frame", { Size = UDim2.new(1, -200, 0, 30), Position = UDim2.new(0, 0, 1, -40), BackgroundColor3 = T.cores.escuro, Parent = baixo })
T.canto(energiaFundo, 15)
T.borda(energiaFundo, T.cores.amarelo, 3)
local energia = T.novo("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.cores.amarelo, Parent = energiaFundo })
T.canto(energia, 15)
T.gradiente(energia, Color3.fromRGB(255, 240, 120), Color3.fromRGB(255, 150, 30), 0)
T.novo("TextLabel", { Size = UDim2.fromScale(1, 1), Text = "⚡ ENERGY (click to fill)", ZIndex = 3, Parent = energiaFundo })
local dica = T.novo("TextLabel", { Size = UDim2.new(1, -200, 0, 36), Position = UDim2.new(0, 0, 1, -84), Text = "CLICK ANYWHERE TO ATTACK!", TextColor3 = T.cores.branco, Parent = baixo })
local botaoEspecial = T.botao({ Size = UDim2.fromOffset(180, 110), Position = UDim2.new(1, 0, 1, 0), AnchorPoint = Vector2.new(1, 1), Text = "SPECIAL", ZIndex = 5, Parent = baixo }, T.cores.fundo3)
local botaoFugir = T.botao({ Size = UDim2.fromOffset(110, 40), Position = UDim2.new(1, -16, 1, -150), AnchorPoint = Vector2.new(1, 1), Text = "🏃 Run", Parent = gui }, T.cores.vermelho)

---------------------------------------------------------------------
-- EFEITOS
---------------------------------------------------------------------
local tremor = 0
local function tremer(forca) tremor = math.max(tremor, forca) end

local function numeroDano(modelo, texto, cor, grande)
	if not modelo or not modelo.PrimaryPart then return end
	local att = Instance.new("Attachment")
	att.Parent = modelo.PrimaryPart
	att.WorldPosition = modelo.PrimaryPart.Position + Vector3.new(math.random(-20, 20) / 10, (modelo:GetAttribute("Altura") or 6) * 0.8, 0)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(grande and 220 or 120, grande and 70 or 40)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Adornee = att
	bb.Parent = gui
	local l = T.novo("TextLabel", { Size = UDim2.fromScale(1, 1), Text = texto, TextColor3 = cor, TextStrokeTransparency = 0, Parent = bb })
	local esc = T.escala(l)
	esc.Scale = 0.3
	T.tween(esc, 0.2, { Scale = 1.15 }, Enum.EasingStyle.Back)
	T.tween(bb, 0.8, { StudsOffset = Vector3.new(0, 3, 0) })
	task.delay(0.5, function() T.tween(l, 0.3, { TextTransparency = 1, TextStrokeTransparency = 1 }) end)
	Debris:AddItem(bb, 0.9)
	Debris:AddItem(att, 0.9)
end

local function explosao(pos, cor, tamanho)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Transparency = 1
	p.Size = Vector3.one
	p.CFrame = CFrame.new(pos)
	p.Parent = workspace
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 0
	pe.Speed = NumberRange.new(8, 20 * (tamanho or 1))
	pe.Lifetime = NumberRange.new(0.3, 0.6)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new(1.4 * (tamanho or 1), 0)
	pe.Color = ColorSequence.new(cor)
	pe.LightEmission = 1
	pe.Parent = p
	pe:Emit(math.floor(18 * (tamanho or 1)))
	local anel = Instance.new("Part")
	anel.Shape = Enum.PartType.Cylinder
	anel.Anchored = true
	anel.CanCollide = false
	anel.CanQuery = false
	anel.Material = Enum.Material.Neon
	anel.Color = cor
	anel.Size = Vector3.new(0.3, 2, 2)
	anel.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	anel.Parent = workspace
	local s = 12 * (tamanho or 1)
	T.tween(anel, 0.4, { Size = Vector3.new(0.3, s, s), Transparency = 1 })
	Debris:AddItem(p, 1)
	Debris:AddItem(anel, 0.5)
end

local function projetil(de, para, cor, grande)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Material = Enum.Material.Neon
	p.Color = cor
	p.Size = Vector3.one * (grande and 3.5 or 1.6)
	p.CFrame = CFrame.new(de)
	p.Parent = workspace
	local a0 = Instance.new("Attachment"); a0.Position = Vector3.new(0, p.Size.Y / 2, 0); a0.Parent = p
	local a1 = Instance.new("Attachment"); a1.Position = Vector3.new(0, -p.Size.Y / 2, 0); a1.Parent = p
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(cor)
	tr.LightEmission = 1
	tr.Lifetime = 0.25
	tr.Transparency = NumberSequence.new(0, 1)
	tr.Parent = p
	local luz = Instance.new("PointLight"); luz.Color = cor; luz.Range = 12; luz.Brightness = 3; luz.Parent = p
	local dur = grande and 0.45 or 0.25
	local t0 = os.clock()
	while os.clock() - t0 < dur do
		local a = (os.clock() - t0) / dur
		p.CFrame = CFrame.new(de:Lerp(para, a) + Vector3.new(0, math.sin(a * math.pi) * (grande and 6 or 2), 0))
		RunService.RenderStepped:Wait()
	end
	p:Destroy()
end

---------------------------------------------------------------------
-- MODELOS
---------------------------------------------------------------------
local function posicaoLado(chave)
	local meu = (chave == b.meuLado)
	return b.base * CFrame.new(0, 0, meu and 9 or -9) * (meu and CFrame.identity or CFrame.Angles(0, math.pi, 0))
end

local function criarModelo(chave, indice)
	local lado = b[chave]
	local m = lado.monstros[indice]
	if not m then return end
	if lado.modelo then lado.modelo:Destroy() end
	if lado.anim then pcall(function() lado.anim:Destroy() end) end
	local cf = posicaoLado(chave)
	local ok, modelo
	if m.chefe then
		ok, modelo = pcall(Monstros.construirChefe, m.area, cf)
	else
		ok, modelo = pcall(Monstros.construir, m.id, m.estagio, cf, { brilhante = m.brilhante })
	end
	if not ok or not modelo then
		warn("[Batalha] falha ao construir modelo: " .. tostring(modelo))
		return
	end
	modelo:SetAttribute("AnimState", "Battle")
	modelo.Parent = workspace
	lado.modelo = modelo
	lado.anim = Monstros.animador(modelo)
	pcall(function() lado.anim:SetBattle(true) end)
	-- entrada: aparece crescendo com uma explosão
	explosao(cf.Position + Vector3.new(0, 2, 0), Config.ELEMENTOS[m.elemento].cor, 1.2)
	pcall(function() lado.anim:PopIn() end)
	pcall(function() lado.anim:PlayIdle() end)
end

local function atualizarBarra(chave, instantaneo)
	local lado = b[chave]
	local ui = (chave == b.meuLado) and uiMeu or uiOutro
	local m = lado.monstros[lado.ativo]
	if not m then return end
	local el = Config.ELEMENTOS[m.elemento]
	ui.nome.Text = ("%s %s%s · Lv.%d"):format(el.icone, m.brilhante and "✨" or "", m.nome, m.nivel)
	local frac = math.clamp(m.vida / math.max(1, m.vidaMax), 0, 1)
	ui.texto.Text = Util.formatar(m.vida) .. " / " .. Util.formatar(m.vidaMax)
	local cor = frac > 0.5 and T.cores.verde or (frac > 0.2 and T.cores.amarelo or T.cores.vermelho)
	if instantaneo then
		ui.vida.Size = UDim2.fromScale(frac, 1)
		ui.atraso.Size = UDim2.fromScale(frac, 1)
	else
		T.tween(ui.vida, 0.15, { Size = UDim2.fromScale(frac, 1), BackgroundColor3 = cor })
		task.delay(0.35, function() T.tween(ui.atraso, 0.4, { Size = UDim2.fromScale(frac, 1) }) end)
	end
	for _, c in ipairs(ui.equipe:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
	for i, mm in ipairs(lado.monstros) do
		local d = T.novo("Frame", { Size = UDim2.fromOffset(16, 16), BackgroundColor3 = mm.vida > 0 and (i == lado.ativo and T.cores.amarelo or T.cores.verde) or Color3.fromRGB(80, 80, 90), Parent = ui.equipe })
		T.canto(d, 8)
	end
end

local KINDS_NORMAIS = { "soco", "investida", "giro" }
local KIND_ESPECIAL = { Fogo = "sopro", Agua = "sopro", Gelo = "sopro", Eletrico = "rajada", Sombra = "rajada", Terra = "pulo_esmagador", Planta = "pulo_esmagador", Normal = "giro" }
-- toca a animação de ataque e chama aoImpacto no momento do golpe
local function animarAtaque(chaveAtk, especial, elemento, animacao, aoImpacto)
	local atk = b[chaveAtk]
	local def = b[chaveAtk == "A" and "B" or "A"]
	if not atk.modelo or not def.modelo or not atk.anim then
		task.delay(0.3, aoImpacto)
		return
	end
	local kind = animacao or (especial and (KIND_ESPECIAL[elemento] or "giro")) or KINDS_NORMAIS[math.random(1, #KINDS_NORMAIS)]
	if kind == "cura" or kind == "danca" or kind == "grito" then kind = especial and "pulo_esmagador" or "soco" end
	local chamado = false
	local function impacto()
		if chamado then return end
		chamado = true
		aoImpacto()
	end
	task.spawn(function()
		local ok = pcall(function() atk.anim:Attack(kind, def.modelo, { onImpact = impacto }) end)
		if not ok then impacto() end
	end)
	task.delay(1.2, impacto) -- garantia
end

---------------------------------------------------------------------
-- EVENTOS DO SERVIDOR
---------------------------------------------------------------------
local cliquesVisiveis = 0
-- tira da tela os modelos de uma batalha que já acabou (a Torre emenda uma batalha na outra)
local function limparBatalha(velha)
	if not velha then return end
	for _, chave in ipairs({ "A", "B" }) do
		if velha[chave] and velha[chave].modelo then velha[chave].modelo:Destroy() end
		if velha[chave] and velha[chave].anim then pcall(function() velha[chave].anim:Destroy() end) end
	end
	for _, e in ipairs(velha.escondidos or {}) do
		if e.pai and e.pai.Parent then e.m.Parent = e.pai end
	end
end

local function aoEvento(tipo, dados, meuLado)
	if tipo == "inicio" then
		limparBatalha(b)
		b = { meuLado = meuLado, origem = dados.origem, tipo = dados.tipo, A = dados.A, B = dados.B, area = dados.area, info = dados.info }
		b.base = meuLado == "A" and dados.origem or dados.origem * CFrame.Angles(0, math.pi, 0)
		local outro = meuLado == "A" and "B" or "A"
		b.outro = outro
		T.fecharTudo()
		Hud.mostrar(false)
		gui.Enabled = true
		-- esconde estátuas de chefes perto (a gente desenha o nosso)
		b.escondidos = {}
		for _, m in ipairs(CollectionService:GetTagged("MonstroDecor")) do
			if m.PrimaryPart and (m.PrimaryPart.Position - dados.origem.Position).Magnitude < 60 then
				table.insert(b.escondidos, { m = m, pai = m.Parent })
				m.Parent = nil
			end
		end
		uiMeu.borda.Color = T.cores.azul
		local guardiao = b.tipo == "Torre" and b.info and b.info.guardiao
		uiOutro.borda.Color = (b.tipo == "Chefe" or guardiao) and T.cores.roxo or T.cores.vermelho
		criarModelo("A", b.A.ativo)
		criarModelo("B", b.B.ativo)
		atualizarBarra("A", true)
		atualizarBarra("B", true)
		energia.Size = UDim2.fromScale(0, 1)
		botaoFugir.Visible = b.tipo ~= "PvP"
		camera.CameraType = Enum.CameraType.Scriptable
		local tituloTxt = b.tipo == "Chefe" and "☠️ BOSS!" or (b.tipo == "PvP" and "⚔️ DUEL!" or "BATTLE!")
		local subTxt = b[outro].nome
		if b.tipo == "Torre" and b.info then
			tituloTxt = guardiao and ("🛡️ GUARDIAN · FLOOR " .. b.info.andar) or ("🗼 FLOOR " .. b.info.andar)
			subTxt = (b.info.melhor or 0) > 0 and ("Your best: floor " .. b.info.melhor) or "How high can you climb?"
		end
		N.titulo(tituloTxt, subTxt, (b.tipo == "Chefe" or guardiao) and T.cores.roxo or T.cores.amarelo, 2)
		b.t0 = os.clock()
	elseif not b then
		return
	elseif tipo == "golpe" then
		local def = dados.lado == "A" and "B" or "A"
		local ladoDef = b[def]
		local mDef = ladoDef.monstros[ladoDef.ativo]
		local corEl = Config.ELEMENTOS[dados.elemento] and Config.ELEMENTOS[dados.elemento].cor or T.cores.branco
		local function aplicar()
			if not b then return end
			if mDef then mDef.vida = dados.vida end
			atualizarBarra(def)
			if ladoDef.modelo and ladoDef.modelo.PrimaryPart then
				local pos = ladoDef.modelo.PrimaryPart.Position + Vector3.new(0, 2, 0)
				if dados.tipo == "clique" then
					explosao(pos, corEl, 0.4)
				else
					explosao(pos, corEl, dados.tipo == "especial" and 2 or 1)
					task.spawn(function() pcall(function() ladoDef.anim:Hit() end) end)
				end
			end
			local cor = dados.crit and T.cores.laranja or (dados.vantagem > 1 and T.cores.verde or (dados.vantagem < 1 and Color3.fromRGB(180, 180, 180) or T.cores.branco))
			local txt = "-" .. Util.formatar(dados.dano)
			if dados.tipo == "especial" then txt = "SPECIAL! " .. txt
			elseif dados.crit then txt = "CRITICAL " .. txt end
			if dados.tipo ~= "clique" or cliquesVisiveis < 6 then
				numeroDano(ladoDef.modelo, txt, cor, dados.tipo == "especial")
			end
			if dados.tipo ~= "clique" and dados.vantagem > 1 then
				numeroDano(ladoDef.modelo, "SUPER EFFECTIVE!", T.cores.verde, false)
			end
			tremer(dados.tipo == "especial" and 1.4 or (dados.tipo == "clique" and 0.08 or 0.35))
		end
		if dados.tipo == "clique" then
			cliquesVisiveis += 1
			task.delay(0.5, function() cliquesVisiveis -= 1 end)
			aplicar()
		else
			local atkModelo = b[dados.lado].modelo
			local mAtk = b[dados.lado].monstros[b[dados.lado].ativo]
			if dados.golpe and mAtk then
				golpeTexto.Text = mAtk.nome .. " used " .. dados.golpe .. "!"
				golpeTexto.TextColor3 = corEl
				golpeTexto.TextTransparency = 0
				golpeTexto.TextStrokeTransparency = 0.3
				task.delay(1.2, function() T.tween(golpeTexto, 0.3, { TextTransparency = 1, TextStrokeTransparency = 1 }) end)
			end
			if dados.tipo == "especial" then N.titulo("SPECIAL!", nil, corEl, 0.8) end
			animarAtaque(dados.lado, dados.tipo == "especial", dados.elemento, dados.animacao, function()
				if dados.tipo == "especial" and atkModelo and atkModelo.PrimaryPart and ladoDef.modelo and ladoDef.modelo.PrimaryPart then
					task.spawn(function()
						projetil(atkModelo.PrimaryPart.Position + Vector3.new(0, 3, 0), ladoDef.modelo.PrimaryPart.Position + Vector3.new(0, 2, 0), corEl, true)
						aplicar()
					end)
				else
					aplicar()
				end
			end)
		end
		local minha = (b.meuLado == "A") and dados.energiaA or dados.energiaB
		if minha then T.tween(energia, 0.1, { Size = UDim2.fromScale(minha / 100, 1) }) end
	elseif tipo == "energia" then
		local minha = dados[b.meuLado]
		T.tween(energia, 0.1, { Size = UDim2.fromScale(minha / 100, 1) })
		local cheia = minha >= 100
		botaoEspecial.BackgroundColor3 = cheia and T.cores.laranja or T.cores.fundo3
		botaoEspecial.Text = cheia and "⚡ SPECIAL!" or "SPECIAL"
	elseif tipo == "desmaio" then
		local lado = b[dados.lado]
		local m = lado.monstros[dados.indice]
		if m then m.vida = 0 end
		atualizarBarra(dados.lado)
		local modelo, anim = lado.modelo, lado.anim
		task.delay(0.45, function()
			pcall(function() anim:Faint() end)
			task.wait(1)
			if modelo and modelo.PrimaryPart then explosao(modelo.PrimaryPart.Position, Color3.new(1, 1, 1), 1) end
			if modelo then modelo:Destroy() end
		end)
		lado.modelo = nil
		N.mostrar((m and m.nome or "Monster") .. " fainted!", dados.lado == b.meuLado and "erro" or "sucesso", 2)
	elseif tipo == "troca" then
		local lado = b[dados.lado]
		lado.ativo = dados.indice
		task.delay(1.3, function()
			if b and b[dados.lado] == lado then
				criarModelo(dados.lado, dados.indice)
				atualizarBarra(dados.lado, true)
			end
		end)
	elseif tipo == "fim" then
		local venceu = dados.vencedor == b.meuLado
		local r = dados.recompensas and dados.recompensas[b.meuLado] or {}
		local sub
		if venceu then
			local partes = {}
			if r.moedas then table.insert(partes, "+" .. Util.formatar(r.moedas) .. " 🪙") end
			if r.gemas then table.insert(partes, "+" .. r.gemas .. " 💎") end
			if r.xp then table.insert(partes, "+" .. Util.formatar(r.xp) .. " XP") end
			sub = table.concat(partes, "   ")
			if r.primeira then sub ..= "   (1st win: 3x!)" end
		else
			sub = dados.motivo == "fugiu" and "You ran from the battle" or "Train your monsters more by clicking!"
		end
		local tituloFim = venceu and "VICTORY!" or "DEFEAT..."
		local tr = r.torre
		if b.tipo == "Torre" and tr then
			if venceu and dados.continua then
				tituloFim = (tr.recorde and "🏅 NEW RECORD! " or "✅ ") .. "FLOOR " .. tr.andar .. " CLEARED!"
				sub = (sub ~= "" and (sub .. "   ") or "") .. "Next: floor " .. (tr.proximo or (tr.andar + 1)) .. "..."
			else
				tituloFim = "🗼 TOWER RUN OVER"
				sub = ("You cleared %d floor%s · Best: %d   +%s 🪙"):format(tr.alcancado or 0, (tr.alcancado == 1) and "" or "s", tr.melhor or 0, Util.formatar(tr.totalMoedas or 0))
				if (tr.totalGemas or 0) > 0 then sub ..= "  +" .. tr.totalGemas .. " 💎" end
			end
		end
		N.titulo(tituloFim, sub, venceu and T.cores.amarelo or T.cores.vermelho, 3)
		T.som(venceu and "sucesso" or "erro", 0.7, venceu and 1 or 0.6)
		local meu = b[b.meuLado]
		if venceu and meu.anim then pcall(function() meu.anim:Celebrate() end) end
		local atual = b
		b.fimLocal = true
		-- na Torre o próximo andar chega sozinho (a tela fica); se não chegar, fecha mesmo assim
		local espera = dados.continua and ((Config.TORRE and Config.TORRE.PAUSA or 4) + 5) or 3.2
		task.delay(espera, function()
			if b ~= atual then return end
			limparBatalha(b)
			b = nil
			gui.Enabled = false
			camera.CameraType = Enum.CameraType.Custom
			Hud.mostrar(true)
		end)
	end
end
Net.get("BatalhaEvento").OnClientEvent:Connect(aoEvento)

---------------------------------------------------------------------
-- ENTRADA DO JOGADOR
---------------------------------------------------------------------
local ultimo = 0
areaClique.Activated:Connect(function()
	if not b or b.fimLocal then return end
	local agora = os.clock()
	if agora - ultimo < 1 / Config.BATALHA.CLIQUES_SEG_MAX then return end
	ultimo = agora
	Net.get("BatalhaClique"):FireServer()
	T.som("clique", 0.25, 1.2 + math.random() * 0.4)
	local esc = T.escala(dica)
	esc.Scale = 1.1
	T.tween(esc, 0.15, { Scale = 1 })
end)
botaoEspecial.Activated:Connect(function()
	if b then Net.get("BatalhaEspecial"):FireServer() end
end)
botaoFugir.Activated:Connect(function()
	if b then Net.get("BatalhaFugir"):FireServer() end
end)
game:GetService("UserInputService").InputBegan:Connect(function(input, processado)
	if not b or processado then return end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.R then
		Net.get("BatalhaEspecial"):FireServer()
	end
end)

-- câmera cinematográfica
RunService.RenderStepped:Connect(function(dt)
	if not b then return end
	local t = os.clock() - (b.t0 or 0)
	local intro = math.clamp(t / 2, 0, 1)
	local lado = 16 + math.sin(t * 0.25) * 4
	local pos = b.base * CFrame.new(lado * (1 - intro * 0.3), 8 + (1 - intro) * 14, 20 + (1 - intro) * 16)
	local olhar = (b.base * CFrame.new(0, 3, -2)).Position
	local cf = CFrame.lookAt(pos.Position, olhar)
	if tremor > 0.01 then
		cf *= CFrame.new(math.random(-100, 100) / 100 * tremor, math.random(-100, 100) / 100 * tremor, 0)
		tremor *= math.exp(-dt * 10)
	end
	camera.CFrame = camera.CFrame:Lerp(cf, math.min(1, dt * 8))
	vs.Rotation = math.sin(t * 3) * 6
end)

function Batalha.ativa() return b ~= nil end
return Batalha
