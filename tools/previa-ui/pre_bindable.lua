-- Faz o BindableEvent funcionar de verdade nas prévias (Event guardado e :Fire chamando quem ouviu).
-- Rode antes do cenas_ui.lua.
local INST = getmetatable(Instance.new("Folder"))
local velho = INST.__index
local guardados = setmetatable({}, { __mode = "k" })
INST.__index = function(self, k)
	if k == "Event" and rawget(self, "ClassName") == nil and self.ClassName == "BindableEvent" then
		guardados[self] = guardados[self] or SINAL()
		return guardados[self]
	end
	if k == "Fire" and self.ClassName == "BindableEvent" then
		return function(s, ...)
			guardados[s] = guardados[s] or SINAL()
			guardados[s]:Fire(...)
		end
	end
	return velho(self, k)
end
