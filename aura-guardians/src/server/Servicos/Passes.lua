-- Passes.lua: Game Passes e produtos (gemas). O dono do jogo ganha todos os passes.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Dados = require(script.Parent.Dados)

local Passes = {}
local donos = {} -- [player] = { Treino2x = true, ... }

local function ehDono(player)
	if game.CreatorType == Enum.CreatorType.User then
		return player.UserId == game.CreatorId
	end
	local ok, rank = pcall(function()
		return player:GetRankInGroup(game.CreatorId)
	end)
	return ok and rank == 255
end
Passes.ehDono = ehDono

function Passes.ehAdmin(player)
	if ehDono(player) then return true end
	for _, id in ipairs(Config.ADMINS) do
		if id == player.UserId then return true end
	end
	return false
end

local function publicar(player)
	local lista = {}
	for id in pairs(donos[player] or {}) do
		table.insert(lista, id)
	end
	player:SetAttribute("Passes", table.concat(lista, ","))
	if donos[player] and donos[player].VIP then
		player:SetAttribute("VIP", true)
	end
	Dados.marcar(player)
end

function Passes.tem(player, id)
	return donos[player] ~= nil and donos[player][id] == true
end

local function conferir(player)
	donos[player] = {}
	local dono = ehDono(player)
	for _, ps in ipairs(Config.PASSES) do
		if dono then
			donos[player][ps.id] = true
		elseif ps.idRoblox and ps.idRoblox > 0 then
			local ok, tem = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, ps.idRoblox)
			end)
			if ok and tem then donos[player][ps.id] = true end
		end
	end
	publicar(player)
end

function Passes.iniciar()
	Players.PlayerAdded:Connect(conferir)
	for _, pl in ipairs(Players:GetPlayers()) do
		task.spawn(conferir, pl)
	end
	Players.PlayerRemoving:Connect(function(pl)
		donos[pl] = nil
	end)

	Net.get("ComprarPasse").OnServerInvoke = function(player, tipo, id)
		local lista = tipo == "Produto" and Config.PRODUTOS or Config.PASSES
		for _, item in ipairs(lista) do
			if item.id == id then
				if not item.idRoblox or item.idRoblox <= 0 then
					return false, "This item is not on sale yet."
				end
				if tipo == "Produto" then
					MarketplaceService:PromptProductPurchase(player, item.idRoblox)
				else
					if Passes.tem(player, id) then return false, "You already own this!" end
					MarketplaceService:PromptGamePassPurchase(player, item.idRoblox)
				end
				return true
			end
		end
		return false, "?"
	end

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, idRoblox, comprou)
		if not comprou then return end
		for _, ps in ipairs(Config.PASSES) do
			if ps.idRoblox == idRoblox then
				donos[player] = donos[player] or {}
				donos[player][ps.id] = true
				Dados.aviso(player, "Thanks! " .. ps.nome .. " unlocked!", Color3.fromRGB(255, 220, 80))
				publicar(player)
			end
		end
	end)

	MarketplaceService.ProcessReceipt = function(info)
		local player = Players:GetPlayerByUserId(info.PlayerId)
		local perfil = player and Dados.get(player)
		if not perfil then return Enum.ProductPurchaseDecision.NotProcessedYet end
		for _, pr in ipairs(Config.PRODUTOS) do
			if pr.idRoblox == info.ProductId then
				perfil.gemas += pr.gemas or 0
				Dados.aviso(player, "+" .. (pr.gemas or 0) .. " 💎 Thanks!", Color3.fromRGB(120, 220, 255))
				Dados.marcar(player)
				task.spawn(Dados.salvar, player)
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

return Passes
