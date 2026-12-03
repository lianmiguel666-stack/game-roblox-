-- WorldAnimations.client.lua
-- Liga as animações do mundo (árvores, nuvens e ondas) depois que o mapa fica pronto.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Animations = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Animations")
local WorldAnimator = require(Animations:WaitForChild("WorldAnimator"))

local t = 0
while not Workspace:GetAttribute("MapaPronto") and t < 60 do
	t += task.wait(0.5)
end
WorldAnimator.start()
