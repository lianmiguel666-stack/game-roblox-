-- AdminAjuda.lua — janela com os comandos de admin (abre quando o admin digita /cmds)
-- Só o servidor manda abrir, e só para quem é admin (Admin.lua). Clicar num exemplo
-- copia o comando para a caixinha de cima, pronto para mudar o nome e mandar.
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local T = require(script.Parent.Tema)

local gui = T.gui("AdminAjuda", 30)
local painel = T.painel(gui, "👑 Comandos de Admin", UDim2.fromScale(0.7, 0.82), T.cores.amarelo)
T.paineis = T.paineis or {}
T.paineis.AdminAjuda = painel

-- caixinha para digitar/mandar o comando direto daqui
local caixa = T.novo("TextBox", {
	Size = UDim2.new(1, -110, 0, 44), Position = UDim2.fromOffset(0, 0),
	BackgroundTransparency = 0, BackgroundColor3 = T.cores.escuro, PlaceholderText = "/dar Fulano 1000 moedas",
	PlaceholderColor3 = Color3.fromRGB(140, 120, 170), Text = "", ClearTextOnFocus = false,
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23, Parent = painel.conteudo,
})
T.canto(caixa, 10)
T.borda(caixa, T.cores.amarelo, 2)
T.padding(caixa, 8)
T.limiteTexto(caixa, 24)

local function mandar()
	local texto = caixa.Text
	if texto:gsub("%s", "") == "" then return end
	if texto:sub(1, 1) ~= "/" then texto = "/" .. texto end
	Net.get("AdminComando"):FireServer(texto)
	caixa.Text = ""
	T.som("sucesso", 0.5, 1.2)
end
T.botao({ Size = UDim2.fromOffset(100, 44), Position = UDim2.new(1, 0, 0, 0), AnchorPoint = Vector2.new(1, 0), Text = "ENVIAR", ZIndex = 23, Parent = painel.conteudo }, T.cores.verde, mandar)
caixa.FocusLost:Connect(function(enter) if enter then mandar() end end)

local lista = T.novo("ScrollingFrame", {
	Size = UDim2.new(1, 0, 1, -54), Position = UDim2.fromOffset(0, 54), BackgroundTransparency = 1,
	ScrollBarThickness = 8, ScrollBarImageColor3 = T.cores.amarelo, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 22, Parent = painel.conteudo,
})
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = lista

local function montar(linhas)
	for _, f in ipairs(lista:GetChildren()) do
		if f:IsA("GuiObject") then f:Destroy() end
	end
	for i, linha in ipairs(linhas) do
		if not linha[2] then
			-- título da seção
			local t = T.novo("TextLabel", { Size = UDim2.new(1, -12, 0, 32), Text = linha[1], TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = T.cores.amarelo, LayoutOrder = i, ZIndex = 23, Parent = lista })
			T.limiteTexto(t, 26)
		else
			local b = T.novo("TextButton", { Size = UDim2.new(1, -12, 0, 50), BackgroundTransparency = 0.2, BackgroundColor3 = T.cores.fundo2,
				Text = "", AutoButtonColor = true, LayoutOrder = i, ZIndex = 23, Parent = lista })
			T.canto(b, 10)
			T.borda(b, T.cores.escuro, 2)
			local cmd = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 24), Position = UDim2.fromOffset(10, 3), Text = linha[1],
				TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.cores.branco, ZIndex = 24, Parent = b })
			T.limiteTexto(cmd, 22)
			local ex = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(10, 28), Text = linha[2], Font = T.FONTE2,
				TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(215, 205, 250), TextStrokeTransparency = 1, ZIndex = 24, Parent = b })
			T.limiteTexto(ex, 16)
			b.Activated:Connect(function()
				caixa.Text = linha[1]
				caixa:CaptureFocus()
				caixa.CursorPosition = #caixa.Text + 1
			end)
		end
	end
end

Net.get("AdminAjuda").OnClientEvent:Connect(function(linhas)
	if type(linhas) ~= "table" then return end
	montar(linhas)
	painel.abrir()
end)

return {}
