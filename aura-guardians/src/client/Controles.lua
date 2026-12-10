-- Controles.lua: teclado/mouse/toque -> socos, rajada, poderes e chamar o guardião.
-- PC: clique = soco (segure para continuar), Z = rajada, E/R = poderes, F = ULTIMATE, Q = chamar/guardar.
-- Celular: botões redondos no canto direito.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Guardioes = require(Shared.Guardioes)
local Net = require(Shared.Net)
local Hud = require(script.Parent.UI.Hud)
local Estado = require(script.Parent.Estado)

local Controles = {}
local player = Players.LocalPlayer
local mouse = player:GetMouse()
local segurando = false
local ultimoSoco = 0

local function mira()
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end
	local dir
	if UserInputService.MouseEnabled and not UserInputService.TouchEnabled then
		dir = mouse.Hit.Position - hrp.Position
	else
		dir = Workspace.CurrentCamera.CFrame.LookVector
	end
	dir = Vector3.new(dir.X, 0, dir.Z)
	if dir.Magnitude < 0.1 then dir = hrp.CFrame.LookVector end
	dir = dir.Unit
	-- vira o personagem para onde está mirando
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 and hum.WalkSpeed > 0 then
		hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + dir)
	end
	return dir
end

local function temGuardiao()
	local p = Estado.perfil
	return p and p.guardiao ~= nil
end

function Controles.soco()
	if not temGuardiao() then return end
	local t = os.clock()
	if t - ultimoSoco < Guardioes.SOCO.intervalo then return end
	ultimoSoco = t
	local dir = mira()
	if dir then Net.get("Soco"):FireServer(dir) end
end

function Controles.poder(slot)
	if not temGuardiao() then return end
	local b = Hud.botoes[slot]
	if b and b.fim > os.clock() then return end
	local dir = mira()
	if dir then Net.get("Habilidade"):FireServer(slot, dir) end
end

function Controles.invocar()
	Net.get("Invocar"):FireServer()
end

function Controles.iniciar()
	local teclas = {
		[Enum.KeyCode.Z] = "Z",
		[Enum.KeyCode.E] = "E",
		[Enum.KeyCode.R] = "R",
		[Enum.KeyCode.F] = "F",
	}
	UserInputService.InputBegan:Connect(function(input, processado)
		if processado then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			segurando = true
			Controles.soco()
		elseif input.KeyCode == Enum.KeyCode.Q then
			Controles.invocar()
		elseif teclas[input.KeyCode] then
			Controles.poder(teclas[input.KeyCode])
		elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
			Controles.soco()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then segurando = false end
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			if segurando then Controles.soco() end
		end
	end)

	Hud.botoes.Soco.botao.Activated:Connect(Controles.soco)
	Hud.botoes.Q.botao.Activated:Connect(Controles.invocar)
	for _, slot in ipairs({ "Z", "E", "R", "F" }) do
		Hud.botoes[slot].botao.Activated:Connect(function()
			Controles.poder(slot)
		end)
	end
	Net.get("Recarga").OnClientEvent:Connect(function(slot, seg)
		Hud.recarga(slot, seg)
	end)
end

return Controles
