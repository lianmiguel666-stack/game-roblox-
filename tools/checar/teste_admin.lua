-- Teste dos comandos de admin, itens de admin e do botão TREINAR sumindo com os menus.
-- Rode antes do fim.lua (veja o LEIAME).
local Pl = game:GetService("Players")
local Config = require(SRC.shared.Config)
local Admin = require(SRC.server.Servicos.Admin)
local Dados = require(SRC.server.Servicos.Dados)
local falhas = 0
local function confere(nome, ok, extra)
	print((ok and "  OK  " or "  FALHOU  ") .. nome .. (extra and ("  " .. tostring(extra)) or ""))
	if not ok then falhas += 1 end
end

table.insert(Config.ADMINS, LOCAL.UserId)
local dora = NOVO_JOGADOR("Dora666linda", 3003)
dora.Parent = Pl
table.insert(PLAYERS, dora)
Pl.PlayerAdded:Fire(dora)
TICK(30)
if not dora.Character then dora:LoadCharacter() end
TICK(30)
local kicks = {}
rawget(dora, "_props").Kick = function(_, m) table.insert(kicks, m) end

-- no teste o tween termina na hora (para a mão gigante chegar e o botão descer)
do
	local TS = game:GetService("TweenService")
	local criar = rawget(TS, "_props").Create
	rawget(TS, "_props").Create = function(self, o, info, p)
		local tw = criar(self, o, info, p)
		local tocar = tw.Play
		tw.Play = function(...) tocar(...) task.defer(function() tw.Completed:Fire(Enum.PlaybackState.Completed) end) end
		return tw
	end
end

-- entender o que foi escrito
local cmd, args = Admin.entender("/darDora666linda100000moedas")
confere("grudado: comando", cmd == "dar", cmd)
local o = Admin._organizar(args)
confere("grudado: separa nome/qtd/tipo", o[1] == "Dora666linda" and o[2] == "moedas" and o[3] == "100000", table.concat(o, "|"))
o = Admin._organizar({ "dora1000moedas" })
confere("grudado com nome parcial", o[1] == "dora" and o[3] == "1000", table.concat(o, "|"))
o = Admin._organizar({ "100k", "moedas", "dora" })
confere("ordem trocada", o[1] == "dora" and o[3] == "100k", table.concat(o, "|"))
o = Admin._organizar({ "50", "gemas" })
confere("sem jogador = eu", o[1] == "eu" and o[2] == "gemas", table.concat(o, "|"))
o = Admin._organizar({ "Dora", "monstro", "dragão", "10", "brilhante" })
confere("monstro", o[1] == "Dora" and o[2] == "monstro" and o[3] == "dragão" and o[4] == "10", table.concat(o, "|"))
o = Admin._organizar({ "dora", "tapa" })
confere("item tapa", o[1] == "dora" and o[2] == "item" and o[3] == "tapa", table.concat(o, "|"))

-- dar de verdade
local function moedas(pl) return Dados.perfil(pl).moedas end
local m0 = moedas(dora)
Admin._executar(LOCAL, "/darDora666linda100000moedas")
TICK(2)
confere("/darDora666linda100000moedas", moedas(dora) - m0 == 100000, moedas(dora) - m0)
m0 = moedas(dora)
Admin._executar(LOCAL, "/dar dora 2k moedas")
confere("/dar dora 2k moedas", moedas(dora) - m0 == 2000, moedas(dora) - m0)
m0 = moedas(dora)
Admin._executar(LOCAL, "/moedas dora 100.000")
confere("/moedas dora 100.000", moedas(dora) - m0 == 100000, moedas(dora) - m0)
local g0 = Dados.perfil(LOCAL).gemas
Admin._executar(LOCAL, "/dar 50 gemas")
confere("/dar 50 gemas (para mim)", Dados.perfil(LOCAL).gemas - g0 == 50)
m0 = moedas(dora)
Admin._executar(LOCAL, "/tirar dora 500 moedas")
confere("/tirar dora 500 moedas", m0 - moedas(dora) == 500, m0 - moedas(dora))

-- não admin não consegue
local m1 = moedas(LOCAL)
Admin._executar(dora, "/dar eu 999 moedas")
confere("jogador comum não usa comando", moedas(LOCAL) == m1 and Dados.perfil(dora).moedas == m0 - 500)

-- itens
Admin._executar(LOCAL, "/itens")
local bp = LOCAL:FindFirstChildOfClass("Backpack")
confere("/itens dá os 3 itens", bp:FindFirstChild("Tapa Kick") and bp:FindFirstChild("Tapa Voador") and bp:FindFirstChild("Varinha de Gelo"))
Admin._executar(LOCAL, "/dar dora tapa")
TICK(2)
confere("/dar dora tapa", dora.Backpack:FindFirstChild("Tapa Kick") ~= nil)
-- Dora usa o tapa em mim: admin é protegido
local ItensAdmin = require(SRC.server.Servicos.ItensAdmin)
confere("admin protegido", ItensAdmin.aplicar("tapa", dora, LOCAL) == false)
-- eu uso a varinha na Dora (perto e na frente)
LOCAL.Character.HumanoidRootPart.CFrame = CFrame.new(0, 5, 0)
dora.Character.HumanoidRootPart.CFrame = CFrame.new(0, 5, -5)
dora.Character.HumanoidRootPart.Anchored = false
local vara = bp:FindFirstChild("Varinha de Gelo")
vara.Parent = LOCAL.Character
ItensAdmin._usar(vara)
confere("varinha congela", dora.Character.HumanoidRootPart.Anchored == true)
-- tapa kick pela mão gigante
Admin._executar(LOCAL, "/tapa dora")
for _ = 1, 40 do TICK(1) end
local t0 = os.clock() while os.clock() - t0 < 1.6 do TICK(1) end
confere("/tapa dora expulsa", #kicks >= 1, kicks[1])

local okCli, eCli = pcall(function()
-- cliente: botão TREINAR some com o menu e volta
local Hud = require(SRC.client.UI.Hud)
local T = require(SRC.client.UI.Tema)
for _ = 1, 10 do TICK(1) end
-- a imitação do BindableEvent não repassa o Fire (cada .Event é um sinal novo),
-- então aqui o teste faz o papel do T.aoPainel -> Hud.esconder("painel", ...)
T.fecharTudo()
for _ = 1, 5 do TICK(1) end
Hud.esconder("painel", false)
T.paineis.Loja.abrir()
for _ = 1, 10 do TICK(1) end
Hud.esconder("painel", T.algumPainelAberto())
confere("menu aberto esconde TREINAR", Hud.botaoEscondido == true)
T.paineis.Loja.fechar()
for _ = 1, 10 do TICK(1) end
Hud.esconder("painel", T.algumPainelAberto())
for _ = 1, 5 do TICK(1) end
confere("menu fechado mostra TREINAR", Hud.botaoEscondido == false and Hud.base.Visible == true)
-- janela /cmds
Admin._executar(LOCAL, "/cmds")
for _ = 1, 5 do TICK(1) end
confere("/cmds abre a janela", T.paineis.AdminAjuda.aberto == true)
end)
if not okCli then confere("parte do cliente rodou", false, eCli) end
print("teste_admin falhas:", falhas)
