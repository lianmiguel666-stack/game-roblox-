-- Main.client.lua: liga a tela, os controles e os efeitos do Aura Guardians.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)

local Estado = require(script.Parent.Estado)
local C = require(script.Parent.UI.Comum)
local Hud = require(script.Parent.UI.Hud)
local Menus = require(script.Parent.UI.Menus)
local Sorteio = require(script.Parent.UI.Sorteio)
local Efeitos = require(script.Parent.Efeitos)
local Controles = require(script.Parent.Controles)

Net.get("Dados").OnClientEvent:Connect(function(perfil, passes)
	Estado.definir(perfil, passes)
end)
Net.get("Aviso").OnClientEvent:Connect(function(texto, cor)
	C.aviso(texto, cor)
end)
Net.get("Sorteio").OnClientEvent:Connect(function(res)
	Sorteio.mostrar(res)
end)

-- a ordem importa: os Controles usam os botões que o Hud cria
for _, item in ipairs({ { "Hud", Hud.criar }, { "Menus", Menus.criar }, { "Efeitos", Efeitos.iniciar }, { "Controles", Controles.iniciar } }) do
	local ok, err = pcall(item[2])
	if not ok then warn("[Main] erro em " .. item[1] .. ": " .. tostring(err)) end
end
