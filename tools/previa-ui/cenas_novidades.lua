-- Prévia das novidades (eventos ao vivo e fusão). Rode DEPOIS do cenas_ui.lua, com CENAS_PAINEIS = {}:
--   lr boot.lua mock.lua mock_extra.lua smoke_mock.lua pre_novidades.lua ../previa-ui/cenas_ui.lua ../previa-ui/cenas_novidades.lua fim.lua
local tela, abrir, passar = PREVIA.tela, PREVIA.abrir, PREVIA.passar
local T = require(SRC.client.UI.Tema)
local Admin = require(SRC.server.Servicos.Admin)
local Dados = require(SRC.server.Servicos.Dados)
local Equipe = require(SRC.server.Servicos.Equipe)
T.fecharTudo()
for _, g in ipairs(LOCAL.PlayerGui:GetChildren()) do
	if g.Name == "AdminAjuda" or g.Name == "Notificacoes" then g.Enabled = false end
end
-- sem evento: mostra o próximo
workspace:SetAttribute("EventoForcado", nil)
local Ev = require(SRC.shared.Eventos)
local agoraReal = os.time
os.time = function(t) if t then return agoraReal(t) end return 1765000000 - (1765000000 % 1800) + 1800 - 754 end
require(SRC.client.Estado).mudou.Event:Fire(require(SRC.client.Estado).perfil)
passar(40)
tela("n1-hud-proximo-evento")
-- evento ligado
Admin._executar(LOCAL, "/event coins 8")
passar(40)
tela("n2-hud-evento-2x-coins")
Admin._executar(LOCAL, "/event shiny 8")
passar(40)
tela("n3-hud-evento-shiny")
Admin._executar(LOCAL, "/event off")
os.time = agoraReal
-- fusão: 1 Torradinho na equipe + 2 cópias fora dela
local p = Dados.perfil(LOCAL)
p.moedas = 250000
local alvo = Equipe.adicionar(LOCAL, "Torradinho", 12, false)
local c1 = Equipe.adicionar(LOCAL, "Torradinho", 7, false)
local c2 = Equipe.adicionar(LOCAL, "Torradinho", 9, false)
for _, u in ipairs({ c1, c2 }) do local i = table.find(p.equipe, u) if i then table.remove(p.equipe, i) end end
p.lider = alvo
if not table.find(p.equipe, alvo) then table.insert(p.equipe, 1, alvo) end
Dados.enviarAgora(LOCAL)
passar(10)
abrir("Inventario")
-- no teste o BindableEvent não dispara sozinho: chama na mão
local Estado = require(SRC.client.Estado)
Estado.mudou.Event:Fire(Estado.perfil)
T.paineis.Inventario.aoAbrir.Event:Fire()
tela("n4-monstros-pronto-para-fundir")
local rem = game:GetService("ReplicatedStorage").Remotes
rem.Fundir.OnServerInvoke(LOCAL, alvo)
Dados.enviarAgora(LOCAL)
passar(10)
T.fecharTudo()
passar(5)
abrir("Inventario")
Estado.mudou.Event:Fire(Estado.perfil)
T.paineis.Inventario.aoAbrir.Event:Fire()
tela("n5-monstros-depois-da-fusao")
