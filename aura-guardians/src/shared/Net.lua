-- Net.lua (ReplicatedStorage.Shared.Net)
-- Todos os RemoteEvents/RemoteFunctions. O servidor cria, o cliente espera.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EVENTOS = {
	"Dados",        -- servidor -> cliente: perfil inteiro do jogador
	"Aviso",        -- servidor -> cliente: mensagem na tela (texto, cor)
	"Treinar",      -- cliente -> servidor: clicou em TRAIN
	"EscolherStat", -- cliente -> servidor: qual stat treinar
	"Invocar",      -- cliente -> servidor: chamar/guardar o guardião
	"Soco",         -- cliente -> servidor: soco (direção da mira)
	"Habilidade",   -- cliente -> servidor: slot ("Z","E","R","F") + direção da mira
	"Recarga",      -- servidor -> cliente: slot, segundos
	"Fx",           -- servidor -> todos: efeitos visuais (tipo, dados)
	"Empurrao",     -- servidor -> cliente: empurra o seu personagem (velocidade)
	"Sorteio",      -- servidor -> cliente: resultado do fragmento (animação de sorteio)
	"Chefe",        -- servidor -> todos: vida dos chefes (barra no topo)
}

local FUNCOES = {
	"Comprar", "UsarFragmento", "EquiparArmazem", "SoltarArmazem", "Renascer", "UsarCodigo", "ComprarPasse",
}

local Net = {}
local pasta

if RunService:IsServer() then
	pasta = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
	pasta.Name = "Remotes"
	pasta.Parent = ReplicatedStorage
	for _, n in ipairs(EVENTOS) do
		if not pasta:FindFirstChild(n) then
			local r = Instance.new("RemoteEvent")
			r.Name = n
			r.Parent = pasta
		end
	end
	for _, n in ipairs(FUNCOES) do
		if not pasta:FindFirstChild(n) then
			local r = Instance.new("RemoteFunction")
			r.Name = n
			r.Parent = pasta
		end
	end
else
	pasta = ReplicatedStorage:WaitForChild("Remotes")
end

function Net.get(nome)
	local r = pasta:FindFirstChild(nome) or pasta:WaitForChild(nome, 10)
	assert(r, "Remote não existe: " .. nome)
	return r
end

return Net
