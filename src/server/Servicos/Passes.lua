-- Passes.lua — Game Passes (compra única) e Developer Products (gemas, boosts)
-- Os ids ficam em Shared/Config.lua (PASSES e PRODUTOS).
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)

local Passes = {}

local function aplicarPasse(player, chave)
	if player:GetAttribute("Passe_" .. chave) then return end
	player:SetAttribute("Passe_" .. chave, true)
	if chave == "VIP" or chave == "Apoiador" then
		local char = player.Character
		if char then Passes.tagVIP(char, player) end
	end
end

-- etiqueta em cima da cabeça: 👑 VIP e/ou 💖 Apoiador
function Passes.tagVIP(char, player)
	local cabeca = char:FindFirstChild("Head")
	if not cabeca then return end
	local antiga = cabeca:FindFirstChild("TagVIP")
	if antiga then antiga:Destroy() end
	player = player or game:GetService("Players"):GetPlayerFromCharacter(char)
	local vip = player and player:GetAttribute("Passe_VIP")
	local apoiador = player and player:GetAttribute("Passe_Apoiador")
	if not vip and not apoiador then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "TagVIP"
	bb.Size = UDim2.fromOffset((vip and apoiador) and 190 or 110, 26)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 80
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Text = (vip and "👑 VIP" or "") .. ((vip and apoiador) and "  " or "") .. (apoiador and "💖 Apoiador" or "")
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = vip and Color3.fromRGB(255, 215, 60) or Color3.fromRGB(255, 130, 200)
	l.TextStrokeTransparency = 0
	l.Parent = bb
	bb.Parent = cabeca
end

-- o dono do jogo (quem publicou, ou o dono do grupo) ganha todos os passes de graça
function Passes.ehDono(player)
	if table.find(Config.DONOS_EXTRAS, player.UserId) then return true end
	if game.CreatorType == Enum.CreatorType.User then
		return game.CreatorId ~= 0 and player.UserId == game.CreatorId
	elseif game.CreatorType == Enum.CreatorType.Group then
		local ok, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
		return ok and rank == 255
	end
	return false
end

local function verificarPasses(player)
	if Passes.ehDono(player) then
		player:SetAttribute("Dono", true)
		for _, passe in ipairs(Config.PASSES) do aplicarPasse(player, passe.chave) end
		return
	end
	for _, passe in ipairs(Config.PASSES) do
		if passe.id ~= 0 then
			local ok, tem = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passe.id)
			if ok and tem then aplicarPasse(player, passe.chave) end
		end
	end
	-- passes dados de presente por um admin (ficam salvos no perfil)
	local p = Dados.esperar(player, 30)
	if p and p.passesPresente then
		for chave in pairs(p.passesPresente) do
			if Config.passe(chave) then aplicarPasse(player, chave) end
		end
	end
end

Passes.aplicarPasse = aplicarPasse

function Passes.iniciar()
	Players.PlayerAdded:Connect(function(player)
		task.spawn(verificarPasses, player)
		player.CharacterAdded:Connect(function(char)
			if player:GetAttribute("Passe_VIP") or player:GetAttribute("Passe_Apoiador") then
				char:WaitForChild("Head", 10)
				Passes.tagVIP(char, player)
			end
		end)
	end)
	for _, pl in ipairs(Players:GetPlayers()) do task.spawn(verificarPasses, pl) end

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, comprou)
		if not comprou then return end
		for _, passe in ipairs(Config.PASSES) do
			if passe.id == passId then
				aplicarPasse(player, passe.chave)
				Economia.aviso(player, "Obrigado! Passe " .. passe.nome .. " ativado! 🎉", "sucesso")
				Net.get("Efeito"):FireAllClients("Confete", player)
				Dados.sujo(player)
			end
		end
	end)

	Net.get("ComprarPasse").OnServerInvoke = function(player, chave)
		local passe = type(chave) == "string" and Config.passe(chave)
		if not passe then return false end
		if passe.id == 0 then
			Economia.aviso(player, "Esse passe ainda não foi configurado (id = 0 no Config).", "erro")
			return false
		end
		if player:GetAttribute("Passe_" .. chave) then
			Economia.aviso(player, "Você já tem esse passe!", "info")
			return false
		end
		MarketplaceService:PromptGamePassPurchase(player, passe.id)
		return true
	end

	Net.get("ComprarProduto").OnServerInvoke = function(player, chave)
		for _, prod in ipairs(Config.PRODUTOS) do
			if prod.chave == chave then
				if prod.id == 0 then
					Economia.aviso(player, "Esse produto ainda não foi configurado (id = 0 no Config).", "erro")
					return false
				end
				MarketplaceService:PromptProductPurchase(player, prod.id)
				return true
			end
		end
		return false
	end

	MarketplaceService.ProcessReceipt = function(info)
		local player = Players:GetPlayerByUserId(info.PlayerId)
		if not player then return Enum.ProductPurchaseDecision.NotProcessedYet end
		local p = Dados.esperar(player, 15)
		if not p then return Enum.ProductPurchaseDecision.NotProcessedYet end
		if table.find(p.recibos, info.PurchaseId) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		local prod = Config.produtoPorId(info.ProductId)
		if not prod then
			warn("[Passes] produto desconhecido: " .. tostring(info.ProductId))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if prod.gemas then
			Economia.dar(player, "Gemas", prod.gemas, true)
			Economia.aviso(player, ("+%d gemas! Obrigado pela compra 💎"):format(prod.gemas), "sucesso")
		elseif prod.boost then
			local fim = math.max(p.boosts[prod.boost] or 0, os.time()) + prod.minutos * 60
			p.boosts[prod.boost] = fim
			Economia.aviso(player, prod.nome .. " ativado!", "sucesso")
		end
		table.insert(p.recibos, info.PurchaseId)
		while #p.recibos > 60 do table.remove(p.recibos, 1) end
		Dados.sujo(player)
		-- salva NA HORA: compra com Robux não pode se perder se o servidor cair
		if Dados.salvarAgora(player) == false and not game:GetService("RunService"):IsStudio() then
			return Enum.ProductPurchaseDecision.NotProcessedYet -- o Roblox tenta de novo (o recibo evita dar 2x)
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end

return Passes
