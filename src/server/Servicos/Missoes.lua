-- Missoes.lua — jornada (o "destino" com seta), missões do dia, conquistas, segredos escondidos,
-- desafios de parkour e a rede de nuvem do Céu (quem cai do Céu volta para lá).
-- Os dados das missões ficam em Shared/Missoes.lua. O progresso fica no perfil: p.missoes.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ilhas = require(Shared.Ilhas)
local Dados_M = require(Shared.Missoes)
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)
local Mapa = require(script.Parent.Mapa)
local Estruturas = require(script.Parent.Estruturas)

local Missoes = {}

---------------------------------------------------------------------
-- REMOTES próprios (ficam na mesma pasta Remotes do jogo)
---------------------------------------------------------------------
local pastaRemotes = RS:FindFirstChild("Remotes") or Instance.new("Folder")
pastaRemotes.Name = "Remotes"
pastaRemotes.Parent = RS
local function remote(classe, nome)
	local r = pastaRemotes:FindFirstChild(nome)
	if not r then
		r = Instance.new(classe)
		r.Name = nome
		r.Parent = pastaRemotes
	end
	return r
end
local rEstado = remote("RemoteEvent", "MissoesEstado")   -- servidor -> cliente: como estão as missões
local rFeita = remote("RemoteEvent", "MissaoFeita")      -- servidor -> cliente: completou algo (faixa na tela)
local rSegredo = remote("RemoteEvent", "SegredoAchado")  -- servidor -> cliente: achou um segredo
local rPedir = remote("RemoteFunction", "MissoesPedir")  -- cliente -> servidor: manda o estado agora
Missoes.remote = remote

---------------------------------------------------------------------
-- PERFIL
---------------------------------------------------------------------
local CONTADORES = { chocados = true, segredos = true, parkours = true, desafios = true, moedasParkour = true, andares = true, giros = true }

local function dadosDe(p)
	local m = p.missoes
	if type(m) ~= "table" then
		m = {}
		p.missoes = m
	end
	m.passo = m.passo or 1
	m.base = m.base or {}
	m.cont = m.cont or {}
	m.segredos = m.segredos or {}
	m.conquistas = m.conquistas or {}
	m.desafiosFeitos = m.desafiosFeitos or {}
	m.dia = m.dia or 0
	m.diarias = m.diarias or {}
	return m
end

local function contar(t)
	local n = 0
	for _, v in pairs(t or {}) do if v then n += 1 end end
	return n
end

local function valor(p, tipo)
	local m = dadosDe(p)
	if CONTADORES[tipo] then return m.cont[tipo] or 0 end
	if tipo == "renascer" then return p.renascimentos or 0 end
	if tipo == "ilhas" then return contar(p.ilhasVisitadas) end
	if tipo == "chefes" then return contar(p.chefesDerrotados) end
	if tipo == "colecao" then return contar(p.colecao) end
	if tipo == "torre" then return (p.torre and p.torre.melhor) or 0 end
	if tipo == "jornada" then return m.passo - 1 end
	return (p.stats and p.stats[tipo]) or 0
end

-- outros serviços chamam: Missoes.contar(player, "chocados")
function Missoes.contar(player, tipo, n)
	local p = Dados.perfil(player)
	if not p then return end
	local m = dadosDe(p)
	m.cont[tipo] = (m.cont[tipo] or 0) + (n or 1)
end

local function precoOvo(ilhaId)
	local ilha = Ilhas.porId[ilhaId]
	local i = ilha and ilha.indice or 1
	return Config.OVO_CUSTO_BASE * Config.OVO_CUSTO_MULT ^ (i - 1)
end

---------------------------------------------------------------------
-- JORNADA
---------------------------------------------------------------------
local function progressoPasso(p, passo, m)
	if passo.tipo == "ilha" then
		return (p.ilhasVisitadas[passo.alvo] and 1 or 0), 1
	elseif passo.tipo == "chefe" then
		return (p.chefesDerrotados[passo.alvo] and 1 or 0), 1
	end
	local base = m.base[passo.tipo] or 0
	return math.clamp(valor(p, passo.tipo) - base, 0, passo.qtd), passo.qtd
end

local function iniciarPasso(p, m)
	m.base = {}
	local passo = Dados_M.JORNADA[m.passo]
	if passo and passo.tipo ~= "ilha" and passo.tipo ~= "chefe" then
		m.base[passo.tipo] = valor(p, passo.tipo)
	end
end

local function premiar(player, premio, motivo)
	local moedas, gemas = 0, 0
	if premio.fator and premio.fator > 0 then
		moedas = Economia.dar(player, "Moedas", math.floor(precoOvo(premio.ilha or "Prado") * premio.fator), true)
	end
	if premio.gemas and premio.gemas > 0 then
		gemas = Economia.dar(player, "Gemas", premio.gemas, true)
	end
	rFeita:FireClient(player, motivo.tipo, motivo.texto, moedas, gemas, motivo.icone)
	pcall(function() RS.Remotes.Efeito:FireAllClients("Confete", player) end)
end

local function checarJornada(player, p, m)
	local passo = Dados_M.JORNADA[m.passo]
	local voltas = 0
	while passo and voltas < 5 do
		voltas += 1
		local feito, total = progressoPasso(p, passo, m)
		if feito < total then break end
		premiar(player, passo.premio, { tipo = "jornada", texto = passo.texto, icone = "🧭" })
		m.passo += 1
		iniciarPasso(p, m)
		passo = Dados_M.JORNADA[m.passo]
	end
end

---------------------------------------------------------------------
-- MISSÕES DO DIA
---------------------------------------------------------------------
local function diaDeHoje() return os.time() // 86400 end

local function sortearDia(p, m, player)
	local dia = diaDeHoje()
	if m.dia == dia and #m.diarias > 0 then return end
	m.dia = dia
	m.diarias = {}
	m.bonusDia = false
	local rng = Random.new(dia * 31 + (player.UserId % 1000))
	local lista = {}
	for i = 1, #Dados_M.DIARIAS do lista[i] = i end
	for i = #lista, 2, -1 do
		local j = rng:NextInteger(1, i)
		lista[i], lista[j] = lista[j], lista[i]
	end
	for k = 1, 3 do
		local d = Dados_M.DIARIAS[lista[k]]
		table.insert(m.diarias, { id = d.id, base = valor(p, d.tipo), feita = false })
	end
end

local function infoDiaria(id)
	for _, d in ipairs(Dados_M.DIARIAS) do if d.id == id then return d end end
end

local function checarDiarias(player, p, m)
	sortearDia(p, m, player)
	local todas = true
	for _, md in ipairs(m.diarias) do
		local d = infoDiaria(md.id)
		if d and not md.feita then
			if valor(p, d.tipo) - (md.base or 0) >= d.qtd then
				md.feita = true
				premiar(player, { gemas = d.gemas, fator = 0.5 * (1 + contar(p.ilhasVisitadas) * 0.2), ilha = "Prado" },
					{ tipo = "diaria", texto = d.texto:format(d.qtd), icone = "📅" })
			else
				todas = false
			end
		end
	end
	if todas and not m.bonusDia and #m.diarias > 0 then
		m.bonusDia = true
		premiar(player, { gemas = Dados_M.BONUS_DIA.gemas }, { tipo = "bonus", texto = "All the daily quests!", icone = "🎉" })
	end
end

---------------------------------------------------------------------
-- CONQUISTAS
---------------------------------------------------------------------
local function checarConquistas(player, p, m)
	for _, c in ipairs(Dados_M.CONQUISTAS) do
		local nivel = m.conquistas[c.id] or 0
		local v = valor(p, c.tipo)
		while c.niveis[nivel + 1] and v >= c.niveis[nivel + 1] do
			nivel += 1
			m.conquistas[c.id] = nivel
			premiar(player, { gemas = c.gemas[nivel] or 0 }, { tipo = "conquista", texto = c.nome .. " " .. string.rep("⭐", nivel), icone = c.icone })
		end
	end
end

---------------------------------------------------------------------
-- SETA: para onde apontar
---------------------------------------------------------------------
local function praca(ilha)
	return Vector3.new(ilha.centro.X, (ilha.flutuante and ilha.centro.Y or 6) + 2, ilha.centro.Z)
end

local function posicaoDe(chave)
	local tipo, id = chave:match("^(%a+)_(%a+)$")
	local d = id and Mapa.dados[id]
	local ilha = id and Ilhas.porId[id]
	if tipo == "porto" and d and d.porto then return d.porto.cf.Position, id end
	if tipo == "arena" and d and d.arena then return d.arena.Position, id end
	if tipo == "ovo" and d and d.ovo then return d.ovo.Position, id end
	if tipo == "treinador" and d and d.treinadores and d.treinadores[1] then return d.treinadores[1].cf.Position, id end
	if tipo == "praca" and ilha then return praca(ilha), id end
	if tipo == "parkour" and ilha and not ilha.flutuante then
		local a = (ilha._anguloArena or 0) + math.pi / 2
		return Vector3.new(ilha.centro.X + math.cos(a) * ilha.raio * 0.62, 8, ilha.centro.Z + math.sin(a) * ilha.raio * 0.62), id
	end
	local p = Estruturas.pontos[chave]
	if p then
		local onde = Ilhas.naPosicao(p)
		return p, onde and onde.id or id
	end
	return nil
end

-- se o alvo está em outra ilha, a seta aponta para o porto (ou o jeito certo de chegar lá)
local function alvoDaSeta(player, passo)
	if not passo or not passo.onde then return nil end
	local pos, ilhaAlvo = posicaoDe(passo.onde)
	if not pos then return nil end
	if passo.tipo == "ilha" then ilhaAlvo = passo.alvo end
	local aqui = player:GetAttribute("IlhaAtual")
	if ilhaAlvo and aqui and aqui ~= ilhaAlvo and Ilhas.porId[aqui] then
		local alvo = Ilhas.porId[ilhaAlvo]
		if alvo and alvo.id == "Ceu" then
			if aqui == "Prado" then return Estruturas.pontos.peDeFeijao or pos, "Climb the Beanstalk" end
			local d = Mapa.dados[aqui]
			if d and d.porto then return d.porto.cf.Position, "Go back to the Meadow (Fast Travel at the port)" end
		elseif alvo and alvo.espacial and aqui ~= "Lua" then
			if aqui == "Prado" then return Estruturas.pontos.foguete or praca(Ilhas.porId.Prado), "Take the rocket on the Meadow" end
			local d = Mapa.dados[aqui]
			if d and d.porto then return d.porto.cf.Position, "Go back to the Meadow (Fast Travel at the port)" end
		elseif not Ilhas.porId[aqui].flutuante then
			local d = Mapa.dados[aqui]
			if d and d.porto then return d.porto.cf.Position, "Take the boat at the port" end
		end
	end
	return pos, nil
end

---------------------------------------------------------------------
-- ESTADO PARA O CLIENTE
---------------------------------------------------------------------
local ultimoEnvio = {}

local function montarEstado(player, p, m)
	local passo = Dados_M.JORNADA[m.passo]
	local j = { passo = m.passo, total = #Dados_M.JORNADA }
	if passo then
		local feito, total = progressoPasso(p, passo, m)
		j.texto, j.feito, j.qtd = passo.texto, feito, total
		local pos, dica = alvoDaSeta(player, passo)
		j.alvo, j.dica = pos, dica
	end
	local diarias = {}
	for _, md in ipairs(m.diarias) do
		local d = infoDiaria(md.id)
		if d then
			table.insert(diarias, { texto = d.texto:format(d.qtd), feito = math.clamp(valor(p, d.tipo) - (md.base or 0), 0, d.qtd), qtd = d.qtd, ok = md.feita, gemas = d.gemas })
		end
	end
	local conq = {}
	for _, c in ipairs(Dados_M.CONQUISTAS) do
		table.insert(conq, { id = c.id, nivel = m.conquistas[c.id] or 0, valor = valor(p, c.tipo) })
	end
	local porIlha = {}
	for _, s in ipairs(Estruturas.listaSegredos) do
		local t = porIlha[s.ilha] or { achados = 0, total = 0 }
		t.total += 1
		if m.segredos[s.id] then t.achados += 1 end
		porIlha[s.ilha] = t
	end
	return {
		jornada = j, diarias = diarias, bonusDia = m.bonusDia, conquistas = conq,
		segredos = m.segredos, totalSegredos = #Estruturas.listaSegredos, segredosPorIlha = porIlha,
		desafios = m.desafiosFeitos, fimDia = (diaDeHoje() + 1) * 86400,
	}
end

local function assinatura(e)
	local j = e.jornada
	local s = { j.passo, j.feito or 0, j.alvo and math.floor(j.alvo.X) or 0, j.dica or "", e.bonusDia and 1 or 0 }
	for _, d in ipairs(e.diarias) do table.insert(s, d.feito) end
	for _, c in ipairs(e.conquistas) do table.insert(s, c.nivel) end
	local n = 0
	for _ in pairs(e.segredos) do n += 1 end
	table.insert(s, n)
	return table.concat(s, ",")
end

local function atualizar(player, forcar)
	local p = Dados.perfil(player)
	if not p then return end
	local m = dadosDe(p)
	checarJornada(player, p, m)
	checarDiarias(player, p, m)
	checarConquistas(player, p, m)
	local e = montarEstado(player, p, m)
	local sig = assinatura(e)
	if forcar or ultimoEnvio[player] ~= sig then
		ultimoEnvio[player] = sig
		rEstado:FireClient(player, e)
	end
end
Missoes.atualizar = atualizar

---------------------------------------------------------------------
-- TOQUES: segredos, fim dos desafios, topo das torres e moedinhas
---------------------------------------------------------------------
local function jogadorDe(hit)
	local char = hit and hit:FindFirstAncestorOfClass("Model")
	local pl = char and Players:GetPlayerFromCharacter(char)
	if not pl then return nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	return pl
end

local function ligarSegredo(toque)
	toque.Touched:Connect(function(hit)
		local pl = jogadorDe(hit)
		local p = pl and Dados.perfil(pl)
		if not p then return end
		local m = dadosDe(p)
		local id = toque:GetAttribute("Id")
		if not id or m.segredos[id] then return end
		m.segredos[id] = true
		m.cont.segredos = (m.cont.segredos or 0) + 1
		local ilha = Ilhas.porId[toque:GetAttribute("Ilha") or "Prado"]
		local gemas = Economia.dar(pl, "Gemas", 10 + (ilha and ilha.indice or 1) * 2, true)
		local moedas = Economia.dar(pl, "Moedas", math.floor(precoOvo(ilha and ilha.id or "Prado") * 0.5), true)
		rSegredo:FireClient(pl, id, toque:GetAttribute("Nome") or "Secret", moedas, gemas, m.cont.segredos, #Estruturas.listaSegredos)
		pcall(function() RS.Remotes.Efeito:FireAllClients("Confete", pl) end)
		Dados.sujo(pl)
		task.defer(atualizar, pl)
	end)
end

local recargaDesafio = {}
local function ligarFimObby(toque)
	toque.Touched:Connect(function(hit)
		local pl = jogadorDe(hit)
		local p = pl and Dados.perfil(pl)
		if not p then return end
		local ilhaId = toque:GetAttribute("Ilha") or "Prado"
		recargaDesafio[pl] = recargaDesafio[pl] or {}
		local ult = recargaDesafio[pl][ilhaId]
		if ult and os.clock() - ult < 90 then return end
		recargaDesafio[pl][ilhaId] = os.clock()
		local m = dadosDe(p)
		m.cont.desafios = (m.cont.desafios or 0) + 1
		local primeira = not m.desafiosFeitos[ilhaId]
		m.desafiosFeitos[ilhaId] = true
		local ilha = Ilhas.porId[ilhaId]
		local i = ilha and ilha.indice or 1
		local moedas = Economia.dar(pl, "Moedas", 20 * Config.PARKOUR_MOEDA_BASE * 1.8 ^ (i - 1))
		local gemas = Economia.dar(pl, "Gemas", (primeira and 15 or 3) + i, true)
		Economia.aviso(pl, ("🏃 Challenge \"%s\" complete! +%d coins and +%d gems%s"):format(toque:GetAttribute("Nome") or "", moedas, gemas, primeira and " (1st time!)" or ""), "especial")
		pcall(function() RS.Remotes.Efeito:FireAllClients("Confete", pl) end)
		task.defer(atualizar, pl)
	end)
end

local recargaTopo, recargaMoeda = {}, {}
local function ligarTopo(toque)
	toque.Touched:Connect(function(hit)
		local pl = jogadorDe(hit)
		if not pl or not Dados.perfil(pl) then return end
		local k = toque:GetAttribute("Ilha") or "?"
		recargaTopo[pl] = recargaTopo[pl] or {}
		local ult = recargaTopo[pl][k]
		if ult and os.clock() - ult < (Config.PARKOUR_TOPO_RECARGA or 120) then return end
		recargaTopo[pl][k] = os.clock()
		Missoes.contar(pl, "parkours")
	end)
end
local function ligarMoeda(moeda)
	moeda.Touched:Connect(function(hit)
		local pl = jogadorDe(hit)
		if not pl or not Dados.perfil(pl) then return end
		local id = moeda:GetAttribute("Id") or 0
		recargaMoeda[pl] = recargaMoeda[pl] or {}
		local ult = recargaMoeda[pl][id]
		if ult and os.clock() - ult < (Config.PARKOUR_RECARGA or 30) then return end
		recargaMoeda[pl][id] = os.clock()
		Missoes.contar(pl, "moedasParkour")
	end)
end

local function ligarTag(tag, fn)
	CollectionService:GetInstanceAddedSignal(tag):Connect(fn)
	for _, o in ipairs(CollectionService:GetTagged(tag)) do fn(o) end
end

---------------------------------------------------------------------
-- REDE DE NUVEM DO CÉU: caiu da beira? volta para a praça do Céu
---------------------------------------------------------------------
local noCeu, pertoLancador = {}, {}
local function redeDoCeu()
	local ceu = Ilhas.porId.Ceu
	if not ceu then return end
	local c = ceu.centro
	local pads = CollectionService:GetTagged("Lancador")
	for _, pl in ipairs(Players:GetPlayers()) do
		local char = pl.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hrp and hum and hum.Health > 0 then
			local pos = hrp.Position
			for _, pad in ipairs(pads) do
				if pad:IsA("BasePart") and (pad.Position - pos).Magnitude < 16 then pertoLancador[pl] = os.clock() end
			end
			local dx, dz = pos.X - c.X, pos.Z - c.Z
			local dentro = dx * dx + dz * dz < (ceu.raio * 1.3) ^ 2
			if dentro and pos.Y > c.Y - 60 and pos.Y < c.Y + 300 then noCeu[pl] = os.clock() end
			local caiu = dentro and pos.Y < c.Y - 70 and pos.Y > c.Y - 480
			local recente = noCeu[pl] and os.clock() - noCeu[pl] < 15
			local lancando = pertoLancador[pl] and os.clock() - pertoLancador[pl] < 14
			if caiu and recente and not lancando and not char:GetAttribute("Planando") and not hum.SeatPart and not pl:GetAttribute("EmBatalha") then
				noCeu[pl] = nil
				hrp.AssemblyLinearVelocity = Vector3.zero
				char:PivotTo(CFrame.new(praca(ceu) + Vector3.new(0, 4, 18)))
				Economia.aviso(pl, "☁️ A cloud caught you and brought you back!", "info")
			end
		end
	end
end

---------------------------------------------------------------------
function Missoes.iniciar()
	rPedir.OnServerInvoke = function(player)
		task.defer(atualizar, player, true)
		return true
	end
	ligarTag("Segredo", ligarSegredo)
	ligarTag("FimObby", ligarFimObby)
	ligarTag("FimParkour", ligarTopo)
	ligarTag("MoedaParkour", ligarMoeda)

	Dados.aoCarregar.Event:Connect(function(player, p)
		local m = dadosDe(p)
		if m.passo == 1 and not next(m.base) then iniciarPasso(p, m) end
		task.delay(3, atualizar, player, true)
	end)
	Players.PlayerRemoving:Connect(function(pl)
		ultimoEnvio[pl] = nil
		recargaDesafio[pl], recargaTopo[pl], recargaMoeda[pl] = nil, nil, nil
		noCeu[pl], pertoLancador[pl] = nil, nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, pl in ipairs(Players:GetPlayers()) do
				local ok, err = pcall(atualizar, pl)
				if not ok then warn("[Missoes] " .. tostring(err)) end
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			local ok, err = pcall(redeDoCeu)
			if not ok then warn("[Missoes] rede do Céu: " .. tostring(err)) end
		end
	end)
end

return Missoes
