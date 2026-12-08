-- Net.lua (ReplicatedStorage.Shared.Net)
-- Todos os RemoteEvents/RemoteFunctions do jogo. O servidor cria, o cliente espera.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EVENTOS = {
	"Dados",            -- servidor -> cliente: snapshot do perfil
	"Aviso",            -- servidor -> cliente: notificação na tela
	"Clique",           -- cliente -> servidor: clicou para treinar
	"CliqueFx",         -- servidor -> cliente: resultado do clique (moedas, crítico)
	"Evoluiu",          -- servidor -> cliente: um monstro evoluiu
	"SubiuNivel",       -- servidor -> cliente
	"CapturaInicio",    -- servidor -> cliente: começa o minigame
	"CapturaFim",       -- cliente -> servidor: resultado do minigame
	"CapturaResultado", -- servidor -> cliente
	"BatalhaEvento",    -- servidor -> cliente
	"BatalhaClique",    -- cliente -> servidor
	"BatalhaEspecial",  -- cliente -> servidor
	"BatalhaFugir",     -- cliente -> servidor
	"PvPConvite",       -- servidor -> cliente
	"PvPResposta",      -- cliente -> servidor
	"OvoAberto",        -- servidor -> cliente
	"Lancar",           -- servidor -> cliente: lançador para o céu
	"BarcoControle",    -- servidor -> cliente: você está pilotando este barco
	"Efeito",           -- servidor -> todos: efeitos visuais genéricos
	"TentarCaptura",    -- cliente -> servidor: clicou num monstro selvagem
	"IlhaNova",         -- servidor -> cliente: descobriu uma ilha
	"AsaDelta",         -- cliente -> servidor: abrir/fechar a asa delta
	"MoedaPega",        -- servidor -> cliente: pegou moedinha de parkour
	"TrocaConvite",     -- servidor -> cliente: alguém quer trocar com você
	"TrocaResponder",   -- cliente -> servidor: aceitou/recusou o convite
	"TrocaAcao",        -- cliente -> servidor: adicionar/tirar/pronto/confirmar/cancelar
	"TrocaEstado",      -- servidor -> cliente: como está a troca agora (ou nil = fechou)
	"QuebrarBloco",     -- cliente -> servidor: quebrou um bloco do chão com o pincel
	"PintarBloco",      -- cliente -> servidor: pintou um bloco do chão (índice da cor, 0 = borracha)
	"BlocoPintado",     -- servidor -> todos: um bloco foi pintado (respingos de tinta)
	"BlocoQuebrado",    -- servidor -> todos: um bloco quebrou (efeito de pedacinhos)
	"AdminAjuda",       -- servidor -> admin: abre a janela com os comandos de admin (/cmds)
	"AdminComando",     -- admin -> servidor: comando mandado pela janela de admin (o servidor confere se é admin)
	"SalvarAudio",      -- cliente -> servidor: opções de música/volume do jogador
}

local FUNCOES = {
	"ComprarUpgrade", "ComprarOvo", "Renascer", "Equipar", "DefinirLider",
	"Soltar", "ComprarPasse", "ViajarPara", "PegarBarco", "ComprarProduto", "PegarDiario", "PedirDados", "Apelidar",
	"ComprarAsaDelta", "UsarCodigo", "PegarPresente", "UsarPoder", "Fundir", "GirarRoda",
}

local Net = {}
local pasta

if RunService:IsServer() then
	pasta = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
	pasta.Name = "Remotes"
	pasta.Parent = ReplicatedStorage
	for _, n in ipairs(EVENTOS) do
		if not pasta:FindFirstChild(n) then
			local r = Instance.new("RemoteEvent"); r.Name = n; r.Parent = pasta
		end
	end
	for _, n in ipairs(FUNCOES) do
		if not pasta:FindFirstChild(n) then
			local r = Instance.new("RemoteFunction"); r.Name = n; r.Parent = pasta
		end
	end
else
	pasta = ReplicatedStorage:WaitForChild("Remotes")
end

function Net.get(nome: string): any
	local r = pasta:FindFirstChild(nome) or pasta:WaitForChild(nome, 10)
	assert(r, "Remote não existe: " .. nome)
	return r
end

return Net
