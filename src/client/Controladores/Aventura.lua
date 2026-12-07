-- Aventura.lua (cliente) — asa delta (F no ar / botão 🪂), gravidade baixa no espaço
-- e moedinhas de parkour (giram e somem só para quem pegou).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ilhas = require(Shared.Ilhas)
local Net = require(Shared.Net)
local Estado = require(script.Parent.Parent.Estado)
local N = require(script.Parent.Parent.UI.Notificacoes)
local T = require(script.Parent.Parent.UI.Tema)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local Aventura = {}

local CharacterFx
task.spawn(function()
	local anim = Shared:WaitForChild("Animations", 10)
	local mod = anim and anim:WaitForChild("CharacterFx", 10)
	if mod then
		local ok, r = pcall(require, mod)
		if ok then CharacterFx = r end
	end
end)
local function fx(nome, ...)
	if CharacterFx and type(CharacterFx[nome]) == "function" then
		pcall(CharacterFx[nome], ...)
	end
end

---------------------------------------------------------------------
-- GRAVIDADE DO ESPAÇO
---------------------------------------------------------------------
local GRAVIDADE_NORMAL = workspace.Gravity
local noEspaco = false
local conCeu

local function atualizarEspaco()
	local ilha = Ilhas.porId[player:GetAttribute("IlhaAtual") or ""]
	local agora = ilha ~= nil and ilha.espacial == true
	if agora == noEspaco then return end
	noEspaco = agora
	workspace.Gravity = agora and Config.GRAVIDADE_ESPACO or GRAVIDADE_NORMAL
	if conCeu then conCeu:Disconnect(); conCeu = nil end
	if agora then
		N.mostrar("🌙 Low gravity! Your jumps go way higher.", "especial", 3)
		-- céu de noite cheio de estrelas (o servidor tem ciclo de dia, então seguramos aqui)
		conCeu = RunService.RenderStepped:Connect(function()
			Lighting.ClockTime = 0.5
		end)
	end
end
player:GetAttributeChangedSignal("IlhaAtual"):Connect(atualizarEspaco)

---------------------------------------------------------------------
-- ASA DELTA
---------------------------------------------------------------------
local planando = false
local conPlanar, lv, ao, att

local function temAsa()
	local p = Estado.perfil
	return (p and p.asaDelta) or player:GetAttribute("Passe_AsaDelta") == true
end

local function pararPlanar()
	if not planando then return end
	planando = false
	if conPlanar then conPlanar:Disconnect(); conPlanar = nil end
	if lv then lv:Destroy(); lv = nil end
	if ao then ao:Destroy(); ao = nil end
	if att then att:Destroy(); att = nil end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then hum.AutoRotate = true end
	if char then fx("stopGlide", char) end
	Net.get("AsaDelta"):FireServer(false)
	T.tween(camera, 0.5, { FieldOfView = 70 })
end

local function comecarPlanar()
	if planando then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp or hum.Health <= 0 then return end
	if not temAsa() then
		N.mostrar("You don't have the hang glider yet! Buy it in the Shop (" .. Config.ASA_DELTA_PRECO .. " coins).", "info", 3)
		return
	end
	if player:GetAttribute("EmBatalha") or player:GetAttribute("Lancando") or hum.SeatPart then return end
	local estado = hum:GetState()
	local noAr = hum.FloorMaterial == Enum.Material.Air
		and (estado == Enum.HumanoidStateType.Freefall or estado == Enum.HumanoidStateType.Jumping)
	if not noAr then
		N.mostrar("Jump and press it again in the air to open the hang glider 🪂", "info", 2)
		return
	end
	planando = true
	Net.get("AsaDelta"):FireServer(true)
	att = Instance.new("Attachment")
	att.Name = "AsaControle"
	att.Parent = hrp
	lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.MaxForce = 1e6
	lv.VectorVelocity = hrp.AssemblyLinearVelocity
	lv.Parent = hrp
	ao = Instance.new("AlignOrientation")
	ao.Attachment0 = att
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.MaxTorque = 1e6
	ao.Responsiveness = 12
	ao.CFrame = hrp.CFrame.Rotation
	ao.Parent = hrp
	hum.AutoRotate = false
	T.tween(camera, 0.5, { FieldOfView = 82 })
	-- avisa as animações quando o modelo da asa chegar do servidor
	task.spawn(function()
		local modelo = char:WaitForChild("AsaDelta", 3)
		if planando then fx("startGlide", char, modelo) end
	end)
	local mult = player:GetAttribute("Passe_AsaDelta") and Config.ASA_VELOCIDADE_PASSE or 1
	local vel = math.max(hrp.AssemblyLinearVelocity.Magnitude, 30)
	local inclinacao = 0
	local tempo = 0
	conPlanar = RunService.Heartbeat:Connect(function(dt)
		tempo += dt
		if not hrp.Parent or hum.Health <= 0 or hum.SeatPart or player:GetAttribute("EmBatalha") then
			pararPlanar()
			return
		end
		-- pousou (espera um instante para não fechar logo ao abrir)
		if tempo > 0.4 and (hum.FloorMaterial ~= Enum.Material.Air or hum:GetState() == Enum.HumanoidStateType.Swimming) then
			pararPlanar()
			return
		end
		local olhar = camera.CFrame.LookVector
		local plano = Vector3.new(olhar.X, 0, olhar.Z)
		if plano.Magnitude < 0.05 then plano = hrp.CFrame.LookVector * Vector3.new(1, 0, 1) end
		plano = plano.Unit
		-- olhar para baixo = mergulha e acelera; olhar para cima = freia e cai devagar
		local alvoVel = (Config.ASA_VELOCIDADE - olhar.Y * 30) * mult
		vel += (alvoVel - vel) * math.min(1, dt * 1.5)
		local vy = math.clamp(-6 + olhar.Y * 25, -45, 4)
		if noEspaco then vy *= 0.5 end
		-- curva: inclina o corpo conforme vira
		local atual = hrp.CFrame.LookVector * Vector3.new(1, 0, 1)
		local giro = 0
		if atual.Magnitude > 0.05 then
			giro = atual.Unit:Cross(plano).Y
		end
		inclinacao += (math.clamp(-giro * 1.4, -0.6, 0.6) - inclinacao) * math.min(1, dt * 4)
		lv.VectorVelocity = plano * vel + Vector3.new(0, vy, 0)
		ao.CFrame = CFrame.lookAt(Vector3.zero, plano) * CFrame.Angles(math.clamp(olhar.Y, -0.5, 0.3) * 0.6, 0, inclinacao)
	end)
end

local function alternarAsa(_, estado)
	if estado ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
	if planando then pararPlanar() else comecarPlanar() end
	return Enum.ContextActionResult.Sink
end

local botaoLigado = false
local function atualizarBotao()
	local quer = temAsa()
	if quer == botaoLigado then return end
	botaoLigado = quer
	if quer then
		ContextActionService:BindAction("AsaDelta", alternarAsa, true, Enum.KeyCode.F, Enum.KeyCode.ButtonY)
		ContextActionService:SetTitle("AsaDelta", "🪂")
		ContextActionService:SetPosition("AsaDelta", UDim2.new(1, -230, 1, -140))
	else
		ContextActionService:UnbindAction("AsaDelta")
	end
end
Estado.quandoPronto(atualizarBotao)
player:GetAttributeChangedSignal("Passe_AsaDelta"):Connect(atualizarBotao)
player.CharacterAdded:Connect(function()
	planando = false
	conPlanar = nil
	lv, ao, att = nil, nil, nil
end)

---------------------------------------------------------------------
-- MOEDINHAS DE PARKOUR
---------------------------------------------------------------------
local moedas = {}
local function addMoeda(m)
	if m:IsA("BasePart") then moedas[m] = m.CFrame end
end
CollectionService:GetInstanceAddedSignal("MoedaParkour"):Connect(addMoeda)
CollectionService:GetInstanceRemovedSignal("MoedaParkour"):Connect(function(m) moedas[m] = nil end)
for _, m in ipairs(CollectionService:GetTagged("MoedaParkour")) do addMoeda(m) end

local acumulado = 0
RunService.RenderStepped:Connect(function(dt)
	acumulado += dt
	if acumulado < 1 / 30 then return end
	acumulado = 0
	local t = os.clock()
	local foco = camera.CFrame.Position
	for m, base in pairs(moedas) do
		if m.Parent and (base.Position - foco).Magnitude < 220 then
			m.CFrame = base * CFrame.new(0, math.sin(t * 2 + base.Position.X) * 0.4, 0) * CFrame.Angles(0, t * 2.5 % (math.pi * 2), 0)
		end
	end
end)

Net.get("MoedaPega").OnClientEvent:Connect(function(moeda, ganho, recarga)
	if typeof(moeda) == "Instance" and moeda.Parent then
		local pos = moeda.Position
		moeda.Transparency = 1
		local luz = moeda:FindFirstChildOfClass("PointLight")
		if luz then luz.Enabled = false end
		task.delay(recarga or 45, function()
			if moeda.Parent then moeda.Transparency = 0 end
			if luz then luz.Enabled = true end
		end)
		local tela, visivel = camera:WorldToViewportPoint(pos)
		if visivel then
			pcall(N.flutuante, "+" .. tostring(ganho) .. " 🪙", UDim2.fromOffset(tela.X, tela.Y), T.cores.amarelo)
		end
	end
	T.som("sucesso", 0.5, 1.3 + math.random() * 0.2)
end)

return Aventura
