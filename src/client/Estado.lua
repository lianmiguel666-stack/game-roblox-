-- Estado.lua — guarda o último perfil que o servidor mandou e avisa quem precisa
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))

local Estado = {}
Estado.perfil = nil
Estado.mudou = Instance.new("BindableEvent")
Estado.diferencaTempo = 0

Net.get("Dados").OnClientEvent:Connect(function(snap)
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
