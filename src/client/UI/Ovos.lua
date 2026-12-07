-- Ovos.lua — painel de compra de ovo + animação de chocar (treme, racha, revela)
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Net = require(Shared.Net)
local Ilhas = require(Shared.Ilhas)
local Monstros = require(Shared.MonstrosAdapter)
local T = require(script.Parent.Tema)
local Hud = require(script.Parent.Hud)
local N = require(script.Parent.Notificacoes)

local Ovos = {}
local gui = Hud.gui
local painel = T.painel(gui, "🥚 Egg", UDim2.fromScale(0.6, 0.66), T.cores.amarelo)
local titulo = painel.barra:FindFirstChildOfClass("TextLabel")
local info = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 28), Text = "", ZIndex = 22, Parent = painel.conteudo })
local area = T.novo("Frame", { Size = UDim2.new(1, 0, 1, -110), Position = UDim2.fromOffset(0, 34), BackgroundTransparency = 1, ZIndex = 22, Parent = painel.conteudo })
local grade = T.grade(area, UDim2.fromOffset(120, 96))
local ilhaAtual
local CHANCE_TEXTO = { Comum = "Common", Incomum = "Uncommon", Raro = "Rare", Epico = "Epic", Lendario = "Legendary", Mitico = "Mythic" }

local overlay = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 60, Parent = gui })

local function invocar(nome, ...)
	local args = table.pack(...)
	local ok, r = pcall(function() return Net.get(nome):InvokeServer(table.unpack(args, 1, args.n)) end)
	return ok and r
end

-- animação de chocar
local function chocar(resultados, ilha)
	painel.fechar(true)
	Hud.mostrar(false)
	overlay.Visible = true
	overlay.BackgroundTransparency = 1
	T.tween(overlay, 0.3, { BackgroundTransparency = 0.35 })
	local n = #resultados
	local ovos = {}
	for i = 1, n do
		local x = (i - (n + 1) / 2) * 0.25 + 0.5
		local ovo = T.novo("Frame", { Size = UDim2.fromOffset(150, 190), Position = UDim2.fromScale(x, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = ilha.cor:Lerp(Color3.new(1, 1, 1), 0.35), ZIndex = 61, Parent = overlay })
		T.canto(ovo, UDim.new(0.5, 0))
		T.borda(ovo, T.cores.escuro, 5)
		local faixa = T.novo("Frame", { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromScale(0, 0.55), BackgroundColor3 = T.cores.amarelo, ZIndex = 62, Parent = ovo })
		T.novo("TextLabel", { Size = UDim2.fromScale(0.5, 0.3), Position = UDim2.fromScale(0.25, 0.15), Text = "?", ZIndex = 63, Parent = ovo })
		local esc = T.escala(ovo)
		esc.Scale = 0
		T.tween(esc, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
		ovos[i] = { f = ovo, esc = esc, faixa = faixa }
	end
	task.wait(0.5)
	-- treme cada vez mais forte
	for k = 1, 10 do
		for _, o in ipairs(ovos) do
			o.f.Rotation = (k % 2 == 0 and 1 or -1) * (4 + k * 1.5)
		end
		T.som("clique", 0.3, 0.8 + k * 0.06)
		task.wait(0.16 - k * 0.008)
	end
	-- flash
	local flash = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 70, Parent = overlay })
	T.tween(flash, 0.6, { BackgroundTransparency = 1 })
	game:GetService("Debris"):AddItem(flash, 0.7)
	for i, o in ipairs(ovos) do
		o.f:Destroy()
		local r = resultados[i]
		local x = (i - (n + 1) / 2) * 0.25 + 0.5
		local rar = Config.RARIDADES[r.raridade]
		local card = T.novo("Frame", { Size = UDim2.fromOffset(200, 260), Position = UDim2.fromScale(x, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = T.cores.fundo, ZIndex = 61, Parent = overlay })
		T.canto(card, 16)
		T.borda(card, rar.cor, 5)
		T.gradiente(card, rar.cor:Lerp(T.cores.fundo, 0.5), T.cores.fundo, 90)
		-- raios girando atrás
		local raios = T.novo("Frame", { Size = UDim2.fromOffset(340, 340), Position = UDim2.fromScale(0.5, 0.4), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 60, Parent = card })
		for k = 1, 8 do
			local raio = T.novo("Frame", { Size = UDim2.fromOffset(26, 340), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = k * 22.5, BackgroundColor3 = rar.cor, BackgroundTransparency = 0.7, ZIndex = 60, Parent = raios })
			T.canto(raio, 13)
		end
		task.spawn(function()
			while raios.Parent do
				raios.Rotation += 1
				RunService.RenderStepped:Wait()
			end
		end)
		local vpH = T.novo("Frame", { Size = UDim2.new(1, -20, 0, 150), Position = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 62, Parent = card })
		local vp = T.viewport(vpH, nil, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 62 })
		local ok, m = pcall(Monstros.construir, r.id, r.estagio, CFrame.new(), { brilhante = r.brilhante })
		vp.definir(ok and m or nil)
		task.spawn(function()
			while card.Parent do vp.girar(RunService.RenderStepped:Wait() or (1 / 60)) end
		end)
		T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 32), Position = UDim2.fromOffset(8, 164), Text = (r.brilhante and "✨ " or "") .. r.nome, TextColor3 = r.brilhante and T.cores.amarelo or T.cores.branco, ZIndex = 62, Parent = card })
		T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 198), Text = rar.nome .. " · Lv. " .. r.nivel, TextColor3 = rar.cor, ZIndex = 62, Parent = card })
		if r.novo then
			local novo = T.novo("TextLabel", { Size = UDim2.fromOffset(90, 34), Position = UDim2.new(1, -20, 0, -10), Rotation = 15, Text = "NEW!", TextColor3 = T.cores.amarelo, BackgroundTransparency = 0, BackgroundColor3 = T.cores.vermelho, ZIndex = 64, Parent = card })
			T.canto(novo, 8)
		end
		local esc = T.escala(card)
		esc.Scale = 0
		T.tween(esc, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
		if rar.ordem >= 4 or r.brilhante then
			N.titulo(r.brilhante and "✨ SHINY! ✨" or (rar.nome:upper() .. "!"), r.nome, rar.cor, 2.5)
		end
	end
	T.som("sucesso", 0.6, 1.1)
	local fechar = T.botao({ Size = UDim2.fromOffset(220, 56), Position = UDim2.new(0.5, 0, 0.85, 0), AnchorPoint = Vector2.new(0.5, 0.5), Text = "Cool!", ZIndex = 65, Parent = overlay }, T.cores.verde)
	local fechou = false
	fechar.Activated:Connect(function() fechou = true end)
	local t = 0
	while not fechou and t < 8 do t += task.wait(0.1) end
	for _, ch in ipairs(overlay:GetChildren()) do ch:Destroy() end
	overlay.Visible = false
	Hud.mostrar(true)
end

local bUm = T.botao({ Size = UDim2.new(0.5, -8, 0, 60), Position = UDim2.new(0, 0, 1, -64), Text = "Open 1", ZIndex = 22, Parent = painel.conteudo }, T.cores.verde, function()
	local r = invocar("ComprarOvo", ilhaAtual, 1)
	if r and #r > 0 then chocar(r, Ilhas.porId[ilhaAtual]) end
end)
local bTres = T.botao({ Size = UDim2.new(0.5, -8, 0, 60), Position = UDim2.new(0.5, 8, 1, -64), Text = "Open 3", ZIndex = 22, Parent = painel.conteudo }, T.cores.roxo, function()
	local r = invocar("ComprarOvo", ilhaAtual, 3)
	if r and #r > 0 then chocar(r, Ilhas.porId[ilhaAtual]) end
end)

local cartoes = {}
function Ovos.abrir(ilhaId)
	local ilha = Ilhas.porId[ilhaId]
	if not ilha then return end
	ilhaAtual = ilhaId
	titulo.Text = "🥚 " .. ilha.nome .. " Egg"
	local custo = math.floor(Config.OVO_CUSTO_BASE * Config.OVO_CUSTO_MULT ^ (ilha.indice - 1))
	bUm.Text = "Open 1  ·  🪙 " .. Util.formatar(custo)
	bTres.Text = "Open 3  ·  🪙 " .. Util.formatar(custo * 3)
	info.Text = "Monsters that can hatch from this egg:"
	for _, c in ipairs(cartoes) do c:Destroy() end
	table.clear(cartoes)
	local ids = Monstros.porArea(ilhaId)
	table.sort(ids, function(a, b)
		return Config.RARIDADES[Monstros.info(a).raridade].ordem < Config.RARIDADES[Monstros.info(b).raridade].ordem
	end)
	for i, id in ipairs(ids) do
		local inf = Monstros.info(id)
		local rar = Config.RARIDADES[inf.raridade]
		local f = T.novo("Frame", { BackgroundColor3 = T.cores.fundo2, LayoutOrder = i, ZIndex = 23, Parent = grade })
		T.canto(f, 10)
		T.borda(f, rar.cor, 2)
		T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 36), Position = UDim2.fromOffset(0, 4), Text = Config.ELEMENTOS[inf.elemento].icone, ZIndex = 24, Parent = f })
		local n = T.novo("TextLabel", { Size = UDim2.new(1, -6, 0, 30), Position = UDim2.fromOffset(3, 40), Text = inf.nome, TextWrapped = true, ZIndex = 24, Parent = f })
		T.limiteTexto(n, 15)
		T.novo("TextLabel", { Size = UDim2.new(1, -6, 0, 18), Position = UDim2.fromOffset(3, 72), Text = CHANCE_TEXTO[inf.raridade] or rar.nome, TextColor3 = rar.cor, ZIndex = 24, Parent = f })
		table.insert(cartoes, f)
	end
	painel.abrir()
end

-- a Chocadeira (UI/ZonaOvos.lua) usa a mesma animação de chocar
Ovos.mostrarResultado = chocar

return Ovos
