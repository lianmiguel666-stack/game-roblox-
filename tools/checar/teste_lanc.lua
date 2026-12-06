local pad
for _, d in ipairs(workspace:GetDescendants()) do if d.Name == "LancadorCeu" then pad = d end end
local hrp = LOCAL.Character.HumanoidRootPart
hrp.CFrame = CFrame.new(pad.CFrame.Position + Vector3.new(2, 3, 0))
local fired = false
game:GetService("ReplicatedStorage").Remotes.Lancar.OnClientEvent:Connect(function(d, id) fired = true print("Lancar recebido", id, d) end)
local t0 = os.clock()
while os.clock() - t0 < 7 do
	local t1 = os.clock() while os.clock() - t1 < 0.05 do end
	game:GetService("RunService").Heartbeat:Fire(0.05)
	TICK(1)
end
print("disparou:", fired, "pos final", hrp.CFrame.Position, "Lancando", LOCAL:GetAttribute("Lancando"))
