-- Prévia dos modelos caprichados: barraca do ovo, ovos, baús e casas
-- Uso: python3 tools/preview/cena.py tools/preview/cenas_modelos.lua /tmp/mod.json
--      node tools/preview/render.js /tmp/mod.json /tmp/previa-modelos 3 640 520
local Cap = require(SRC.shared.Caprichados)
local rgb = Color3.fromRGB

CENAS = {}
local function cena(nome, titulo, sub, grupo, cam, f)
	table.insert(CENAS, { nome = nome, titulo = titulo, sub = sub, grupo = grupo, camera = cam, montar = f })
end

local ILHAS = { { "Prado", rgb(120, 210, 90) }, { "Praia", rgb(80, 200, 255) }, { "Vulcão", rgb(255, 110, 60) }, { "Doce", rgb(255, 140, 200) }, { "Gelo", rgb(170, 225, 255) }, { "Lua", rgb(200, 190, 255) } }

cena("barraca-ovo", "Barraca do Ovo (ilha Prado)", "pedestal com ninho, ovo em camadas, toldo listrado e ovinhos de raridade", "ovos",
	{ largura = 960, altura = 720, yaw = 32, alt = 18 }, function(mundo)
		Cap.barracaOvo(mundo, CFrame.new(), ILHAS[1][2], { corToldo = ILHAS[1][2] })
	end)
cena("barraca-ovo-doce", "Barraca do Ovo (ilha Doce)", "a cor do toldo e do ovo muda em cada ilha", "ovos",
	{ largura = 960, altura = 720, yaw = -30, alt = 14 }, function(mundo)
		Cap.barracaOvo(mundo, CFrame.new(), ILHAS[4][2], { corToldo = ILHAS[4][2] })
	end)
cena("ovos-ilhas", "Ovos de cada ilha", "Prado · Praia · Vulcão · Doce · Gelo · Lua", "ovos",
	{ largura = 960, altura = 520, yaw = 12, alt = 10 }, function(mundo)
		for i, il in ipairs(ILHAS) do
			Cap.ovo(mundo, CFrame.new((i - 3.5) * 7, 0, 0), il[2], { altura = 6.6 })
		end
	end)

cena("baus", "Baús", "normal fechado · dourado fechado · aberto com tesouro", "baus",
	{ largura = 960, altura = 520, yaw = 28, alt = 18 }, function(mundo)
		Cap.bau(mundo, CFrame.new(-6.5, 0, 0) * CFrame.Angles(0, 0.25, 0), {})
		Cap.bau(mundo, CFrame.new(0, 0, 0) * CFrame.Angles(0, 0.1, 0), { dourado = true })
		Cap.bau(mundo, CFrame.new(6.5, 0, 0) * CFrame.Angles(0, -0.2, 0), { aberto = true })
	end)
cena("bau-perto", "Baú do Tesouro (de perto)", "tábuas, cantoneiras, rebites, tampa arredondada e cadeado", "baus",
	{ largura = 640, altura = 520, yaw = 30, alt = 20 }, function(mundo)
		Cap.bau(mundo, CFrame.new(), {})
	end)
cena("bau-dourado-perto", "Baú Dourado (de perto)", "gema azul na tampa e coroinha", "baus",
	{ largura = 640, altura = 520, yaw = -30, alt = 20 }, function(mundo)
		Cap.bau(mundo, CFrame.new(), { dourado = true })
	end)

for i, tipo in ipairs({ "chale", "sobrado", "cabana" }) do
	local nomes = { chale = "Chalé", sobrado = "Sobrado", cabana = "Cabana de troncos" }
	local subs = { chale = "vigas aparentes, venezianas, cerquinha, caixa de correio", sobrado = "2 andares com sacada, vasos na porta",
		cabana = "troncos, varanda com banco, barril e lenha" }
	cena("casa-" .. tipo, nomes[tipo], subs[tipo], "casas", { largura = 760, altura = 600, yaw = 34, alt = 16 }, function(mundo)
		Cap.casa(mundo, CFrame.new(), Random.new(10 + i), nil, { tipo = tipo })
	end)
end
cena("vila", "Vila do Prado", "as casas são sorteadas entre os 3 tipos", "casas", { largura = 1100, altura = 600, yaw = 20, alt = 22 }, function(mundo)
	local rng = Random.new(7)
	for k = 1, 6 do
		local a = math.rad(146 + k * 19)
		local p = Vector3.new(math.cos(a) * 75, 0, math.sin(a) * 75)
		Cap.casa(mundo, CFrame.lookAt(p, Vector3.new(0, 0, 0)), rng)
	end
end)
