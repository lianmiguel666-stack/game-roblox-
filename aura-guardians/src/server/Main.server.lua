-- Main.server.lua: liga tudo do Aura Guardians na ordem certa.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
require(Shared.Net) -- cria os Remotes antes de tudo

local Servicos = script.Parent:WaitForChild("Servicos")
local ordem = { "Mapa", "Dados", "Passes", "Combate", "Jogadores", "Inimigos" }

for _, nome in ipairs(ordem) do
	local ok, err = pcall(function()
		require(Servicos[nome]).iniciar()
	end)
	if not ok then
		warn("[Main] erro ao iniciar " .. nome .. ": " .. tostring(err))
	end
end

print("[Aura Guardians] servidor pronto!")
