-- Pets.lua — desenha a equipe de cada jogador andando atrás dele (feito no cliente: liso e leve)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Shared = RS:WaitForChild("Shared")
local Monstros = require(Shared.MonstrosAdapter)

local Pets = {}
local pasta = Instance.new("Folder")
pasta.Name = "PetsLocais"
pasta.Parent = workspace
local porJogador = {} -- [player] = { assinatura, lista = { {modelo, anim, pos, base} } }
local local_player = Players.LocalPlayer
local ESCALA = 0.55

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function limpar(pl)
	local d = porJogador[pl]
	if not d then return end
	for _, p in ipairs(d.lista) do
		if p.anim then pcall(function() p.anim:Destroy() end) end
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
			table.insert(d.lista, { modelo = m, anim = anim, ajuste = m.PrimaryPart.Position.Y - (-500), andando = false })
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

RunService.Heartbeat:Connect(function(dt)
	local t = os.clock()
	for pl, d in pairs(porJogador) do
		local char = pl.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local escondido = not hrp or pl:GetAttribute("EmBatalha")
		for i, p in ipairs(d.lista) do
			local m = p.modelo
			if m and m.PrimaryPart then
				if escondido then
					m:PivotTo(CFrame.new(0, -500, 0))
					p.pos = nil
				else
					-- formação em leque atrás do jogador
					local n = #d.lista
					local lado = (i - (n + 1) / 2) * 4.5
					local alvo = hrp.CFrame * CFrame.new(lado, 0, 6 + math.abs(lado) * 0.3)
					local atual = p.pos or alvo.Position
					local novo = atual:Lerp(alvo.Position, math.min(1, dt * 6))
					local velocidade = (novo - atual).Magnitude / math.max(dt, 1e-3)
					params.FilterDescendantsInstances = { pasta, char }
					local r = workspace:Raycast(novo + Vector3.new(0, 6, 0), Vector3.new(0, -30, 0), params)
					local y = r and r.Position.Y or (hrp.Position.Y - 3)
					p.pos = Vector3.new(novo.X, y, novo.Z)
					local andando = velocidade > 2
					if andando ~= p.andando then
						p.andando = andando
						m:SetAttribute("AnimState", andando and "Walk" or "Idle")
					end
					-- pulinhos quando anda + flutuar parado
					-- com o módulo de animações as pernas já andam; sem ele, o pet dá pulinhos
					local pulo = Monstros.temAnimador and 0 or (andando and math.abs(math.sin(t * 10 + i)) * 0.9 or math.sin(t * 2 + i) * 0.15 + 0.15)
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
