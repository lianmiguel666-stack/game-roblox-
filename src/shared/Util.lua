-- Util.lua (ReplicatedStorage.Shared.Util) — funções pequenas usadas em todo lugar
local Util = {}

local SUFIXOS = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

-- 1234 -> "1.23K", 5600000 -> "5.6M"
function Util.formatar(n: number): string
	n = tonumber(n) or 0
	if n ~= n then return "0" end
	local neg = n < 0
	n = math.abs(n)
	if n < 1000 then
		local s = tostring(math.floor(n))
		return neg and ("-" .. s) or s
	end
	local i = 1
	while n >= 1000 and i < #SUFIXOS do
		n /= 1000
		i += 1
	end
	local s
	if n >= 100 then
		s = string.format("%d", math.floor(n))
	elseif n >= 10 then
		s = string.format("%.1f", math.floor(n * 10) / 10)
	else
		s = string.format("%.2f", math.floor(n * 100) / 100)
	end
	s = s:gsub("%.?0+$", "")
	return (neg and "-" or "") .. s .. SUFIXOS[i]
end

function Util.tempo(seg: number): string
	seg = math.max(0, math.floor(seg))
	local m = seg // 60
	local s = seg % 60
	if m >= 60 then
		return string.format("%dh%02dm", m // 60, m % 60)
	end
	return string.format("%d:%02d", m, s)
end

function Util.copiar(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = Util.copiar(v) end
	return c
end

-- preenche chaves que faltam em `t` com os valores de `padrao`
function Util.completar(t, padrao)
	for k, v in pairs(padrao) do
		if t[k] == nil then
			t[k] = Util.copiar(v)
		elseif type(v) == "table" and type(t[k]) == "table" then
			Util.completar(t[k], v)
		end
	end
	return t
end

function Util.sortearPeso(lista, rng: Random?)
	local total = 0
	for _, item in ipairs(lista) do total += item.peso end
	local r = (rng and rng:NextNumber() or math.random()) * total
	for _, item in ipairs(lista) do
		r -= item.peso
		if r <= 0 then return item end
	end
	return lista[#lista]
end

return Util
