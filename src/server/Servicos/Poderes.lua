-- Poderes.lua (servidor) — confere se o jogador pode usar o poder de um monstro da equipe
-- e marca no jogador por quanto tempo ele está ligado.
--
-- Atributos no Player (todos os clientes veem, para desenhar o efeito nos outros):
--   "Poder_<id>"      = até quando (workspace:GetServerTimeNow()) o poder fica ligado
--   "PoderSlot_<id>"  = posição (1, 2, 3...) do monstro na equipe que está usando o poder
-- Quem usa é o cliente (movimento do personagem é do cliente); o servidor só libera e
-- cuida da recarga. O Quebra-Tudo é lido pelo serviço Blocos.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Poderes = require(Shared.Poderes)
local Monstros = require(Shared.MonstrosAdapter)
local Dados = require(script.Parent.Dados)

local Servico = {}
local recargas = {} -- [player] = { [poderId] = os.clock() em que libera de novo }

-- melhor monstro da equipe para esse poder: { slot, estagio, id }
function Servico.melhorMonstro(player, poderId)
	local p = Dados.perfil(player)
	if not p then return nil end
	local melhor
	for slot, uid in ipairs(p.equipe) do
		local m = p.monstros[uid]
		if m and Monstros.poder(m.id) == poderId then
			local est = m.estagio or 1
			if not melhor or est > melhor.estagio then
				melhor = { slot = slot, estagio = est, id = m.id }
			end
		end
	end
	return melhor
end

function Servico.ativo(player, poderId)
	local ate = player:GetAttribute("Poder_" .. poderId)
	return type(ate) == "number" and ate > workspace:GetServerTimeNow()
end

-- força do poder ligado agora (1 se não souber)
function Servico.forca(player, poderId)
	local f = player:GetAttribute("PoderForca_" .. poderId)
	return type(f) == "number" and f or 1
end

function Servico.iniciar()
	Net.get("UsarPoder").OnServerInvoke = function(player, poderId)
		if type(poderId) ~= "string" or not Poderes.LISTA[poderId] then return false, "?" end
		if player:GetAttribute("EmBatalha") then return false, "Não dá para usar poderes na batalha." end
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return false, "" end
		local mon = Servico.melhorMonstro(player, poderId)
		if not mon then return false, "Nenhum monstro da sua equipe tem esse poder." end
		local v = Poderes.valores(poderId, mon.estagio)
		recargas[player] = recargas[player] or {}
		local agora = os.clock()
		local libera = recargas[player][poderId] or 0
		if agora < libera - 0.3 then -- 0.3s de folga para o atraso da internet
			return false, ("Recarregando... %ds"):format(math.ceil(libera - agora))
		end
		recargas[player][poderId] = agora + v.duracao + v.recarga
		local fim = workspace:GetServerTimeNow() + math.max(v.duracao, 1.2)
		player:SetAttribute("PoderSlot_" .. poderId, mon.slot)
		player:SetAttribute("PoderForca_" .. poderId, v.forca)
		player:SetAttribute("Poder_" .. poderId, fim)
		task.delay(math.max(v.duracao, 1.2) + 0.1, function()
			if player.Parent and player:GetAttribute("Poder_" .. poderId) == fim then
				player:SetAttribute("Poder_" .. poderId, nil)
				player:SetAttribute("PoderSlot_" .. poderId, nil)
			end
		end)
		return true, { duracao = v.duracao, recarga = v.recarga, forca = v.forca, slot = mon.slot, estagio = mon.estagio }
	end

	-- batalha começou: desliga tudo
	local function aoJogador(pl)
		pl:GetAttributeChangedSignal("EmBatalha"):Connect(function()
			if not pl:GetAttribute("EmBatalha") then return end
			for id in pairs(Poderes.LISTA) do
				pl:SetAttribute("Poder_" .. id, nil)
				pl:SetAttribute("PoderSlot_" .. id, nil)
			end
		end)
	end
	Players.PlayerAdded:Connect(aoJogador)
	for _, pl in ipairs(Players:GetPlayers()) do aoJogador(pl) end
	Players.PlayerRemoving:Connect(function(pl) recargas[pl] = nil end)
end

return Servico
