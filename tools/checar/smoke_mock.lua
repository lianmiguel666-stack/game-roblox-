-- camada extra para rodar o jogo inteiro (servidor e cliente) num Luau de teste
ERROS = {}
local function erro(onde, e) table.insert(ERROS, onde .. ": " .. tostring(e)) end
ERRO = erro
-- agendador simples
local fila = {}
local function rodar(co, ...)
	local ok, e = coroutine.resume(co, ...)
	if not ok then erro("thread", debug.traceback(co, tostring(e))) end
end
local function nova(f, ...)
	local co = coroutine.create(f)
	rodar(co, ...)
	return co
end
task = {}
function task.spawn(f, ...) if type(f) == "thread" then rodar(f, ...) return f end return nova(f, ...) end
function task.defer(f, ...) local a = table.pack(...) table.insert(fila, { co = coroutine.create(f), args = a }) end
function task.delay(t, f, ...) local a = table.pack(...) table.insert(fila, { co = coroutine.create(f), args = a }) end
function task.wait(t)
	local co, main = coroutine.running()
	if main or not coroutine.isyieldable() then return t or 0.03 end
	table.insert(fila, { co = co, args = table.pack() })
	coroutine.yield()
	return t or 0.03
end
function task.cancel() end
wait = task.wait
spawn = task.spawn
delay = task.delay
function TICK(n)
	for _ = 1, n or 1 do
		local f = fila
		fila = {}
		for _, it in ipairs(f) do
			if coroutine.status(it.co) == "suspended" then rodar(it.co, table.unpack(it.args, 1, it.args.n)) end
		end
	end
end
-- sinais de verdade
function SINAL()
	local s = { _h = {} }
	function s:Connect(fn) local c = { Connected = true } table.insert(self._h, fn) function c:Disconnect() self.Connected = false end return c end
	s.connect = s.Connect
	function s:Once(fn) return self:Connect(fn) end
	function s:Wait() local co, main = coroutine.running() if main or not coroutine.isyieldable() then return end table.insert(fila, { co = co, args = table.pack() }) return coroutine.yield() end
	function s:Fire(...) for _, h in ipairs(self._h) do nova(h, ...) end end
	return s
end
local INST = getmetatable(Instance.new("Folder"))
local idxI = INST.__index
local sinais = {}
local METODOS = { Play = 1, Stop = 1, Pause = 1, Emit = 1, Clear = 1, LoadAnimation = 1, AddItem = 1, MoveTo = 1, PivotTo = 1, SetPrimaryPartCFrame = 1, BreakJoints = 1, ApplyImpulse = 1,
	SetNetworkOwner = 1, ClearAllChildren = 1, FireClient = 1, FireAllClients = 1, FireServer = 1, Kick = 1, LoadCharacter = 1, EquipTool = 1, UnequipTools = 1, ChangeState = 1, SetStateEnabled = 1,
	TakeDamage = 1, Move = 1, AddTag = 1, RemoveTag = 1, SetCore = 1, SetCoreGuiEnabled = 1, Resize = 1, ApplyDescription = 1, CaptureFocus = 1, ReleaseFocus = 1, GetMouse = 1, GetChildren = 1,
	PlayLocalSound = 1, SetAttribute = 1, GetAttributes = 1, Raycast = 1, GetPartBoundsInRadius = 1, GetPartsInPart = 1, GetPartBoundsInBox = 1, SetMinimumPlaySpeed = 1, ScaleTo = 1, GetScale = 1,
	ClearAllChildren2 = 1, PreloadAsync = 1, GetServerTimeNow = 1, IsKeyDown = 1, GetMouseLocation = 1, GetFocusedTextBox = 1, Disable = 1, Enable = 1, GetControls = 1, Invoke = 1, GetJoints = 1,
	ScreenPointToRay = 1, ViewportPointToRay = 1, WorldToViewportPoint = 1, WorldToScreenPoint = 1, GetTouchingParts = 1, CanCollideWith = 1, GetMass = 1, GetConnectedParts = 1, Sit = 1, GetPlayingAnimationTracks = 1,
	InvokeServer = 1, InvokeClient = 1, GetUserThumbnailAsync = 1, GetNameFromUserIdAsync = 1, GetRankInGroup = 1, IsInGroup = 1, GetPlayerByUserId = 1, AdjustSpeed = 1, GetRealPhysicsFPS = 1, GetTextSize = 1 }
local RETORNO = { GetChildren = function() return {} end, GetPlayingAnimationTracks = function() return {} end, Raycast = function() return nil end, GetPartBoundsInRadius = function() return {} end,
	GetPartsInPart = function() return {} end, GetPartBoundsInBox = function() return {} end, GetServerTimeNow = function() return os.clock() + 1e6 end, IsKeyDown = function() return false end,
	GetMouseLocation = function() return Vector2.new(0, 0) end, WorldToViewportPoint = function() return Vector3.new(0, 0, 0), true end, WorldToScreenPoint = function() return Vector3.new(0, 0, 0), true end,
	GetTouchingParts = function() return {} end, GetMass = function() return 1 end, GetConnectedParts = function() return {} end, GetJoints = function() return {} end, GetScale = function() return 1 end,
	GetControls = function() return { Enable = function() end, Disable = function() end } end, GetRankInGroup = function() return 0 end, IsInGroup = function() return false end,
	GetUserThumbnailAsync = function() return "" end, GetNameFromUserIdAsync = function() return "x" end, GetRealPhysicsFPS = function() return 60 end, GetTextSize = function() return Vector2.new(10, 10) end,
	GetMouse = function() return MOUSE end, GetAttributes = function() return {} end,
	ScreenPointToRay = function() return { Origin = Vector3.new(), Direction = Vector3.new(0, 0, -1) } end, ViewportPointToRay = function() return { Origin = Vector3.new(), Direction = Vector3.new(0, 0, -1) } end,
	LoadAnimation = function() return setmetatable({}, { __index = function(_, k) if k == "Stopped" or k == "KeyframeReached" or k == "Ended" then return SINAL() end if k == "Length" then return 1 end if k=="IsPlaying" then return false end return function() end end }) end,
	GetPlayerByUserId = function() return nil end, CanCollideWith = function() return true end, Invoke = function() return nil end, InvokeServer = function() return nil end }
local function ehEvento(k)
	return type(k) == "string" and (k:match("ed$") or k:match("Event$") or k:match("^On") and false or k == "Triggered" or k == "Activated" or k == "Changed" or k == "Heartbeat" or k == "Stepped"
		or k == "RenderStepped" or k == "InputBegan" or k == "InputEnded" or k == "InputChanged" or k == "MouseEnter" or k == "MouseLeave" or k == "MouseButton1Click" or k == "MouseButton1Down"
		or k == "MouseButton1Up" or k == "Button1Down" or k == "Button1Up" or k == "Died" or k == "Touched" or k == "TouchEnded" or k == "FocusLost" or k == "Completed" or k == "Equipped"
		or k == "Unequipped" or k == "Seated" or k == "StateChanged" or k == "Running" or k == "Jumping" or k == "PromptTriggered" or k == "PromptShown" or k == "TouchTap" or k == "JumpRequest" or k == "MouseClick" or k == "RightMouseClick"
		or k == "TouchStarted" or k == "PostSimulation" or k == "PreRender" or k == "PreSimulation" or k == "OnServerEvent" or k == "OnClientEvent" or k == "MoveToFinished" or k == "Chatted")
end
INST.__index = function(self, k)
	local r = idxI(self, k)
	if r ~= nil then return r end
	if type(k) == "string" and ehEvento(k) then
		sinais[self] = sinais[self] or {}
		sinais[self][k] = sinais[self][k] or SINAL()
		return sinais[self][k]
	end
	if RETORNO[k] then return RETORNO[k] end
	if METODOS[k] then return function() end end
	local cn = rawget(self, "_props").ClassName
	-- propriedades numéricas/vetores comuns com valor padrão
	if k == "Size" then return (cn:match("Frame") or cn:match("Label") or cn:match("Button") or cn:match("Gui") or cn:match("Image") or cn:match("Text") or cn:match("Scroll") or cn:match("Viewport")) and UDim2.new(0, 0, 0, 0) or Vector3.new(1, 1, 1) end
	if k == "AbsoluteSize" or k == "AbsolutePosition" or k == "ViewportSize" or k == "CanvasSize" then return Vector2.new(1280, 720) end
	if k == "Transparency" or k == "BackgroundTransparency" or k == "TextTransparency" or k == "ImageTransparency" or k == "Rotation" or k == "Health" or k == "WalkSpeed" or k == "JumpPower" or k == "HipHeight" or k == "Volume" or k == "Brightness" or k == "TimePosition" or k == "Range" then return 0 end
	if k == "MaxHealth" then return 100 end
	if k == "Scale" then return 1 end
	if k == "Color" or k == "Color3" or k == "BackgroundColor3" or k == "TextColor3" or k == "ImageColor3" then return Color3.new(1, 1, 1) end
	if k == "Position" and (cn:match("Frame") or cn:match("Label") or cn:match("Button") or cn:match("Image") or cn:match("Text")) then return UDim2.new(0, 0, 0, 0) end
	if k == "CFrame" or k == "C0" or k == "C1" or k == "Transform" then return CFrame.new() end
	if k == "Position" or k == "AssemblyLinearVelocity" or k == "Velocity" or k == "MoveDirection" or k == "Orientation" then return Vector3.new(0, 0, 0) end
	if k == "Text" or k == "Image" or k == "SoundId" or k == "AnimationId" then return "" end
	if k == "Enabled" or k == "Visible" or k == "Anchored" or k == "CanCollide" then return true end
	return nil
end
local isa = INST.__index(Instance.new("Folder"), "IsA")
-- Instâncias com o pai certo
local antigoNovo = Instance.new
Instance.new = function(c, pai)
	local o = antigoNovo(c)
	if c == "UIScale" then o.Scale = 1 end
	if pai then o.Parent = pai end
	return o
end
-- clone de verdade (cópia rasa das propriedades e filhos)
local function clonar(self)
	local o = antigoNovo(self.ClassName)
	for k, v in pairs(rawget(self, "_props")) do if k ~= "Parent" then rawget(o, "_props")[k] = v end end
	for k, v in pairs(rawget(self, "_attr")) do rawget(o, "_attr")[k] = v end
	for _, c in ipairs(self:GetChildren()) do local cc = clonar(c) cc.Parent = o end
	return o
end
local idx2 = INST.__index
INST.__index = function(self, k) local pr = rawget(self, "_props")[k] if pr ~= nil then return pr end if k == "Clone" then return clonar end if k == "GetAttributeChangedSignal" or k == "GetPropertyChangedSignal" then return function() return SINAL() end end
	if k == "WaitForChild" then return function(s, n, t) local x = s:FindFirstChild(n) if not x and not t then ERRO("WaitForChild infinito", tostring(s.Name) .. "." .. tostring(n)) end return x end end
	if k == "FindFirstChild" then return function(s, n, rec) for _, c in ipairs(s:GetChildren()) do if c.Name == n then return c end end if rec then for _, d in ipairs(s:GetDescendants()) do if d.Name == n then return d end end end end end
	return idx2(self, k) end
-- serviços extras
local servicos = {}
local GS = game.GetService
local function S(n) local s = GS(game, n) return s end
game = setmetatable({}, { __index = function(_, k)
	if k == "GetService" then return function(_, n) return S(n) end end
	if k == "BindToClose" then return function() end end
	if k == "PlaceId" or k == "GameId" or k == "CreatorId" or k == "JobId" then return 1 end
	if k == "CreatorType" then return Enum.CreatorType.User end
	if k == "Workspace" then return workspace end
	if k == "Players" then return S("Players") end
	local ok = S(k) return ok
end })
local function props(s) return rawget(s, "_props") end
local DS = S("DataStoreService")
local function store() return { GetAsync = function() return nil end, SetAsync = function() end, UpdateAsync = function(_, k, f) return f(nil) end, RemoveAsync = function() end, IncrementAsync = function() return 1 end,
	GetSortedAsync = function() return { GetCurrentPage = function() return {} end, IsFinished = true } end } end
props(DS).GetDataStore = function() return store() end
props(DS).GetOrderedDataStore = function() return store() end
local MS = S("MarketplaceService")
props(MS).UserOwnsGamePassAsync = function() return false end
props(MS).GetProductInfo = function() return { PriceInRobux = 10, Name = "x" } end
props(MS).PlayerOwnsAsset = function() return false end
local Pl = S("Players")
PLAYERS = {}
props(Pl).GetPlayers = function() return PLAYERS end
props(Pl).PlayerAdded = SINAL()
props(Pl).PlayerRemoving = SINAL()
props(Pl).GetPlayerFromCharacter = function(_, c) for _, p in ipairs(PLAYERS) do if p.Character == c then return p end end end
props(Pl).GetPlayerByUserId = function(_, id) for _, p in ipairs(PLAYERS) do if p.UserId == id then return p end end end
props(Pl).CharacterAutoLoads = true
local RunS = S("RunService")
props(RunS).Heartbeat = SINAL(); props(RunS).RenderStepped = SINAL(); props(RunS).Stepped = SINAL(); props(RunS).PreRender = SINAL(); props(RunS).PostSimulation = SINAL()
props(RunS).BindToRenderStep = function() end
props(RunS).UnbindFromRenderStep = function() end
local TS = S("TweenService")
props(TS).Create = function(_, o, info, p) return { Play = function() for k, v in pairs(p or {}) do o[k] = v end end, Cancel = function() end, Pause = function() end, Completed = SINAL() } end
props(S("TextChatService")).ChatVersion = Enum.ChatVersion.LegacyChatService
local UIS = S("UserInputService")
props(UIS).TouchEnabled = false; props(UIS).KeyboardEnabled = true; props(UIS).MouseEnabled = true
props(S("GuiService")).TopbarInset = { Height = 36, Min = Vector2.new(0, 0), Max = Vector2.new(1280, 36) }
props(S("GuiService")).GetGuiInset = function() return Vector2.new(0, 36), Vector2.new(0, 0) end
props(S("ContentProvider")).PreloadAsync = function() end
props(S("Debris")).AddItem = function() end
props(S("SoundService")).PlayLocalSound = function() end
props(S("PhysicsService")).RegisterCollisionGroup = function() end
props(S("PhysicsService")).CollisionGroupSetCollidable = function() end
props(S("PhysicsService")).IsCollisionGroupRegistered = function() return true end
props(S("HttpService")).GenerateGUID = function() return tostring(math.random(1, 1e9)) end
props(S("HttpService")).JSONEncode = function() return "{}" end
props(S("HttpService")).JSONDecode = function() return {} end
props(S("ProximityPromptService")).PromptTriggered = SINAL()
props(S("CollectionService")).GetInstanceAddedSignal = function() return SINAL() end
props(S("CollectionService")).GetInstanceRemovedSignal = function() return SINAL() end
props(workspace).GetServerTimeNow = function() return os.time() end
props(workspace).Gravity = 196.2
props(workspace).CurrentCamera = Instance.new("Camera")
props(workspace).CurrentCamera.ViewportSize = Vector2.new(1280, 720)
props(workspace).CurrentCamera.FieldOfView = 70
props(workspace).CurrentCamera.CFrame = CFrame.new()
props(workspace).Raycast = function() return nil end
props(workspace).GetPartBoundsInRadius = function() return {} end
props(workspace).GetPartBoundsInBox = function() return {} end
props(workspace).GetPartsInPart = function() return {} end
props(workspace).Spherecast = function() return nil end
props(workspace).Blockcast = function() return nil end
OverlapParams = { new = function() return {} end }
TweenInfo = { new = function(...) return { ... } end }
PhysicalProperties = { new = function(...) return { ... } end }
BrickColor = { new = function(n) return { Name = n, Color = Color3.new(1, 1, 1) } end, random = function() return { Color = Color3.new(1, 1, 1) } end }
Rect = { new = function(...) return { ... } end }
Font = { new = function(...) return { ... } end, fromEnum = function(e) return e end, fromName = function(e) return e end }
DateTime = { now = function() return { UnixTimestamp = os.time(), UnixTimestampMillis = os.time() * 1000, FormatUniversalTime = function() return "" end, ToUniversalTime = function() return { Year = 2026, Month = 12, Day = 6, Hour = 0 } end } end, fromUnixTimestamp = function(t) return DateTime.now() end }
tick = os.clock
time = os.clock
elapsedTime = os.clock
-- UDim2 com campos
local U = {}
local function udim(s, o) return { Scale = s or 0, Offset = o or 0 } end
local UM = {}
UM.__index = function(t, k) if k == "X" then return udim(t[1], t[2]) end if k == "Y" then return udim(t[3], t[4]) end if k == "Width" then return udim(t[1], t[2]) end if k == "Height" then return udim(t[3], t[4]) end
	if k == "Lerp" then return function(a, b) return b end end end
UM.__add = function(a, b) return setmetatable({ a[1] + b[1], a[2] + b[2], a[3] + b[3], a[4] + b[4] }, UM) end
UM.__sub = function(a, b) return setmetatable({ a[1] - b[1], a[2] - b[2], a[3] - b[3], a[4] - b[4] }, UM) end
UM.__unm = function(a) return setmetatable({ -a[1], -a[2], -a[3], -a[4] }, UM) end
UDim2 = { new = function(a, b, c, d) return setmetatable({ a or 0, b or 0, c or 0, d or 0 }, UM) end }
UDim2.fromScale = function(x, y) return UDim2.new(x, 0, y, 0) end
UDim2.fromOffset = function(x, y) return UDim2.new(0, x, 0, y) end
UDim = { new = function(s, o) return udim(s, o) end }
local V2 = {}
V2.__index = function(t, k) if k == "X" then return t[1] end if k == "Y" then return t[2] end if k == "Magnitude" then return math.sqrt(t[1] ^ 2 + t[2] ^ 2) end
	if k == "Unit" then local m = math.sqrt(t[1] ^ 2 + t[2] ^ 2) if m == 0 then return t end return Vector2.new(t[1] / m, t[2] / m) end
	if k == "Lerp" then return function(a, b, x) return Vector2.new(a[1] + (b[1] - a[1]) * x, a[2] + (b[2] - a[2]) * x) end end
	if k == "Dot" then return function(a, b) return a[1] * b[1] + a[2] * b[2] end end end
V2.__add = function(a, b) return Vector2.new(a[1] + b[1], a[2] + b[2]) end
V2.__sub = function(a, b) return Vector2.new(a[1] - b[1], a[2] - b[2]) end
V2.__mul = function(a, b) if type(a) == "number" then a, b = b, a end if type(b) == "number" then return Vector2.new(a[1] * b, a[2] * b) end return Vector2.new(a[1] * b[1], a[2] * b[2]) end
V2.__div = function(a, b) if type(b) == "number" then return Vector2.new(a[1] / b, a[2] / b) end return Vector2.new(a[1] / b[1], a[2] / b[2]) end
V2.__unm = function(a) return Vector2.new(-a[1], -a[2]) end
Vector2 = { new = function(x, y) return setmetatable({ x or 0, y or 0 }, V2) end }
Vector2.zero = Vector2.new(0, 0)
Vector2.one = Vector2.new(1, 1)
Vector2.xAxis = Vector2.new(1, 0)
Vector2.yAxis = Vector2.new(0, 1)
Ray = { new = function(o, d) return { Origin = o, Direction = d } end }
local typeofAntigo = typeof
typeof = function(v)
	local mt = getmetatable(v)
	if mt == UM then return "UDim2" end
	if mt == V2 then return "Vector2" end
	if type(v) == "table" and rawget(v, "R") and rawget(v, "G") then return "Color3" end
	if type(v) == "table" and rawget(v, "EnumType") then return "EnumItem" end
	return typeofAntigo(v)
end
MOUSE = setmetatable({ Hit = CFrame.new(), Target = nil, X = 0, Y = 0, Button1Down = SINAL(), Button1Up = SINAL(), Move = SINAL() }, {})
-- jogador falso
function NOVO_JOGADOR(nome, id)
	local p = Instance.new("Player")
	p.Name = nome; p.DisplayName = nome; p.UserId = id
	local bp = Instance.new("Backpack"); bp.Name = "Backpack"; bp.Parent = p
	local pg = Instance.new("PlayerGui"); pg.Name = "PlayerGui"; pg.Parent = p
	local ps = Instance.new("PlayerScripts"); ps.Name = "PlayerScripts"; ps.Parent = p
	local pm = Instance.new("ModuleScript"); pm.Name = "PlayerModule"; pm.Parent = ps
	rawget(p, "_props").CharacterAdded = SINAL()
	rawget(p, "_props").CharacterRemoving = SINAL()
	rawget(p, "_props").Chatted = SINAL()
	rawget(p, "_props").Kick = function(_, m) ERRO("KICK", m) end
	rawget(p, "_props").LoadCharacter = function(self)
		local c = Instance.new("Model"); c.Name = nome
		local hrp = Instance.new("Part"); hrp.Name = "HumanoidRootPart"; hrp.CFrame = CFrame.new(0, 20, 0); hrp.Size = Vector3.new(2, 2, 1); hrp.Parent = c
		local head = Instance.new("Part"); head.Name = "Head"; head.CFrame = CFrame.new(0, 22, 0); head.Size = Vector3.new(1, 1, 1); head.Parent = c
		local hum = Instance.new("Humanoid"); hum.Name = "Humanoid"; hum.Health = 100; hum.MaxHealth = 100; hum.WalkSpeed = 16; hum.JumpPower = 50; hum.RootPart = hrp; hum.Parent = c
		local an = Instance.new("Animator"); an.Name = "Animator"; an.Parent = hum
		c.PrimaryPart = hrp
		c.Parent = workspace
		self.Character = c
		self.CharacterAdded:Fire(c)
	end
	return p
end
warn = function(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end ERRO("warn", table.concat(t, " ")) end
workspace.CurrentCamera.ViewportSize = Vector2.new(1280, 720)
ColorSequenceKeypoint = { new = function(...) return { ... } end }
local CAS = game:GetService("ContextActionService")
rawget(CAS, "_props").BindAction = function() end
rawget(CAS, "_props").UnbindAction = function() end
rawget(CAS, "_props").BindActionAtPriority = function() end
rawget(CAS, "_props").SetTitle = function() end
rawget(CAS, "_props").SetImage = function() end
rawget(CAS, "_props").SetPosition = function() end
rawget(CAS, "_props").GetButton = function() return nil end
rawget(game:GetService("GuiService"), "_props").TopbarInset = { Height = 36, Width = 900, Min = Vector2.new(0, 0), Max = Vector2.new(900, 36) }
local MSv = game:GetService("MarketplaceService")
rawget(MSv, "_props").PromptGamePassPurchase = function() end
rawget(MSv, "_props").PromptProductPurchase = function() end
rawget(MSv, "_props").PromptPurchase = function() end
do
	local I = getmetatable(Instance.new("Folder"))
	local ant = I.__index
	I.__index = function(s, k) local r = ant(s, k) if r == nil and (k == "ZIndex" or k == "LayoutOrder" or k == "DisplayOrder") then return 1 end return r end
end
do
	local cacheE = {}
	Enum = setmetatable({}, { __index = function(_, tipo)
		cacheE[tipo] = cacheE[tipo] or setmetatable({ GetEnumItems = function() return {} end }, { __index = function(t, nome)
			local item = setmetatable({ Name = nome, EnumType = tipo, Value = 0 }, { __tostring = function() return "Enum." .. tipo .. "." .. nome end })
			rawset(t, nome, item)
			return item
		end })
		return cacheE[tipo]
	end })
end
do -- CollectionService com sinais de verdade
	local CS = game:GetService("CollectionService")
	local pr = rawget(CS, "_props")
	local tags, add, rem = {}, {}, {}
	local function sig(t, tag) t[tag] = t[tag] or SINAL() return t[tag] end
	local porObj = setmetatable({}, { __mode = "k" })
	pr.AddTag = function(_, o, tag) tags[tag] = tags[tag] or {} table.insert(tags[tag], o) porObj[o] = porObj[o] or {} porObj[o][tag] = true sig(add, tag):Fire(o) end
	pr.RemoveTag = function(_, o, tag) local l = tags[tag] or {} for i, x in ipairs(l) do if x == o then table.remove(l, i) break end end if porObj[o] then porObj[o][tag] = nil end sig(rem, tag):Fire(o) end
	pr.GetTags = function(_, o) local r = {} for t in pairs(porObj[o] or {}) do table.insert(r, t) end return r end
	pr.GetTagged = function(_, tag) local r = {} for _, x in ipairs(tags[tag] or {}) do table.insert(r, x) end return r end
	pr.HasTag = function(_, o, tag) for _, x in ipairs(tags[tag] or {}) do if x == o then return true end end return false end
	pr.GetInstanceAddedSignal = function(_, tag) return sig(add, tag) end
	pr.GetInstanceRemovedSignal = function(_, tag) return sig(rem, tag) end
end
do -- PivotTo de verdade (move as peças do modelo)
	local I = getmetatable(Instance.new("Folder"))
	local ant = I.__index
	I.__index = function(s, k)
		if k == "PivotTo" then
			return function(self, cf)
				local atual = self:GetPivot()
				local delta = cf * atual:Inverse()
				for _, d in ipairs(self:GetDescendants()) do if d.CFrame and d:IsA("BasePart") then d.CFrame = delta * d.CFrame end end
				if self:IsA("BasePart") then self.CFrame = cf end
			end
		end
		return ant(s, k)
	end
end
