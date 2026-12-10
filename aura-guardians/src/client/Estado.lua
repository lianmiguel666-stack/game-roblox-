-- Estado.lua: o perfil que veio do servidor + avisos para quem quiser saber quando muda.
local Estado = {}
Estado.perfil = nil
Estado.passes = {}
local ouvintes = {}

function Estado.aoMudar(f)
	table.insert(ouvintes, f)
	if Estado.perfil then task.spawn(f, Estado.perfil) end
end

function Estado.definir(perfil, passesTexto)
	Estado.perfil = perfil
	Estado.passes = {}
	for id in string.gmatch(passesTexto or "", "[^,]+") do
		Estado.passes[id] = true
	end
	for _, f in ipairs(ouvintes) do
		task.spawn(f, perfil)
	end
end

function Estado.tem(passe)
	return Estado.passes[passe] == true
end

return Estado
