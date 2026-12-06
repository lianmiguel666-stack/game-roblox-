-- Util.lua
-- Funções matemáticas para as animações procedurais: molas, easing e fases.

local TweenService = game:GetService("TweenService")

local Util = {}

local TAU = math.pi * 2
Util.TAU = TAU

--------------------------------------------------------------------------
-- Mola (spring) amortecida. Funciona com number ou Vector3.
--------------------------------------------------------------------------
local Spring = {}
Spring.__index = Spring

function Spring.new(initial, speed, damping)
	return setmetatable({
		Position = initial,
		Velocity = initial * 0,
		Target = initial,
		Speed = speed or 12,
		Damping = damping or 1,
	}, Spring)
end

function Spring:Impulse(v)
	self.Velocity += v
end

function Spring:Step(dt)
	local steps = math.max(1, math.ceil(dt / (1 / 120)))
	local h = dt / steps
	for _ = 1, steps do
		local x = self.Position - self.Target
		local accel = x * (-self.Speed * self.Speed) - self.Velocity * (2 * self.Damping * self.Speed)
		self.Velocity += accel * h
		self.Position += self.Velocity * h
	end
	return self.Position
end

Util.Spring = Spring

--------------------------------------------------------------------------
-- Easing e fases
--------------------------------------------------------------------------
function Util.clamp01(x)
	return math.clamp(x, 0, 1)
end

function Util.lerp(a, b, t)
	return a + (b - a) * t
end

-- Converte "a" global (0..1) no progresso local de uma fase [a0, a1] (0..1).
function Util.phase(a, a0, a1)
	if a <= a0 then
		return 0
	elseif a >= a1 then
		return 1
	end
	return (a - a0) / (a1 - a0)
end

function Util.ease(x, style, direction)
	return TweenService:GetValue(Util.clamp01(x), style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
end

function Util.easeOut(x)
	x = Util.clamp01(x)
	return 1 - (1 - x) * (1 - x)
end

function Util.easeIn(x)
	x = Util.clamp01(x)
	return x * x
end

function Util.easeInOut(x)
	x = Util.clamp01(x)
	return x < 0.5 and 2 * x * x or 1 - ((-2 * x + 2) ^ 2) / 2
end

function Util.backOut(x)
	x = Util.clamp01(x)
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
end

-- Sobe de 0 a 1 em [a0,a1] e volta a 0 em [b0,b1]
function Util.pulse(a, a0, a1, b0, b1)
	return Util.easeOut(Util.phase(a, a0, a1)) * (1 - Util.easeInOut(Util.phase(a, b0, b1)))
end

function Util.wrapAngle(x)
	return (x + math.pi) % TAU - math.pi
end

function Util.cfEqual(a, b)
	return (a.Position - b.Position).Magnitude < 1e-3
		and a.LookVector:Dot(b.LookVector) > 0.99999
		and a.UpVector:Dot(b.UpVector) > 0.99999
end

-- Lerp de CFrame até a identidade (enfraquece uma pose)
function Util.weaken(cf, amount)
	if amount <= 0 then
		return cf
	end
	return cf:Lerp(CFrame.identity, math.clamp(amount, 0, 1))
end

--------------------------------------------------------------------------
-- Modelos
--------------------------------------------------------------------------
function Util.findMotor(model, aliases)
	-- 1) Motor6D com o nome procurado (as Parts costumam ter o mesmo nome, então filtra por classe)
	local motors = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") then
			table.insert(motors, d)
		end
	end
	for _, name in ipairs(aliases) do
		for _, m in ipairs(motors) do
			if m.Name == name then
				return m
			end
		end
	end
	-- 2) Motor com outro nome mas cuja Part1 tem o nome procurado
	for _, name in ipairs(aliases) do
		for _, m in ipairs(motors) do
			if m.Part1 and m.Part1.Name == name then
				return m
			end
		end
	end
	return nil
end

function Util.mainColor(model, elementColors)
	local attr = model:GetAttribute("CorPrincipal")
	if typeof(attr) == "Color3" then
		return attr
	end
	local element = model:GetAttribute("Elemento")
	if element and elementColors and elementColors[element] then
		return elementColors[element]
	end
	local body = model:FindFirstChild("Corpo", true) or model:FindFirstChild("Body", true)
	if body and body:IsA("BasePart") then
		return body.Color
	end
	local biggest, vol = nil, 0
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.9 then
			local v = p.Size.X * p.Size.Y * p.Size.Z
			if v > vol then
				biggest, vol = p, v
			end
		end
	end
	return biggest and biggest.Color or Color3.new(1, 1, 1)
end

-- Fator de escala do monstro (1 = monstro de ~7 studs de altura)
function Util.modelScale(model)
	local t = model:GetAttribute("Tamanho")
	if typeof(t) == "number" and t > 0 then
		-- O MonsterBuilder grava "Tamanho" como ALTURA em studs (e também grava "Escala").
		-- Antes isso era lido como fator e tudo ficava ~7x maior: os monstros pareciam
		-- estar sempre pulando. Altura em studs -> fator (1 = monstro de 7 studs).
		if model:GetAttribute("Escala") ~= nil or model:GetAttribute("MonstroId") ~= nil or t > 3.5 then
			return math.clamp(t / 7, 0.2, 12)
		end
		return t
	end
	local ok, size = pcall(function()
		return model:GetExtentsSize()
	end)
	if ok and size then
		return math.clamp(size.Y / 7, 0.35, 12)
	end
	return 1
end

return Util
