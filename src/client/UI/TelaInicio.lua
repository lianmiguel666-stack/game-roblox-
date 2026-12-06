-- TelaInicio.lua — tela de início do Monster CLICK, no estilo quadradão colorido do jogo.
-- Aparece por baixo da tela de carregamento: a câmera passeia pelo Prado, o título entra
-- letra por letra, os monstros pulam numa ilhota e os botões aparecem um depois do outro.
-- Ao apertar JOGAR, a tela clareia rapidinho e o jogo aparece (sem travar nunca).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Ilhas = require(Shared.Ilhas)
local T = require(script.Parent.Tema)
local N = require(script.Parent.Notificacoes)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local Tela = {}
Tela.aberta = true
Tela.aoFechar = Instance.new("BindableEvent")

local CEU1 = Color3.fromRGB(120, 200, 255)
local CEU2 = Color3.fromRGB(225, 245, 255)
local CONTORNO = Color3.fromRGB(30, 25, 60)
local CORES_LETRAS = {
	Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 150, 40), Color3.fromRGB(255, 210, 50), Color3.fromRGB(90, 210, 90),
	Color3.fromRGB(70, 170, 255), Color3.fromRGB(160, 100, 255), Color3.fromRGB(255, 100, 190),
}

local gui = T.gui("TelaInicio", 90)
-- o HUD fica escondido enquanto a tela de início está aberta (volta animado ao jogar)
pcall(function() require(script.Parent.Hud).gui.Enabled = false end)
local raiz = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })

-- céu claro por cima do mapa (o Prado aparece atrás, bem suave)
local ceu = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, Parent = raiz })
local gCeu = T.gradiente(ceu, CEU1, CEU2, 90)
gCeu.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.55, 0.55), NumberSequenceKeypoint.new(1, 0.2) })

-- nuvens quadradas passando
local nuvens = {}
for i = 1, 7 do
	local w = math.random(120, 240)
	local n = T.novo("Frame", { Size = UDim2.fromOffset(w, w * 0.32), Position = UDim2.fromScale(math.random(), 0.05 + math.random() * 0.45), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.15, ZIndex = 2, Parent = raiz })
	T.canto(n, 10)
	local topo = T.novo("Frame", { Size = UDim2.new(0.5, 0, 0.8, 0), Position = UDim2.new(0.2, 0, -0.55, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.15, ZIndex = 2, Parent = n })
	T.canto(topo, 10)
	nuvens[i] = { f = n, x = n.Position.X.Scale, vel = math.random(8, 20) / 1000 }
end

-- cubinhos coloridos subindo (confete quadrado)
local cubos = {}
for i = 1, 22 do
	local s = math.random(10, 22)
	local c = T.novo("Frame", { Size = UDim2.fromOffset(s, s), Position = UDim2.fromScale(math.random(), math.random()), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = CORES_LETRAS[(i % #CORES_LETRAS) + 1], BackgroundTransparency = 0.25, Rotation = math.random(0, 90), ZIndex = 3, Parent = raiz })
	T.canto(c, 3)
	T.borda(c, CONTORNO, 2, 0.4)
	cubos[i] = { f = c, x = c.Position.X.Scale, y = c.Position.Y.Scale, vel = math.random(20, 50) / 1000, giro = math.random(-90, 90) }
end

---------------------------------------------------------------------
-- TÍTULO: letras quadradas que caem uma por uma e depois ficam dançando
---------------------------------------------------------------------
local tituloFrame = T.novo("Frame", { Size = UDim2.fromScale(0.86, 0.26), Position = UDim2.fromScale(0.5, 0.17), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 6, Parent = raiz })
local limT = Instance.new("UISizeConstraint"); limT.MaxSize = Vector2.new(980, 260); limT.Parent = tituloFrame
local letras = {}
local function linha(texto, y, altura, corFixa, inicio)
	local n = #texto
	for i = 1, n do
		local ch = texto:sub(i, i)
		local larg = 1 / n
		local holder = T.novo("Frame", { Size = UDim2.new(larg, -4, altura, 0), Position = UDim2.new((i - 1) * larg, 2, y, 0), BackgroundTransparency = 1, ZIndex = 6, Parent = tituloFrame })
		local asp = Instance.new("UIAspectRatioConstraint"); asp.AspectRatio = 0.85; asp.Parent = holder
		local cor = corFixa or CORES_LETRAS[((inicio + i - 2) % #CORES_LETRAS) + 1]
		-- bloco atrás da letra (como um dado de brinquedo)
		local bloco = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = cor, ZIndex = 6, Parent = holder })
		T.canto(bloco, 10)
		T.borda(bloco, CONTORNO, 4)
		T.gradiente(bloco, Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190), 90)
		local sombra = T.novo("Frame", { Size = UDim2.new(1, 0, 0.14, 0), Position = UDim2.fromScale(0, 0.86), BackgroundColor3 = cor:Lerp(Color3.new(0, 0, 0), 0.35), ZIndex = 7, Parent = bloco })
		T.canto(sombra, 8)
		local l = T.novo("TextLabel", { Size = UDim2.fromScale(0.9, 0.86), Position = UDim2.fromScale(0.05, 0.02), Text = ch, Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 1, ZIndex = 8, Parent = bloco })
		local st = Instance.new("UIStroke"); st.Color = CONTORNO; st.Thickness = 3; st.Parent = l
		local esc = T.escala(holder)
		esc.Scale = 0
		table.insert(letras, { holder = holder, bloco = bloco, esc = esc, fase = #letras * 0.45 })
	end
end
linha("MONSTER", 0, 0.52, nil, 1)
-- "CLICK" maior, centralizado na segunda linha
local linha2 = T.novo("Frame", { Size = UDim2.new(0.62, 0, 0.5, 0), Position = UDim2.new(0.19, 0, 0.52, 0), BackgroundTransparency = 1, ZIndex = 6, Parent = tituloFrame })
do
	local antes = tituloFrame
	tituloFrame = linha2
	linha("CLICK", 0, 1, Color3.fromRGB(255, 205, 40), 1)
	tituloFrame = antes
end
local cursor = T.novo("TextLabel", { Size = UDim2.fromScale(0.12, 0.6), Position = UDim2.new(0.86, 0, 0.6, 0), Text = "👆", ZIndex = 9, Parent = tituloFrame })
local escCursor = T.escala(cursor)
escCursor.Scale = 0

local sub = T.novo("TextLabel", { Size = UDim2.fromScale(0.8, 0.045), Position = UDim2.fromScale(0.5, 0.325), AnchorPoint = Vector2.new(0.5, 0.5),
	Text = "Clique  •  Capture  •  Evolua  •  Batalhe  •  Troque", TextColor3 = Color3.new(1, 1, 1), TextStrokeColor3 = CONTORNO, TextStrokeTransparency = 0, ZIndex = 6, Parent = raiz })
T.limiteTexto(sub, 28)
sub.TextTransparency = 1
sub.TextStrokeTransparency = 1

---------------------------------------------------------------------
-- MONSTROS NA ILHOTA
---------------------------------------------------------------------
local palco = T.novo("Frame", { Size = UDim2.fromScale(0.7, 0.36), Position = UDim2.fromScale(0.5, 0.56), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 4, Parent = raiz })
local limP = Instance.new("UISizeConstraint"); limP.MaxSize = Vector2.new(820, 320); limP.Parent = palco
-- ilhota de grama (bloco verde em cima, terra embaixo)
local ilhota = T.novo("Frame", { Size = UDim2.fromScale(0.8, 0.16), Position = UDim2.fromScale(0.5, 0.86), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(110, 205, 80), ZIndex = 4, Parent = palco })
T.canto(ilhota, 12)
T.borda(ilhota, CONTORNO, 4)
local terra = T.novo("Frame", { Size = UDim2.new(0.86, 0, 0.9, 0), Position = UDim2.new(0.07, 0, 0.75, 0), BackgroundColor3 = Color3.fromRGB(150, 100, 60), ZIndex = 3, Parent = ilhota })
T.canto(terra, 10)
T.borda(terra, CONTORNO, 4)
T.novo("Frame", { Size = UDim2.new(0.5, 0, 0.7, 0), Position = UDim2.new(0.25, 0, 0.8, 0), BackgroundColor3 = Color3.fromRGB(120, 80, 50), ZIndex = 2, Parent = terra })
local escIlhota = T.escala(ilhota)
escIlhota.Scale = 0

local vps = {}
local function montarMonstros()
	local ok, Monstros = pcall(require, Shared.MonstrosAdapter)
	if not ok then return end
	local lista = Monstros.lista()
	if #lista == 0 then return end
	local posicoes = { { 0.24, 0.5, 0.42, 2 }, { 0.5, 0.42, 0.6, 3 }, { 0.76, 0.5, 0.42, 2 } }
	local usados = {}
	for i, pdef in ipairs(posicoes) do
		local id
		for _ = 1, 10 do
			id = lista[math.random(1, #lista)]
			if not usados[id] then break end
		end
		usados[id] = true
		local okM, m = pcall(Monstros.construir, id, pdef[4], CFrame.new(0, 0, 0), { brilhante = (i == 2 and math.random() < 0.25) })
		if okM and m then
			local holder = T.novo("Frame", { Size = UDim2.fromScale(pdef[3], pdef[3] * 1.9), Position = UDim2.fromScale(pdef[1], pdef[2]), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 5, Parent = palco })
			local asp = Instance.new("UIAspectRatioConstraint"); asp.AspectRatio = 1; asp.Parent = holder
			local vp = T.viewport(holder, m, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 })
			vp.vp.Ambient = Color3.fromRGB(190, 190, 205)
			vp.vp.LightColor = Color3.new(1, 1, 1)
			vp.angulo = (i - 2) * 0.7
			local nome = T.novo("TextLabel", { Size = UDim2.new(1.4, 0, 0.12, 0), Position = UDim2.new(-0.2, 0, 0.98, 0), Text = Monstros.nome(id, pdef[4]),
				TextColor3 = Color3.new(1, 1, 1), TextStrokeColor3 = CONTORNO, TextStrokeTransparency = 0, ZIndex = 6, Parent = holder })
			T.limiteTexto(nome, 20)
			local esc = T.escala(holder)
			esc.Scale = 0
			table.insert(vps, { vp = vp, holder = holder, esc = esc, fase = i, y = pdef[2] })
		end
	end
end
task.spawn(montarMonstros)

---------------------------------------------------------------------
-- SAUDAÇÃO COM O AVATAR
---------------------------------------------------------------------
local ola = T.novo("Frame", { Size = UDim2.fromOffset(250, 64), Position = UDim2.fromOffset(16, 16), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 6, Parent = raiz })
T.canto(ola, 14)
T.borda(ola, CONTORNO, 3)
local foto = T.novo("ImageLabel", { Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = CEU1, ZIndex = 7, Parent = ola })
T.canto(foto, 10)
task.spawn(function()
	local ok, img = pcall(Players.GetUserThumbnailAsync, Players, player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
	if ok then foto.Image = img end
end)
local olaTxt = T.novo("TextLabel", { Size = UDim2.new(1, -72, 0, 26), Position = UDim2.fromOffset(66, 6), Text = "Olá, " .. player.DisplayName .. "!", TextColor3 = CONTORNO, TextStrokeTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7, Parent = ola })
T.limiteTexto(olaTxt, 22)
local olaSub = T.novo("TextLabel", { Size = UDim2.new(1, -72, 0, 20), Position = UDim2.fromOffset(66, 34), Text = "Pronto para a aventura?", TextColor3 = Color3.fromRGB(90, 90, 130), TextStrokeTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7, Parent = ola })
T.limiteTexto(olaSub, 16)
ola.Position = UDim2.fromOffset(16, -90)

---------------------------------------------------------------------
-- BOTÕES
---------------------------------------------------------------------
local base = T.novo("Frame", { Size = UDim2.fromScale(0.5, 0.2), Position = UDim2.fromScale(0.5, 0.835), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 7, Parent = raiz })
local limB = Instance.new("UISizeConstraint"); limB.MaxSize = Vector2.new(560, 170); limB.Parent = base

local transicao -- definida mais abaixo
local function fechar(depois)
	if not Tela.aberta then return end
	Tela.aberta = false
	T.som("sucesso", 0.6, 1.1)
	transicao(function()
		-- com a tela coberta: some com o menu e devolve câmera e controles
		raiz.Visible = false
		camera.CameraType = Enum.CameraType.Custom
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then camera.CameraSubject = hum end
		pcall(function()
			local Hud = require(script.Parent.Hud)
			Hud.gui.Enabled = true
			Hud.entrada()
		end)
		-- controles por último e sem esperar para sempre
		task.spawn(function()
			pcall(function()
				local pm = player.PlayerScripts:WaitForChild("PlayerModule", 5)
				if pm then require(pm):GetControls():Enable() end
			end)
		end)
	end, function()
		gui:Destroy()
		Tela.aoFechar:Fire()
		N.titulo("BEM-VINDO!", "Clique em TREINAR para evoluir seu monstro", Color3.fromRGB(255, 205, 40), 3)
		if depois then depois() end
	end)
end

local jogar = T.botao({ Size = UDim2.fromScale(0.62, 0.62), Position = UDim2.fromScale(0.5, 0), AnchorPoint = Vector2.new(0.5, 0), Text = "▶  JOGAR", ZIndex = 8, Parent = base }, Color3.fromRGB(80, 200, 90), function() fechar() end)
T.limiteTexto(jogar, 54)
T.brilho(jogar)
local passes = T.botao({ Size = UDim2.fromScale(0.36, 0.32), Position = UDim2.fromScale(0.3, 0.98), AnchorPoint = Vector2.new(0.5, 1), Text = "👑 PASSES", ZIndex = 8, Parent = base }, Color3.fromRGB(255, 190, 40), function()
	fechar(function() if T.paineis.Passes then T.paineis.Passes.abrir() end end)
end)
T.limiteTexto(passes, 28)
local comoJogar = T.botao({ Size = UDim2.fromScale(0.36, 0.32), Position = UDim2.fromScale(0.7, 0.98), AnchorPoint = Vector2.new(0.5, 1), Text = "❔ COMO JOGAR", ZIndex = 8, Parent = base }, Color3.fromRGB(70, 160, 255), nil)
T.limiteTexto(comoJogar, 28)
local botoesEntrada = { jogar, passes, comoJogar }
for _, b in ipairs(botoesEntrada) do T.escala(b).Scale = 0 end

-- painel "como jogar"
local ajuda = T.novo("Frame", { Size = UDim2.fromScale(0.5, 0.56), Position = UDim2.fromScale(0.5, 0.52), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 20, Parent = raiz })
T.canto(ajuda, 18)
T.borda(ajuda, CONTORNO, 4)
local ajudaLim = Instance.new("UISizeConstraint"); ajudaLim.MaxSize = Vector2.new(620, 520); ajudaLim.Parent = ajuda
local ajudaTitulo = T.novo("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = Color3.fromRGB(70, 160, 255), ZIndex = 21, Parent = ajuda })
T.canto(ajudaTitulo, 18)
T.novo("TextLabel", { Size = UDim2.new(1, -20, 1, -12), Position = UDim2.fromOffset(10, 6), Text = "❔ Como jogar", ZIndex = 22, Parent = ajudaTitulo })
local itens = {
	"👆 Aperte TREINAR (ou clique no seu monstro) para ganhar moedas e XP.",
	"🎯 Chegue perto de um monstro e aperte E. Clique quando o anel encostar no círculo!",
	"🧬 Seu monstro evolui sozinho no nível 15 e no 35.",
	"⛵ Pegue um barco no porto. 🚀 O foguete do Prado leva ao espaço.",
	"🧗 Suba as torres de parkour e pegue as moedas.",
	"🪂 Com a asa delta, pule e aperte F no ar.",
	"🤝 Aperte T perto de alguém para trocar monstros.",
}
local listaAjuda = T.novo("Frame", { Size = UDim2.new(1, -36, 1, -130), Position = UDim2.fromOffset(18, 62), BackgroundTransparency = 1, ZIndex = 21, Parent = ajuda })
local la = Instance.new("UIListLayout"); la.Padding = UDim.new(0, 4); la.Parent = listaAjuda
for i, txt in ipairs(itens) do
	local l = T.novo("TextLabel", { Size = UDim2.new(1, 0, 1 / #itens, -4), Text = txt, TextColor3 = CONTORNO, TextStrokeTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, LayoutOrder = i, ZIndex = 22, Parent = listaAjuda })
	T.limiteTexto(l, 20)
end
T.botao({ Size = UDim2.fromOffset(170, 48), Position = UDim2.new(0.5, 0, 1, -14), AnchorPoint = Vector2.new(0.5, 1), Text = "Entendi!", ZIndex = 22, Parent = ajuda }, Color3.fromRGB(80, 200, 90), function()
	ajuda.Visible = false
end)
local escAjuda = T.escala(ajuda)
comoJogar.Activated:Connect(function()
	T.som("abrir", 0.4, 1.1)
	ajuda.Visible = not ajuda.Visible
	if ajuda.Visible then
		escAjuda.Scale = 0.6
		T.tween(escAjuda, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end)

-- dicas passando no rodapé
local dicas = {
	"Dica: monstros ✨ brilhantes valem muito mais na troca!",
	"Dica: os chefes das arenas dão muitas gemas.",
	"Dica: baús do tesouro aparecem pelas ilhas.",
	"Dica: a Lua de Queijo tem gravidade baixa. Pule bem alto!",
	"Dica: volte todo dia para pegar a recompensa diária.",
}
local dicaL = T.novo("TextLabel", { Size = UDim2.new(0.7, 0, 0, 26), Position = UDim2.new(0.5, 0, 1, -10), AnchorPoint = Vector2.new(0.5, 1), Text = dicas[1],
	TextColor3 = Color3.new(1, 1, 1), TextStrokeColor3 = CONTORNO, TextStrokeTransparency = 0, ZIndex = 6, Parent = raiz })
T.limiteTexto(dicaL, 20)
task.spawn(function()
	local i = 1
	while gui.Parent do
		task.wait(4)
		i = i % #dicas + 1
		T.tween(dicaL, 0.25, { TextTransparency = 1, TextStrokeTransparency = 1 }).Completed:Wait()
		dicaL.Text = dicas[i]
		T.tween(dicaL, 0.25, { TextTransparency = 0, TextStrokeTransparency = 0 })
	end
end)

---------------------------------------------------------------------
-- TRANSIÇÃO PARA O JOGO: a tela clareia, troca o menu pelo jogo e volta.
-- Tudo protegido: mesmo se der erro no meio, a tela some e o jogo continua.
---------------------------------------------------------------------
function transicao(meio, fim)
	local guiT = T.gui("TransicaoJogo", 120)
	local veu = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = CEU2, BackgroundTransparency = 1, Active = true, Parent = guiT })
	-- trava de segurança: em 3 segundos o véu some de qualquer jeito
	task.delay(3, function()
		if guiT.Parent then
			warn("[TelaInicio] transição demorou, fechando à força")
			guiT:Destroy()
		end
	end)
	T.tween(veu, 0.25, { BackgroundTransparency = 0 })
	task.wait(0.27)
	local ok, err = pcall(meio)
	if not ok then warn("[TelaInicio] erro ao abrir o jogo: " .. tostring(err)) end
	task.wait(0.1)
	if veu.Parent then T.tween(veu, 0.35, { BackgroundTransparency = 1 }) end
	task.wait(0.37)
	guiT:Destroy()
	local ok2, err2 = pcall(fim)
	if not ok2 then warn("[TelaInicio] erro depois de abrir o jogo: " .. tostring(err2)) end
end

---------------------------------------------------------------------
-- ENTRADA (quando a tela de carregamento some)
---------------------------------------------------------------------
local function entrada()
	-- letras caindo uma por uma
	for i, l in ipairs(letras) do
		task.delay(0.06 * i, function()
			l.holder.Rotation = math.random(-25, 25)
			T.tween(l.esc, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
			T.tween(l.holder, 0.45, { Rotation = 0 }, Enum.EasingStyle.Back)
			T.som("clique", 0.15, 1 + i * 0.05)
		end)
	end
	task.delay(0.06 * #letras + 0.2, function()
		T.tween(escCursor, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
		T.tween(sub, 0.4, { TextTransparency = 0, TextStrokeTransparency = 0 })
		T.tween(ola, 0.5, { Position = UDim2.fromOffset(16, 16) }, Enum.EasingStyle.Back)
		T.tween(escIlhota, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	task.delay(0.06 * #letras + 0.45, function()
		for i, v in ipairs(vps) do
			task.delay(i * 0.12, function() T.tween(v.esc, 0.45, { Scale = 1 }, Enum.EasingStyle.Back) end)
		end
		for i, b in ipairs(botoesEntrada) do
			task.delay(0.3 + i * 0.1, function() T.tween(T.escala(b), 0.4, { Scale = 1 }, Enum.EasingStyle.Back) end)
		end
	end)
end
task.spawn(function()
	-- espera a tela de carregamento sumir
	local pg = player:WaitForChild("PlayerGui")
	local t = 0
	while pg:FindFirstChild("Carregando") and t < 90 do t += task.wait(0.1) end
	entrada()
end)

---------------------------------------------------------------------
-- CÂMERA PASSEANDO PELO PRADO
---------------------------------------------------------------------
local prado = Ilhas.porId.Prado
task.spawn(function()
	repeat task.wait(0.2) until workspace:GetAttribute("MapaPronto") or not Tela.aberta
	if not Tela.aberta then return end
	pcall(function()
		local pm = player.PlayerScripts:WaitForChild("PlayerModule", 5)
		if pm and Tela.aberta then require(pm):GetControls():Disable() end
	end)
	local t0 = os.clock()
	local con
	con = RunService.RenderStepped:Connect(function()
		if not Tela.aberta then con:Disconnect() return end
		camera.CameraType = Enum.CameraType.Scriptable
		local a = (os.clock() - t0) * 0.05
		local r = prado.raio * 0.6
		local pos = prado.centro + Vector3.new(math.cos(a) * r, 80 + math.sin(a * 2) * 12, math.sin(a) * r)
		camera.CFrame = CFrame.lookAt(pos, prado.centro + Vector3.new(0, 10, 0))
	end)
end)

---------------------------------------------------------------------
-- ANIMAÇÃO CONTÍNUA
---------------------------------------------------------------------
local conAnim
conAnim = RunService.RenderStepped:Connect(function(dt)
	if not gui.Parent then conAnim:Disconnect() return end
	local t = os.clock()
	for _, l in ipairs(letras) do
		if l.esc.Scale > 0.95 then
			l.bloco.Position = UDim2.new(0, 0, 0, math.sin(t * 3 + l.fase) * 5)
			l.bloco.Rotation = math.sin(t * 2 + l.fase) * 3
		end
	end
	cursor.Rotation = math.sin(t * 6) * 10
	cursor.Position = UDim2.new(0.86, 0, 0.6, math.abs(math.sin(t * 5)) * -8)
	for _, n in ipairs(nuvens) do
		n.x += n.vel * dt
		if n.x > 1.2 then n.x = -0.2 end
		n.f.Position = UDim2.new(n.x, 0, n.f.Position.Y.Scale, 0)
	end
	for _, c in ipairs(cubos) do
		c.y -= c.vel * dt
		if c.y < -0.05 then c.y = 1.05; c.x = math.random() end
		c.f.Position = UDim2.fromScale(c.x + math.sin(t + c.x * 10) * 0.01, c.y)
		c.f.Rotation += c.giro * dt
	end
	for _, v in ipairs(vps) do
		v.vp.girar(dt * 0.6)
		-- pulinho de monstro (sobe rápido, cai e "amassa" um pouco)
		local pulo = math.abs(math.sin(t * 2.2 + v.fase * 1.3))
		v.holder.Position = UDim2.new(v.holder.Position.X.Scale, 0, v.y, -pulo * 22)
	end
	ilhota.Position = UDim2.new(0.5, 0, 0.86, math.sin(t * 1.2) * 3)
	if Tela.aberta and not jogar:GetAttribute("Hover") then
		local esc = T.escala(jogar)
		if esc.Scale > 0.95 then esc.Scale = 1 + math.sin(t * 3) * 0.035 end
	end
end)
jogar.MouseEnter:Connect(function() jogar:SetAttribute("Hover", true) end)
jogar.MouseLeave:Connect(function() jogar:SetAttribute("Hover", false) end)

return Tela
