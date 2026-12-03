-- Interacoes.lua — distribui os ProximityPrompts do mapa para o serviço certo (pelo atributo "Acao")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Interacoes = {}
local handlers = {}
local ultimo = {}

function Interacoes.registrar(acao, fn)
	handlers[acao] = fn
end

function Interacoes.iniciar()
	ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
		local acao = prompt:GetAttribute("Acao")
		local fn = acao and handlers[acao]
		if not fn then return end
		local k = player.UserId .. acao
		if ultimo[k] and os.clock() - ultimo[k] < 0.4 then return end
		ultimo[k] = os.clock()
		local ok, err = pcall(fn, player, prompt)
		if not ok then warn("[Interacoes] " .. acao .. ": " .. tostring(err)) end
	end)
end

return Interacoes
