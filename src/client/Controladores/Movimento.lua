-- Movimento.lua — pulo duplo (espaço no ar), dash (Q / botão no celular) e aterrissagem
-- As animações bonitas vêm do módulo de animações (Shared.Animations.CharacterFx) se ele existir.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")

local player = Players.LocalPlayer
local Mov = {}

local CharacterFx
do
	local pasta = Shared:FindFirstChild("Animations")
	local m = pasta and pasta:FindFirstChild("CharacterFx")
	if m then
		local ok, r = pcall(require, m)
		if ok then CharacterFx = r end
	end
end
local function fx(nome, ...)
	if CharacterFx and type(CharacterFx[nome]) == "function" then
		local ok = pcall(CharacterFx[nome], ...)
		return ok
	end
	return false
end

local FORCA_PULO_DUPLO = 58
local DASH_VELOCIDADE = 95
local DASH_TEMPO = 0.18
local DASH_COOLDOWN = 1.1

local puloDuploUsado = false
local ultimoDash = 0

local function personagem()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	return char, hum, hrp
end

local function efeitoSimples(hrp, cor)
	local anel = Instance.new("Part")
	anel.Shape = Enum.PartType.Cylinder
	anel.Anchored = true
	anel.CanCollide = false
	anel.CanQuery = false
	anel.Material = Enum.Material.Neon
	anel.Color = cor
	anel.Transparency = 0.2
	anel.Size = Vector3.new(0.3, 3, 3)
	anel.CFrame = CFrame.new(hrp.Position - Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
	anel.Parent = workspace
	game:GetService("TweenService"):Create(anel, TweenInfo.new(0.35), { Size = Vector3.new(0.3, 12, 12), Transparency = 1 }):Play()
	game:GetService("Debris"):AddItem(anel, 0.4)
end

UserInputService.JumpRequest:Connect(function()
	local _, hum, hrp = personagem()
	if not hum or not hrp or player:GetAttribute("EmBatalha") or hum.Sit then return end
	local estado = hum:GetState()
	if (estado == Enum.HumanoidStateType.Freefall or estado == Enum.HumanoidStateType.Jumping) and not puloDuploUsado then
		puloDuploUsado = true
		local v = hrp.AssemblyLinearVelocity
		hrp.AssemblyLinearVelocity = Vector3.new(v.X * 1.1, FORCA_PULO_DUPLO, v.Z * 1.1)
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
		if not fx("playDoubleJump", player.Character) then
			efeitoSimples(hrp, Color3.fromRGB(150, 230, 255))
		end
	end
end)

local function dash()
	local char, hum, hrp = personagem()
	if not hum or not hrp or player:GetAttribute("EmBatalha") or hum.Sit then return end
	if os.clock() - ultimoDash < DASH_COOLDOWN then return end
	ultimoDash = os.clock()
	local dir = hum.MoveDirection.Magnitude > 0.1 and hum.MoveDirection or (hrp.CFrame.LookVector * Vector3.new(1, 0, 1))
	if dir.Magnitude < 0.1 then return end
	dir = dir.Unit
	local att = Instance.new("Attachment")
	att.Parent = hrp
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.MaxForce = 60000
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.VectorVelocity = dir * DASH_VELOCIDADE + Vector3.new(0, 4, 0)
	lv.Parent = hrp
	if not fx("playDash", char, dir) then
		local a0 = Instance.new("Attachment"); a0.Position = Vector3.new(0, 1, 0); a0.Parent = hrp
		local a1 = Instance.new("Attachment"); a1.Position = Vector3.new(0, -1, 0); a1.Parent = hrp
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = 0.25
		tr.LightEmission = 1
		tr.Color = ColorSequence.new(Color3.fromRGB(255, 120, 200), Color3.fromRGB(120, 200, 255))
		tr.Transparency = NumberSequence.new(0.2, 1)
		tr.Parent = hrp
		game:GetService("Debris"):AddItem(tr, 0.5)
		game:GetService("Debris"):AddItem(a0, 0.5)
		game:GetService("Debris"):AddItem(a1, 0.5)
	end
	local cam = workspace.CurrentCamera
	local fov = cam.FieldOfView
	game:GetService("TweenService"):Create(cam, TweenInfo.new(0.12), { FieldOfView = fov + 10 }):Play()
	task.delay(DASH_TEMPO, function()
		lv:Destroy()
		att:Destroy()
		game:GetService("TweenService"):Create(cam, TweenInfo.new(0.3), { FieldOfView = 70 }):Play()
	end)
end

ContextActionService:BindAction("Dash", function(_, estado)
	if estado == Enum.UserInputState.Begin then dash() end
	return Enum.ContextActionResult.Pass
end, true, Enum.KeyCode.Q, Enum.KeyCode.ButtonB)
ContextActionService:SetTitle("Dash", "Dash")
ContextActionService:SetPosition("Dash", UDim2.new(1, -170, 1, -200))

local function aoPersonagem(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	local quedaMax = 0
	hum.StateChanged:Connect(function(_, novo)
		if novo == Enum.HumanoidStateType.Landed or novo == Enum.HumanoidStateType.Running then
			if puloDuploUsado or quedaMax > 40 then
				local intensidade = math.clamp(quedaMax / 120, 0.2, 1)
				local hrp = char:FindFirstChild("HumanoidRootPart")
				if not fx("playLanding", char, intensidade) and hrp and quedaMax > 60 then
					efeitoSimples(hrp, Color3.fromRGB(230, 220, 200))
				end
			end
			puloDuploUsado = false
			quedaMax = 0
		end
	end)
	local con
	con = RunService.Heartbeat:Connect(function()
		if not char.Parent then con:Disconnect() return end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then
			local vy = -hrp.AssemblyLinearVelocity.Y
			if vy > quedaMax then quedaMax = vy end
		end
	end)
end
player.CharacterAdded:Connect(aoPersonagem)
if player.Character then task.spawn(aoPersonagem, player.Character) end

return Mov
