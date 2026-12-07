-- Pets.lua — desenha a equipe de cada jogador andando AO LADO dele (feito no cliente: liso e leve).
-- Quando um monstro usa o poder dele (Shared.Poderes), ele muda de lugar: carrega o jogador voando,
-- vai na frente congelando a água, flutua no ombro com a lanterna...
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Shared = RS:WaitForChild("Shared")
local Monstros = require(Shared.MonstrosAdapter)
local Poderes = require(Shared.Poderes)
local PoderesFx = require(Shared.PoderesFx)

local Pets = {}
local pasta = Instance.new("Folder")
pasta.Name = "PetsLocais"
pasta.Parent = workspace
local porJogador = {} -- [player] = { assinatura, lista = { {modelo, anim, pos, base} } }
local local_player = Players.LocalPlayer
local ESCALA = 0.55

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = false -- na água o monstro fica boiando em cima

local function limpar(pl)
	local d = porJogador[pl]
	if not d then return end
	for _, p in ipairs(d.lista) do
		if p.anim then pcall(function() p.anim:Destroy() end) end
		if p.luz then p.luz:Destroy() end
		if p.modelo then p.modelo:Destroy() end
	end
	porJogador[pl] = nil
end

local function construir(pl)
	local json = pl:GetAttribute("EquipeVisual")
	local d = porJogador[pl]
	if d and d.assinatura == json then return end
	limpar(pl)
	if not json or json == "" then return end
	local ok, vis = pcall(HttpService.JSONDecode, HttpService, json)
	if not ok or type(vis) ~= "table" then return end
	d = { assinatura = json, lista = {} }
	porJogador[pl] = d
	for i, v in ipairs(vis) do
		local okM, m = pcall(Monstros.construir, v.id, v.e or 1, CFrame.new(0, -500, 0), { brilhante = v.b == 1, escala = ESCALA })
		if okM and m then
			m.Name = pl.Name .. "_Pet" .. i
			for _, p in ipairs(m:GetDescendants()) do
				if p:IsA("BasePart") then p.CanQuery = (pl == local_player) end
			end
			m:SetAttribute("Dono", pl.UserId)
			m:SetAttribute("PetLocal", true)
			m:SetAttribute("Lider", v.l == 1)
			m:SetAttribute("AnimState", "Idle")
			m.Parent = pasta
			local anim = Monstros.animador(m)
			local voa = Monstros.locomocao and Monstros.locomocao(v.id) == "voa"
			table.insert(d.lista, { modelo = m, anim = anim, ajuste = m.PrimaryPart.Position.Y - (-500), voa = voa })
		end
	end
end

local function aoJogador(pl)
	pl:GetAttributeChangedSignal("EquipeVisual"):Connect(function() construir(pl) end)
	construir(pl)
end
Players.PlayerAdded:Connect(aoJogador)
for _, pl in ipairs(Players:GetPlayers()) do aoJogador(pl) end
Players.PlayerRemoving:Connect(limpar)

-- posição de cada monstro em volta do jogador: { lado (x), atrás (z) }
-- os dois primeiros ficam bem do lado, os outros um pouco mais atrás (em leque)
local LUGARES = {
	{ 4.5, 0.5 }, { -4.5, 0.5 }, { 8, 3 }, { -8, 3 }, { 5.5, 7 }, { -5.5, 7 }, { 0, 9 }, { 10, 8 }, { -10, 8 },
}

local function poderLigado(pl, id)
	local ate = pl:GetAttribute("Poder_" .. id)
	return type(ate) == "number" and ate > workspace:GetServerTimeNow()
end

-- monstro que está usando um poder agora (para mudar o lugar e o jeito dele)
local function poderDoSlot(pl, slot)
	for _, id in ipairs(Poderes.ORDEM) do
		if pl:GetAttribute("PoderSlot_" .. id) == slot and poderLigado(pl, id) then return id end
	end
	return nil
end

local function aoUsarPoder(pl, id)
	local d = porJogador[pl]
	local slot = pl:GetAttribute("PoderSlot_" .. id)
	local p = d and slot and d.lista[slot]
	if not p or not p.modelo then return end
	p.festa = os.clock() -- pulinho de alegria
	if p.anim then pcall(function() p.anim:Celebrate() end) end
end

local function ouvirPoderes(pl)
	for _, id in ipairs(Poderes.ORDEM) do
		pl:GetAttributeChangedSignal("Poder_" .. id):Connect(function()
			if poderLigado(pl, id) then aoUsarPoder(pl, id) end
		end)
	end
end
Players.PlayerAdded:Connect(ouvirPoderes)
for _, pl in ipairs(Players:GetPlayers()) do ouvirPoderes(pl) end

local function luzDoPet(p, ligada, forca)
	local m = p.modelo
	if ligada and not p.luz then
		p.luz = PoderesFx.luz(m.PrimaryPart, forca)
	elseif not ligada and p.luz then
		p.luz:Destroy()
		p.luz = nil
	end
end

local LONGE = 350
RunService.Heartbeat:Connect(function(dt)
	local t = os.clock()
	for pl, d in pairs(porJogador) do
		local char = pl.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local escondido = not hrp or pl:GetAttribute("EmBatalha")
		-- DESEMPENHO: monstros de outros jogadores longe da câmera ficam guardados (não mexe neles todo quadro)
		if not escondido and pl ~= local_player then
			local cam = workspace.CurrentCamera
			if cam and (hrp.Position - cam.CFrame.Position).Magnitude > LONGE then escondido = true end
		end
		for i, p in ipairs(d.lista) do
			local m = p.modelo
			if m and m.PrimaryPart then
				if escondido then
					if not p.guardado then
						p.guardado = true
						m:PivotTo(CFrame.new(0, -500, 0))
						p.pos = nil
						p.estado = nil
						luzDoPet(p, false)
					end
				else
					p.guardado = false
					local poder = poderDoSlot(pl, i)
					local lugar = LUGARES[i] or { (i % 2 == 0 and -1 or 1) * (4 + i), 6 + i }
					local alvo
					local voando = p.voa
					local subir = 0
					if poder == "Voo" then
						-- carona: o monstro fica em cima da cabeça, segurando o jogador
						alvo = hrp.CFrame * CFrame.new(0, 5.6, 0.2)
						voando = true
					elseif poder == "Gelo" then
						-- vai na frente soprando gelo no caminho
						alvo = hrp.CFrame * CFrame.new(0, 0, -6)
					elseif poder == "Lanterna" then
						-- flutua no ombro iluminando tudo
						alvo = hrp.CFrame * CFrame.new(2.5, 0, 1)
						voando = true
						subir = 3.5
					else
						alvo = hrp.CFrame * CFrame.new(lugar[1], 0, lugar[2])
					end
					luzDoPet(p, poder == "Lanterna", pl:GetAttribute("PoderForca_Lanterna"))
					local atual = p.pos or alvo.Position
					if (atual - alvo.Position).Magnitude > 80 then atual = alvo.Position end -- ficou muito longe: aparece do lado
					local rapidez = poder == "Voo" and 25 or 7
					local novo = atual:Lerp(alvo.Position, math.min(1, dt * rapidez))
					local velocidade = (novo - atual).Magnitude / math.max(dt, 1e-3)
					local y
					if poder == "Voo" then
						y = alvo.Position.Y - 3
					else
						params.FilterDescendantsInstances = { pasta, char, workspace:FindFirstChild("PoderesLocais") }
						local r = workspace:Raycast(Vector3.new(novo.X, hrp.Position.Y + 6, novo.Z), Vector3.new(0, -30, 0), params)
						y = r and r.Position.Y or (hrp.Position.Y - 3)
						if voando then y += 2.5 + subir end
					end
					p.pos = Vector3.new(novo.X, y, novo.Z)
					local andando = velocidade > 2
					local estado = poder == "Voo" and "Run" or (andando and "Walk" or "Idle")
					if estado ~= p.estado then
						p.estado = estado
						m:SetAttribute("AnimState", estado)
					end
					-- pulinhos quando anda + flutuar parado
					-- com o módulo de animações as pernas já andam; sem ele, o pet dá pulinhos
					local pulo = Monstros.temAnimador and 0 or (andando and math.abs(math.sin(t * 10 + i)) * 0.9 or math.sin(t * 2 + i) * 0.15 + 0.15)
					if voando then pulo += math.sin(t * 3 + i) * 0.5 end
					if p.festa and t - p.festa < 0.6 then
						pulo += math.sin((t - p.festa) / 0.6 * math.pi) * 3
					end
					local olhar = hrp.CFrame.LookVector
					local cf = CFrame.lookAt(p.pos, p.pos + Vector3.new(olhar.X, 0, olhar.Z))
					m:PivotTo(cf + Vector3.new(0, p.ajuste + pulo, 0))
				end
			end
		end
	end
end)

-- o pet líder do jogador local, para clicar nele e treinar
function Pets.ehMeuPet(inst)
	local a = inst
	while a and a ~= workspace do
		if a:IsA("Model") and a:GetAttribute("PetLocal") then
			return a:GetAttribute("Dono") == local_player.UserId, a
		end
		a = a.Parent
	end
	return false, nil
end

return Pets
