-- Main.client.lua — carrega toda a parte do jogador (interface e controles)
local raiz = script.Parent

local ordem = {
	raiz.Estado,
	raiz.UI.Tema, raiz.UI.Notificacoes, raiz.UI.Hud, raiz.UI.Inventario, raiz.UI.Lojas, raiz.UI.Ovos,
	raiz.UI.Captura, raiz.UI.Batalha, raiz.UI.Troca, raiz.UI.Extras, raiz.UI.Roda, raiz.UI.Eventos, raiz.UI.AdminAjuda, raiz.UI.Missoes, raiz.UI.ZonaOvos, raiz.UI.TelaInicio,
	raiz.Controladores.Ambiente, raiz.Controladores.Pets, raiz.Controladores.Poderes, raiz.Controladores.Movimento,
	raiz.Controladores.Transporte, raiz.Controladores.Efeitos, raiz.Controladores.Mundo, raiz.Controladores.Aventura, raiz.Controladores.Pincel, raiz.Controladores.AnimarMapa, raiz.Controladores.Atracoes,
	raiz.Controladores.Audio,
}

for _, modulo in ipairs(ordem) do
	local ok, err = pcall(require, modulo)
	if not ok then warn("[Cliente] erro em " .. modulo:GetFullName() .. ": " .. tostring(err)) end
end
