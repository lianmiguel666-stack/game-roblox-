-- DataStore de mentira que guarda de verdade (em memória, convertendo para JSON como o Roblox)
BANCO = {}
local HttpS = game:GetService("HttpService")
local function enc(v)
	local t = type(v)
	if t == "table" then
		local arr = #v > 0
		local parts = {}
		if arr then for _, x in ipairs(v) do table.insert(parts, enc(x)) end return "[" .. table.concat(parts, ",") .. "]" end
		for k, x in pairs(v) do
			if type(k) ~= "string" and type(k) ~= "number" then error("chave inválida no perfil: " .. tostring(k)) end
			table.insert(parts, string.format("%q", tostring(k)) .. ":" .. enc(x))
		end
		return "{" .. table.concat(parts, ",") .. "}"
	elseif t == "string" then return string.format("%q", v)
	elseif t == "number" then if v ~= v or v == math.huge or v == -math.huge then error("número inválido no perfil") end return tostring(v)
	elseif t == "boolean" then return tostring(v)
	elseif t == "nil" then return "null"
	else error("valor que não salva no DataStore: " .. t) end
end
local function copia(v) if type(v) ~= "table" then return v end local r = {} for k, x in pairs(v) do r[k] = copia(x) end return r end
local DS = game:GetService("DataStoreService")
rawget(DS, "_props").GetDataStore = function()
	return {
		GetAsync = function(_, k) return copia(BANCO[k]) end,
		SetAsync = function(_, k, v) enc(v) BANCO[k] = copia(v) end,
		UpdateAsync = function(_, k, f)
			local novo = f(copia(BANCO[k]))
			if novo ~= nil then enc(novo) BANCO[k] = copia(novo) end
			return novo
		end,
	}
end
