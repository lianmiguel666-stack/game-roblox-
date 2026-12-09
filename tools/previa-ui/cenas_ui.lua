-- Prévia da interface de verdade: roda o servidor + o cliente nas imitações do Roblox,
-- abre cada tela e imprime a árvore da PlayerGui em JSON (linhas "@@TELA nome" + "@@JSON ...").
-- Depois o render.py desenha cada tela num navegador. Veja LEIAME.md.
local function mk(xs, xo, ys, yo)
	xs, xo, ys, yo = xs or 0, xo or 0, ys or 0, yo or 0
	return setmetatable({ xs, xo, ys, yo, X = { Scale = xs, Offset = xo }, Y = { Scale = ys, Offset = yo }, _u2 = true }, {
		__add = function(a, b) return mk(a[1] + b[1], a[2] + b[2], a[3] + b[3], a[4] + b[4]) end,
		__sub = function(a, b) return mk(a[1] - b[1], a[2] - b[2], a[3] - b[3], a[4] - b[4]) end,
		__eq = function(a, b) return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] and a[4] == b[4] end,
	})
end
UDim2 = { new = mk, fromOffset = function(x, y) return mk(0, x, 0, y) end, fromScale = function(x, y) return mk(x, 0, y, 0) end }
UDim = { new = function(s, o) return { s or 0, o or 0, Scale = s or 0, Offset = o or 0 } end }

local RunS = game:GetService("RunService")
rawget(RunS, "_props").IsServer = function() return true end
rawget(RunS, "_props").IsClient = function() return false end
local ok, e = pcall(require, NO(RAIZ_SRC .. "/server/Main.server.lua", SRC.server))
if not ok then ERRO("Main.server", e) end
TICK(200)
local Pl = game:GetService("Players")
local rem = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
for _, r in ipairs(rem:GetChildren()) do
	local pr = rawget(r, "_props")
	if r.ClassName == "RemoteEvent" then
		pr.FireServer = function(self, ...) self.OnServerEvent:Fire(LOCAL, ...) end
		pr.FireClient = function(self, pl, ...) if pl == LOCAL then self.OnClientEvent:Fire(...) end end
		pr.FireAllClients = function(self, ...) self.OnClientEvent:Fire(...) end
	else
		pr.InvokeServer = function(self, ...) if not self.OnServerInvoke then return end local ok2, a, b, c = pcall(self.OnServerInvoke, LOCAL, ...) return a, b, c end
	end
end
LOCAL = NOVO_JOGADOR("Lian", 2002)
LOCAL.Parent = Pl
table.insert(PLAYERS, LOCAL)
rawget(Pl, "_props").LocalPlayer = LOCAL
Pl.PlayerAdded:Fire(LOCAL)
TICK(30)
if not LOCAL.Character then LOCAL:LoadCharacter() end
TICK(30)
rawget(RunS, "_props").IsServer = function() return false end
rawget(RunS, "_props").IsClient = function() return true end
local okC, eC = pcall(require, NO(RAIZ_SRC .. "/client/Main.client.lua", SRC.client))
if not okC then ERRO("Main.client", eC) end
local function passar(n)
	for i = 1, n or 30 do RunS.Heartbeat:Fire(0.03) RunS.RenderStepped:Fire(0.03) TICK(1) end
end
passar(40)

-- ===== JSON =====
local function enc(v)
	local t = type(v)
	if t == "nil" then return "null" end
	if t == "boolean" or t == "number" then
		if t == "number" and (v ~= v or v == math.huge or v == -math.huge) then return "0" end
		return tostring(v)
	end
	if t == "string" then
		return '"' .. v:gsub('[%c"\\]', function(c)
			if c == "\n" then return "\\n" end
			if c == '"' then return '\\"' end
			if c == "\\" then return "\\\\" end
			return string.format("\\u%04x", c:byte())
		end) .. '"'
	end
	if t == "table" then
		if #v > 0 or next(v) == nil then
			local p = {}
			for i = 1, #v do p[i] = enc(v[i]) end
			return "[" .. table.concat(p, ",") .. "]"
		end
		local p = {}
		for k, x in pairs(v) do if type(k) == "string" then table.insert(p, enc(k) .. ":" .. enc(x)) end end
		return "{" .. table.concat(p, ",") .. "}"
	end
	return '"' .. tostring(v) .. '"'
end
local function cor(c) return c and type(c) == "table" and c.R and { c.R, c.G, c.B } or nil end
local function u2(u) return u and type(u) == "table" and { u[1] or 0, u[2] or 0, u[3] or 0, u[4] or 0 } or nil end
local function ud(u) return u and type(u) == "table" and { u[1] or u.Scale or 0, u[2] or u.Offset or 0 } or nil end
local function en(x) return x and (type(x) == "table" and x.Name or tostring(x)) or nil end
local function cs(seq) -- ColorSequence
	if type(seq) ~= "table" then return nil end
	local k = seq.Keypoints or seq
	local a, b = k[1], k[#k]
	a = a and (a.Value or a) b = b and (b.Value or b)
	return { cor(a), cor(b) }
end
local function prop(o, k) local p = rawget(o, "_props") return p and p[k] end

local function no(o)
	local c = o.ClassName
	local d = { c = c, n = o.Name }
	if c == "ScreenGui" then
		d.on = prop(o, "Enabled") ~= false
		d.ord = prop(o, "DisplayOrder") or 0
		d.ign = prop(o, "IgnoreGuiInset")
	elseif c == "UIListLayout" then
		d.dir = en(prop(o, "FillDirection")) d.pad = ud(prop(o, "Padding")) d.ha = en(prop(o, "HorizontalAlignment")) d.va = en(prop(o, "VerticalAlignment")) d.sort = en(prop(o, "SortOrder"))
	elseif c == "UIGridLayout" then
		d.cell = u2(prop(o, "CellSize")) d.cpad = u2(prop(o, "CellPadding")) d.max = prop(o, "FillDirectionMaxCells") d.ha = en(prop(o, "HorizontalAlignment")) d.dir = en(prop(o, "FillDirection"))
	elseif c == "UIPadding" then
		d.l = ud(prop(o, "PaddingLeft")) d.r = ud(prop(o, "PaddingRight")) d.t = ud(prop(o, "PaddingTop")) d.b = ud(prop(o, "PaddingBottom"))
	elseif c == "UICorner" then
		d.rad = ud(prop(o, "CornerRadius"))
	elseif c == "UIStroke" then
		d.cor = cor(prop(o, "Color")) d.th = prop(o, "Thickness") d.tr = prop(o, "Transparency") d.mode = en(prop(o, "ApplyStrokeMode"))
	elseif c == "UIGradient" then
		d.cs = cs(prop(o, "Color")) d.rot = prop(o, "Rotation") d.on = prop(o, "Enabled")
	elseif c == "UISizeConstraint" then
		d.maxs = prop(o, "MaxSize") d.mins = prop(o, "MinSize")
	elseif c == "UITextSizeConstraint" then
		d.mx = prop(o, "MaxTextSize")
	elseif c == "UIAspectRatioConstraint" then
		d.ar = prop(o, "AspectRatio")
	elseif c:match("Frame") or c:match("Text") or c:match("Image") or c == "ViewportFrame" then
		d.v = prop(o, "Visible") ~= false
		d.sz = u2(prop(o, "Size")) d.pos = u2(prop(o, "Position")) d.ap = prop(o, "AnchorPoint")
		d.z = prop(o, "ZIndex") d.lo = prop(o, "LayoutOrder")
		d.bg = cor(prop(o, "BackgroundColor3")) d.bgt = prop(o, "BackgroundTransparency")
		d.auto = en(prop(o, "AutomaticSize"))
		local r = prop(o, "Rotation")
		if type(r) == "number" and r ~= 0 then d.gr = r end
		if c:match("Text") then
			d.tx = prop(o, "Text") d.ph = prop(o, "PlaceholderText") d.tc = cor(prop(o, "TextColor3")) d.tt = prop(o, "TextTransparency")
			d.ts = prop(o, "TextSize") d.sc = prop(o, "TextScaled") d.wr = prop(o, "TextWrapped")
			d.xa = en(prop(o, "TextXAlignment")) d.ya = en(prop(o, "TextYAlignment")) d.f = en(prop(o, "Font"))
			d.st = prop(o, "TextStrokeTransparency") d.stc = cor(prop(o, "TextStrokeColor3"))
		end
		if c:match("Image") then d.img = prop(o, "Image") d.ic = cor(prop(o, "ImageColor3")) d.it = prop(o, "ImageTransparency") end
		if c == "ScrollingFrame" then d.cv = u2(prop(o, "CanvasSize")) end
	else
		return nil
	end
	local filhos = {}
	for _, f in ipairs(o:GetChildren()) do
		local x = no(f)
		if x then table.insert(filhos, x) end
	end
	if #filhos > 0 then d.k = filhos end
	return d
end
local function tela(nome)
	passar(20)
	local pg = LOCAL.PlayerGui
	local guis = {}
	for _, g in ipairs(pg:GetChildren()) do
		local x = no(g)
		if x then table.insert(guis, x) end
	end
	print("@@TELA " .. nome)
	print("@@JSON " .. enc(guis))
end

local T = require(SRC.client.UI.Tema)
local function abrir(nome)
	T.fecharTudo()
	passar(10)
	local p = T.paineis[nome]
	if p then p.abrir() else print("sem painel", nome) end
end
local function botaoComTexto(raiz, pedaco)
	for _, d in ipairs(raiz:GetDescendants()) do
		if (d.ClassName == "TextButton") and type(prop(d, "Text")) == "string" and prop(d, "Text"):find(pedaco, 1, true) then return d end
	end
end

-- 1) tela de início
tela("1-inicio")
local pg = LOCAL.PlayerGui
local b = botaoComTexto(pg, "HOW TO PLAY") or botaoComTexto(pg, "COMO JOGAR")
if b then b.Activated:Fire() end
tela("2-como-jogar")
local ent = botaoComTexto(pg, "Got it") or botaoComTexto(pg, "Entendi")
if ent then ent.Activated:Fire() end
local jogar = botaoComTexto(pg, "PLAY") or botaoComTexto(pg, "JOGAR")
if jogar then jogar.Activated:Fire() end
passar(200)
-- no teste o relógio não anda igual ao de verdade: garante que o menu sumiu e o HUD apareceu
for _, g in ipairs(pg:GetChildren()) do
	if g.Name == "TelaInicio" or g.Name == "TransicaoJogo" then g.Enabled = false end
	if g.Name == "Hud" then g.Enabled = true end
end
T.fecharTudo()
tela("3-hud")
for _, nome in ipairs(CENAS_PAINEIS or { "Loja", "Passes", "Inventario", "Mapa", "Diario", "Colecao", "Missoes", "Presentes", "Codigos", "Ranking", "MercadoOvos" }) do
	abrir(nome)
	tela("p-" .. nome)
end
-- janela de comandos de admin
T.fecharTudo()
local Admin = require(SRC.server.Servicos.Admin)
table.insert(require(SRC.shared.Config).ADMINS, LOCAL.UserId)
Admin._executar(LOCAL, "/cmds")
tela("p-AdminAjuda")
-- para outras cenas rodarem depois deste arquivo (ex.: cenas_novidades.lua)
PREVIA = { tela = tela, abrir = abrir, passar = passar, botaoComTexto = botaoComTexto }
