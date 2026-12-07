-- Troca.lua — troca de monstros, moedas e gemas entre dois jogadores.
--
-- Segurança (contra golpe e duplicação):
--  • tudo é decidido no servidor; o cliente só pede ações
--  • qualquer mudança na oferta tira o "Pronto" e o "Confirmar" dos DOIS e avisa na tela
--  • depois que os dois marcam Pronto, o botão Confirmar só libera depois de alguns segundos
--  • o Confirmar leva a "versão" da oferta: se algo mudou no último instante, não vale
--  • na hora de trocar, o servidor confere de novo se os monstros e o dinheiro ainda existem,
--    se cabe no inventário, e faz tudo de uma vez (sem esperar nada no meio); depois salva os dois
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Net = require(Shared.Net)
local Monstros = require(Shared.MonstrosAdapter)
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)
local Equipe = require(script.Parent.Equipe)
local Interacoes = require(script.Parent.Interacoes)
local Batalha = require(script.Parent.Batalha)

local Troca = {}
local C = Config.TROCA
local sessoes = {}   -- [player] = sessão
local convites = {}  -- [alvo] = { de = player, ate = os.clock() }
local ultimoConvite = {}

local function outro(s, pl)
	return s.a == pl and s.b or s.a
end

local function aviso(pl, txt, tipo)
	Economia.aviso(pl, txt, tipo or "info")
end

local function ocupado(pl)
	return sessoes[pl] ~= nil or pl:GetAttribute("EmBatalha") or Batalha.ocupado(pl)
end

---------------------------------------------------------------------
-- ESTADO PARA OS CLIENTES
---------------------------------------------------------------------
local function lado(s, pl)
	local p = Dados.perfil(pl)
	local o = s.oferta[pl]
	local lista = {}
	for _, uid in ipairs(o.monstros) do
		local m = p and p.monstros[uid]
		if m then
			table.insert(lista, { uid = uid, id = m.id, nivel = m.nivel, estagio = m.estagio, brilhante = m.brilhante, apelido = m.apelido })
		end
	end
	return { nome = pl.DisplayName, userId = pl.UserId, monstros = lista, moedas = o.moedas, gemas = o.gemas,
		pronto = s.pronto[pl] == true, confirmado = s.confirmado[pl] == true }
end

local function enviar(s)
	for _, pl in ipairs({ s.a, s.b }) do
		if pl.Parent then
			local falta = 0
			if s.fase == "conferindo" then falta = math.max(0, C.CONTAGEM - (os.clock() - s.inicioConferir)) end
			Net.get("TrocaEstado"):FireClient(pl, {
				eu = lado(s, pl), outro = lado(s, outro(s, pl)),
				fase = s.fase, versao = s.versao, falta = falta,
			})
		end
	end
end

local function fechar(s, motivo)
	if s.fechada then return end
	s.fechada = true
	for _, pl in ipairs({ s.a, s.b }) do
		if sessoes[pl] == s then sessoes[pl] = nil end
		if pl.Parent then
			Net.get("TrocaEstado"):FireClient(pl, nil)
			if motivo then aviso(pl, motivo, "info") end
		end
	end
end

-- algo mudou na oferta: ninguém fica pronto, todo mundo é avisado
local function mudou(s, quem)
	s.versao += 1
	local estavaConferindo = s.fase == "conferindo" or s.pronto[s.a] or s.pronto[s.b]
	s.pronto = {}
	s.confirmado = {}
	s.fase = "montando"
	if estavaConferindo then
		local o = outro(s, quem)
		aviso(o, "⚠️ " .. quem.DisplayName .. " changed the offer! Check it again.", "erro")
	end
	enviar(s)
end

---------------------------------------------------------------------
-- EXECUTAR A TROCA (tudo de uma vez, sem yield)
---------------------------------------------------------------------
local function validarLado(s, pl, p)
	local o = s.oferta[pl]
	for _, uid in ipairs(o.monstros) do
		if not p.monstros[uid] then return false, "a monster in the offer doesn't exist anymore" end
	end
	if p.moedas < o.moedas or p.gemas < o.gemas then return false, "not enough coins or gems" end
	if Equipe.contar(p) - #o.monstros < 1 then return false, "each player needs to keep at least 1 monster" end
	return true
end

local function executar(s)
	local a, b = s.a, s.b
	local pa, pb = Dados.perfil(a), Dados.perfil(b)
	if not pa or not pb then return fechar(s, "Trade canceled.") end
	local okA, errA = validarLado(s, a, pa)
	local okB, errB = validarLado(s, b, pb)
	if not okA or not okB then
		return fechar(s, "Trade canceled: " .. (errA or errB) .. ".")
	end
	local oa, ob = s.oferta[a], s.oferta[b]
	if Equipe.contar(pa) - #oa.monstros + #ob.monstros > Config.INVENTARIO_MAX
		or Equipe.contar(pb) - #ob.monstros + #oa.monstros > Config.INVENTARIO_MAX then
		return fechar(s, "Trade canceled: inventory full.")
	end
	-- tira tudo primeiro, depois entrega (assim um monstro nunca existe nos dois lados)
	local deA, deB = {}, {}
	for _, uid in ipairs(oa.monstros) do table.insert(deA, pa.monstros[uid]); pa.monstros[uid] = nil end
	for _, uid in ipairs(ob.monstros) do table.insert(deB, pb.monstros[uid]); pb.monstros[uid] = nil end
	pa.moedas -= oa.moedas
	pa.gemas -= oa.gemas
	pb.moedas -= ob.moedas
	pb.gemas -= ob.gemas
	local function entregar(pl, p, lista)
		for _, m in ipairs(lista) do
			local copia = Util.copiar(m)
			copia.apelido = nil
			p.monstros[Dados.novoUid(pl)] = copia
			p.colecao[copia.id] = true
		end
	end
	entregar(a, pa, deB)
	entregar(b, pb, deA)
	pa.moedas += ob.moedas
	pa.gemas += ob.gemas
	pb.moedas += oa.moedas
	pb.gemas += oa.gemas
	for _, pl in ipairs({ a, b }) do
		local p = Dados.perfil(pl)
		Equipe.limpar(p)
		if #p.equipe == 0 then
			for uid in pairs(p.monstros) do table.insert(p.equipe, uid); p.lider = uid; break end
		end
		p.stats.trocas = (p.stats.trocas or 0) + 1
		Dados.sujo(pl)
	end
	print(("[Troca] %s (%d) <-> %s (%d): %d monstros/%d moedas/%d gemas por %d monstros/%d moedas/%d gemas"):format(
		a.Name, a.UserId, b.Name, b.UserId, #deA, oa.moedas, oa.gemas, #deB, ob.moedas, ob.gemas))
	fechar(s, nil)
	for _, pl in ipairs({ a, b }) do
		aviso(pl, "🤝 Trade done with " .. outro(s, pl).DisplayName .. "!", "sucesso")
		Net.get("Efeito"):FireAllClients("Confete", pl)
		task.spawn(Dados.salvarAgora, pl)
	end
end

---------------------------------------------------------------------
-- AÇÕES DO JOGADOR
---------------------------------------------------------------------
local ACOES = {}

function ACOES.adicionar(s, pl, uid)
	local p = Dados.perfil(pl)
	local o = s.oferta[pl]
	if type(uid) ~= "string" or not p or not p.monstros[uid] or table.find(o.monstros, uid) then return end
	if #o.monstros >= C.MAX_MONSTROS then return aviso(pl, "Maximum of " .. C.MAX_MONSTROS .. " monsters per trade.", "erro") end
	if Equipe.contar(p) - #o.monstros <= 1 then return aviso(pl, "You need to keep at least 1 monster.", "erro") end
	table.insert(o.monstros, uid)
	mudou(s, pl)
end

function ACOES.tirar(s, pl, uid)
	local o = s.oferta[pl]
	local i = table.find(o.monstros, uid)
	if not i then return end
	table.remove(o.monstros, i)
	mudou(s, pl)
end

local function definirValor(campo)
	return function(s, pl, valor)
		local p = Dados.perfil(pl)
		valor = tonumber(valor)
		if not p or not valor or valor ~= valor then return end
		valor = math.clamp(math.floor(valor), 0, p[campo])
		if s.oferta[pl][campo] == valor then return end
		s.oferta[pl][campo] = valor
		mudou(s, pl)
	end
end
ACOES.moedas = definirValor("moedas")
ACOES.gemas = definirValor("gemas")

function ACOES.pronto(s, pl, valor)
	if s.fase ~= "montando" then
		-- desmarcar "pronto" na fase de conferir volta para montar
		if valor == false then mudou(s, pl) end
		return
	end
	s.pronto[pl] = valor == true
	if s.pronto[s.a] and s.pronto[s.b] then
		local vazio = #s.oferta[s.a].monstros + #s.oferta[s.b].monstros + s.oferta[s.a].moedas + s.oferta[s.b].moedas + s.oferta[s.a].gemas + s.oferta[s.b].gemas == 0
		if vazio then
			s.pronto = {}
			aviso(pl, "Put something in the trade first.", "erro")
		else
			s.fase = "conferindo"
			s.inicioConferir = os.clock()
			s.confirmado = {}
			local versao = s.versao
			task.delay(C.CONTAGEM + 0.05, function()
				if not s.fechada and s.versao == versao then enviar(s) end
			end)
		end
	end
	enviar(s)
end

function ACOES.confirmar(s, pl, versao)
	if s.fase ~= "conferindo" or versao ~= s.versao then return end
	if os.clock() - s.inicioConferir < C.CONTAGEM then return end
	s.confirmado[pl] = true
	if s.confirmado[s.a] and s.confirmado[s.b] then
		executar(s)
	else
		enviar(s)
	end
end

function ACOES.cancelar(s, pl)
	fechar(s, "Trade canceled by " .. pl.DisplayName .. ".")
end

---------------------------------------------------------------------
-- CONVITES
---------------------------------------------------------------------
local function abrir(a, b)
	local s = {
		a = a, b = b, fase = "montando", versao = 0,
		oferta = { [a] = { monstros = {}, moedas = 0, gemas = 0 }, [b] = { monstros = {}, moedas = 0, gemas = 0 } },
		pronto = {}, confirmado = {},
	}
	sessoes[a], sessoes[b] = s, s
	enviar(s)
end

-- está trocando agora? (a Fusão não deixa mexer nos monstros no meio de uma troca)
function Troca.emTroca(pl)
	return sessoes[pl] ~= nil
end

function Troca.pedir(de, alvo)
	if not alvo or alvo == de or not alvo.Parent then return end
	if not Dados.perfil(de) or not Dados.perfil(alvo) then return end
	if ocupado(de) then return aviso(de, "Finish what you're doing before trading.", "erro") end
	if ocupado(alvo) then return aviso(de, alvo.DisplayName .. " is busy right now.", "erro") end
	local c1, c2 = de.Character, alvo.Character
	local h1, h2 = c1 and c1:FindFirstChild("HumanoidRootPart"), c2 and c2:FindFirstChild("HumanoidRootPart")
	if not h1 or not h2 or (h1.Position - h2.Position).Magnitude > C.DISTANCIA then
		return aviso(de, "Get closer to ask for a trade.", "erro")
	end
	if ultimoConvite[de] and os.clock() - ultimoConvite[de] < C.RECARGA_CONVITE then
		return aviso(de, "Wait a bit before asking again.", "erro")
	end
	ultimoConvite[de] = os.clock()
	-- se o outro já tinha me convidado, abre direto
	local meu = convites[de]
	if meu and meu.de == alvo and os.clock() < meu.ate then
		convites[de] = nil
		return abrir(alvo, de)
	end
	convites[alvo] = { de = de, ate = os.clock() + C.CONVITE_TEMPO }
	Net.get("TrocaConvite"):FireClient(alvo, de, C.CONVITE_TEMPO)
	aviso(de, "Trade request sent to " .. alvo.DisplayName .. ".", "info")
end

function Troca.iniciar()
	Interacoes.registrar("Troca", function(player, prompt)
		Troca.pedir(player, Players:GetPlayerByUserId(prompt:GetAttribute("Alvo") or 0))
	end)

	Net.get("TrocaResponder").OnServerEvent:Connect(function(alvo, aceitou)
		local c = convites[alvo]
		convites[alvo] = nil
		if not c or os.clock() > c.ate or not c.de.Parent then return end
		if aceitou ~= true then
			return aviso(c.de, alvo.DisplayName .. " declined the trade.", "info")
		end
		if ocupado(c.de) or ocupado(alvo) then
			return aviso(alvo, "Couldn't open the trade right now.", "erro")
		end
		abrir(c.de, alvo)
	end)

	Net.get("TrocaAcao").OnServerEvent:Connect(function(pl, acao, valor)
		local s = sessoes[pl]
		if not s or s.fechada or type(acao) ~= "string" then return end
		local f = ACOES[acao]
		if f then f(s, pl, valor) end
	end)

	-- prompt "Trocar" em cada jogador (tecla T)
	local function prompt(player, char)
		local hrp = char:WaitForChild("HumanoidRootPart", 10)
		if not hrp then return end
		local pp = Instance.new("ProximityPrompt")
		pp.Name = "TrocaPrompt"
		pp.ActionText = "Trade"
		pp.ObjectText = player.DisplayName
		pp.KeyboardKeyCode = Enum.KeyCode.T
		pp.HoldDuration = 0.3
		pp.MaxActivationDistance = 12
		pp.RequiresLineOfSight = false
		pp.UIOffset = Vector2.new(0, 70)
		pp:SetAttribute("Acao", "Troca")
		pp:SetAttribute("Alvo", player.UserId)
		pp.Parent = hrp
	end
	local function entrou(player)
		player.CharacterAdded:Connect(function(char) prompt(player, char) end)
		if player.Character then task.spawn(prompt, player, player.Character) end
		-- começou uma batalha ou morreu: cancela a troca
		player:GetAttributeChangedSignal("EmBatalha"):Connect(function()
			local s = sessoes[player]
			if s and player:GetAttribute("EmBatalha") then fechar(s, "Trade canceled (a battle started).") end
		end)
	end
	Players.PlayerAdded:Connect(entrou)
	for _, pl in ipairs(Players:GetPlayers()) do entrou(pl) end

	Players.PlayerRemoving:Connect(function(pl)
		local s = sessoes[pl]
		if s then fechar(s, "Trade canceled: " .. pl.DisplayName .. " left.") end
		convites[pl] = nil
		ultimoConvite[pl] = nil
	end)
end

return Troca
