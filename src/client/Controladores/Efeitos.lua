-- Efeitos.lua — cena de evolução, baús, confete, renascer
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Monstros = require(Shared.MonstrosAdapter)
local T = require(script.Parent.Parent.UI.Tema)
local N = require(script.Parent.Parent.UI.Notificacoes)
local Hud = require(script.Parent.Parent.UI.Hud)

local player = Players.LocalPlayer
local Ef = {}
local gui = T.gui("Efeitos", 45)

local function burst(pos, cores, qtd, velocidade)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Transparency = 1
	p.CFrame = CFrame.new(pos)
	p.Parent = workspace
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 0
	pe.Speed = NumberRange.new(velocidade or 15, (velocidade or 15) * 2)
	pe.Lifetime = NumberRange.new(1, 2)
	pe.SpreadAngle = Vector2.new(60, 60)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Acceleration = Vector3.new(0, -40, 0)
	pe.Size = NumberSequence.new(0.6, 0.3)
	pe.RotSpeed = NumberRange.new(-200, 200)
	pe.Shape = Enum.ParticleEmitterShape.Box
	pe.Color = ColorSequence.new(cores[1], cores[2] or cores[1])
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Parent = p
	pe:Emit(qtd or 40)
	Debris:AddItem(p, 3)
end

---------------------------------------------------------------------
-- EVOLUÇÃO
---------------------------------------------------------------------
local fila = {}
local tocando = false
local function cenaEvolucao(d)
	tocando = true
	Hud.mostrar(false)
	local tela = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ZIndex = 80, Parent = gui })
	T.tween(tela, 0.4, { BackgroundTransparency = 0.25 })
	local raios = T.novo("Frame", { Size = UDim2.fromOffset(700, 700), Position = UDim2.fromScale(0.5, 0.45), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 81, Parent = tela })
	for k = 1, 12 do
		local r = T.novo("Frame", { Size = UDim2.fromOffset(40, 700), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = k * 15, BackgroundColor3 = T.cores.amarelo, BackgroundTransparency = 0.8, ZIndex = 81, Parent = raios })
		T.canto(r, 20)
	end
	local vpH = T.novo("Frame", { Size = UDim2.fromOffset(420, 420), Position = UDim2.fromScale(0.5, 0.45), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 82, Parent = tela })
	local vp = T.viewport(vpH, nil, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 82 })
	local texto = T.novo("TextLabel", { Size = UDim2.new(0.8, 0, 0, 60), Position = UDim2.fromScale(0.5, 0.82), AnchorPoint = Vector2.new(0.5, 0.5), Text = "What? " .. d.nomeAntigo .. " is evolving!", ZIndex = 83, Parent = tela })
	local ok, antigo = pcall(Monstros.construir, d.id, d.de, CFrame.new(), { brilhante = d.brilhante })
	vp.definir(ok and antigo or nil)
	local girando = true
	task.spawn(function()
		while girando do
			local dt = RunService.RenderStepped:Wait() or (1 / 60)
			vp.girar(dt * (1 + (vp.velocidadeExtra or 0)))
			raios.Rotation += dt * 30
		end
	end)
	-- pisca entre branco e normal cada vez mais rápido
	local flash = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 84, Parent = tela })
	for i = 1, 8 do
		vp.velocidadeExtra = i * 1.5
		vp.vp.ImageColor3 = Color3.new(1, 1, 1)
		vp.vp.ImageTransparency = 0
		vp.vp.Ambient = Color3.new(1, 1, 1)
		task.wait(0.32 - i * 0.03)
		vp.vp.Ambient = Color3.fromRGB(200, 200, 210)
		T.som("clique", 0.3, 0.8 + i * 0.1)
		task.wait(0.12)
	end
	flash.BackgroundTransparency = 0
	T.tween(flash, 1, { BackgroundTransparency = 1 })
	local ok2, novo = pcall(Monstros.construir, d.id, d.para, CFrame.new(), { brilhante = d.brilhante })
	vp.definir(ok2 and novo or nil)
	vp.velocidadeExtra = 0
	texto.Text = "Congrats! It evolved into " .. d.nome .. "!"
	texto.TextColor3 = T.cores.amarelo
	local esc = T.escala(vpH)
	esc.Scale = 0.5
	T.tween(esc, 0.6, { Scale = 1 }, Enum.EasingStyle.Elastic)
	T.som("sucesso", 0.7, 1)
	N.mostrar("+" .. (5 * d.para) .. " gems for evolving! 💎", "especial")
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then burst(hrp.Position + Vector3.new(0, 3, 0), { T.cores.amarelo, T.cores.rosa }, 60, 20) end
	task.wait(2.5)
	girando = false
	T.tween(tela, 0.4, { BackgroundTransparency = 1 })
	for _, x in ipairs(tela:GetDescendants()) do
		if x:IsA("TextLabel") then T.tween(x, 0.3, { TextTransparency = 1, TextStrokeTransparency = 1 }) end
	end
	task.wait(0.4)
	tela:Destroy()
	Hud.mostrar(true)
	tocando = false
	if #fila > 0 then cenaEvolucao(table.remove(fila, 1)) end
end

Net.get("Evoluiu").OnClientEvent:Connect(function(d)
	if tocando or player:GetAttribute("EmBatalha") then
		table.insert(fila, d)
		if not tocando then
			task.spawn(function()
				repeat task.wait(0.5) until not player:GetAttribute("EmBatalha")
				task.wait(3.5)
				if not tocando and #fila > 0 then cenaEvolucao(table.remove(fila, 1)) end
			end)
		end
		return
	end
	task.spawn(cenaEvolucao, d)
end)

---------------------------------------------------------------------
-- OUTROS EFEITOS
---------------------------------------------------------------------
Net.get("Efeito").OnClientEvent:Connect(function(tipo, a, b)
	if tipo == "Bau" then
		burst(a + Vector3.new(0, 2, 0), b and { T.cores.amarelo, T.cores.branco } or { T.cores.amarelo, T.cores.laranja }, b and 80 or 40, 18)
	elseif tipo == "Confete" or tipo == "Renascer" then
		local char = a and a.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		burst(hrp.Position + Vector3.new(0, 3, 0), { T.cores.rosa, T.cores.azul }, 80, 25)
		if tipo == "Renascer" then
			local pilar = Instance.new("Part")
			pilar.Anchored = true
			pilar.CanCollide = false
			pilar.CanQuery = false
			pilar.Material = Enum.Material.Neon
			pilar.Color = T.cores.roxo
			pilar.Shape = Enum.PartType.Cylinder
			pilar.Size = Vector3.new(200, 2, 2)
			pilar.CFrame = CFrame.new(hrp.Position + Vector3.new(0, 100, 0)) * CFrame.Angles(0, 0, math.rad(90))
			pilar.Parent = workspace
			T.tween(pilar, 1.5, { Size = Vector3.new(200, 16, 16), Transparency = 1 })
			Debris:AddItem(pilar, 1.6)
		end
	end
end)

return Ef
