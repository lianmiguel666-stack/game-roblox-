-- ZonaOvos.lua (cliente) — Mercado de Ovos (só comprar e guardar) e Chocadeira (colocar o ovo
-- no ninho, esperar e ver o monstro nascer). Mostra o tempo em cima de cada ninho, só para você.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Ilhas = require(Shared.Ilhas)
local MD = require(Shared.Missoes)
local T = require(script.Parent.Tema)
local Hud = require(script.Parent.Hud)
local Ovos = require(script.Parent.Ovos)
local Estado = require(script.Parent.Parent.Estado)

local ZonaOvos = {}
local remotes = RS:WaitForChild("Remotes")

local function custoOvo(ilha)
	return math.floor(Config.OVO_CUSTO_BASE * Config.OVO_CUSTO_MULT ^ (ilha.indice - 1))
end

local function invocar(nome, ...)
	local args = table.pack(...)
	local ok, r = pcall(function()
		return remotes:WaitForChild(nome, 10):InvokeServer(table.unpack(args, 1, args.n))
	end)
	return ok and r
end

---------------------------------------------------------------------
-- MERCADO
---------------------------------------------------------------------
local mercado = T.painel(Hud.gui, "🛒 Mercado de Ovos", UDim2.fromScale(0.62, 0.72), T.cores.laranja)
T.paineis = T.paineis or {}
T.paineis.MercadoOvos = mercado
local infoM = T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 26), Text = "Compre aqui e leve para a 🐣 Chocadeira (ovos chocados lá têm mais sorte!)", ZIndex = 22, Parent = mercado.conteudo })
local areaM = T.novo("Frame", { Size = UDim2.new(1, 0, 1, -34), Position = UDim2.fromOffset(0, 32), BackgroundTransparency = 1, ZIndex = 22, Parent = mercado.conteudo })

local function totalGuardados(p)
	local n = 0
	for _, q in pairs(p.ovosGuardados or {}) do n += q end
	return n
end

local function desenharMercado()
	for _, c in ipairs(areaM:GetChildren()) do c:Destroy() end
	local p = Estado.perfil
	if not p then return end
	infoM.Text = ("Bolsa de ovos: %d/%d — compre aqui e choque na 🐣 Chocadeira (mais sorte!)"):format(totalGuardados(p), MD.OVOS_GUARDADOS_MAX)
	local lista = T.lista(areaM, 8)
	for i, ilha in ipairs(Ilhas.lista) do
		local liberado = p.ilhasVisitadas and p.ilhasVisitadas[ilha.id]
		local f = T.novo("Frame", { Size = UDim2.new(1, -16, 0, 58), BackgroundColor3 = liberado and T.cores.fundo3 or T.cores.escuro, LayoutOrder = i, ZIndex = 23, Parent = lista })
		T.canto(f, 12)
		local ovo = T.novo("Frame", { Size = UDim2.fromOffset(36, 46), Position = UDim2.fromOffset(10, 6), BackgroundColor3 = liberado and ilha.cor:Lerp(Color3.new(1, 1, 1), 0.3) or Color3.fromRGB(70, 60, 90), ZIndex = 24, Parent = f })
		T.canto(ovo, UDim.new(0.5, 0))
		T.borda(ovo, T.cores.escuro, 3)
		local nome = T.novo("TextLabel", { Size = UDim2.new(1, -330, 0, 26), Position = UDim2.fromOffset(56, 4), Text = liberado and (ilha.icone .. " Ovo " .. ilha.nome) or ("🔒 Visite " .. ilha.nome), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24, Parent = f })
		T.limiteTexto(nome, 18)
		local tem = (p.ovosGuardados and p.ovosGuardados[ilha.id]) or 0
		T.novo("TextLabel", { Size = UDim2.new(1, -330, 0, 20), Position = UDim2.fromOffset(56, 32), Text = ("💰 %s  ·  na bolsa: %d"):format(Util.formatar(custoOvo(ilha)), tem), TextColor3 = T.cores.amarelo, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24, Parent = f })
		if liberado then
			T.botao({ Size = UDim2.fromOffset(120, 44), Position = UDim2.new(1, -262, 0, 7), Text = "Comprar 1", ZIndex = 24, Parent = f }, T.cores.verde, function()
				if invocar("ComprarOvoGuardar", ilha.id, 1) then task.delay(0.3, desenharMercado) end
			end)
			T.botao({ Size = UDim2.fromOffset(120, 44), Position = UDim2.new(1, -132, 0, 7), Text = "Comprar 3", ZIndex = 24, Parent = f }, T.cores.roxo, function()
				if invocar("ComprarOvoGuardar", ilha.id, 3) then task.delay(0.3, desenharMercado) end
			end)
		end
	end
end
mercado.aoAbrir.Event:Connect(desenharMercado)

---------------------------------------------------------------------
-- ESCOLHER O OVO PARA O NINHO
---------------------------------------------------------------------
local ninhoP = T.painel(Hud.gui, "🐣 Escolha um ovo para chocar", UDim2.fromScale(0.55, 0.62), T.cores.verde)
T.paineis.Ninho = ninhoP
local slotAtual = 1
local areaN = T.novo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 22, Parent = ninhoP.conteudo })

local function desenharNinho()
	for _, c in ipairs(areaN:GetChildren()) do c:Destroy() end
	local p = Estado.perfil
	local lista = T.lista(areaN, 8)
	local algum = false
	for i, ilha in ipairs(Ilhas.lista) do
		local q = p and p.ovosGuardados and p.ovosGuardados[ilha.id]
		if q and q > 0 then
			algum = true
			local f = T.novo("Frame", { Size = UDim2.new(1, -16, 0, 56), BackgroundColor3 = T.cores.fundo3, LayoutOrder = i, ZIndex = 23, Parent = lista })
			T.canto(f, 12)
			local ovo = T.novo("Frame", { Size = UDim2.fromOffset(34, 44), Position = UDim2.fromOffset(10, 6), BackgroundColor3 = ilha.cor:Lerp(Color3.new(1, 1, 1), 0.3), ZIndex = 24, Parent = f })
			T.canto(ovo, UDim.new(0.5, 0))
			T.novo("TextLabel", { Size = UDim2.new(1, -200, 0, 40), Position = UDim2.fromOffset(54, 8), Text = ("%s Ovo %s  x%d"):format(ilha.icone, ilha.nome, q), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24, Parent = f })
			T.botao({ Size = UDim2.fromOffset(120, 44), Position = UDim2.new(1, -130, 0, 6), Text = "Chocar!", ZIndex = 24, Parent = f }, T.cores.verde, function()
				if invocar("ColocarNoNinho", slotAtual, ilha.id) then ninhoP.fechar() end
			end)
		end
	end
	if not algum then
		T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 60), TextWrapped = true, Text = "Você não tem ovos guardados. Compre no 🛒 Mercado de Ovos (a tenda laranja aqui perto)!", LayoutOrder = 1, ZIndex = 23, Parent = lista })
	end
end

---------------------------------------------------------------------
-- EVENTOS DO SERVIDOR
---------------------------------------------------------------------
task.spawn(function()
	remotes:WaitForChild("AbrirMercadoOvos").OnClientEvent:Connect(function()
		mercado.abrir()
	end)
	remotes:WaitForChild("AbrirNinho").OnClientEvent:Connect(function(slot)
		slotAtual = slot
		desenharNinho()
		ninhoP.abrir()
	end)
	remotes:WaitForChild("OvoNasceu").OnClientEvent:Connect(function(r)
		local ilha = Ilhas.porId[r.area] or Ilhas.lista[1]
		if Ovos.mostrarResultado then
			task.spawn(Ovos.mostrarResultado, { r }, ilha)
		end
	end)
end)
Estado.mudou.Event:Connect(function()
	if mercado.aberto then desenharMercado() end
end)

---------------------------------------------------------------------
-- RELÓGIO EM CIMA DE CADA NINHO (só você vê o seu)
---------------------------------------------------------------------
local placas = {}
local function ligarOvo(ovo)
	if not ovo:IsA("BasePart") then return end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(170, 46)
	bb.StudsOffset = Vector3.new(0, 4, 0)
	bb.MaxDistance = 70
	bb.LightInfluence = 0
	bb.Adornee = ovo
	bb.Parent = Hud.gui
	local l = T.novo("TextLabel", { Size = UDim2.fromScale(1, 1), Text = "", Parent = bb })
	placas[ovo] = { bb = bb, l = l, corBase = ovo.Color, cf = ovo.CFrame }
end
for _, o in ipairs(CollectionService:GetTagged("OvoChocadeira")) do ligarOvo(o) end
CollectionService:GetInstanceAddedSignal("OvoChocadeira"):Connect(ligarOvo)

local acum = 0
RunService.RenderStepped:Connect(function(dt)
	acum += dt
	if acum < 0.25 then return end
	acum = 0
	local p = Estado.perfil
	local agora = Estado.agora()
	for ovo, info in pairs(placas) do
		if not ovo.Parent then
			info.bb:Destroy()
			placas[ovo] = nil
		else
			local slot = ovo:GetAttribute("Slot")
			local n = p and p.ninhos and p.ninhos["n" .. tostring(slot)]
			if not n then
				info.l.Text = "Ninho vazio (E)"
				info.l.TextColor3 = T.cores.branco
				ovo.LocalTransparencyModifier = 0.6
				ovo.CFrame = info.cf
			else
				local ilha = Ilhas.porId[n.area]
				ovo.LocalTransparencyModifier = 0
				ovo.Color = ilha and ilha.cor:Lerp(Color3.new(1, 1, 1), 0.3) or info.corBase
				local falta = (n.fim or 0) - agora
				if falta > 0 then
					info.l.Text = ("🐣 %d:%02d"):format(falta // 60, falta % 60)
					info.l.TextColor3 = T.cores.amarelo
					ovo.CFrame = info.cf * CFrame.Angles(0, 0, math.sin(os.clock() * 6) * 0.06)
				else
					info.l.Text = "✅ Pronto! Aperte E"
					info.l.TextColor3 = T.cores.verde
					ovo.CFrame = info.cf * CFrame.Angles(0, 0, math.sin(os.clock() * 18) * 0.15)
				end
			end
		end
	end
end)

return ZonaOvos
