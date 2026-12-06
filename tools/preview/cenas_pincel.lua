-- Prévia do Pincel (troca da picareta) e de blocos pintados no Prado
-- Uso: python3 tools/preview/cena.py tools/preview/cenas_pincel.lua /tmp/pincel.json
--      node tools/preview/render.js /tmp/pincel.json /tmp/previa-pincel 2
local Mapa = require(SRC.server.Servicos.Mapa)
local Blocos = require(SRC.server.Servicos.Blocos)
local Config = require(SRC.shared.Config)

CENAS = {}
table.insert(CENAS, { nome = "pincel", titulo = "Pincel (no lugar da Picareta)", sub = "Cabo de madeira, anel de metal e a ponta com a cor escolhida", grupo = "pincel",
	camera = { largura = 700, altura = 560, yaw = 200, alt = 15 },
	montar = function(pai)
		for i, op in ipairs({ 1, 4, 6, 8 }) do
			local t = Blocos.criarPincel()
			t.Tinta.Color = Config.CORES_PINCEL[op].cor
			local dx = (i - 2.5) * 2.2
			for _, p in ipairs(t:GetChildren()) do
				if p:IsA("BasePart") then p.CFrame = CFrame.new(dx, 0, 0) * p.CFrame end
			end
			t.Parent = pai
		end
	end })
table.insert(CENAS, { nome = "prado-pintado", titulo = "Blocos pintados no Prado", sub = "Arco-íris e um coração pintados com o pincel; a borracha volta a cor original", grupo = "pintado", chao = "agua", ceu = "dia", contorno = false,
	camera = { largura = 1600, altura = 1000, yaw = 30, alt = 40, dist = 230 },
	montar = function(pai, cena)
		Mapa._previa(pai, { "Prado" })
		-- acha um pedaço livre perto do centro e pinta
		local cx, cz = 150, 120
		local cores = Config.CORES_PINCEL
		local B = Blocos.LARGURA
		for faixa = 0, 6 do
			for k = -8, 8 do
				Blocos.pintarEm(Vector3.new(cx + k * B, 0, cz + faixa * B), cores[faixa + 1].cor)
			end
		end
		local coracao = { "01100110", "11111111", "11111111", "01111110", "00111100", "00011000" }
		for l, linha in ipairs(coracao) do
			for c = 1, #linha do
				if linha:sub(c, c) == "1" then
					Blocos.pintarEm(Vector3.new(cx + (c - 4) * B, 0, cz - (l + 1) * B), cores[8].cor)
				end
			end
		end
		cena.camera.alvo = { cx, 10, cz }
	end })
