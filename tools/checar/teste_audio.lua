-- teste_audio.lua — dispara eventos de batalha/poderes/pincel e confere se o áudio reage sem erro
local RunS = game:GetService("RunService")
local rem = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
local SS = game:GetService("SoundService")
local pasta = SS:FindFirstChild("SonsDoJogo")
local function passo(n) for _ = 1, n or 20 do RunS.Heartbeat:Fire(0.05) RunS.RenderStepped:Fire(0.05) TICK(1) end end
local function nomes()
	local t = {}
	for _, s in ipairs(pasta and pasta:GetChildren() or {}) do if s.Name ~= "Molde" then t[#t + 1] = s.Name end end
	return table.concat(t, ",")
end
print("grupos:", SS:FindFirstChild("Musica") ~= nil, SS:FindFirstChild("Efeitos") ~= nil, "pasta:", pasta ~= nil)
local ev = rem.BatalhaEvento
ev.OnClientEvent:Fire("inicio", { tipo = "Chefe", origem = CFrame.new(), A = { monstros = {}, ativo = 1, nome = "A" }, B = { monstros = {}, ativo = 1, nome = "B" } }, "A")
LOCAL:SetAttribute("EmBatalha", true)
passo(5)
ev.OnClientEvent:Fire("golpe", { tipo = "clique", lado = "A", vida = 10, dano = 1, vantagem = 1 })
ev.OnClientEvent:Fire("golpe", { tipo = "normal", lado = "B", vida = 10, dano = 1, vantagem = 1 })
ev.OnClientEvent:Fire("golpe", { tipo = "especial", lado = "A", vida = 10, dano = 1, vantagem = 1 })
ev.OnClientEvent:Fire("desmaio", { lado = "B", indice = 1 })
ev.OnClientEvent:Fire("fim", { vencedor = "A", recompensas = {} })
passo(30)
print("sons batalha:", nomes())
LOCAL:SetAttribute("EmBatalha", false)
for _, id in ipairs({ "Voo", "Gelo", "Jato", "Mola", "Sombra", "Pulo", "Lanterna", "Nado", "QuebraTudo" }) do
	LOCAL:SetAttribute("Poder_" .. id, 123)
end
rem.BlocoQuebrado.OnClientEvent:Fire(LOCAL.Character and LOCAL.Character.HumanoidRootPart.Position or Vector3.new(), Color3.new())
rem.BlocoPintado.OnClientEvent:Fire(Vector3.new(), Color3.new(), LOCAL.UserId)
rem.CapturaResultado.OnClientEvent:Fire({ sucesso = true })
rem.IlhaNova.OnClientEvent:Fire("Praia", 5)
rem.Lancar.OnClientEvent:Fire(Vector3.new(), "Ceu")
LOCAL:SetAttribute("IlhaAtual", "Mar")
passo(40)
print("sons depois:", nomes())
-- painel de som
local pg = LOCAL.PlayerGui
local b
for _, d in ipairs(pg:GetDescendants()) do if d.Name == "BotaoSom" then b = d end end
print("botao som:", b ~= nil)
