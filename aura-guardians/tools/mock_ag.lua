-- ajustes da imitação para o Aura Guardians
local mt = getmetatable(game)
local idx = mt.__index
local orig = game.GetService
mt.__index = function(t, k)
	if k == "GetService" then
		return function(s, n) if n == "Workspace" then return workspace end return orig(s, n) end
	end
	return idx(t, k)
end
local INST = getmetatable(Instance.new("Folder"))
local idxI = INST.__index
INST.__index = function(self, k)
	if k == "SetStateEnabled" then return function() end end
	if k == "Destroying" then return SINAL() end
	return idxI(self, k)
end
