-- Formulas.lua (ReplicatedStorage.Shared.Formulas)
-- Contas do jogo, usadas igual no servidor e no cliente.
local Config = require(script.Parent.Config)

local F = {}

F.RARIDADE = {}
for i, r in ipairs(Config.RARIDADES) do
	r.ordem = i
	F.RARIDADE[r.id] = r
end

function F.poder(stats)
	return math.floor((stats.Forca or 0) + (stats.Defesa or 0) + (stats.Agilidade or 0) + (stats.Espirito or 0))
end

function F.vidaMax(stats)
	return math.floor(100 + (stats.Defesa or 0) * 1.5)
end

function F.velocidade(stats)
	return 16 + math.min((stats.Agilidade or 0) * 0.02, 24)
end

-- multiplicador das recargas (1 = normal, 0.55 = 45% mais rápido)
function F.recarga(stats)
	return 1 - math.min((stats.Espirito or 0) * 0.0005, 0.45)
end

function F.energiaMult(stats)
	return 1 + math.min((stats.Espirito or 0) * 0.002, 2)
end

function F.danoMult(stats, def, radiante)
	local r = def and F.RARIDADE[def.raridade]
	local m = (1 + (stats.Forca or 0) * 0.01) * (r and r.dano or 1)
	if radiante then m *= Config.RADIANTE_DANO end
	return m
end

function F.custoRenascer(renasc)
	return Config.RENASCER_BASE * (renasc + 1) ^ 2
end

function F.multRenascer(renasc)
	return 1 + renasc * Config.RENASCER_BONUS
end

-- 1234567 -> "1.23M"
function F.curto(n)
	n = tonumber(n) or 0
	local neg = n < 0
	n = math.abs(n)
	local s
	if n >= 1e12 then s = string.format("%.2fT", n / 1e12)
	elseif n >= 1e9 then s = string.format("%.2fB", n / 1e9)
	elseif n >= 1e6 then s = string.format("%.2fM", n / 1e6)
	elseif n >= 1e4 then s = string.format("%.1fK", n / 1e3)
	else s = tostring(math.floor(n)) end
	s = s:gsub("%.00([KMBT])", "%1"):gsub("%.0([KMBT])", "%1")
	return (neg and "-" or "") .. s
end

return F
