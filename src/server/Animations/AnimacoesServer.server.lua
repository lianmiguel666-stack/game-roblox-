-- AnimacoesServer.server.lua
-- Cria o RemoteEvent das animações e, se o Workspace tiver o atributo
-- "DemoAnimacoes" = true, monta uma arena de teste com dois monstros lutando.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Animations = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Animations")
local AnimationNet = require(Animations:WaitForChild("AnimationNet"))

AnimationNet.init()

if Workspace:GetAttribute("DemoAnimacoes") == true then
	local Demo = require(Animations:WaitForChild("Demo"))
	Demo.run()
end
