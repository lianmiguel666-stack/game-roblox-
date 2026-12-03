-- Transporte.lua (cliente) — pilotar o barco (WASD / analógico) e voo do lançador
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Ilhas = require(Shared.Ilhas)

local player = Players.LocalPlayer
local Tr = {}

---------------------------------------------------------------------
-- BARCO
---------------------------------------------------------------------
local conexaoBarco
Net.get("BarcoControle").OnClientEvent:Connect(function(barco)
	if conexaoBarco then conexaoBarco:Disconnect() end
	if not barco then return end
	local raiz = barco:WaitForChild("Casco", 5)
	local leme = barco:WaitForChild("Leme", 5)
	if not raiz or not leme then return end
	local lv = raiz:WaitForChild("Velocidade", 5)
	local ao = raiz:WaitForChild("Direcao", 5)
	if not lv or not ao then return end
	local _, yaw = raiz.CFrame:ToOrientation()
	local vel = 0
	local maxVel = barco:GetAttribute("Velocidade") or 70
	local t = 0
	conexaoBarco = RunService.Heartbeat:Connect(function(dt)
		if not barco.Parent then conexaoBarco:Disconnect() return end
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local pilotando = hum and hum.SeatPart == leme
		local acel, giro = 0, 0
		if pilotando then
			acel = leme.ThrottleFloat
			giro = leme.SteerFloat
		end
		vel += (acel * maxVel - vel) * math.min(1, dt * (acel ~= 0 and 1.2 or 0.8))
		yaw -= giro * dt * (0.6 + math.abs(vel) / maxVel * 0.9)
		t += dt
		local frente = CFrame.Angles(0, yaw, 0).LookVector
		local alturaAlvo = Ilhas.NIVEL_MAR + 0.4 + math.sin(t * 1.6) * 0.25
		local vy = (alturaAlvo - raiz.Position.Y) * 4
		lv.VectorVelocity = frente * vel + Vector3.new(0, vy, 0)
		local balanco = math.sin(t * 1.3) * 0.04 - giro * 0.12 * (vel / maxVel)
		local inclina = math.sin(t * 0.9) * 0.03 - (acel * 0.04)
		ao.CFrame = CFrame.Angles(0, yaw, 0) * CFrame.Angles(inclina, 0, balanco)
	end)
end)

---------------------------------------------------------------------
-- LANÇADOR (voo em arco até a outra ilha)
---------------------------------------------------------------------
local voando = false
Net.get("Lancar").OnClientEvent:Connect(function(destino, ilhaId)
	if voando then return end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return end
	voando = true
	player:SetAttribute("Lancando", true)
	local inicio = hrp.Position
	local duracao = math.clamp((destino - inicio).Magnitude / 160, 2, 5)
	local apice = math.max(inicio.Y, destino.Y) + 60
	local function pos(a)
		local p = inicio:Lerp(destino, a)
		-- curva: sobe até o ápice e desce no destino
		local yBase = inicio.Y + (destino.Y - inicio.Y) * a
		local extra = (apice - math.max(inicio.Y, destino.Y)) * 4 * a * (1 - a)
		return Vector3.new(p.X, yBase + extra + (a < 0.5 and 0 or 0), p.Z)
	end
	local att = Instance.new("Attachment")
	att.Parent = hrp
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.MaxForce = 1e6
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.Parent = hrp
	local a0 = Instance.new("Attachment"); a0.Position = Vector3.new(0, 1.5, 0); a0.Parent = hrp
	local a1 = Instance.new("Attachment"); a1.Position = Vector3.new(0, -1.5, 0); a1.Parent = hrp
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Lifetime = 0.6
	tr.LightEmission = 1
	tr.Color = ColorSequence.new(Color3.fromRGB(150, 240, 255), Color3.fromRGB(255, 255, 255))
	tr.Transparency = NumberSequence.new(0.1, 1)
	tr.Parent = hrp
	local cam = workspace.CurrentCamera
	game:GetService("TweenService"):Create(cam, TweenInfo.new(0.4), { FieldOfView = 90 }):Play()
	local t0 = os.clock()
	while true do
		local dt = RunService.Heartbeat:Wait()
		local a = (os.clock() - t0) / duracao
		if a >= 1 or not hrp.Parent then break end
		local alvo = pos(math.min(1, a + dt / duracao))
		lv.VectorVelocity = (alvo - hrp.Position) / dt
	end
	lv:Destroy(); att:Destroy()
	task.delay(0.6, function() tr:Destroy(); a0:Destroy(); a1:Destroy() end)
	if hrp.Parent then hrp.AssemblyLinearVelocity = Vector3.new(0, -10, 0) end
	game:GetService("TweenService"):Create(cam, TweenInfo.new(0.6), { FieldOfView = 70 }):Play()
	voando = false
	player:SetAttribute("Lancando", false)
end)

return Tr
