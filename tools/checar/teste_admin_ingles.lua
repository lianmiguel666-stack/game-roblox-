-- Comandos de admin em inglês (/give, /take, /coins...). Rode depois do teste_admin.lua e antes do fim.lua.
local Pl = game:GetService("Players")
local Admin = require(SRC.server.Servicos.Admin)
local Dados = require(SRC.server.Servicos.Dados)
local falhas = 0
local function confere(nome, ok, extra)
	print((ok and "  OK  " or "  FALHOU  ") .. nome .. (extra and ("  " .. tostring(extra)) or ""))
	if not ok then falhas += 1 end
end
local dora
for _, pl in ipairs(Pl:GetPlayers()) do if pl.Name == "Dora666linda" then dora = pl end end
local function moedas(pl) return Dados.perfil(pl).moedas end
local function gemas(pl) return Dados.perfil(pl).gemas end

local m0 = moedas(dora)
Admin._executar(LOCAL, "/give dora 2k coins")
confere("/give dora 2k coins", moedas(dora) - m0 == 2000, moedas(dora) - m0)
m0 = moedas(dora)
Admin._executar(LOCAL, "/giveDora666linda500coins")
confere("/giveDora666linda500coins", moedas(dora) - m0 == 500, moedas(dora) - m0)
local g0 = gemas(dora)
Admin._executar(LOCAL, "/gems dora 30")
confere("/gems dora 30", gemas(dora) - g0 == 30, gemas(dora) - g0)
m0 = moedas(dora)
Admin._executar(LOCAL, "/take dora 100 coins")
confere("/take dora 100 coins", m0 - moedas(dora) == 100, m0 - moedas(dora))
local n0 = 0
for _ in pairs(Dados.perfil(dora).monstros) do n0 += 1 end
Admin._executar(LOCAL, "/give dora monster dragao 5 shiny")
local n1 = 0
for _ in pairs(Dados.perfil(dora).monstros) do n1 += 1 end
confere("/give dora monster dragao 5 shiny", n1 == n0 + 1, n1 - n0)
Admin._executar(LOCAL, "/give dora glider")
confere("/give dora glider", Dados.perfil(dora).asaDelta == true)
Admin._executar(LOCAL, "/give dora pass vip")
confere("/give dora pass vip", Dados.perfil(dora).passesPresente.VIP == true)
Admin._executar(LOCAL, "/takepass dora all")
confere("/takepass dora all", Dados.perfil(dora).passesPresente.VIP == nil)
confere("/help é a janela", Admin.entender("/help") == "help")
print("teste_admin_ingles falhas:", falhas)
