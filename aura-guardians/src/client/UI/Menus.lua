-- Menus.lua: janelas Guardian (fragmentos, armazém, coleção), Shop, Passes, Rebirth e Codes.
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Guardioes = require(Shared.Guardioes)
local Net = require(Shared.Net)
local C = require(script.Parent.Comum)
local Hud = require(script.Parent.Hud)
local Estado = require(script.Parent.Parent.Estado)

local Menus = {}
local COR = C.COR

local janela, conteudo, titulo, aberto
local abaGuardiao = "Armazem"

local function limpar()
	for _, x in ipairs(conteudo:GetChildren()) do
		x:Destroy()
	end
end

local function resposta(ok, msg)
	if msg then C.aviso(msg, ok and COR.verde or COR.vermelho) end
end

local function pequenoBotao(pai, txt, cor, pos, tam, f)
	local b = C.botao({ BackgroundColor3 = cor, Position = pos, Size = tam, Raio = 10 }, f)
	b.Parent = pai
	C.texto({ Text = txt, Size = UDim2.new(1, -10, 1, -8), Position = UDim2.fromOffset(5, 4), Font = C.TITULO, Parent = b })
	return b
end

-- janelinha de "tem certeza?"
local function confirmar(texto, sim)
	local g = C.tela()
	local fundo = C.novo("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, Size = UDim2.new(1, 0, 1, 80), Position = UDim2.fromOffset(0, -60), ZIndex = 80, Parent = g })
	local caixa = C.novo("Frame", { BackgroundColor3 = COR.fundo, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(380, 170), ZIndex = 81, Parent = fundo })
	C.canto(caixa, 14)
	C.contorno(caixa, COR.ouro, 2)
	C.texto({ Text = texto, Size = UDim2.new(1, -30, 0, 80), Position = UDim2.fromOffset(15, 15), TextWrapped = true, ZIndex = 82, Parent = caixa })
	local function fechar()
		fundo:Destroy()
	end
	local b1 = pequenoBotao(caixa, "YES", COR.verde, UDim2.fromOffset(30, 110), UDim2.fromOffset(140, 44), function()
		fechar()
		sim()
	end)
	local b2 = pequenoBotao(caixa, "NO", COR.vermelho, UDim2.fromOffset(210, 110), UDim2.fromOffset(140, 44), fechar)
	for _, b in ipairs({ b1, b2 }) do
		b.ZIndex = 82
		for _, x in ipairs(b:GetDescendants()) do
			if x:IsA("GuiObject") then x.ZIndex = 83 end
		end
	end
end
Menus.confirmar = confirmar

---------------------------------------------------------------------------
-- PÁGINAS
---------------------------------------------------------------------------
local PAG = {}

function PAG.Guardioes(p)
	titulo.Text = "🔮 YOUR GUARDIAN"
	-- cartão do guardião atual (esquerda)
	local esq = C.novo("Frame", { BackgroundColor3 = COR.fundo2, BackgroundTransparency = 0.2, Size = UDim2.new(0.48, 0, 1, 0), Parent = conteudo })
	C.canto(esq, 12)
	local def = p.guardiao and Guardioes.get(p.guardiao.id)
	if def then
		local r = Formulas.RARIDADE[def.raridade]
		C.contorno(esq, p.guardiao.radiante and COR.ouro or r.cor, 2)
		C.texto({ Text = (p.guardiao.radiante and "✨ " or "") .. def.nome, Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(8, 8), Font = C.TITULO, TextColor3 = p.guardiao.radiante and COR.ouro or r.cor, Parent = esq })
		C.texto({ Text = (p.guardiao.radiante and "RADIANT " or "") .. string.upper(r.nome) .. "  •  x" .. string.format("%.2f", r.dano * (p.guardiao.radiante and Config.RADIANTE_DANO or 1)) .. " damage", Size = UDim2.new(1, -16, 0, 15), Position = UDim2.fromOffset(8, 38), TextColor3 = COR.cinza, Parent = esq })
		C.texto({ Text = def.desc, Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 56), TextWrapped = true, TextColor3 = COR.texto, Font = Enum.Font.Gotham, Parent = esq })
		local hab = {
			{ "🖱", "Punch", "Combo of 4 hits" },
			{ "Z", Guardioes.RAJADA.nome, "Rapid punch barrage" },
			{ "E", def.E.nome, def.E.tipo },
			{ "R", def.R.nome, def.R.tipo },
			{ "F", def.F.nome, "ULTIMATE" },
		}
		for i, h in ipairs(hab) do
			local y = 90 + (i - 1) * 25
			local k = C.novo("Frame", { BackgroundColor3 = r.cor, Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(10, y), Parent = esq })
			C.canto(k, 6)
			C.texto({ Text = h[1], TextColor3 = Color3.new(0, 0, 0), SemSombra = true, Parent = k })
			C.texto({ Text = h[2], Size = UDim2.new(0.55, -40, 0, 16), Position = UDim2.fromOffset(38, y + 3), TextXAlignment = Enum.TextXAlignment.Left, Parent = esq })
			C.texto({ Text = h[3], Size = UDim2.new(0.45, -10, 0, 13), Position = UDim2.new(0.55, 0, 0, y + 5), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = COR.cinza, Parent = esq })
		end
	else
		C.contorno(esq, COR.cinza, 2)
		C.texto({ Text = "No guardian yet!", Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 40), Font = C.TITULO, Parent = esq })
		C.texto({ Text = "Use a Spirit Shard to awaken a random guardian that fights by your side.", Size = UDim2.new(1, -20, 0, 60), Position = UDim2.fromOffset(10, 80), TextWrapped = true, Font = Enum.Font.Gotham, Parent = esq })
	end
	local function usar(sorte)
		local qtd = sorte and p.fragmentosSorte or p.fragmentos
		if qtd < 1 then
			C.aviso(sorte and "No Lucky Shards. Get them from bosses or the Shop!" or "No Spirit Shards. Buy them in the Shop!", COR.vermelho)
			Menus.abrir("Loja")
			return
		end
		local function ir()
			Menus.fechar()
			resposta(Net.get("UsarFragmento"):InvokeServer(sorte))
		end
		local limite = Config.ARMAZEM_SLOTS + (Estado.tem("Armazem") and 3 or 0)
		if p.guardiao and #p.armazem >= limite then
			confirmar("Your storage is full! Your current guardian will be LOST. Continue?", ir)
		else
			ir()
		end
	end
	pequenoBotao(esq, "🔮 SHARD x" .. p.fragmentos, Color3.fromRGB(150, 80, 230), UDim2.new(0, 8, 1, -50), UDim2.new(0.5, -12, 0, 42), function()
		usar(false)
	end)
	pequenoBotao(esq, "🌟 LUCKY x" .. p.fragmentosSorte, Color3.fromRGB(220, 150, 30), UDim2.new(0.5, 4, 1, -50), UDim2.new(0.5, -12, 0, 42), function()
		usar(true)
	end)

	-- direita: armazém / coleção
	local dir = C.novo("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0.5, 0, 1, 0), Parent = conteudo })
	local function aba(nome, txt, x)
		local ativo = abaGuardiao == nome
		pequenoBotao(dir, txt, ativo and COR.borda or COR.fundo2, UDim2.new(x, 2, 0, 0), UDim2.new(0.5, -4, 0, 34), function()
			abaGuardiao = nome
			Menus.redesenhar()
		end)
	end
	aba("Armazem", "📦 Storage", 0)
	aba("Indice", "📖 Index", 0.5)
	local lista = C.novo("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 1, -42), ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, Parent = dir })
	if abaGuardiao == "Armazem" then
		C.novo("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = lista })
		local limite = Config.ARMAZEM_SLOTS + (Estado.tem("Armazem") and 3 or 0)
		C.texto({ Text = #p.armazem .. " / " .. limite .. " slots  (the old guardian goes here)", Size = UDim2.new(1, -10, 0, 16), TextColor3 = COR.cinza, LayoutOrder = 0, Parent = lista })
		for i, g in ipairs(p.armazem) do
			local d = Guardioes.get(g.id)
			if d then
				local r = Formulas.RARIDADE[d.raridade]
				local f = C.novo("Frame", { BackgroundColor3 = COR.fundo2, Size = UDim2.new(1, -10, 0, 50), LayoutOrder = i, Parent = lista })
				C.canto(f, 10)
				C.contorno(f, g.radiante and COR.ouro or r.cor, 2, 0.2)
				C.texto({ Text = (g.radiante and "✨ " or "") .. d.nome, Size = UDim2.new(0.5, 0, 0, 20), Position = UDim2.fromOffset(8, 6), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = g.radiante and COR.ouro or r.cor, Font = C.TITULO, Parent = f })
				C.texto({ Text = r.nome, Size = UDim2.new(0.5, 0, 0, 14), Position = UDim2.fromOffset(8, 28), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = COR.cinza, Parent = f })
				pequenoBotao(f, "EQUIP", COR.verde, UDim2.new(1, -150, 0, 8), UDim2.fromOffset(72, 34), function()
					resposta(Net.get("EquiparArmazem"):InvokeServer(i))
				end)
				pequenoBotao(f, "SELL", COR.vermelho, UDim2.new(1, -72, 0, 8), UDim2.fromOffset(64, 34), function()
					confirmar("Release " .. d.nome .. " for coins?", function()
						resposta(Net.get("SoltarArmazem"):InvokeServer(i))
					end)
				end)
			end
		end
		if #p.armazem == 0 then
			C.texto({ Text = "Empty. When you awaken a new guardian, the old one is saved here.", Size = UDim2.new(1, -10, 0, 40), TextWrapped = true, TextColor3 = COR.cinza, Font = Enum.Font.Gotham, LayoutOrder = 1, Parent = lista })
		end
	else
		C.novo("UIGridLayout", { CellSize = UDim2.new(0.5, -8, 0, 52), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = lista })
		for i, d in ipairs(Guardioes.LISTA) do
			local r = Formulas.RARIDADE[d.raridade]
			local tem = p.indice[d.id]
			local f = C.novo("Frame", { BackgroundColor3 = tem and COR.fundo2 or Color3.fromRGB(20, 16, 30), LayoutOrder = i, Parent = lista })
			C.canto(f, 10)
			C.contorno(f, r.cor, 2, tem and 0.1 or 0.7)
			C.texto({ Text = tem and d.nome or "???", Size = UDim2.new(1, -10, 0, 20), Position = UDim2.fromOffset(5, 6), Font = C.TITULO, TextColor3 = tem and r.cor or COR.cinza, Parent = f })
			C.texto({ Text = r.nome .. (p.indice[d.id .. "_R"] and "  ✨" or ""), Size = UDim2.new(1, -10, 0, 13), Position = UDim2.fromOffset(5, 30), TextColor3 = COR.cinza, Parent = f })
		end
	end
end

function PAG.Loja(p)
	titulo.Text = "🛒 SHOP"
	local grade = C.novo("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0.7, 0), Parent = conteudo })
	C.novo("UIGridLayout", { CellSize = UDim2.new(0.25, -8, 1, -4), CellPadding = UDim2.fromOffset(8, 0), Parent = grade })
	for _, it in ipairs(Config.LOJA) do
		local f = C.novo("Frame", { BackgroundColor3 = COR.fundo2, Parent = grade })
		C.canto(f, 12)
		C.contorno(f, COR.borda, 2, 0.3)
		C.texto({ Text = it.icone, Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 6), SemSombra = true, Parent = f })
		C.texto({ Text = it.nome, Size = UDim2.new(1, -10, 0, 20), Position = UDim2.fromOffset(5, 54), Font = C.TITULO, Parent = f })
		C.texto({ Text = it.desc, Size = UDim2.new(1, -12, 0, 50), Position = UDim2.fromOffset(6, 78), TextWrapped = true, Font = Enum.Font.Gotham, TextColor3 = COR.cinza, Parent = f })
		local preco = it.moedas and ("🪙 " .. Formulas.curto(it.moedas)) or ("💎 " .. it.gemas)
		local pode = (it.moedas and p.moedas >= it.moedas) or (it.gemas and p.gemas >= it.gemas)
		pequenoBotao(f, preco, pode and COR.verde or Color3.fromRGB(90, 80, 100), UDim2.new(0, 8, 1, -46), UDim2.new(1, -16, 0, 38), function()
			resposta(Net.get("Comprar"):InvokeServer(it.id))
		end)
	end
	C.texto({ Text = "💎 GEMS", Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 0.72, 0), Font = C.TITULO, TextColor3 = Color3.fromRGB(120, 220, 255), Parent = conteudo })
	for i, pr in ipairs(Config.PRODUTOS) do
		pequenoBotao(conteudo, pr.icone .. " " .. pr.nome .. "  •  R$ " .. pr.preco, Color3.fromRGB(40, 120, 190), UDim2.new((i - 1) * 0.5, 4, 0.72, 26), UDim2.new(0.5, -8, 0, 44), function()
			resposta(Net.get("ComprarPasse"):InvokeServer("Produto", pr.id))
		end)
	end
end

function PAG.Passes(_p)
	titulo.Text = "👑 GAME PASSES"
	local lista = C.novo("ScrollingFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, Parent = conteudo })
	C.novo("UIListLayout", { Padding = UDim.new(0, 6), Parent = lista })
	for _, ps in ipairs(Config.PASSES) do
		local tem = Estado.tem(ps.id)
		local f = C.novo("Frame", { BackgroundColor3 = COR.fundo2, Size = UDim2.new(1, -10, 0, 56), Parent = lista })
		C.canto(f, 12)
		C.contorno(f, tem and COR.verde or COR.ouro, 2, 0.3)
		C.texto({ Text = ps.icone, Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(8, 8), SemSombra = true, Parent = f })
		C.texto({ Text = ps.nome, Size = UDim2.new(0.6, -60, 0, 22), Position = UDim2.fromOffset(56, 6), TextXAlignment = Enum.TextXAlignment.Left, Font = C.TITULO, Parent = f })
		C.texto({ Text = ps.desc, Size = UDim2.new(0.6, -60, 0, 16), Position = UDim2.fromOffset(56, 32), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = COR.cinza, Font = Enum.Font.Gotham, Parent = f })
		pequenoBotao(f, tem and "OWNED ✓" or ("R$ " .. ps.preco), tem and Color3.fromRGB(60, 120, 70) or COR.verde, UDim2.new(1, -130, 0, 9), UDim2.fromOffset(120, 38), function()
			if not tem then resposta(Net.get("ComprarPasse"):InvokeServer("Passe", ps.id)) end
		end)
	end
end

function PAG.Renascer(p)
	titulo.Text = "♻️ REBIRTH"
	local custo = Formulas.custoRenascer(p.renasc)
	local poder = Formulas.poder(p.stats)
	C.texto({ Text = "Rebirths: " .. p.renasc, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 10), Font = C.TITULO, Parent = conteudo })
	C.texto({ Text = "Training x" .. Formulas.multRenascer(p.renasc) .. "  ➜  x" .. Formulas.multRenascer(p.renasc + 1), Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 50), Font = C.TITULO, TextColor3 = COR.verde, Parent = conteudo })
	C.texto({ Text = "Rebirth resets your stats to 0, but every click trains much more forever. You keep your guardians, coins and gems.", Size = UDim2.new(0.9, 0, 0, 50), Position = UDim2.new(0.05, 0, 0, 96), TextWrapped = true, Font = Enum.Font.Gotham, TextColor3 = COR.cinza, Parent = conteudo })
	local fundo = C.novo("Frame", { BackgroundColor3 = Color3.fromRGB(30, 25, 45), Size = UDim2.new(0.8, 0, 0, 26), Position = UDim2.new(0.1, 0, 0, 160), Parent = conteudo })
	C.canto(fundo, 13)
	local barra = C.novo("Frame", { BackgroundColor3 = COR.verde, Size = UDim2.fromScale(math.clamp(poder / custo, 0, 1), 1), Parent = fundo })
	C.canto(barra, 13)
	C.texto({ Text = Formulas.curto(poder) .. " / " .. Formulas.curto(custo) .. " Power", ZIndex = 3, Size = UDim2.new(1, 0, 1, -6), Position = UDim2.fromOffset(0, 3), Parent = fundo })
	pequenoBotao(conteudo, "♻️ REBIRTH", poder >= custo and COR.verde or Color3.fromRGB(90, 80, 100), UDim2.new(0.3, 0, 0, 205), UDim2.new(0.4, 0, 0, 52), function()
		if poder < custo then
			C.aviso("You need " .. Formulas.curto(custo) .. " Power to rebirth.", COR.vermelho)
			return
		end
		confirmar("Rebirth now? Your stats go back to 0.", function()
			resposta(Net.get("Renascer"):InvokeServer())
		end)
	end)
end

function PAG.Codigos(_p)
	titulo.Text = "🎟️ CODES"
	C.texto({ Text = "Type a code to get free rewards! New codes come with updates.", Size = UDim2.new(0.9, 0, 0, 40), Position = UDim2.new(0.05, 0, 0, 20), TextWrapped = true, Font = Enum.Font.Gotham, Parent = conteudo })
	local caixa = C.novo("TextBox", { PlaceholderText = "Enter code...", Text = "", Font = C.TITULO, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), PlaceholderColor3 = COR.cinza, BackgroundColor3 = COR.fundo2, Size = UDim2.new(0.7, 0, 0, 50), Position = UDim2.new(0.15, 0, 0, 90), ClearTextOnFocus = false, Parent = conteudo })
	C.canto(caixa, 12)
	C.contorno(caixa, COR.borda, 2)
	C.novo("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = caixa })
	pequenoBotao(conteudo, "REDEEM", COR.verde, UDim2.new(0.3, 0, 0, 160), UDim2.new(0.4, 0, 0, 50), function()
		resposta(Net.get("UsarCodigo"):InvokeServer(caixa.Text))
	end)
end

---------------------------------------------------------------------------
function Menus.redesenhar()
	if not aberto or not Estado.perfil then return end
	limpar()
	PAG[aberto](Estado.perfil)
end

function Menus.abrir(nome)
	if aberto == nome then
		Menus.fechar()
		return
	end
	aberto = nome
	janela.Visible = true
	local sc = janela:FindFirstChildOfClass("UIScale")
	sc.Scale = 0.7
	TweenService:Create(sc, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	Menus.redesenhar()
end

function Menus.fechar()
	aberto = nil
	janela.Visible = false
end

function Menus.criar()
	local gui = C.tela()
	janela = C.novo("Frame", { Name = "Janela", BackgroundColor3 = COR.fundo, BackgroundTransparency = 0.05, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(600, 380), Visible = false, ZIndex = 10, Parent = gui })
	C.canto(janela, 16)
	C.contorno(janela, COR.borda, 3)
	C.novo("UIScale", { Parent = janela })
	C.gradiente(janela, Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 180, 220))
	titulo = C.texto({ Text = "", Size = UDim2.new(1, -80, 0, 32), Position = UDim2.fromOffset(16, 10), TextXAlignment = Enum.TextXAlignment.Left, Font = C.TITULO, TextColor3 = COR.ouro, Parent = janela })
	local x = pequenoBotao(janela, "X", COR.vermelho, UDim2.new(1, -50, 0, 10), UDim2.fromOffset(40, 36), Menus.fechar)
	x.Name = "Fechar"
	conteudo = C.novo("Frame", { Name = "Conteudo", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 52), Size = UDim2.new(1, -32, 1, -66), Parent = janela })

	Hud.abrirMenu = Menus.abrir
	Estado.aoMudar(function()
		Menus.redesenhar()
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "AbrirGuardioes" then
			Menus.abrir("Guardioes")
		elseif prompt.Name == "AbrirLoja" then
			Menus.abrir("Loja")
		end
	end)
end

return Menus
