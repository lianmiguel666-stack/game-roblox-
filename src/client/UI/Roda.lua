-- Roda.lua — tela da RODA DA SORTE (botão 🎡 na coluna da direita)
-- 1 giro grátis a cada Config.RODA.HORAS_GRATIS horas; giro extra custa gemas.
-- O servidor (Servicos/Roda.lua) sorteia; aqui a roda só gira até o prêmio sorteado.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Net = require(Shared.Net)
local T = require(script.Parent.Tema)
local N = require(script.Parent.Notificacoes)
local Hud = require(script.Parent.Hud)
local Extras = require(script.Parent.Extras)
local Estado = require(script.Parent.Parent.Estado)

local CFG = Config.RODA
local Roda = {}
local gui = Hud.gui
local PREMIOS = CFG.PREMIOS
local FATIA = 360 / #PREMIOS

local painel = T.painel(gui, "🎡 Lucky Wheel", UDim2.fromScale(0.62, 0.7), T.cores.roxo)
T.paineis.Roda = painel
Roda.painel = painel

---------------------------------------------------------------------
-- RODA (lado esquerdo)
---------------------------------------------------------------------
local areaRoda = T.novo("Frame", { Size = UDim2.fromScale(0.5, 1), BackgroundTransparency = 1, ZIndex = 22, Parent = painel.conteudo })
local caixa = T.novo("Frame", { Size = UDim2.fromScale(0.92, 0.92), Position = UDim2.fromScale(0.5, 0.54), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 22, Parent = areaRoda })
local asp = Instance.new("UIAspectRatioConstraint")
asp.AspectRatio = 1
asp.Parent = caixa
-- aro de fora (com luzinhas)
local aro = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.cores.amarelo, ZIndex = 22, Parent = caixa })
T.canto(aro, 999)
T.borda(aro, T.cores.escuro, 4)
local luzes = {}
for i = 1, 16 do
	local a = math.rad((i - 1) * 360 / 16)
	local l = T.novo("Frame", { Size = UDim2.fromScale(0.05, 0.05), Position = UDim2.fromScale(0.5 + math.sin(a) * 0.47, 0.5 - math.cos(a) * 0.47), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = T.cores.branco, ZIndex = 25, Parent = caixa })
	T.canto(l, 999)
	luzes[i] = l
end
-- a roda que gira
local roda = T.novo("Frame", { Size = UDim2.fromScale(0.88, 0.88), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = T.cores.fundo, ZIndex = 23, Parent = caixa })
T.canto(roda, 999)
for i, pr in ipairs(PREMIOS) do
	local ang = (i - 1) * FATIA
	-- "pétala" colorida do centro até a beira. O Roblox gira cada peça em volta do PRÓPRIO meio,
	-- então a pétala fica dentro de um quadro do tamanho da roda, e é o quadro que gira.
	local giro = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Rotation = ang, ZIndex = 23, Parent = roda })
	local petala = T.novo("Frame", { Size = UDim2.fromScale(0.36, 0.5), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = pr.cor, ZIndex = 23, Parent = giro })
	T.canto(petala, 14)
	T.gradiente(petala, Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170), 90)
	local icone = T.novo("TextLabel", { Size = UDim2.fromScale(0.9, 0.3), Position = UDim2.fromScale(0.05, 0.06), Text = pr.icone, ZIndex = 24, Parent = petala })
	local nome = T.novo("TextLabel", { Size = UDim2.fromScale(1.1, 0.16), Position = UDim2.fromScale(-0.05, 0.36), Text = pr.nome, ZIndex = 24, Parent = petala })
	T.limiteTexto(nome, 16)
	_ = icone
end
local miolo = T.novo("TextLabel", { Size = UDim2.fromScale(0.26, 0.26), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0, BackgroundColor3 = T.cores.amarelo, Text = "🎡", ZIndex = 26, Parent = roda })
T.canto(miolo, 999)
T.borda(miolo, T.cores.escuro, 3)
-- ponteiro em cima
local ponteiro = T.novo("TextLabel", { Size = UDim2.fromScale(0.16, 0.16), Position = UDim2.fromScale(0.5, -0.04), AnchorPoint = Vector2.new(0.5, 0), Text = "🔻", ZIndex = 27, Parent = caixa })
_ = ponteiro

---------------------------------------------------------------------
-- LADO DIREITO: botões, tempo e lista de prêmios
---------------------------------------------------------------------
local direita = T.novo("Frame", { Size = UDim2.new(0.5, -10, 1, 0), Position = UDim2.new(0.5, 10, 0, 0), BackgroundTransparency = 1, ZIndex = 22, Parent = painel.conteudo })
local titulo = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 34), Text = "Spin to win prizes!", TextColor3 = T.cores.amarelo, ZIndex = 23, Parent = direita })
local sub = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 36), Text = ("1 FREE spin every %d hours"):format(CFG.HORAS_GRATIS), ZIndex = 23, Parent = direita })
T.limiteTexto(sub, 18)
_ = titulo

local girando = false
local function girar(pago) end -- definida abaixo

local bGratis = T.botao({ Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 66), Text = "🎁 FREE SPIN", ZIndex = 23, Parent = direita }, T.cores.verde, function() girar(false) end)
local bPago = T.botao({ Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 130), Text = ("🎡 SPIN  ·  %d 💎"):format(CFG.PRECO_GEMAS), ZIndex = 23, Parent = direita }, T.cores.roxo, function() girar(true) end)
T.brilho(bGratis, 2)

local listaF = T.novo("Frame", { Size = UDim2.new(1, 0, 1, -190), Position = UDim2.fromOffset(0, 188), BackgroundColor3 = T.cores.fundo2, ZIndex = 23, Parent = direita })
T.canto(listaF, 12)
local grade = T.grade(listaF, UDim2.new(0.5, -6, 0, 30), UDim2.fromOffset(6, 4))
local total = 0
for _, pr in ipairs(PREMIOS) do total += pr.peso end
for i, pr in ipairs(PREMIOS) do
	local item = T.novo("TextLabel", { Text = ("%s %s  %d%%"):format(pr.icone, pr.nome, math.max(1, math.floor(pr.peso / total * 100 + 0.5))), TextColor3 = pr.cor, LayoutOrder = i, ZIndex = 24, Parent = grade })
	T.limiteTexto(item, 16)
end

---------------------------------------------------------------------
-- TEMPO DO GIRO GRÁTIS + SELINHO "!" NO BOTÃO
---------------------------------------------------------------------
local function faltaGratis()
	local p = Estado.perfil
	local ultimo = p and p.roda and p.roda.gratis or 0
	return math.max(0, ultimo + CFG.HORAS_GRATIS * 3600 - Estado.agora())
end

local function atualizar()
	local falta = faltaGratis()
	if falta <= 0 then
		bGratis.Text = "🎁 FREE SPIN!"
		bGratis.BackgroundColor3 = T.cores.verde
	else
		bGratis.Text = "⏳ Free in " .. Util.tempo(falta)
		bGratis.BackgroundColor3 = T.cores.fundo3
	end
	if Extras.dotRoda then Extras.dotRoda.Visible = falta <= 0 and Estado.perfil ~= nil end
end
task.spawn(function()
	while true do
		pcall(atualizar)
		-- luzinhas piscando
		local t = math.floor(os.clock() * (girando and 10 or 2))
		for i, l in ipairs(luzes) do
			l.BackgroundColor3 = ((i + t) % 2 == 0) and T.cores.branco or T.cores.rosa
		end
		task.wait(girando and 0.1 or 0.5)
	end
end)
Estado.mudou.Event:Connect(function() pcall(atualizar) end)

local function textoPremio(pr)
	if pr.moedas then return "+" .. Util.formatar(pr.moedas) .. " 🪙" end
	if pr.gemas then return "+" .. Util.formatar(pr.gemas) .. " 💎" end
	if pr.boost then return pr.nome .. " for " .. pr.minutos .. " min!" end
	return pr.nome
end

girar = function(pago)
	if girando then return end
	if not pago and faltaGratis() > 0 then
		N.mostrar("Free spin in " .. Util.tempo(faltaGratis()) .. ". Use 💎 for an extra spin!", "info")
		return
	end
	girando = true
	local ok, r = pcall(function() return Net.get("GirarRoda"):InvokeServer(pago) end)
	if not ok or not r or not r.ok then
		girando = false
		if r and r.motivo then N.mostrar(r.motivo, "erro")
		elseif r and r.falta then N.mostrar("Free spin in " .. Util.tempo(r.falta), "info") end
		return
	end
	-- gira várias voltas e para com o prêmio embaixo do ponteiro
	local atual = roda.Rotation % 360
	local alvo = (360 - (r.indice - 1) * FATIA) % 360
	local delta = (alvo - atual) % 360
	local fim = roda.Rotation + 360 * 5 + delta + (math.random() - 0.5) * FATIA * 0.6
	T.som("botao", 0.5, 0.8)
	local tw = T.tween(roda, 4.2, { Rotation = fim }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	-- tique-tique enquanto gira
	task.spawn(function()
		local ultimo = math.floor(roda.Rotation / FATIA)
		while girando do
			local f = math.floor(roda.Rotation / FATIA)
			if f ~= ultimo then
				ultimo = f
				T.som("clique", 0.25, 1.4)
			end
			task.wait()
		end
	end)
	tw.Completed:Wait()
	girando = false
	local pr = r.premio or {}
	local grande = pr.nome == "JACKPOT" or pr.nome == "Mega Coins" or pr.nome == "Gem Pile"
	T.som("sucesso", 0.8, grande and 0.8 or 1.2)
	N.titulo((pr.icone or "🎡") .. " " .. string.upper(pr.nome or "PRIZE") .. "!", textoPremio(pr), grande and T.cores.rosa or T.cores.amarelo, 3)
	pcall(atualizar)
end

return Roda
