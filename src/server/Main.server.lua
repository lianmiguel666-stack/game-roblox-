-- Main.server.lua — liga todos os serviços do servidor na ordem certa
local Players = game:GetService("Players")
local Servicos = script.Parent:WaitForChild("Servicos")

-- ninguém nasce antes do mapa existir
Players.CharacterAutoLoads = false

local ordem = {
	"Dados", "Economia", "Interacoes", "Equipe", "Poderes", "Clique", "Loja", "Passes",
	"Mapa", "Blocos", "Selvagens", "Captura", "Baus", "Transporte", "Batalha", "Aventura", "Admin", "Troca", "Recompensas", "Ranking", "RaidMar", "Sons", "Missoes", "Chocadeira", "Torre", "Roda",
}

local modulos = {}
for _, nome in ipairs(ordem) do
	local ok, m = pcall(require, Servicos:WaitForChild(nome))
	if ok then
		modulos[nome] = m
	else
		warn("[Main] erro ao carregar " .. nome .. ": " .. tostring(m))
	end
end

for _, nome in ipairs(ordem) do
	local m = modulos[nome]
	if m and type(m.iniciar) == "function" then
		local ok, err = pcall(m.iniciar)
		if not ok then warn("[Main] erro ao iniciar " .. nome .. ": " .. tostring(err)) end
	end
end

-- o mapa é gerado por último (demora alguns segundos)
if modulos.Mapa then
	task.spawn(function()
		local ok, err = pcall(modulos.Mapa.gerar)
		if not ok then warn("[Main] erro ao gerar o mapa: " .. tostring(err)) end
		workspace:SetAttribute("CarregandoProgresso", 1)
		workspace:SetAttribute("MapaPronto", true)
		Players.CharacterAutoLoads = true
		for _, pl in ipairs(Players:GetPlayers()) do
			if not pl.Character then task.spawn(pl.LoadCharacter, pl) end
		end
	end)
else
	Players.CharacterAutoLoads = true
end
Players.PlayerAdded:Connect(function(pl)
	if workspace:GetAttribute("MapaPronto") and not pl.Character then
		task.wait(1)
		if not pl.Character then pl:LoadCharacter() end
	end
end)

print("[Monster CLICK] servidor pronto!")
