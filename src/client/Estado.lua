-- Estado.lua — guarda o último perfil que o servidor mandou e avisa quem precisa
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))

local Estado = {}
Estado.perfil = nil
Estado.mudou = Instance.new("BindableEvent")
Estado.diferencaTempo = 0

Net.get("Dados").OnClientEvent:Connect(function(snap)
	-- envio leve: o servidor não mandou a lista de monstros, só o XP da equipe
	local xp = snap._parcial
	if xp then
		snap._parcial = nil
		local antes = Estado.perfil
		if not antes or not antes.monstros then return end -- ainda sem o perfil completo: espera o próximo
		snap.monstros = antes.monstros
		snap.colecao = antes.colecao
		for uid, v in pairs(xp) do
			local m = snap.monstros[uid]
			if m then m.xp = v end
		end
	end
	Estado.perfil = snap
	if snap.agora then Estado.diferencaTempo = snap.agora - os.time() end
	Estado.mudou:Fire(snap)
end)

function Estado.agora()
	return os.time() + Estado.diferencaTempo
end

function Estado.quandoPronto(fn)
	if Estado.perfil then task.spawn(fn, Estado.perfil) end
	Estado.mudou.Event:Connect(fn)
end

task.spawn(function()
	pcall(function() Net.get("PedirDados"):InvokeServer() end)
end)

return Estado
