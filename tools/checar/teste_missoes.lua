-- Teste das missões, segredos, desafios, Zona dos Ovos e rede do Céu.
-- Uso: ... smoke_mock.lua tools/checar/toque_mock.lua smoke_srv.lua tools/checar/teste_missoes.lua fim.lua
local RS = game:GetService("ReplicatedStorage")
local CS = game:GetService("CollectionService")
local PPS = game:GetService("ProximityPromptService")
local RunS = game:GetService("RunService")
local Dados = require(SRC.server.Servicos.Dados)
local E = require(SRC.server.Servicos.Estruturas)
local MD = require(SRC.shared.Missoes)
local function rodar(n) for _ = 1, n do RunS.Heartbeat:Fire(0.05) RunS.RenderStepped:Fire(0.05) TICK(1) end end
local p = Dados.perfil(LOCAL)
local char = LOCAL.Character
local hrp = char.HumanoidRootPart
local estado
RS.Remotes.MissoesEstado.OnClientEvent:Connect(function(e) estado = e end)
local feitas = {}
RS.Remotes.MissaoFeita.OnClientEvent:Connect(function(tipo, texto, m, g) table.insert(feitas, tipo .. ":" .. texto .. " +" .. m .. "/" .. g) end)
RS.Remotes.MissoesPedir:InvokeServer()
rodar(40)
print("jornada passo:", estado and estado.jornada.passo, estado and estado.jornada.texto, "alvo:", estado and estado.jornada.alvo)
print("diarias:", estado and #estado.diarias, "conquistas:", estado and #estado.conquistas, "segredos total:", estado and estado.totalSegredos)
-- 1) clica 30x (stats)
p.stats.cliques += 30
rodar(40)
print("depois dos cliques passo:", estado.jornada.passo, estado.jornada.texto)
-- 2) segredo
local seg = CS:GetTagged("Segredo")[1]
local gemasAntes = p.gemas
seg.Touched:Fire(hrp)
rodar(10)
seg.Touched:Fire(hrp)
rodar(10)
print("segredo achado:", p.missoes.segredos[seg:GetAttribute("Id")], "gemas +", p.gemas - gemasAntes, "cont", p.missoes.cont.segredos)
-- 3) desafio
local fim = CS:GetTagged("FimObby")[1]
fim.Touched:Fire(hrp)
rodar(10)
print("desafios:", p.missoes.cont.desafios, fim:GetAttribute("Ilha"))
-- 4) mercado + chocadeira
p.moedas = 100000
local okC = RS.Remotes.ComprarOvoGuardar:InvokeServer("Prado", 3)
print("comprou:", okC, "guardados", p.ovosGuardados.Prado, "stats.ovos", p.stats.ovos)
local abriu
RS.Remotes.AbrirNinho.OnClientEvent:Connect(function(s) abriu = s end)
local pp
for _, d in ipairs(workspace:GetDescendants()) do if d.ClassName == "ProximityPrompt" and d:GetAttribute("Acao") == "Chocadeira" and d:GetAttribute("Slot") == 2 then pp = d end end
PPS.PromptTriggered:Fire(pp, LOCAL)
rodar(5)
print("abriu ninho:", abriu)
print("colocou:", RS.Remotes.ColocarNoNinho:InvokeServer(2, "Prado"), p.ninhos.n2 and p.ninhos.n2.area)
p.ninhos.n2.fim = os.time() - 1
local nasceu
RS.Remotes.OvoNasceu.OnClientEvent:Connect(function(r) nasceu = r end)
rodar(10)
local t0 = os.clock() while os.clock() - t0 < 0.5 do end -- o Interacoes ignora 2 toques em 0,4 s
PPS.PromptTriggered:Fire(pp, LOCAL)
rodar(20)
print("nasceu:", nasceu and nasceu.nome, nasceu and nasceu.raridade, "ninho vazio:", p.ninhos.n2 == nil, "chocados:", p.missoes.cont.chocados)
-- 5) rede do Céu
local ceu = require(SRC.shared.Ilhas).porId.Ceu
hrp.CFrame = CFrame.new(ceu.centro + Vector3.new(0, 5, 20))
rodar(10)
hrp.CFrame = CFrame.new(ceu.centro + Vector3.new(250, -150, 0))
rodar(10)
print("rede do Céu: y depois =", math.floor(hrp.CFrame.Position.Y), "(Céu =", ceu.centro.Y, ")")
rodar(40)
print("passo final:", estado.jornada.passo, "feitas:", #feitas)
for _, f in ipairs(feitas) do print("  ", f) end
-- 6) cartão do destino na tela
local cartao = LOCAL.PlayerGui:FindFirstChild("Missoes") and LOCAL.PlayerGui.Missoes:FindFirstChild("CartaoDestino")
local T = require(SRC.client.UI.Tema)
T.fecharTudo()
for nome, pn in pairs(T.paineis) do if pn.aberto then pn.fechar(true) end end
rodar(10)
print("cartao visivel:", cartao and cartao.Visible, "texto:", cartao and cartao:FindFirstChildWhichIsA("TextLabel") and cartao:GetChildren()[3].Text)
