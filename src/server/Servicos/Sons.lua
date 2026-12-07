-- Sons.lua (servidor) — guarda no perfil as opções de música e volume de cada jogador
-- (o resto do áudio roda só no cliente: Controladores/Audio.lua e Shared/Sons.lua)
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Dados = require(script.Parent.Dados)

local Servico = {}
local ultimo = {}

local function volume(v, padrao)
	if type(v) ~= "number" or v ~= v then return padrao end
	return math.clamp(math.floor(v * 10 + 0.5) / 10, 0, 1)
end

function Servico.iniciar()
	Net.get("SalvarAudio").OnServerEvent:Connect(function(player, op)
		if type(op) ~= "table" then return end
		if ultimo[player] and os.clock() - ultimo[player] < 1 then return end
		ultimo[player] = os.clock()
		local p = Dados.perfil(player)
		if not p then return end
		local atual = type(p.audio) == "table" and p.audio or {}
		p.audio = {
			musica = op.musica ~= false,
			volMusica = volume(op.volMusica, atual.volMusica or 0.6),
			volEfeitos = volume(op.volEfeitos, atual.volEfeitos or 0.8),
		}
		Dados.sujo(player)
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(pl) ultimo[pl] = nil end)
end

return Servico
