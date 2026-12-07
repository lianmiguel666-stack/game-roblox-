-- Transporte.lua — barcos, viagem rápida entre ilhas, lançador para o céu e descoberta de ilhas
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ilhas = require(Shared.Ilhas)
local Net = require(Shared.Net)
local Barcos = require(Shared.Barcos)
local Dados = require(script.Parent.Dados)
local Economia = require(script.Parent.Economia)
local Mapa = require(script.Parent.Mapa)
local Interacoes = require(script.Parent.Interacoes)

local Transporte = {}
local barcos = {}
local pastaBarcos

---------------------------------------------------------------------
-- BARCO
---------------------------------------------------------------------
-- O visual do barco fica em Shared/Barcos.lua (cores de cada ilha, VIP dourado)
local function construirBarco(cf, vip, tema)
	local m, banco = Barcos.construir(cf, { vip = vip, tema = tema })
	local raiz = m.PrimaryPart
	-- rastro de espuma
	local att0 = Instance.new("Attachment"); att0.Position = Vector3.new(-5, -0.8, 10); att0.Parent = raiz
	local att1 = Instance.new("Attachment"); att1.Position = Vector3.new(5, -0.8, 10); att1.Parent = raiz
	local trail = Instance.new("Trail")
	trail.Attachment0 = att0
	trail.Attachment1 = att1
	trail.Lifetime = 1.2
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new(0.3, 1)
	trail.Parent = raiz
	-- física: o piloto controla a velocidade (o cliente dono simula)
	local att = Instance.new("Attachment")
	att.Name = "Controle"
	att.Parent = raiz
	local lv = Instance.new("LinearVelocity")
	lv.Name = "Velocidade"
	lv.Attachment0 = att
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.MaxForce = 1e7
	lv.VectorVelocity = Vector3.zero
	lv.Parent = raiz
	local ao = Instance.new("AlignOrientation")
	ao.Name = "Direcao"
	ao.Attachment0 = att
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.MaxTorque = 1e8
	ao.Responsiveness = 25
	ao.CFrame = cf - cf.Position
	ao.Parent = raiz
	m:SetAttribute("Velocidade", vip and Config.BARCO_VELOCIDADE_VIP or Config.BARCO_VELOCIDADE)
	return m, banco
end

local function removerBarco(player)
	local b = barcos[player]
	if b then
		barcos[player] = nil
		if b.Parent then b:Destroy() end
	end
end

local function pegarBarco(player, ilhaId)
	local d = Mapa.dados[ilhaId]
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not d or not d.porto or not hum or player:GetAttribute("EmBatalha") then return end
	removerBarco(player)
	local vip = Economia.temPasse(player, "VIP")
	local cfBase = d.porto.barco
	local barco, banco = construirBarco(cfBase, vip, ilhaId)
	barco:SetAttribute("Dono", player.UserId)
	barco.Parent = pastaBarcos
	barcos[player] = barco
	pcall(function() barco.PrimaryPart:SetNetworkOwner(player) end)
	task.wait(0.1)
	banco:Sit(hum)
	Net.get("BarcoControle"):FireClient(player, barco)
	-- barco parado sem piloto VOLTA PARA O PORTO (some do mar): 2 minutos parado,
	-- ou bem antes se o dono foi para longe. Assim não sobra barco esquecido pesando no servidor.
	task.spawn(function()
		local vazio = 0
		local PARADO = Config.BARCO_TEMPO_PARADO or 120
		local LONGE = Config.BARCO_TEMPO_LONGE or 20
		while barco.Parent and barcos[player] == barco do
			task.wait(2)
			if not barco.Parent then break end
			if banco.Occupant == nil then vazio += 2 else vazio = 0 end
			local longe = false
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not hrp or (hrp.Position - barco:GetPivot().Position).Magnitude > 150 then longe = true end
			if vazio >= PARADO or (longe and vazio >= LONGE) then
				removerBarco(player)
				pcall(Economia.aviso, player, "⛵ Your boat went back to the port.", "info")
				break
			end
		end
	end)
end

---------------------------------------------------------------------
-- VIAGEM RÁPIDA
---------------------------------------------------------------------
local function teleportar(player, pos)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp then return false end
	if hum and hum.SeatPart then hum.Sit = false; task.wait(0.1) end
	char:PivotTo(CFrame.new(pos + Vector3.new(0, 4, 0)))
	return true
end

function Transporte.pracaDe(ilha)
	return Vector3.new(ilha.centro.X, (ilha.flutuante and ilha.centro.Y or 6) + 1, ilha.centro.Z + 18)
end

---------------------------------------------------------------------
-- DESCOBERTA DE ILHAS
---------------------------------------------------------------------
local function verificarIlhas()
	for _, pl in ipairs(Players:GetPlayers()) do
		local p = Dados.perfil(pl)
		local char = pl.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if p and hrp then
			local ilha = Ilhas.naPosicao(hrp.Position)
			local id = ilha and ilha.id or "Mar"
			if pl:GetAttribute("IlhaAtual") ~= id then
				pl:SetAttribute("IlhaAtual", id)
			end
			if ilha and not p.ilhasVisitadas[ilha.id] then
				p.ilhasVisitadas[ilha.id] = true
				local gemas = Economia.dar(pl, "Gemas", 5 + ilha.indice * 2, true)
				Net.get("IlhaNova"):FireClient(pl, ilha.id, gemas)
				Dados.sujo(pl)
			end
		end
	end
end

function Transporte.iniciar()
	pastaBarcos = Instance.new("Folder")
	pastaBarcos.Name = "Barcos"
	pastaBarcos.Parent = workspace

	Interacoes.registrar("Barco", function(player, prompt)
		pegarBarco(player, prompt:GetAttribute("Ilha"))
	end)
	Net.get("PegarBarco").OnServerInvoke = function(player, ilhaId)
		if type(ilhaId) ~= "string" then return false end
		pegarBarco(player, ilhaId)
		return true
	end

	Net.get("ViajarPara").OnServerInvoke = function(player, ilhaId)
		local p = Dados.perfil(player)
		local ilha = type(ilhaId) == "string" and Ilhas.porId[ilhaId]
		if not p or not ilha then return false end
		if player:GetAttribute("EmBatalha") then return false end
		if not p.ilhasVisitadas[ilhaId] then
			Economia.aviso(player, "You haven't discovered that island yet! Go by boat first.", "erro")
			return false
		end
		removerBarco(player)
		return teleportar(player, Transporte.pracaDe(ilha))
	end

	-- LANÇADORES (para o Céu, Lua, Nebulosa e de volta ao Prado)
	-- Antes só o evento Touched ligava o lançador, e ele às vezes não dispara no servidor.
	-- Agora o servidor também confere 5x por segundo quem está em cima de um lançador,
	-- pede para o Roblox já carregar o destino (StreamingEnabled) e, se o voo falhar,
	-- coloca o jogador lá do mesmo jeito.
	local cooldown = {}
	local pads = {}
	local function lancar(pl, pad)
		if not pl or not pad or not pad.Parent then return end
		if cooldown[pl] and os.clock() - cooldown[pl] < 6 then return end
		if pl:GetAttribute("EmBatalha") then return end
		local char = pl.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 or hum.SeatPart then return end
		local ilha = Ilhas.porId[pad:GetAttribute("Destino") or "Ceu"]
		if not ilha then return end
		cooldown[pl] = os.clock()
		local destino = Transporte.pracaDe(ilha)
		-- carrega o chão do destino antes de o jogador chegar (se o jogo usa StreamingEnabled)
		task.spawn(function() pcall(function() pl:RequestStreamAroundAsync(destino, 8) end) end)
		Net.get("Lancar"):FireClient(pl, destino, ilha.id)
		-- plano B: se em 9 segundos ele não chegou na ilha, o servidor leva
		task.delay(9, function()
			if not pl.Parent then return end
			local c = pl.Character
			local hrp = c and c:FindFirstChild("HumanoidRootPart")
			if not hrp then return end
			local onde = Ilhas.naPosicao(hrp.Position)
			if (not onde or onde.id ~= ilha.id) and (hrp.Position - destino).Magnitude > 60 then
				warn(("[Lançador] %s não chegou em %s, levando pelo servidor"):format(pl.Name, ilha.id))
				pcall(function() pl:RequestStreamAroundAsync(destino, 5) end)
				c:PivotTo(CFrame.new(destino + Vector3.new(0, 4, 0)))
			end
		end)
	end
	local function ligarLancador(pad)
		if not pad:IsA("BasePart") or pads[pad] then return end
		pads[pad] = true
		pad.Touched:Connect(function(hit)
			local char = hit:FindFirstAncestorOfClass("Model")
			lancar(char and Players:GetPlayerFromCharacter(char), pad)
		end)
	end
	CollectionService:GetInstanceAddedSignal("Lancador"):Connect(ligarLancador)
	CollectionService:GetInstanceRemovedSignal("Lancador"):Connect(function(pad) pads[pad] = nil end)
	for _, pad in ipairs(CollectionService:GetTagged("Lancador")) do ligarLancador(pad) end
	task.spawn(function()
		while true do
			task.wait(0.2)
			for pad in pairs(pads) do
				if pad.Parent then
					local pp = pad.Position
					local raio = math.max(pad.Size.Y, pad.Size.Z) / 2 + 1.5 -- o cilindro está "deitado": Y e Z são o diâmetro
					for _, pl in ipairs(Players:GetPlayers()) do
						local c = pl.Character
						local hrp = c and c:FindFirstChild("HumanoidRootPart")
						if hrp then
							local d = hrp.Position - pp
							if d.X * d.X + d.Z * d.Z < raio * raio and d.Y > -2 and d.Y < 7 then
								lancar(pl, pad)
							end
						end
					end
				else
					pads[pad] = nil
				end
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(pl)
		removerBarco(pl)
		cooldown[pl] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(1.5)
			verificarIlhas()
		end
	end)
end

Transporte.teleportar = teleportar
return Transporte
