-- Captura.lua — minigame de captura: o cliente mostra os pontos para clicar, o servidor confere
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Monstros = require(Shared.MonstrosAdapter)
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)
local Equipe = require(script.Parent.Equipe)
local Selvagens = require(script.Parent.Selvagens)
local Interacoes = require(script.Parent.Interacoes)

local Captura = {}
local sessoes = {}

local function encerrar(player)
	local s = sessoes[player]
	if not s then return end
	sessoes[player] = nil
	if s.modelo and s.modelo.Parent then
		s.modelo:SetAttribute("EmCaptura", nil)
	end
end

function Captura.tentar(player, modelo)
	if typeof(modelo) ~= "Instance" or not modelo:IsA("Model") or not modelo:GetAttribute("Selvagem") or not modelo.Parent then return end
	if sessoes[player] or player:GetAttribute("EmBatalha") then return end
	local p = Dados.perfil(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not p or not hrp or not modelo.PrimaryPart then return end
	if (hrp.Position - modelo.PrimaryPart.Position).Magnitude > Config.CAPTURA_DISTANCIA + 8 then
		Economia.aviso(player, "Chegue mais perto do monstro!", "erro")
		return
	end
	if modelo:GetAttribute("EmCaptura") then
		Economia.aviso(player, "Alguém já está capturando esse monstro!", "erro")
		return
	end
	if Equipe.contar(p) >= Config.INVENTARIO_MAX then
		Economia.aviso(player, "Inventário cheio! Solte alguns monstros.", "erro")
		return
	end
	local id = modelo:GetAttribute("Especie")
	local params = Monstros.captura(id, Economia.temPasse(player, "CapturaFacil"))
	local token = HttpService:GenerateGUID(false)
	modelo:SetAttribute("EmCaptura", player.UserId)
	sessoes[player] = { token = token, modelo = modelo, inicio = os.clock(), params = params, id = id }
	local nivel = modelo:GetAttribute("Nivel") or 1
	Net.get("CapturaInicio"):FireClient(player, {
		token = token,
		id = id,
		nome = Monstros.nome(id, Monstros.estagioPorNivel(nivel)),
		raridade = Monstros.info(id).raridade,
		nivel = nivel,
		brilhante = modelo:GetAttribute("Brilhante"),
		params = params,
		modelo = modelo,
	})
	-- se o jogador sumir no meio, libera o monstro
	task.delay(params.pontos * params.tempo + 25, function()
		local s = sessoes[player]
		if s and s.token == token then encerrar(player) end
	end)
end

function Captura.iniciar()
	Interacoes.registrar("Capturar", function(player, prompt)
		Captura.tentar(player, prompt:FindFirstAncestorOfClass("Model"))
	end)
	Net.get("TentarCaptura").OnServerEvent:Connect(Captura.tentar)

	Net.get("CapturaFim").OnServerEvent:Connect(function(player, token, acertos, perfeitos)
		local s = sessoes[player]
		if not s or s.token ~= token then return end
		local modelo = s.modelo
		encerrar(player)
		acertos = math.clamp(math.floor(tonumber(acertos) or 0), 0, s.params.pontos)
		perfeitos = math.clamp(math.floor(tonumber(perfeitos) or 0), 0, acertos)
		local duracao = os.clock() - s.inicio
		local p = Dados.perfil(player)
		if not p then return end
		-- confere se deu tempo de verdade de fazer o minigame
		if duracao < s.params.pontos * s.params.tempo * 0.4 then
			acertos = 0
		end
		local sucesso = acertos >= s.params.minimo
		if not sucesso and acertos == s.params.minimo - 1 then
			local chance = 0.2 + (p.upgrades.Sorte or 0) * 0.05 + perfeitos * 0.05
			sucesso = math.random() < chance
		end
		if not modelo or not modelo.Parent then
			Net.get("CapturaResultado"):FireClient(player, { sucesso = false, motivo = "fugiu" })
			return
		end
		if sucesso then
			local nivel = modelo:GetAttribute("Nivel") or 1
			local brilhante = modelo:GetAttribute("Brilhante") == true
			local uid, novo = Equipe.adicionar(player, s.id, nivel, brilhante)
			if not uid then
				Net.get("CapturaResultado"):FireClient(player, { sucesso = false, motivo = "cheio" })
				return
			end
			p.stats.capturas += 1
			local bonus = Economia.dar(player, "Moedas", 25 * (1 + nivel) * (perfeitos + 1))
			local gemas = 0
			if novo then gemas = Economia.dar(player, "Gemas", 3) end
			Net.get("CapturaResultado"):FireClient(player, {
				sucesso = true, uid = uid, id = s.id, nome = Monstros.nome(s.id, Monstros.estagioPorNivel(nivel)),
				novo = novo, brilhante = brilhante, moedas = bonus, gemas = gemas, perfeitos = perfeitos,
				raridade = Monstros.info(s.id).raridade,
			})
			task.delay(1.6, function() Selvagens.remover(modelo, true) end)
		else
			local fugiu = Config.RARIDADES[Monstros.info(s.id).raridade].ordem >= 4 and math.random() < 0.5
			Net.get("CapturaResultado"):FireClient(player, { sucesso = false, motivo = fugiu and "fugiu" or "escapou", acertos = acertos, minimo = s.params.minimo })
			if fugiu then task.delay(1.2, function() Selvagens.remover(modelo, true) end) end
		end
	end)

	Players.PlayerRemoving:Connect(encerrar)
end

return Captura
