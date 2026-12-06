local RunS = game:GetService("RunService")
rawget(RunS, "_props").IsServer = function() return true end
rawget(RunS, "_props").IsClient = function() return false end
-- ServerScriptService.Server.Main
local ok, e = pcall(require, NO(RAIZ_SRC .. "/server/Main.server.lua", SRC.server))
if not ok then ERRO("Main.server", e) end
TICK(200)
print("MapaPronto:", workspace:GetAttribute("MapaPronto"), workspace:GetAttribute("CarregandoProgresso"))
local Pl = game:GetService("Players")
local p = NOVO_JOGADOR("Teste", 1001)
p.Parent = Pl
table.insert(PLAYERS, p)
Pl.PlayerAdded:Fire(p)
TICK(50)
if not p.Character then p:LoadCharacter() end
TICK(100)
-- chama as RemoteFunctions e RemoteEvents com argumentos vazios/simples (só para ver se algo explode feio)
local rem = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
print("remotes:", rem and #rem:GetChildren())
for _, r in ipairs(rem and rem:GetChildren() or {}) do
	if r.ClassName == "RemoteFunction" and r.OnServerInvoke then
		local okI, eI = pcall(r.OnServerInvoke, p)
		if not okI then ERRO("Invoke vazio " .. r.Name, eI) end
	end
end
for _, r in ipairs(rem and rem:GetChildren() or {}) do
	if r.ClassName == "RemoteEvent" then r.OnServerEvent:Fire(p) end
end
TICK(50)
Pl.PlayerRemoving:Fire(p)
TICK(20)

-- ===== CLIENTE no mesmo mundo =====
for _, r in ipairs(rem:GetChildren()) do
	local pr = rawget(r, "_props")
	if r.ClassName == "RemoteEvent" then
		pr.FireServer = function(self, ...) self.OnServerEvent:Fire(LOCAL, ...) end
		pr.FireClient = function(self, pl, ...) if pl == LOCAL then self.OnClientEvent:Fire(...) end end
		pr.FireAllClients = function(self, ...) self.OnClientEvent:Fire(...) end
	else
		pr.InvokeServer = function(self, ...) if not self.OnServerInvoke then ERRO("sem OnServerInvoke", self.Name) return end local ok, a, b, c = pcall(self.OnServerInvoke, LOCAL, ...) if not ok then ERRO("Invoke " .. self.Name, a) end return a, b, c end
	end
end
LOCAL = NOVO_JOGADOR("Cliente", 2002)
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
for i = 1, 60 do RunS.Heartbeat:Fire(0.03) RunS.RenderStepped:Fire(0.03) TICK(1) end
-- aperta todos os botões da tela (Activated) uma vez
local pg = LOCAL.PlayerGui
local n = 0
for _, d in ipairs(pg:GetDescendants()) do
	if d.ClassName == "TextButton" or d.ClassName == "ImageButton" then
		n += 1
		d.Activated:Fire()
		d.MouseButton1Click:Fire()
		TICK(3)
		for i = 1, 3 do RunS.Heartbeat:Fire(0.03) RunS.RenderStepped:Fire(0.03) TICK(1) end
	end
end
print("botoes apertados:", n, "guis:", #pg:GetChildren())
for _, g in ipairs(pg:GetChildren()) do print("  gui", g.Name) end
