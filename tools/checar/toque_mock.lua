-- Faz o evento Touched funcionar de verdade no teste (cada peça guarda seu próprio sinal).
-- Use antes do smoke_srv.lua quando o teste precisar encostar em peças (ex.: teste_missoes.lua).
local INST = getmetatable(Instance.new("Folder"))
local antigo = INST.__index
local toques = setmetatable({}, { __mode = "k" })
INST.__index = function(self, k)
	if k == "Touched" then
		toques[self] = toques[self] or SINAL()
		return toques[self]
	end
	return antigo(self, k)
end
