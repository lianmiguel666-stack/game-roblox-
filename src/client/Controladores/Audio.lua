-- Audio.lua (cliente) — toda a música e os sons do jogo num lugar só.
--   • música de cada ilha, música calma no mar/barco, música de batalha e de chefe (troca suave)
--   • sons de batalha, chefes, pincel, asa delta, barco, lançador, poderes, ovos, capturas...
--   • botão 🎵 no canto de cima (direita) para ligar/desligar a música e mudar o volume
-- A lista de músicas e sons fica em Shared/Sons.lua. Este arquivo só ESCUTA o que já acontece
-- no jogo (eventos do servidor e atributos), então quase não mexe nos outros arquivos.
--
-- Outros scripts podem tocar um som assim:
--   require(Controladores.Audio).tocar("vitoria")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Shared = RS:WaitForChild("Shared")
local Sons = require(Shared.Sons)
local Net = require(Shared.Net)

local player = Players.LocalPlayer
local UI = script.Parent.Parent.UI
local Estado = require(script.Parent.Parent.Estado)
local T = require(UI.Tema)

local Audio = {}
Audio.aoMudarMusica = Instance.new("BindableEvent")
Audio.musicaAtual = nil -- nome da música tocando agora

---------------------------------------------------------------------
-- GRUPOS DE VOLUME (Música e Efeitos)
---------------------------------------------------------------------
local function grupo(nome)
	local g = SoundService:FindFirstChild(nome)
	if not (g and g:IsA("SoundGroup")) then
		g = Instance.new("SoundGroup")
		g.Name = nome
		g.Parent = SoundService
	end
	return g
end
local gMusica, gEfeitos = grupo("Musica"), grupo("Efeitos")
Audio.grupoMusica, Audio.grupoEfeitos = gMusica, gEfeitos

local pasta = Instance.new("Folder")
pasta.Name = "SonsDoJogo"
pasta.Parent = SoundService

local opcoes = { musica = Sons.PADRAO.musica, volMusica = Sons.PADRAO.volMusica, volEfeitos = Sons.PADRAO.volEfeitos }
Audio.opcoes = opcoes

local function aplicarVolumes()
	gMusica.Volume = opcoes.musica and opcoes.volMusica or 0
	gEfeitos.Volume = opcoes.volEfeitos
end
aplicarVolumes()

---------------------------------------------------------------------
-- IDS QUE NÃO CARREGAM: pula para o próximo da lista
---------------------------------------------------------------------
local ruins = {} -- [id] = true quando o Roblox disse que não dá para carregar

local function marcarSeFalhar(som, id)
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync({ som }, function(_, status)
				if status == Enum.AssetFetchStatus.Failure then
					if not ruins[id] then warn("[Audio] não carregou, usando o próximo da lista: " .. id) end
					ruins[id] = true
				end
			end)
		end)
	end)
end

local function primeiroBom(lista)
	for _, id in ipairs(lista) do
		if not ruins[id] then return id end
	end
	return lista[#lista]
end

---------------------------------------------------------------------
-- EFEITOS
---------------------------------------------------------------------
local modelos = {} -- [id] = Sound (molde já carregado, a gente clona)
local function molde(id)
	local s = modelos[id]
	if not s then
		s = Instance.new("Sound")
		s.Name = "Molde"
		s.SoundId = id
		s.SoundGroup = gEfeitos
		s.Parent = pasta
		modelos[id] = s
		marcarSeFalhar(s, id)
	end
	return s
end

-- já deixa todos os efeitos testados/carregados no começo (são curtinhos)
task.spawn(function()
	for _, e in pairs(Sons.EFEITOS) do
		for _, id in ipairs(e.ids) do molde(id) end
		task.wait()
	end
end)

local function tomDe(e)
	local t = e.tom
	if not t then return 1 end
	return t[1] + math.random() * ((t[2] or t[1]) - t[1])
end

local ultimaVez = {}
-- opts: { vol = multiplicador, tom = velocidade fixa, intervalo = segundos mínimos entre dois iguais }
function Audio.tocar(nome, opts)
	local e = Sons.EFEITOS[nome]
	if not e or opcoes.volEfeitos <= 0 then return end
	opts = opts or {}
	if opts.intervalo then
		if ultimaVez[nome] and os.clock() - ultimaVez[nome] < opts.intervalo then return end
		ultimaVez[nome] = os.clock()
	end
	local id = primeiroBom(e.ids)
	local s = molde(id):Clone()
	s.Name = nome
	s.Volume = (e.vol or 0.5) * (opts.vol or 1)
	s.PlaybackSpeed = opts.tom or tomDe(e)
	s.Looped = false
	s.Parent = pasta
	s:Play()
	s.Ended:Once(function() s:Destroy() end)
	Debris:AddItem(s, 12)
	return s
end

-- sons contínuos (vento da asa delta, água do barco)
local loops = {}
function Audio.loop(nome, ligado, vol)
	local s = loops[nome]
	if ligado then
		local e = Sons.EFEITOS[nome]
		if not e then return end
		if not s then
			s = molde(primeiroBom(e.ids)):Clone()
			s.Name = "Loop_" .. nome
			s.Looped = true
			s.PlaybackSpeed = tomDe(e)
			s.Volume = 0
			s.Parent = pasta
			loops[nome] = s
			s:Play()
		end
		s.Volume = (e.vol or 0.3) * (vol or 1)
	elseif s then
		loops[nome] = nil
		local tw = TweenService:Create(s, TweenInfo.new(0.4), { Volume = 0 })
		tw:Play()
		tw.Completed:Once(function() s:Destroy() end)
	end
end

---------------------------------------------------------------------
-- MÚSICA (troca suave de um lugar para outro)
---------------------------------------------------------------------
local faixas = {} -- [id] = Sound
local tocando = nil -- Sound tocando agora
local lugarAtual = nil
local pedido = 0

local function somFaixa(id)
	local s = faixas[id]
	if not s then
		s = Instance.new("Sound")
		s.Name = "Musica"
		s.SoundId = id
		s.Looped = true
		s.Volume = 0
		s.SoundGroup = gMusica
		s.Parent = pasta
		faixas[id] = s
		marcarSeFalhar(s, id)
	end
	return s
end

local function esperarCarregar(s, id, tempo)
	local t0 = os.clock()
	while not s.IsLoaded and not ruins[id] and os.clock() - t0 < tempo do task.wait(0.2) end
	return s.IsLoaded
end

local function sumir(s)
	local tw = TweenService:Create(s, TweenInfo.new(1.4), { Volume = 0 })
	tw:Play()
	tw.Completed:Once(function()
		if tocando ~= s then s:Pause() end -- pausa e lembra onde parou
	end)
end

local function tocarLugar(lugar)
	if lugar == lugarAtual then return end
	lugarAtual = lugar
	pedido += 1
	local meu = pedido
	local lista = Sons.MUSICAS[lugar] or Sons.MUSICAS.Prado
	task.spawn(function()
		local escolhido, nome
		for tentativa = 1, 2 do -- 2ª volta: dá mais tempo para internet lenta
			for _, faixa in ipairs(lista) do
				local id = faixa[1]
				if not ruins[id] then
					local s = somFaixa(id)
					if s.IsLoaded or esperarCarregar(s, id, tentativa == 1 and 6 or 15) then
						escolhido, nome = s, faixa[2]
						break
					end
				end
				if meu ~= pedido then return end
			end
			if escolhido then break end
		end
		if meu ~= pedido then return end
		local velho = tocando
		tocando = escolhido
		if velho and velho ~= escolhido then sumir(velho) end
		Audio.musicaAtual = nome
		Audio.aoMudarMusica:Fire(nome, lugar)
		if not escolhido then return end
		if lugar == "Batalha" or lugar == "Chefe" then escolhido.TimePosition = 0 end
		if not escolhido.IsPlaying then
			if escolhido.TimePosition > 0 then escolhido:Resume() else escolhido:Play() end -- continua de onde parou
		end
		local alvo = Sons.VOLUME_MUSICA[lugar] or Sons.VOLUME_MUSICA_PADRAO
		TweenService:Create(escolhido, TweenInfo.new(lugar == "Chefe" and 0.6 or 1.6), { Volume = alvo }):Play()
	end)
end

---------------------------------------------------------------------
-- EM QUE LUGAR O JOGADOR ESTÁ? (decide a música)
---------------------------------------------------------------------
local batalha = nil -- { chefe = bool, meuLado = "A"/"B" }

local okTela, Tela = pcall(require, UI.TelaInicio)
if not okTela then Tela = nil end

local function barcoDe(seat)
	local m = seat and seat:FindFirstAncestorWhichIsA("Model")
	while m do
		if m:FindFirstChild("Casco") or m:GetAttribute("Velocidade") then return m end
		m = m.Parent and m.Parent:FindFirstAncestorWhichIsA("Model")
	end
	return nil
end

local function humanoide()
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function distAte(pos)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	return hrp and (hrp.Position - pos).Magnitude or math.huge
end

local function lugarAgora()
	if Tela and Tela.aberta then return "Inicio" end
	if batalha and player:GetAttribute("EmBatalha") ~= false then
		return batalha.chefe and "Chefe" or "Batalha"
	end
	-- chefe gigante do mar (RaidMar) perto: música de chefe
	local posChefe = workspace:GetAttribute("ChefeMarAtivo") and workspace:GetAttribute("ChefeMarPosicao")
	if typeof(posChefe) == "Vector3" and distAte(posChefe) < 450 then return "Chefe" end
	local hum = humanoide()
	if hum and hum.SeatPart and barcoDe(hum.SeatPart) then return "Mar" end
	local ilha = player:GetAttribute("IlhaAtual")
	if ilha == "Mar" then return "Mar" end
	if ilha and Sons.MUSICAS[ilha] then return ilha end
	return "Prado"
end

task.spawn(function()
	while true do
		local ok, lugar = pcall(lugarAgora)
		if ok then tocarLugar(lugar) end
		task.wait(0.4)
	end
end)

---------------------------------------------------------------------
-- BATALHA E CHEFES
---------------------------------------------------------------------
Net.get("BatalhaEvento").OnClientEvent:Connect(function(tipo, dados, meuLado)
	dados = dados or {}
	if tipo == "inicio" then
		batalha = { chefe = dados.tipo == "Chefe", meuLado = meuLado }
		Audio.tocar("batalha_inicio")
		if batalha.chefe then
			Audio.tocar("chefe_rugido")
			task.delay(0.25, function() Audio.tocar("chefe_boom") end)
		end
		tocarLugar(batalha.chefe and "Chefe" or "Batalha")
	elseif not batalha then
		return
	elseif tipo == "golpe" then
		if dados.tipo == "clique" then
			Audio.tocar("golpe_clique", { intervalo = 0.07 })
		elseif dados.tipo == "especial" then
			Audio.tocar("especial")
			task.delay(0.7, function() Audio.tocar("especial_boom") end)
		else
			Audio.tocar("golpe")
			task.delay(0.35, function() Audio.tocar("impacto", { vol = dados.crit and 1.4 or 1 }) end)
		end
	elseif tipo == "desmaio" then
		task.delay(0.45, function() Audio.tocar("desmaio") end)
	elseif tipo == "fim" then
		local venceu = dados.vencedor == batalha.meuLado
		Audio.tocar(venceu and "vitoria" or "derrota")
		local essa = batalha
		task.delay(3.2, function()
			if batalha == essa then batalha = nil end
		end)
	end
end)
player:GetAttributeChangedSignal("EmBatalha"):Connect(function()
	if player:GetAttribute("EmBatalha") == false and batalha then
		local essa = batalha
		task.delay(3.5, function() if batalha == essa then batalha = nil end end)
	end
end)

-- chefe do mar apareceu: rugido (mais alto se estiver perto)
workspace:GetAttributeChangedSignal("ChefeMarAtivo"):Connect(function()
	if not workspace:GetAttribute("ChefeMarAtivo") then return end
	task.wait(0.2)
	local pos = workspace:GetAttribute("ChefeMarPosicao")
	local d = typeof(pos) == "Vector3" and distAte(pos) or math.huge
	Audio.tocar("chefe_rugido", { vol = d < 450 and 1 or 0.4 })
	if d < 450 then task.delay(0.25, function() Audio.tocar("chefe_boom") end) end
end)

---------------------------------------------------------------------
-- PODERES DOS MONSTROS (o servidor marca Poder_<id> no jogador quando usa)
---------------------------------------------------------------------
do
	local okP, Poderes = pcall(require, Shared:WaitForChild("Poderes", 5))
	if okP and type(Poderes) == "table" and Poderes.LISTA then
		for id in pairs(Poderes.LISTA) do
			player:GetAttributeChangedSignal("Poder_" .. id):Connect(function()
				if player:GetAttribute("Poder_" .. id) == nil then return end
				if Sons.EFEITOS["poder_" .. id] then Audio.tocar("poder_" .. id) else Audio.tocar("poder_generico") end
			end)
		end
	end
end

---------------------------------------------------------------------
-- FERRAMENTAS: pincel, asa delta, barco, lançador
---------------------------------------------------------------------

Net.get("BlocoPintado").OnClientEvent:Connect(function(pos, _, quem)
	if quem == player.UserId then
		Audio.tocar("pincel_pintar", { intervalo = 0.05 })
	elseif typeof(pos) == "Vector3" then
		local d = distAte(pos)
		if d < 60 then Audio.tocar("pincel_pintar", { vol = 0.5 * (1 - d / 60), intervalo = 0.1 }) end
	end
end)
Net.get("BlocoQuebrado").OnClientEvent:Connect(function(pos)
	if typeof(pos) ~= "Vector3" then return end
	local d = distAte(pos)
	if d < 80 then Audio.tocar("pincel_quebrar", { vol = d < 25 and 1 or (1 - d / 80), intervalo = 0.05 }) end
end)

-- trocar o modo do pincel (G ou o botão ⛏️)
local function olharFerramenta(t)
	if not (t:IsA("Tool") and t.Name == "Pincel") or t:GetAttribute("_somLigado") then return end
	t:SetAttribute("_somLigado", true)
	t:GetAttributeChangedSignal("Modo"):Connect(function() Audio.tocar("pincel_modo", { intervalo = 0.2 }) end)
	t.Equipped:Connect(function() Audio.tocar("pincel_modo", { vol = 0.6, intervalo = 0.2 }) end)
end
local function olharMochila(c)
	if not c then return end
	for _, t in ipairs(c:GetChildren()) do olharFerramenta(t) end
	c.ChildAdded:Connect(olharFerramenta)
end

-- asa delta (atributo "Planando" no personagem) e barco (sentado num barco)
local conBarco
local function ligarPersonagem(char)
	olharMochila(player:WaitForChild("Backpack"))
	olharMochila(char)
	Audio.loop("asa_vento", false)
	Audio.loop("barco_agua", false)
	char:GetAttributeChangedSignal("Planando"):Connect(function()
		if char:GetAttribute("Planando") then
			Audio.tocar("asa_abrir")
			Audio.loop("asa_vento", true)
		else
			Audio.loop("asa_vento", false)
		end
	end)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	hum.Seated:Connect(function(sentou, assento)
		if conBarco then conBarco:Disconnect() conBarco = nil end
		local barco = sentou and barcoDe(assento)
		if not barco then
			Audio.loop("barco_agua", false)
			return
		end
		Audio.tocar("barco_entrar")
		conBarco = RunService.Heartbeat:Connect(function()
			local casco = barco.PrimaryPart or barco:FindFirstChild("Casco")
			if not barco.Parent or not casco or hum.SeatPart ~= assento then
				Audio.loop("barco_agua", false)
				if conBarco then conBarco:Disconnect() conBarco = nil end
				return
			end
			local vel = casco.AssemblyLinearVelocity.Magnitude
			if vel > 4 then
				Audio.loop("barco_agua", true, math.clamp(vel / 60, 0.3, 1.2))
			else
				Audio.loop("barco_agua", false)
			end
		end)
	end)
end
player.CharacterAdded:Connect(ligarPersonagem)
if player.Character then task.spawn(ligarPersonagem, player.Character) end

Net.get("Lancar").OnClientEvent:Connect(function() Audio.tocar("lancador") end)

---------------------------------------------------------------------
-- OUTROS MOMENTOS: captura, ovo, evolução, ilha nova, baú, moedinha
---------------------------------------------------------------------
Net.get("CapturaResultado").OnClientEvent:Connect(function(r)
	if type(r) ~= "table" then return end
	task.delay(0.3, function() Audio.tocar(r.sucesso and "captura_ok" or "captura_falhou") end)
end)
Net.get("Evoluiu").OnClientEvent:Connect(function()
	if not batalha then Audio.tocar("evolucao") end
end)
Net.get("IlhaNova").OnClientEvent:Connect(function() Audio.tocar("ilha_nova") end)
Net.get("MoedaPega").OnClientEvent:Connect(function() Audio.tocar("moeda", { intervalo = 0.05 }) end)
Net.get("Efeito").OnClientEvent:Connect(function(tipo, a)
	if tipo == "Bau" and typeof(a) == "Vector3" and distAte(a) < 60 then
		Audio.tocar("bau")
	elseif (tipo == "Confete" or tipo == "Renascer") and a == player then
		Audio.tocar("confete")
	end
end)

-- ovo aberto: o contador de ovos do perfil sobe
local ovosAntes
Estado.quandoPronto(function(p)
	local n = p and p.stats and p.stats.ovos
	if type(n) ~= "number" then return end
	if ovosAntes and n > ovosAntes then Audio.tocar("ovo") end
	ovosAntes = n
end)

---------------------------------------------------------------------
-- OPÇÕES: carregar do perfil e salvar
---------------------------------------------------------------------
local carregouOpcoes = false
local salvarPendente = false
local function salvar()
	if salvarPendente then return end
	salvarPendente = true
	task.delay(2, function()
		salvarPendente = false
		pcall(function() Net.get("SalvarAudio"):FireServer(opcoes) end)
	end)
end

local atualizarPainel -- definida mais abaixo
Estado.quandoPronto(function(p)
	if carregouOpcoes or type(p) ~= "table" then return end
	carregouOpcoes = true
	local a = p.audio
	if type(a) == "table" then
		if type(a.musica) == "boolean" then opcoes.musica = a.musica end
		if type(a.volMusica) == "number" then opcoes.volMusica = math.clamp(a.volMusica, 0, 1) end
		if type(a.volEfeitos) == "number" then opcoes.volEfeitos = math.clamp(a.volEfeitos, 0, 1) end
		aplicarVolumes()
		if atualizarPainel then atualizarPainel() end
	end
end)

function Audio.definir(chave, valor)
	opcoes[chave] = valor
	aplicarVolumes()
	if atualizarPainel then atualizarPainel() end
	salvar()
end

---------------------------------------------------------------------
-- BOTÃO 🎵 E PAINEL DE SOM
---------------------------------------------------------------------
do
	local okHud, Hud = pcall(require, UI.Hud)
	if not okHud then Hud = nil end
	local gui = (Hud and Hud.gui) or T.gui("Sons", 5)

	-- moldura: a escala da tela fica nela (o botão usa a própria escala para o efeito de apertar)
	local moldura = T.novo("Frame", { Name = "BotaoSom", Size = UDim2.fromOffset(52, 52), AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 60), BackgroundTransparency = 1, Parent = gui })
	local escBotao = T.escala(moldura)
	local botao = T.botao({ Size = UDim2.fromScale(1, 1), Text = "🎵", TextStrokeTransparency = 1, Parent = moldura }, T.cores.roxo)

	local painel = T.painel(gui, "🎵 SONS", UDim2.fromOffset(420, 330), T.cores.roxo)
	local c = T.lista(painel.conteudo, 10)

	local function linha(ordem)
		return T.novo("Frame", { Size = UDim2.new(1, -12, 0, 52), BackgroundTransparency = 1, LayoutOrder = ordem, ZIndex = 22, Parent = c })
	end

	-- música ligada/desligada
	local l1 = linha(1)
	T.novo("TextLabel", { Size = UDim2.new(0.45, 0, 0.7, 0), Position = UDim2.fromScale(0, 0.15), Text = "Música", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22, Parent = l1 })
	local botaoMusica = T.botao({ Size = UDim2.new(0.5, 0, 1, -6), Position = UDim2.new(0.5, 0, 0, 3), Text = "", ZIndex = 23, Parent = l1 }, T.cores.verde, function()
		Audio.definir("musica", not opcoes.musica)
	end)

	-- barrinha de volume com - e +
	local function controleVolume(ordem, titulo, chave)
		local l = linha(ordem)
		T.novo("TextLabel", { Size = UDim2.new(0.45, 0, 0.6, 0), Position = UDim2.fromScale(0, 0.2), Text = titulo, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22, Parent = l })
		local menos = T.botao({ Size = UDim2.fromOffset(40, 40), Position = UDim2.new(0.45, 0, 0.5, -20), Text = "−", ZIndex = 23, Parent = l }, T.cores.fundo3, function()
			Audio.definir(chave, math.clamp(math.floor(opcoes[chave] * 10 + 0.5) / 10 - 0.1, 0, 1))
		end)
		local fundo = T.novo("Frame", { Size = UDim2.new(0.55, -100, 0, 16), Position = UDim2.new(0.45, 48, 0.5, -8), BackgroundColor3 = T.cores.escuro, ZIndex = 23, Parent = l })
		T.canto(fundo, UDim.new(0.5, 0))
		local cheio = T.novo("Frame", { Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = T.cores.amarelo, ZIndex = 24, Parent = fundo })
		T.canto(cheio, UDim.new(0.5, 0))
		local mais = T.botao({ Size = UDim2.fromOffset(40, 40), Position = UDim2.new(1, -40, 0.5, -20), Text = "+", ZIndex = 23, Parent = l }, T.cores.fundo3, function()
			Audio.definir(chave, math.clamp(math.floor(opcoes[chave] * 10 + 0.5) / 10 + 0.1, 0, 1))
		end)
		menos.Name, mais.Name = "Menos", "Mais"
		return cheio
	end
	local barraMusica = controleVolume(2, "Volume da música", "volMusica")
	local barraEfeitos = controleVolume(3, "Volume dos sons", "volEfeitos")

	local l4 = linha(4)
	local agora = T.novo("TextLabel", { Size = UDim2.fromScale(1, 0.7), Position = UDim2.fromScale(0, 0.15), Text = "", Font = T.FONTE2,
		TextColor3 = Color3.fromRGB(220, 210, 255), ZIndex = 22, Parent = l4 })

	atualizarPainel = function()
		botaoMusica.Text = opcoes.musica and "LIGADA ✅" or "DESLIGADA ❌"
		botaoMusica.BackgroundColor3 = opcoes.musica and T.cores.verde or T.cores.vermelho
		barraMusica.Size = UDim2.fromScale(opcoes.volMusica, 1)
		barraEfeitos.Size = UDim2.fromScale(opcoes.volEfeitos, 1)
		botao.Text = (opcoes.musica and opcoes.volMusica > 0) and "🎵" or "🔇"
		agora.Text = Audio.musicaAtual and ("Tocando: " .. Audio.musicaAtual) or ""
	end
	atualizarPainel()
	Audio.aoMudarMusica.Event:Connect(function() atualizarPainel() end)

	botao.Activated:Connect(function() painel.alternar() end)

	-- fica no canto de cima, à direita, acompanhando o HUD que se ajusta à tela
	if Hud and Hud.aoLayout then
		local function seguir(area)
			if type(area) ~= "table" then return end
			local larg = area.tela and area.tela.X or workspace.CurrentCamera.ViewportSize.X
			escBotao.Scale = area.escalaMenu or 1
			moldura.Position = UDim2.fromOffset(larg - (area.direita or 0) - 10, (area.topo or 52) + 4)
		end
		Hud.aoLayout.Event:Connect(seguir)
		if Hud.area and Hud.area.tela then seguir(Hud.area) end
		if Hud.aoMostrar then
			Hud.aoMostrar.Event:Connect(function(visivel) moldura.Visible = visivel end)
		end
	end
end

return Audio
