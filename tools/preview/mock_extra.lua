-- Mais imitações do Roblox para rodar o Mapa/Blocos/Castelos fora do Studio (só para as prévias)
local V = getmetatable(Vector3.new(0, 0, 0))
local vec = Vector3.new
local idxV = V.__index
V.__index = function(v, k)
	local r = idxV(v, k)
	if r ~= nil then return r end
	if k == "Unit" then local m = math.sqrt(v[1]^2 + v[2]^2 + v[3]^2) if m == 0 then return vec(0, 0, 0) end return vec(v[1]/m, v[2]/m, v[3]/m) end
	if k == "Lerp" then return function(a, b, t) return a + (b - a) * t end end
	if k == "Dot" then return function(a, b) return a[1]*b[1] + a[2]*b[2] + a[3]*b[3] end end
	if k == "Cross" then return function(a, b) return vec(a[2]*b[3]-a[3]*b[2], a[3]*b[1]-a[1]*b[3], a[1]*b[2]-a[2]*b[1]) end end
	if k == "Min" then return function(a, b) return vec(math.min(a[1],b[1]), math.min(a[2],b[2]), math.min(a[3],b[3])) end end
	if k == "Max" then return function(a, b) return vec(math.max(a[1],b[1]), math.max(a[2],b[2]), math.max(a[3],b[3])) end end
end
V.__eq = function(a, b) return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] end
Vector3.one = vec(1, 1, 1)
Vector3.zero = vec(0, 0, 0)
Vector3.xAxis = vec(1, 0, 0)
Vector3.yAxis = vec(0, 1, 0)
Vector3.zAxis = vec(0, 0, 1)

local CF = getmetatable(CFrame.new())
local idxC = CF.__index
local function rot(c) return c.r end
CF.__index = function(c, k)
	local r = idxC(c, k)
	if r ~= nil then return r end
	local m = c.r
	if k == "LookVector" then return vec(-m[3], -m[6], -m[9]) end
	if k == "RightVector" then return vec(m[1], m[4], m[7]) end
	if k == "UpVector" then return vec(m[2], m[5], m[8]) end
	if k == "Rotation" then return setmetatable({ p = { 0, 0, 0 }, r = m }, CF) end
	if k == "PointToObjectSpace" then return function(self, v) return self:Inverse() * v end end
	if k == "PointToWorldSpace" then return function(self, v) return self * v end end
	if k == "VectorToWorldSpace" then return function(self, v) return vec(m[1]*v[1]+m[2]*v[2]+m[3]*v[3], m[4]*v[1]+m[5]*v[2]+m[6]*v[3], m[7]*v[1]+m[8]*v[2]+m[9]*v[3]) end end
	if k == "VectorToObjectSpace" then return function(self, v) return vec(m[1]*v[1]+m[4]*v[2]+m[7]*v[3], m[2]*v[1]+m[5]*v[2]+m[8]*v[3], m[3]*v[1]+m[6]*v[2]+m[9]*v[3]) end end
	if k == "ToEulerAnglesXYZ" then return function(self)
		local y = math.asin(math.max(-1, math.min(1, m[3])))
		local x = math.atan(-m[6], m[9])
		local z = math.atan(-m[2], m[1])
		return x, y, z
	end end
	if k == "ToOrientation" then return function(self) return 0, math.atan(-m[3], m[9]), 0 end end
end
CF.__sub = function(a, b) return setmetatable({ p = { a.p[1]-b[1], a.p[2]-b[2], a.p[3]-b[3] }, r = a.r }, CF) end
CF.__add = function(a, b) return setmetatable({ p = { a.p[1]+b[1], a.p[2]+b[2], a.p[3]+b[3] }, r = a.r }, CF) end
local cfNew = CFrame.new
CFrame.lookAt = function(pos, alvo)
	local f = (alvo - pos)
	local mag = f.Magnitude
	if mag < 1e-6 then return cfNew(pos) end
	f = f / mag
	local up = vec(0, 1, 0)
	local r = f:Cross(up)
	if r.Magnitude < 1e-6 then r = vec(1, 0, 0) end
	r = r.Unit
	local u = r:Cross(f)
	return setmetatable({ p = { pos[1], pos[2], pos[3] }, r = { r[1], u[1], -f[1], r[2], u[2], -f[2], r[3], u[3], -f[3] } }, CF)
end
CFrame.new = function(a, b, c)
	if type(a) == "table" and type(b) == "table" then return CFrame.lookAt(a, b) end
	return cfNew(a, b, c)
end

-- Enum com itens de verdade (Name, comparação por identidade)
local cacheEnum = {}
Enum = setmetatable({}, { __index = function(_, tipo)
	cacheEnum[tipo] = cacheEnum[tipo] or setmetatable({}, { __index = function(t, nome)
		local item = setmetatable({ Name = nome, EnumType = tipo }, { __tostring = function() return "Enum." .. tipo .. "." .. nome end })
		rawset(t, nome, item)
		return item
	end })
	return cacheEnum[tipo]
end })

UDim2 = { new = function(...) return { ... } end, fromOffset = function(...) return { ... } end, fromScale = function(...) return { ... } end }
UDim = { new = function(...) return { ... } end }
Vector2.zero = { 0, 0 }
RaycastParams = { new = function() return {} end }
function typeof(v)
	local mt = getmetatable(v)
	if mt == V then return "Vector3" end
	if mt == CF then return "CFrame" end
	if type(v) == "table" and rawget(v, "_props") then return "Instance" end
	return type(v)
end
task = { wait = function() return 0 end, spawn = function() end, delay = function() end, defer = function() end }
local function sinal() return { Connect = function() return { Disconnect = function() end } end, Wait = function() end, Once = function() end } end

-- Instâncias: métodos que faltavam
local INST = getmetatable(Instance.new("Folder"))
local idxI = INST.__index
local EXTRA = {}
function EXTRA.FindFirstChildOfClass(self, c) for _, x in ipairs(self:GetChildren()) do if x.ClassName == c then return x end end end
function EXTRA.FindFirstChildWhichIsA(self, c) return EXTRA.FindFirstChildOfClass(self, c) end
function EXTRA.WaitForChild(self, n) return self:FindFirstChild(n) end
function EXTRA.FindFirstAncestorOfClass(self, c) local p = self.Parent while p do if p.ClassName == c then return p end p = p.Parent end end
function EXTRA.IsDescendantOf(self, o) local p = self.Parent while p do if p == o then return true end p = p.Parent end return false end
function EXTRA.GetFullName(self) return self.Name end
function EXTRA.GetPivot(self) if self.PrimaryPart then return self.PrimaryPart.CFrame end return self.CFrame or CFrame.new() end
function EXTRA.Clone(self) return Instance.new(self.ClassName) end
function EXTRA.GetAttributeChangedSignal() return sinal() end
function EXTRA.GetPropertyChangedSignal() return sinal() end
function EXTRA.Fire() end
INST.__index = function(self, k)
	local r = idxI(self, k)
	if r ~= nil then return r end
	if EXTRA[k] then return EXTRA[k] end
	if k == "Event" or k == "Touched" or k == "AncestryChanged" or k == "AttributeChanged" or k == "ChildAdded" or k == "Triggered" then return sinal() end
	return nil
end
local isaVelho = INST.IsA
INST.IsA = nil
EXTRA.IsA = function(self, c)
	if self.ClassName == c then return true end
	if c == "BasePart" then return self.ClassName == "Part" or self.ClassName == "WedgePart" or self.ClassName == "SpawnLocation" or self.ClassName == "MeshPart" end
	if c == "JointInstance" then return self.ClassName == "Motor6D" or self.ClassName == "Weld" end
	return false
end

-- serviços
local servicos = {}
local function servico(nome)
	if servicos[nome] then return servicos[nome] end
	local s = Instance.new(nome)
	servicos[nome] = s
	return s
end
local tags = {}
local CS = servico("CollectionService")
rawget(CS, "_props").AddTag = function(_, o, t) tags[t] = tags[t] or {} table.insert(tags[t], o) end
rawget(CS, "_props").GetTagged = function(_, t) return tags[t] or {} end
rawget(CS, "_props").HasTag = function(_, o, t) for _, x in ipairs(tags[t] or {}) do if x == o then return true end end return false end
rawget(CS, "_props").GetInstanceAddedSignal = function() return sinal() end
local RunS = servico("RunService")
rawget(RunS, "_props").IsServer = function() return true end
rawget(RunS, "_props").IsClient = function() return false end
rawget(RunS, "_props").IsStudio = function() return false end
rawget(RunS, "_props").Heartbeat = sinal()
rawget(RunS, "_props").RenderStepped = sinal()
local RSt = servico("ReplicatedStorage")
rawget(RSt, "_props").WaitForChild = function(self, n) if n == "Shared" then return SRC.shared end return self:FindFirstChild(n) end
local Pl = servico("Players")
rawget(Pl, "_props").GetPlayers = function() return {} end
rawget(Pl, "_props").PlayerRemoving = sinal()
rawget(Pl, "_props").PlayerAdded = sinal()
local TS = servico("TweenService")
rawget(TS, "_props").Create = function() return { Play = function() end, Completed = sinal() } end
game = { GetService = function(_, n) return servico(n) end, CreatorId = 0 }

local terreno = Instance.new("Terrain")
for _, f in ipairs({ "FillBlock", "FillCylinder", "FillBall", "SetMaterialColor", "Clear" }) do
	rawget(terreno, "_props")[f] = function() end
end
workspace.Terrain = terreno
rawget(workspace, "_props").Raycast = function() return nil end

-- Random de verdade: NextNumber(min, max) (a imitação antiga ignorava os limites)
Random = { new = function(seed)
	local s = math.floor(math.abs(seed or 1)) % 2147483647 + 1
	local o = {}
	local function nxt() s = (s * 1103515245 + 12345) % 2147483648 return s / 2147483648 end
	function o:NextNumber(a, b) local v = nxt() if a then return a + v * (b - a) end return v end
	function o:NextInteger(a, b) return a + math.floor(nxt() * (b - a + 1)) end
	function o:NextUnitVector()
		local x, y, z = nxt() - 0.5, nxt() - 0.5, nxt() - 0.5
		local m = math.sqrt(x * x + y * y + z * z) + 1e-6
		return Vector3.new(x / m, y / m, z / m)
	end
	return o
end }
PhysicalProperties = PhysicalProperties or { new = function(...) return { ... } end }

-- math do Luau que não existe no Lua 5.4 (para rodar o MonsterAnimator nas prévias)
math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
if not math.noise then
	-- ruído suave simples (não é o Perlin do Roblox, mas serve para a prévia)
	local function h(i, j) local n = math.sin(i * 127.1 + j * 311.7) * 43758.5453 return (n - math.floor(n)) * 2 - 1 end
	math.noise = function(x, y)
		x, y = x or 0, y or 0
		local xi, yi = math.floor(x), math.floor(y)
		local fx, fy = x - xi, y - yi
		local sx, sy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
		local a = h(xi, yi) + (h(xi + 1, yi) - h(xi, yi)) * sx
		local b = h(xi, yi + 1) + (h(xi + 1, yi + 1) - h(xi, yi + 1)) * sx
		return (a + (b - a) * sy) * 0.5
	end
end

-- CFrame:Lerp (interpola posição e rotação com quaternions)
do
	local CFm = getmetatable(CFrame.new())
	local antes = CFm.__index
	local function paraQ(m)
		local tr = m[1] + m[5] + m[9]
		local w, x, y, z
		if tr > 0 then
			local s = math.sqrt(tr + 1) * 2
			w = 0.25 * s; x = (m[8] - m[6]) / s; y = (m[3] - m[7]) / s; z = (m[4] - m[2]) / s
		elseif m[1] > m[5] and m[1] > m[9] then
			local s = math.sqrt(1 + m[1] - m[5] - m[9]) * 2
			w = (m[8] - m[6]) / s; x = 0.25 * s; y = (m[2] + m[4]) / s; z = (m[3] + m[7]) / s
		elseif m[5] > m[9] then
			local s = math.sqrt(1 + m[5] - m[1] - m[9]) * 2
			w = (m[3] - m[7]) / s; x = (m[2] + m[4]) / s; y = 0.25 * s; z = (m[6] + m[8]) / s
		else
			local s = math.sqrt(1 + m[9] - m[1] - m[5]) * 2
			w = (m[4] - m[2]) / s; x = (m[3] + m[7]) / s; y = (m[6] + m[8]) / s; z = 0.25 * s
		end
		return w, x, y, z
	end
	local function deQ(w, x, y, z)
		local n = math.sqrt(w * w + x * x + y * y + z * z); w, x, y, z = w / n, x / n, y / n, z / n
		return { 1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w),
			2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w),
			2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y) }
	end
	CFm.__index = function(c, k)
		if k == "Lerp" then
			return function(a, b, t)
				local w1, x1, y1, z1 = paraQ(a.r)
				local w2, x2, y2, z2 = paraQ(b.r)
				local d = w1 * w2 + x1 * x2 + y1 * y2 + z1 * z2
				if d < 0 then w2, x2, y2, z2, d = -w2, -x2, -y2, -z2, -d end
				local w, x, y, z
				if d > 0.9995 then
					w, x, y, z = w1 + (w2 - w1) * t, x1 + (x2 - x1) * t, y1 + (y2 - y1) * t, z1 + (z2 - z1) * t
				else
					local th = math.acos(d)
					local s1, s2 = math.sin((1 - t) * th) / math.sin(th), math.sin(t * th) / math.sin(th)
					w, x, y, z = w1 * s1 + w2 * s2, x1 * s1 + x2 * s2, y1 * s1 + y2 * s2, z1 * s1 + z2 * s2
				end
				local p = { a.p[1] + (b.p[1] - a.p[1]) * t, a.p[2] + (b.p[2] - a.p[2]) * t, a.p[3] + (b.p[3] - a.p[3]) * t }
				return setmetatable({ p = p, r = deQ(w, x, y, z) }, CFm)
			end
		end
		if k == "Position" then return Vector3.new(c.p[1], c.p[2], c.p[3]) end
		return antes(c, k)
	end
end

-- partículas e rastros (só guardam os valores)
ColorSequenceKeypoint = ColorSequenceKeypoint or { new = function(...) return { ... } end }
ColorSequence = ColorSequence or { new = function(...) return { ... } end }
NumberSequence = NumberSequence or { new = function(...) return { ... } end }
NumberSequenceKeypoint = NumberSequenceKeypoint or { new = function(...) return { ... } end }
NumberRange = NumberRange or { new = function(...) return { ... } end }
Vector2 = Vector2 or { new = function(x, y) return { X = x or 0, Y = y or 0 } end }
TweenInfo = TweenInfo or { new = function(...) return { ... } end }
