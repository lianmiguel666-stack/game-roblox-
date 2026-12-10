-- Jogadores.lua: treino, fragmentos (sorteio do guardião), loja, armazém, renascer, códigos,
-- recompensa do PvP e comandos de admin no chat.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Guardioes = require(Shared.Guardioes)
local Net = require(Shared.Net)
local Dados = require(script.Parent.Dados)
local Passes = require(script.Parent.Passes)
local Combate = require(script.Parent.Combate)

local Jogadores = {}

local AMARELO = Color3.fromRGB(255, 220, 80)
local VERMELHO = Color3.fromRGB(255, 110, 110)
local VERDE = Color3.fromRGB(120, 255, 150)

function Jogadores.darMoedas(player, n)
	local p = Dados.get(player)
	if not p then return 0 end
	if Passes.tem(player, "VIP") then n *= 1.5 end
	n = math.floor(n)
	p.moedas += n
	Dados.marcar(player)
	return n
end

function Jogadores.darGemas(player, n)
	local p = Dados.get(player)
	if not p then return end
	p.gemas += math.floor(n)
	Dados.marcar(player)
end

function Jogadores.darFragmentos(player, n, sorte)
	local p = Dados.get(player)
	if not p then return end
	if sorte then p.fragmentosSorte += n else p.fragmentos += n end
	Dados.marcar(player)
end

---------------------------------------------------------------------------
-- TREINO
---------------------------------------------------------------------------
local function statValido(id)
	for _, s in ipairs(Config.STATS) do
		if s.id == id then return true end
	end
	return false
end

-- melhor zona de treino em que o jogador está (para o stat escolhido)
function Jogadores.zonaDe(player, perfil)
	local ch = player.Character
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	if not r then return nil end
	local melhor
	for _, z in ipairs(Config.ZONAS_TREINO) do
		local d = Vector3.new(r.Position.X - z.pos.X, 0, r.Position.Z - z.pos.Z).Magnitude
		if d <= z.raio and math.abs(r.Position.Y - z.pos.Y) < 14 and z.stat == perfil.statSel then
			if Formulas.poder(perfil.stats) >= z.poderMin and (not melhor or z.mult > melhor.mult) then
				melhor = z
			end
		end
	end
	return melhor
end

function Jogadores.ganhoTreino(player, perfil)
	local g = Formulas.multRenascer(perfil.renasc)
	local z = Jogadores.zonaDe(player, perfil)
	if z then g *= z.mult end
	if Passes.tem(player, "Treino2x") then g *= 2 end
	if (perfil.pocaoAte or 0) > os.time() then g *= 2 end
	local def = perfil.guardiao and Guardioes.get(perfil.guardiao.id)
	if def then
		g *= 1 + Formulas.RARIDADE[def.raridade].treino
		if perfil.guardiao.radiante then g *= 1.25 end
	end
	return g
end

local fichas = {} -- limite de cliques por segundo
local function treinar(player)
	local p = Dados.get(player)
	if not p then return end
	local f = fichas[player]
	local t = os.clock()
	if not f then
		f = { n = Config.TREINO_MAX_POR_SEGUNDO, t = t }
		fichas[player] = f
	end
	f.n = math.min(Config.TREINO_MAX_POR_SEGUNDO, f.n + (t - f.t) * Config.TREINO_MAX_POR_SEGUNDO)
	f.t = t
	if f.n < 1 then return end
	f.n -= 1
	local ganho = Jogadores.ganhoTreino(player, p)
	p.stats[p.statSel] = (p.stats[p.statSel] or 0) + ganho
	Dados.marcar(player)
end

---------------------------------------------------------------------------
-- FRAGMENTOS (sorteio)
---------------------------------------------------------------------------
local function sortearRaridade(tabela, sorte)
	local pesos, total = {}, 0
	for _, r in ipairs(Config.RARIDADES) do
		local w = tabela[r.id] or 0
		if sorte and r.ordem >= 3 then w *= 1.5 end
		pesos[r.id] = w
		total += w
	end
	local x = math.random() * total
	for _, r in ipairs(Config.RARIDADES) do
		x -= pesos[r.id]
		if x <= 0 then return r.id end
	end
	return "Comum"
end

local function sortear(tabela, sorte)
	local rar = sortearRaridade(tabela, sorte)
	local op = {}
	for _, g in ipairs(Guardioes.LISTA) do
		if g.raridade == rar then table.insert(op, g) end
	end
	local g = op[math.random(1, #op)]
	local chanceRad = Config.CHANCE_RADIANTE * (sorte and 2 or 1)
	return g, math.random() < chanceRad
end
Jogadores.sortear = sortear

local function limiteArmazem(player)
	return Config.ARMAZEM_SLOTS + (Passes.tem(player, "Armazem") and 3 or 0)
end

-- dá um guardião: o atual vai para o armazém (se couber)
function Jogadores.darGuardiao(player, def, radiante)
	local p = Dados.get(player)
	local anterior = p.guardiao
	local guardado = false
	if anterior then
		if #p.armazem < limiteArmazem(player) then
			table.insert(p.armazem, anterior)
			guardado = true
		end
	end
	p.guardiao = { id = def.id, radiante = radiante }
	p.indice[def.id] = true
	if radiante then p.indice[def.id .. "_R"] = true end
	Dados.marcar(player)
	return anterior, guardado
end

local function usarFragmento(player, sorteTipo)
	local p = Dados.get(player)
	if not p then return false, "Loading..." end
	local campo = sorteTipo and "fragmentosSorte" or "fragmentos"
	if (p[campo] or 0) < 1 then
		return false, sorteTipo and "You have no Lucky Shards." or "You have no Spirit Shards. Buy one in the Shop!"
	end
	p[campo] -= 1
	p.sorteios += 1
	local tabela = sorteTipo and Config.CHANCES.FragmentoSorte or Config.CHANCES.Fragmento
	local def, radiante = sortear(tabela, Passes.tem(player, "Sorte"))
	local anterior, guardado = Jogadores.darGuardiao(player, def, radiante)
	Net.get("Sorteio"):FireClient(player, { id = def.id, radiante = radiante, anterior = anterior, guardado = guardado })
	local estavaInvocado = player:GetAttribute("Invocado")
	Combate.guardar(player)
	task.delay(3.4, function()
		if player.Parent and (estavaInvocado or not anterior) then Combate.invocar(player) end
	end)
	local r = Formulas.RARIDADE[def.raridade]
	if r.ordem >= 4 or radiante then
		for _, pl in ipairs(Players:GetPlayers()) do
			Dados.aviso(pl, player.DisplayName .. " awakened " .. (radiante and "RADIANT " or "") .. def.nome .. " (" .. r.nome .. ")!", r.cor)
		end
	end
	return true
end

---------------------------------------------------------------------------
-- LOJA, ARMAZÉM, RENASCER, CÓDIGOS
---------------------------------------------------------------------------
local function comprar(player, id)
	local p = Dados.get(player)
	if not p then return false, "Loading..." end
	local item
	for _, it in ipairs(Config.LOJA) do
		if it.id == id then item = it end
	end
	if not item then return false, "?" end
	if item.moedas then
		if p.moedas < item.moedas then return false, "Not enough coins!" end
		p.moedas -= item.moedas
	elseif item.gemas then
		if p.gemas < item.gemas then return false, "Not enough gems!" end
		p.gemas -= item.gemas
	end
	if id == "Fragmento" then p.fragmentos += 1
	elseif id == "Fragmento5" then p.fragmentos += 5
	elseif id == "FragmentoSorte" then p.fragmentosSorte += 1
	elseif id == "Pocao" then p.pocaoAte = math.max(p.pocaoAte or 0, os.time()) + Config.POCAO_SEGUNDOS end
	Dados.marcar(player)
	return true, "Bought " .. item.nome .. "!"
end

local function equiparArmazem(player, i)
	local p = Dados.get(player)
	if not p or type(i) ~= "number" or not p.armazem[i] then return false, "?" end
	local novo = p.armazem[i]
	if p.guardiao then
		p.armazem[i] = p.guardiao
	else
		table.remove(p.armazem, i)
	end
	p.guardiao = novo
	Dados.marcar(player)
	if player:GetAttribute("Invocado") then Combate.invocar(player) end
	return true
end

local function soltarArmazem(player, i)
	local p = Dados.get(player)
	if not p or type(i) ~= "number" or not p.armazem[i] then return false, "?" end
	local g = table.remove(p.armazem, i)
	local def = Guardioes.get(g.id)
	local valor = 150 * (def and Formulas.RARIDADE[def.raridade].ordem or 1) ^ 2
	if g.radiante then valor *= 3 end
	local n = Jogadores.darMoedas(player, valor)
	return true, "Released! +" .. Formulas.curto(n) .. " 🪙"
end

local function renascer(player)
	local p = Dados.get(player)
	if not p then return false, "Loading..." end
	local custo = Formulas.custoRenascer(p.renasc)
	if Formulas.poder(p.stats) < custo then
		return false, "You need " .. Formulas.curto(custo) .. " Power."
	end
	p.renasc += 1
	for k in pairs(p.stats) do
		p.stats[k] = 0
	end
	Dados.marcar(player)
	Combate.fx("Renascer", { char = player.Character })
	return true, "REBIRTH! Training is now x" .. Formulas.multRenascer(p.renasc) .. "!"
end

local function usarCodigo(player, codigo)
	local p = Dados.get(player)
	if not p or type(codigo) ~= "string" then return false, "?" end
	codigo = string.upper((codigo:gsub("%s", "")))
	local c = Config.CODIGOS[codigo]
	if not c then return false, "Invalid code." end
	if p.codigos[codigo] then return false, "You already used this code." end
	p.codigos[codigo] = true
	local partes = {}
	if c.moedas then p.moedas += c.moedas; table.insert(partes, Formulas.curto(c.moedas) .. " 🪙") end
	if c.gemas then p.gemas += c.gemas; table.insert(partes, c.gemas .. " 💎") end
	if c.fragmentos then p.fragmentos += c.fragmentos; table.insert(partes, c.fragmentos .. " 🔮") end
	if c.fragmentosSorte then p.fragmentosSorte += c.fragmentosSorte; table.insert(partes, c.fragmentosSorte .. " 🌟") end
	Dados.marcar(player)
	return true, "Code redeemed! +" .. table.concat(partes, " +")
end

---------------------------------------------------------------------------
-- ADMIN (chat): /coins 1000  /gems 50  /shards 5  /lucky 2  /power 5000  /guardian VoidMonarch radiant
---------------------------------------------------------------------------
local function comando(player, msg)
	if not Passes.ehAdmin(player) then return end
	local p = Dados.get(player)
	if not p then return end
	local partes = string.split(msg, " ")
	local cmd = string.lower(partes[1] or "")
	local n = tonumber(partes[2]) or 0
	if cmd == "/coins" then p.moedas += n
	elseif cmd == "/gems" then p.gemas += n
	elseif cmd == "/shards" then p.fragmentos += n
	elseif cmd == "/lucky" then p.fragmentosSorte += n
	elseif cmd == "/power" then
		for k in pairs(p.stats) do
			p.stats[k] += n / 4
		end
	elseif cmd == "/guardian" then
		local def = Guardioes.get(partes[2] or "")
		if not def then
			Dados.aviso(player, "Unknown guardian. Example: /guardian VoidMonarch radiant", VERMELHO)
			return
		end
		Jogadores.darGuardiao(player, def, partes[3] == "radiant")
		Combate.invocar(player)
	elseif cmd == "/cmds" then
		Dados.aviso(player, "/coins N  /gems N  /shards N  /lucky N  /power N  /guardian Id [radiant]", AMARELO)
		return
	else
		return
	end
	Dados.aviso(player, "Admin: done!", VERDE)
	Dados.marcar(player)
end

function Jogadores.iniciar()
	Net.get("Treinar").OnServerEvent:Connect(treinar)
	Net.get("EscolherStat").OnServerEvent:Connect(function(player, id)
		local p = Dados.get(player)
		if p and statValido(id) then
			p.statSel = id
			Dados.marcar(player)
		end
	end)
	Net.get("UsarFragmento").OnServerInvoke = function(player, sorte)
		return usarFragmento(player, sorte == true)
	end
	Net.get("Comprar").OnServerInvoke = comprar
	Net.get("EquiparArmazem").OnServerInvoke = equiparArmazem
	Net.get("SoltarArmazem").OnServerInvoke = soltarArmazem
	Net.get("Renascer").OnServerInvoke = renascer
	Net.get("UsarCodigo").OnServerInvoke = usarCodigo

	Combate.aoAbaterJogador = function(atacante, vitima)
		local p = Dados.get(atacante)
		if not p then return end
		p.abates += 1
		local n = Jogadores.darMoedas(atacante, Config.PVP_MOEDAS_ABATE)
		Dados.aviso(atacante, "You defeated " .. vitima.DisplayName .. "! +" .. n .. " 🪙", AMARELO)
	end

	local function aoEntrar(player)
		player.Chatted:Connect(function(msg)
			comando(player, msg)
		end)
	end
	Players.PlayerAdded:Connect(aoEntrar)
	for _, pl in ipairs(Players:GetPlayers()) do
		aoEntrar(pl)
	end
	Players.PlayerRemoving:Connect(function(pl)
		fichas[pl] = nil
	end)

	-- primeira vez: abre o fragmento grátis sozinho
	table.insert(Dados.aoCarregar, function(player, perfil)
		if not perfil.guardiao and perfil.sorteios == 0 and perfil.fragmentos > 0 then
			task.wait(4)
			if player.Parent then
				Dados.aviso(player, "Welcome! Here is a free Spirit Shard. Let's awaken your first guardian!", AMARELO)
				task.wait(1.5)
				if player.Parent then usarFragmento(player, false) end
			end
		end
	end)
end

return Jogadores
