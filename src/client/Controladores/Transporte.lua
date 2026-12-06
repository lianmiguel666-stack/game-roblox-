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
local function voar(destino, ilhaId)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return end
	if hum.SeatPart then hum.Sit = false end
	local inicio = hrp.Position
	-- o ponto final fica uns studs ACIMA do chão do destino (a Raiz fica na cintura)
	local fim = destino + Vector3.new(0, 4, 0)
	local duracao = math.clamp((fim - inicio).Magnitude / 160, 2.2, 5.5)
	-- curva em S (Bezier cúbica): sobe primeiro, anda por cima e desce QUASE NA VERTICAL no destino
	-- (assim não bate no fundo das ilhas que flutuam, como o Céu e a Lua)
	local apice = math.max(inicio.Y, fim.Y) + 90
	local p1 = Vector3.new(inicio.X, apice, inicio.Z)
	local p2 = Vector3.new(fim.X, apice, fim.Z)
	local function pos(a)
		local b = 1 - a
		return inicio * (b * b * b) + p1 * (3 * b * b * a) + p2 * (3 * b * a * a) + fim * (a * a * a)
	end
	-- pede para o Roblox já carregar o chão do destino (quando o jogo usa StreamingEnabled)
	task.spawn(function() pcall(function() player:RequestStreamAroundAsync(fim, 6) end) end)
	-- durante o voo o corpo não bate em nada (nuvens, árvores, telhados)
	local colisoes = {}
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and d.CanCollide then
			colisoes[d] = true
			d.CanCollide = false
		end
	end
	hum:ChangeState(Enum.HumanoidStateType.Freefall)
	local att = Instance.new("Attachment")
	att.Parent = hrp
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.MaxForce = math.huge
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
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
	local ok, err = pcall(function()
		local t0 = os.clock()
		while true do
			local dt = RunService.Heartbeat:Wait() or (1 / 60)
			local a = (os.clock() - t0) / duracao
			if a >= 1 or not hrp.Parent then break end
			local alvo = pos(math.min(1, a + dt / duracao))
			lv.VectorVelocity = (alvo - hrp.Position) / math.max(dt, 1 / 240)
		end
	end)
	if not ok then warn("[Lançador] erro no voo: " .. tostring(err)) end
	pcall(function() lv:Destroy(); att:Destroy() end)
	if hrp.Parent then
		-- trava de segurança: se ficou longe do destino (preso em algo ou lag), coloca no lugar certo
		if (hrp.Position - fim).Magnitude > 12 then
			char:PivotTo(CFrame.new(fim) * (hrp.CFrame - hrp.Position))
		end
		-- espera o chão do destino aparecer (até 4 s) segurando o jogador no ar, para não cair da ilha
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { char }
		params.FilterType = Enum.RaycastFilterType.Exclude
		local espera = 0
		while espera < 4 and not workspace:Raycast(hrp.Position, Vector3.new(0, -25, 0), params) do
			hrp.AssemblyLinearVelocity = Vector3.zero
			char:PivotTo(CFrame.new(fim) * (hrp.CFrame - hrp.Position))
			espera += task.wait(0.1)
		end
		hrp.AssemblyLinearVelocity = Vector3.new(0, -10, 0)
	end
	for p in pairs(colisoes) do
		if p.Parent then p.CanCollide = true end
	end
	task.delay(0.6, function() pcall(function() tr:Destroy(); a0:Destroy(); a1:Destroy() end) end)
	game:GetService("TweenService"):Create(cam, TweenInfo.new(0.6), { FieldOfView = 70 }):Play()
end

Net.get("Lancar").OnClientEvent:Connect(function(destino, ilhaId)
	if voando then return end
	voando = true
	player:SetAttribute("Lancando", true)
	local ok, err = pcall(voar, destino, ilhaId)
	if not ok then warn("[Lançador] " .. tostring(err)) end
	-- sempre libera, mesmo se algo deu errado (antes podia travar e nunca mais lançar)
	voando = false
	player:SetAttribute("Lancando", false)
end)
player.CharacterAdded:Connect(function()
	voando = false
	player:SetAttribute("Lancando", false)
end)

return Tr
