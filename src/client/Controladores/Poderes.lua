-- Poderes.lua (cliente) — barra de poderes dos monstros e o que cada poder faz no personagem.
-- Cada monstro da equipe empresta um poder (Shared.Poderes). Aperte Z, X, C, V, B ou N
-- (ou toque no botão) para usar. O servidor libera e cuida da recarga (Servicos/Poderes).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Poderes = require(Shared.Poderes)
local Fx = require(Shared.PoderesFx)
local Monstros = require(Shared.MonstrosAdapter)
local UI = script.Parent.Parent.UI
local T = require(UI.Tema)
local N = require(UI.Notificacoes)

local player = Players.LocalPlayer
local Ctl = {}

local TECLAS = { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V, Enum.KeyCode.B, Enum.KeyCode.N }
local NOME_TECLA = { "Z", "X", "C", "V", "B", "N" }

local pastaLocal = Instance.new("Folder")
pastaLocal.Name = "PoderesLocais"
pastaLocal.Parent = workspace

local function personagem()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hum and hum.Health <= 0 then return nil end
	return char, hum, hrp
end

local function sumir(modelo, tempo)
	for _, p in ipairs(modelo:GetDescendants()) do
		if p:IsA("BasePart") then
			TweenService:Create(p, TweenInfo.new(tempo), { Transparency = 1 }):Play()
			p.CanCollide = false
		end
	end
	Debris:AddItem(modelo, tempo + 0.1)
end

local function anel(pos, cor, tamanho)
	local a = Instance.new("Part")
	a.Shape = Enum.PartType.Cylinder
	a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch = true, false, false, false
	a.Material = Enum.Material.Neon
	a.Color = cor
	a.Transparency = 0.2
	a.Size = Vector3.new(0.3, 3, 3)
	a.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	a.Parent = pastaLocal
	local t = tamanho or 14
	TweenService:Create(a, TweenInfo.new(0.45), { Size = Vector3.new(0.3, t, t), Transparency = 1 }):Play()
	Debris:AddItem(a, 0.5)
end

local raio = RaycastParams.new()
raio.FilterType = Enum.RaycastFilterType.Exclude
raio.IgnoreWater = false
local function filtro(char)
	raio.FilterDescendantsInstances = { char, pastaLocal, workspace:FindFirstChild("PetsLocais") }
end

---------------------------------------------------------------------
-- 🪽 CARONA VOADORA
---------------------------------------------------------------------
local voo -- { att, lv, ao, fim }
local function pararVoo()
	if not voo then return end
	voo.lv:Destroy(); voo.ao:Destroy(); voo.att:Destroy()
	local _, hum = personagem()
	if hum then hum.AutoRotate = true end
	voo = nil
end

local function voar(dur, forca)
	local char, hum, hrp = personagem()
	if not hrp then return end
	pararVoo()
	local att = Instance.new("Attachment"); att.Name = "PoderVoo"; att.Parent = hrp
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.MaxForce = 1e6
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.VectorVelocity = Vector3.new(0, 30, 0)
	lv.Parent = hrp
	local ao = Instance.new("AlignOrientation")
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.MaxTorque = 1e6
	ao.Responsiveness = 25
	ao.CFrame = hrp.CFrame.Rotation
	ao.Parent = hrp
	hum.AutoRotate = false
	voo = { att = att, lv = lv, ao = ao, fim = os.clock() + dur, forca = forca, inicio = os.clock() }
	anel(hrp.Position - Vector3.new(0, 2.5, 0), Poderes.LISTA.Voo.cor, 16)
end

local function atualizarVoo()
	if not voo then return end
	local char, hum, hrp = personagem()
	if not hrp or os.clock() > voo.fim or player:GetAttribute("EmBatalha") or hum.Sit then pararVoo() return end
	local cam = workspace.CurrentCamera
	local vel = 38 * voo.forca
	local dir = hum.MoveDirection
	local olhar = cam.CFrame.LookVector
	local plano = Vector3.new(olhar.X, 0, olhar.Z)
	local vy = 0
	if dir.Magnitude > 0.1 and plano.Magnitude > 0.01 then
		-- andando para frente com a câmera olhando para cima/baixo: sobe/desce junto
		vy = dir:Dot(plano.Unit) * olhar.Y * vel
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.Space) or hum.Jump then vy += vel * 0.7 end
	if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl) then vy -= vel * 0.7 end
	if os.clock() - voo.inicio < 0.35 then vy = math.max(vy, 30) end -- decola
	local resta = voo.fim - os.clock()
	if resta < 1.5 then vy = math.min(vy, -4) end -- pousando devagar no final
	voo.lv.VectorVelocity = dir * vel + Vector3.new(0, vy, 0)
	if plano.Magnitude > 0.01 then
		local frente = dir.Magnitude > 0.1 and dir or plano.Unit
		voo.ao.CFrame = CFrame.lookAt(Vector3.zero, frente) * CFrame.Angles(math.rad(-12) * math.min(1, dir.Magnitude), 0, 0)
	end
end

---------------------------------------------------------------------
-- ❄️ CAMINHO DE GELO (o seu tem colisão; o dos outros é só visual)
---------------------------------------------------------------------
local L = Fx.LADO_GELO
local placas = {} -- [chave] = { modelo, ultimo, dono }

local function aguaEmbaixo(pos, alturaMax, char)
	filtro(char)
	local r = workspace:Raycast(Vector3.new(pos.X, pos.Y + 4, pos.Z), Vector3.new(0, -(alturaMax + 4), 0), raio)
	if r and r.Instance == workspace.Terrain and r.Material == Enum.Material.Water then
		return r.Position.Y
	end
	return nil
end

local function congelarPerto(hrp, hum, char, meu)
	local agora = os.clock()
	local pontos = { hrp.Position }
	local md = hum and hum.MoveDirection or Vector3.zero
	if md.Magnitude > 0.1 then
		table.insert(pontos, hrp.Position + md * L)
		table.insert(pontos, hrp.Position + md * L * 2)
	end
	for _, pt in ipairs(pontos) do
		local ix, iz = math.floor(pt.X / L), math.floor(pt.Z / L)
		for dx = -1, 1 do
			for dz = -1, 1 do
				local k = (ix + dx) .. "," .. (iz + dz) .. (meu and "" or ("_" .. char.Name))
				local pl = placas[k]
				if pl then
					pl.ultimo = agora
				else
					local cx, cz = (ix + dx) * L + L / 2, (iz + dz) * L + L / 2
					local y = aguaEmbaixo(Vector3.new(cx, hrp.Position.Y, cz), 14, char)
					if y then
						local m = Fx.placaGelo(CFrame.new(cx, y + 0.3, cz), meu)
						m.Parent = pastaLocal
						-- nasce "crescendo"
						local base = m.PrimaryPart
						local final = base.Size
						base.Size = Vector3.new(final.X * 0.2, final.Y, final.Z * 0.2)
						TweenService:Create(base, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Size = final }):Play()
						placas[k] = { modelo = m, ultimo = agora }
					end
				end
			end
		end
	end
end

local function derreterVelhas()
	local agora = os.clock()
	for k, pl in pairs(placas) do
		if agora - pl.ultimo > 4 then
			sumir(pl.modelo, 1.2)
			placas[k] = nil
		end
	end
end

---------------------------------------------------------------------
-- 🌊 NADO TURBO
---------------------------------------------------------------------
local nado = { forca = 1, ultimoSalto = 0, nadando = false }

local function atualizarNado(char, hum, hrp, ligado)
	if not ligado then nado.nadando = false return end
	local nadando = hum:GetState() == Enum.HumanoidStateType.Swimming
	if nadando then
		local alvo = hum.MoveDirection * (16 * 1.9 * nado.forca)
		local v = hrp.AssemblyLinearVelocity
		hrp.AssemblyLinearVelocity = Vector3.new(alvo.X, v.Y, alvo.Z):Lerp(v, 0.6)
	elseif nado.nadando and os.clock() - nado.ultimoSalto > 1.2 then
		-- saiu da água: salto de golfinho
		nado.ultimoSalto = os.clock()
		local v = hrp.AssemblyLinearVelocity
		hrp.AssemblyLinearVelocity = Vector3.new(v.X * 1.3, 55 * nado.forca, v.Z * 1.3)
		anel(hrp.Position - Vector3.new(0, 2, 0), Poderes.LISTA.Nado.cor, 12)
	end
	nado.nadando = nadando
end

---------------------------------------------------------------------
-- 🦘 PULO GIGANTE
---------------------------------------------------------------------
local pulo = { forca = 1 }
local function ligarPulo(char, hum)
	if pulo.con then pulo.con:Disconnect() end
	pulo.con = hum.StateChanged:Connect(function(_, novo)
		if novo == Enum.HumanoidStateType.Landed and Ctl.ligado("Pulo") then
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if hrp then Fx.ondaChao(hrp.Position - Vector3.new(0, 2.8, 0), Fx.ESTILO.Pulo.cores, 9 * pulo.forca, pastaLocal) end
			return
		end
		if novo ~= Enum.HumanoidStateType.Jumping or not Ctl.ligado("Pulo") then return end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		task.defer(function()
			local v = hrp.AssemblyLinearVelocity
			hrp.AssemblyLinearVelocity = Vector3.new(v.X, 88 * pulo.forca, v.Z)
			anel(hrp.Position - Vector3.new(0, 2.6, 0), Poderes.LISTA.Pulo.cor, 10)
		end)
	end)
end

---------------------------------------------------------------------
-- 🔥 JATO DE FOGO · 🍄 COGUMELO MOLA · 🌑 PASSO SOMBRIO (instantâneos)
---------------------------------------------------------------------
local function chamasAtras(hrp, tempo)
	local m = Fx.chamas(hrp.CFrame * CFrame.new(0, 0, 1.6))
	m.Parent = pastaLocal
	local fim = os.clock() + tempo
	local con
	con = RunService.RenderStepped:Connect(function()
		if os.clock() > fim or not hrp.Parent then
			con:Disconnect()
			sumir(m, 0.3)
			return
		end
		m:PivotTo(hrp.CFrame * CFrame.new(0, 0, 1.6) * CFrame.Angles(0, 0, os.clock() * 12))
	end)
end

local function jato(forca)
	local _, hum, hrp = personagem()
	if not hrp then return end
	local olhar = workspace.CurrentCamera.CFrame.LookVector
	local dir = hum.MoveDirection.Magnitude > 0.1 and hum.MoveDirection or Vector3.new(olhar.X, 0, olhar.Z)
	if dir.Magnitude < 0.01 then dir = hrp.CFrame.LookVector end
	dir = Vector3.new(dir.X, 0, dir.Z).Unit
	hrp.AssemblyLinearVelocity = dir * 85 * forca + Vector3.new(0, 60 * forca, 0)
	chamasAtras(hrp, 0.9)
	local char = hrp.Parent
	task.spawn(function()
		for i = 1, 8 do
			if not char.Parent then break end
			Fx.fantasma(char, Fx.ESTILO.Jato.cores[(i % 3) + 1], pastaLocal, 0.35)
			Fx.explosaoPixel(hrp.Position - hrp.AssemblyLinearVelocity.Unit * 2, Fx.ESTILO.Jato.cores, 3, 0.8, pastaLocal)
			task.wait(0.08)
		end
	end)
	anel(hrp.Position - Vector3.new(0, 2.5, 0), Poderes.LISTA.Jato.cor, 14)
	local cam = workspace.CurrentCamera
	TweenService:Create(cam, TweenInfo.new(0.12), { FieldOfView = 82 }):Play()
	task.delay(0.5, function() TweenService:Create(cam, TweenInfo.new(0.4), { FieldOfView = 70 }):Play() end)
end

local cogumelos = {} -- { modelo, fim, topo }
local function lancarDoCogumelo(c, hrp, forca)
	hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, 125 * forca, hrp.AssemblyLinearVelocity.Z)
	c.ultimo = os.clock()
	local chapeu = c.modelo:FindFirstChild("Chapeu")
	if chapeu then
		local orig = chapeu.Size
		TweenService:Create(chapeu, TweenInfo.new(0.08), { Size = Vector3.new(orig.X * 1.15, orig.Y * 0.6, orig.Z * 1.15) }):Play()
		task.delay(0.1, function() TweenService:Create(chapeu, TweenInfo.new(0.35, Enum.EasingStyle.Elastic), { Size = orig }):Play() end)
	end
	anel(c.topo, Poderes.LISTA.Mola.cor, 16)
	Fx.explosaoPixel(c.topo, Fx.ESTILO.Mola.cores, 10, forca, pastaLocal)
end

local function mola(forca)
	local char, hum, hrp = personagem()
	if not hrp then return end
	filtro(char)
	local r = workspace:Raycast(hrp.Position, Vector3.new(0, -12, 0), raio)
	local chao = r and r.Position or (hrp.Position - Vector3.new(0, 3, 0))
	local frente = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
	local m = Fx.cogumelo(CFrame.lookAt(chao, chao + frente), forca)
	m.Parent = pastaLocal
	local c = { modelo = m, fim = os.clock() + 10, topo = chao + Vector3.new(0, 6.6 * forca, 0), forca = forca, ultimo = 0 }
	table.insert(cogumelos, c)
	hrp.CFrame = hrp.CFrame + Vector3.new(0, 6.8 * forca, 0)
	lancarDoCogumelo(c, hrp, forca)
end

local function atualizarCogumelos(hrp)
	local agora = os.clock()
	for i = #cogumelos, 1, -1 do
		local c = cogumelos[i]
		if agora > c.fim then
			sumir(c.modelo, 0.6)
			table.remove(cogumelos, i)
		elseif hrp and agora - c.ultimo > 0.5 then
			local d = hrp.Position - c.topo
			if Vector3.new(d.X, 0, d.Z).Magnitude < 4.2 * c.forca and d.Y > -0.5 and d.Y < 4 and hrp.AssemblyLinearVelocity.Y <= 1 then
				lancarDoCogumelo(c, hrp, c.forca)
			end
		end
	end
end

local function passoSombrio(forca)
	local char, hum, hrp = personagem()
	if not hrp then return end
	local olhar = workspace.CurrentCamera.CFrame.LookVector
	local dir = hum.MoveDirection.Magnitude > 0.1 and hum.MoveDirection or Vector3.new(olhar.X, 0, olhar.Z)
	if dir.Magnitude < 0.01 then dir = hrp.CFrame.LookVector end
	dir = Vector3.new(dir.X, 0, dir.Z).Unit
	local dist = 26 * forca
	filtro(char)
	raio.IgnoreWater = true
	local r = workspace:Raycast(hrp.Position, dir * dist, raio)
	raio.IgnoreWater = false
	if r then dist = math.max(0, (r.Position - hrp.Position).Magnitude - 2.5) end
	if dist < 2 then return end
	sumir(Fx.fumaca(hrp.Position, pastaLocal), 0.8)
	Fx.fantasma(char, Fx.ESTILO.Sombra.cores[1], pastaLocal, 0.7)
	for i = 1, 3 do -- rastro de sombras pelo caminho
		local c = Fx.fantasma(char, Fx.ESTILO.Sombra.cores[2], pastaLocal, 0.4 + i * 0.1)
		c:PivotTo(c:GetPivot() + dir * dist * i / 4)
	end
	hrp.CFrame = hrp.CFrame + dir * dist
	hrp.AssemblyLinearVelocity = dir * 20
	sumir(Fx.fumaca(hrp.Position, pastaLocal), 0.8)
end

---------------------------------------------------------------------
-- ✨ AURAS ANIMADAS (cubinhos girando, partículas e rastro enquanto o poder está ligado)
---------------------------------------------------------------------
local auras = {} -- [char] = { [id] = { aura, fim } }
local function ligarAura(char, id, dur, forca)
	if not char then return end
	auras[char] = auras[char] or {}
	local velha = auras[char][id]
	if velha then Fx.pararAura(velha.aura) end
	local a = Fx.aura(char, id, forca, pastaLocal)
	if a then auras[char][id] = { aura = a, fim = os.clock() + math.max(dur, 1.2) } end
end

local function atualizarAuras(dt)
	local agora = os.clock()
	for char, lista in pairs(auras) do
		for id, it in pairs(lista) do
			if agora > it.fim or not Fx.atualizarAura(it.aura, dt) then
				Fx.pararAura(it.aura)
				lista[id] = nil
			end
		end
		if next(lista) == nil then auras[char] = nil end
	end
end

-- estouro de cubinhos + anel + tremidinha na câmera quando o poder liga
local function estouro(hrp, id, forca)
	local est = Fx.ESTILO[id]
	if not est or not hrp then return end
	Fx.explosaoPixel(hrp.Position, est.cores, math.floor(14 * forca), forca, pastaLocal)
	anel(hrp.Position - Vector3.new(0, 2.5, 0), est.cores[1], 14 * forca)
	local cam = workspace.CurrentCamera
	local fov = cam.FieldOfView
	TweenService:Create(cam, TweenInfo.new(0.08), { FieldOfView = fov + 6 }):Play()
	task.delay(0.1, function() TweenService:Create(cam, TweenInfo.new(0.3, Enum.EasingStyle.Back), { FieldOfView = fov }):Play() end)
end

---------------------------------------------------------------------
-- LIGAR UM PODER
---------------------------------------------------------------------
local fimLocal = {} -- [id] = os.clock() em que acaba (para o meu personagem)

function Ctl.ligado(id)
	return (fimLocal[id] or 0) > os.clock()
end

local function aplicar(id, info)
	local dur, forca = info.duracao, info.forca
	fimLocal[id] = os.clock() + dur
	local char, hum, hrp = personagem()
	estouro(hrp, id, forca)
	ligarAura(char, id, dur, forca)
	if id == "Voo" then
		voar(dur, forca)
	elseif id == "Gelo" then
		if hrp and hum:GetState() == Enum.HumanoidStateType.Swimming then
			hrp.CFrame = hrp.CFrame + Vector3.new(0, 3, 0)
		end
		if hrp then anel(hrp.Position - Vector3.new(0, 2.5, 0), Poderes.LISTA.Gelo.cor, 18) end
	elseif id == "Nado" then
		nado.forca = forca
	elseif id == "Pulo" then
		pulo.forca = forca
	elseif id == "Jato" then
		jato(forca)
	elseif id == "Mola" then
		mola(forca)
	elseif id == "Sombra" then
		passoSombrio(forca)
	elseif id == "QuebraTudo" then
		-- já pega o pincel na mão, no modo QUEBRAR
		local bp = player:FindFirstChildOfClass("Backpack")
		local tool = (bp and bp:FindFirstChild("Pincel")) or (player.Character and player.Character:FindFirstChild("Pincel"))
		if tool then tool:SetAttribute("Modo", "Quebrar") end
		if tool and hum and tool.Parent ~= player.Character then hum:EquipTool(tool) end
	elseif id == "Lanterna" then
		if hrp then anel(hrp.Position, Poderes.LISTA.Lanterna.cor, 20) end
	end
end

---------------------------------------------------------------------
-- BARRA DE BOTÕES
---------------------------------------------------------------------
local gui = T.gui("Poderes", 6)
local mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local barra = T.novo("Frame", { Size = UDim2.fromOffset(6 * 74, 70), Position = UDim2.new(0.5, 0, 1, mobile and -186 or -172),
	AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Parent = gui })
local lay = Instance.new("UIListLayout")
lay.FillDirection = Enum.FillDirection.Horizontal
lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
lay.Padding = UDim.new(0, 8)
lay.SortOrder = Enum.SortOrder.LayoutOrder
lay.Parent = barra
local escBarra = T.escala(barra)
if mobile then escBarra.Scale = 0.85 end

-- se o HUD compacto existir (Hud.aoLayout), a barra acompanha o tamanho e a posição do cartão do líder
do
	local okHud, Hud = pcall(require, UI.Hud)
	if okHud and type(Hud) == "table" and Hud.aoLayout then
		local function seguir(area)
			if type(area) ~= "table" or not area.baixo or area.baixo <= 0 then return end
			local e = area.escala or 1
			local vp = area.tela or workspace.CurrentCamera.ViewportSize
			escBarra.Scale = math.max(0.7, e)
			barra.Position = UDim2.fromOffset(vp.X / 2, area.baixo - 10 - 104 * e - 10)
		end
		Hud.aoLayout.Event:Connect(seguir)
		seguir(Hud.area)
		-- some junto com o botão TREINAR (menu aberto, batalha...) e volta com ele
		if Hud.aoMostrar then Hud.aoMostrar.Event:Connect(function(v) gui.Enabled = v end) end
	end
end

local dica = T.novo("Frame", { Size = UDim2.fromOffset(320, 64), Position = UDim2.new(0.5, 0, 0, -8), AnchorPoint = Vector2.new(0.5, 1),
	BackgroundColor3 = T.cores.fundo, BackgroundTransparency = 0.1, Visible = false, Parent = barra })
T.canto(dica, 12); T.borda(dica, T.cores.escuro, 3)
local dicaNome = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 24), Position = UDim2.fromOffset(8, 4), Text = "", Parent = dica })
local dicaTexto = T.novo("TextLabel", { Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 28), Text = "", Font = T.FONTE2,
	TextColor3 = Color3.fromRGB(220, 210, 255), Parent = dica })

local botoes = {} -- [id] = { botao, cobertura, contador, ... }
local disponiveis = {} -- lista de { id, estagio, monstroId, tecla }
local conhecidos = {} -- poderes que já mostrei o aviso de "novo poder"
local primeiraVez = true

local function usar(id)
	if player:GetAttribute("EmBatalha") then return end
	local b = botoes[id]
	if not b or (b.libera or 0) > os.clock() then
		if b then T.som("erro", 0.4) end
		return
	end
	if not personagem() then return end
	local ok, info = Net.get("UsarPoder"):InvokeServer(id)
	if not ok then
		if type(info) == "string" and info ~= "" then N.mostrar(info, "erro", 2) end
		return
	end
	T.som("sucesso", 0.5, 1.2)
	aplicar(id, info)
	b.ativoAte = os.clock() + info.duracao
	b.libera = os.clock() + info.duracao + info.recarga
	b.recargaTotal = info.recarga
	local esc = T.escala(b.botao)
	esc.Scale = 1.25
	T.tween(esc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
end

local function mostrarDica(d)
	if not d then dica.Visible = false return end
	local def = Poderes.LISTA[d.id]
	dicaNome.Text = def.icone .. " " .. def.nome .. "  (" .. Monstros.nome(d.monstroId, d.estagio) .. ")"
	dicaNome.TextColor3 = def.cor
	dicaTexto.Text = def.texto
	dica.Visible = true
end

local function montarBarra()
	for _, b in pairs(botoes) do b.botao:Destroy() end
	botoes = {}
	for i, d in ipairs(disponiveis) do
		if i > #TECLAS then break end
		local def = Poderes.LISTA[d.id]
		d.tecla = TECLAS[i]
		local bt = T.botao({ Size = UDim2.fromOffset(66, 66), Text = "", LayoutOrder = i, Parent = barra }, def.cor, function() usar(d.id) end)
		T.novo("TextLabel", { Size = UDim2.fromScale(0.72, 0.72), Position = UDim2.fromScale(0.14, 0.06), Text = def.icone, Parent = bt })
		if not mobile then
			local tk = T.novo("TextLabel", { Size = UDim2.fromOffset(22, 22), Position = UDim2.new(1, -4, 0, -6), AnchorPoint = Vector2.new(1, 0),
				BackgroundTransparency = 0, BackgroundColor3 = T.cores.escuro, Text = NOME_TECLA[i], Parent = bt })
			T.canto(tk, 6)
		end
		-- estrelinhas = estágio do monstro (poder mais forte)
		T.novo("TextLabel", { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 1, -17), Text = string.rep("★", d.estagio),
			TextColor3 = T.cores.amarelo, Parent = bt })
		local cobertura = T.novo("Frame", { Size = UDim2.fromScale(1, 0), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1),
			BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, ZIndex = 3, Parent = bt })
		T.canto(cobertura, 12)
		local contador = T.novo("TextLabel", { Size = UDim2.fromScale(0.8, 0.5), Position = UDim2.fromScale(0.1, 0.25), Text = "", ZIndex = 4, Parent = bt })
		-- moldura que pisca enquanto o poder está ligado
		local moldura = T.novo("Frame", { Size = UDim2.new(1, 10, 1, 10), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1, Parent = bt })
		T.canto(moldura, 16)
		local brilho = T.borda(moldura, def.cor, 0, 0)
		bt.MouseEnter:Connect(function() mostrarDica(d) end)
		bt.MouseLeave:Connect(function() mostrarDica(nil) end)
		botoes[d.id] = { botao = bt, cobertura = cobertura, contador = contador, brilho = brilho }
	end
	barra.Visible = #disponiveis > 0
end

local function lerEquipe()
	local json = player:GetAttribute("EquipeVisual")
	local ok, vis = pcall(HttpService.JSONDecode, HttpService, json or "[]")
	if not ok or type(vis) ~= "table" then return end
	local melhor = {}
	for _, v in ipairs(vis) do
		local id = Monstros.poder(v.id)
		local e = v.e or 1
		if id and (not melhor[id] or e > melhor[id].estagio) then
			melhor[id] = { id = id, estagio = e, monstroId = v.id }
		end
	end
	local antigos = {}
	for _, d in ipairs(disponiveis) do antigos[d.id] = botoes[d.id] end
	disponiveis = {}
	for _, id in ipairs(Poderes.ORDEM) do
		if melhor[id] then table.insert(disponiveis, melhor[id]) end
	end
	local recargas = {}
	for id, b in pairs(antigos) do recargas[id] = { b.libera, b.ativoAte, b.recargaTotal } end
	montarBarra()
	for id, r in pairs(recargas) do
		local b = botoes[id]
		if b then b.libera, b.ativoAte, b.recargaTotal = r[1], r[2], r[3] end
	end
	-- avisa quando ganha um poder novo
	for _, d in ipairs(disponiveis) do
		if not conhecidos[d.id] then
			conhecidos[d.id] = true
			if not primeiraVez then
				local def = Poderes.LISTA[d.id]
				N.titulo(def.icone .. " Novo poder: " .. def.nome, Monstros.nome(d.monstroId, d.estagio) .. " · " .. def.texto, def.cor, 4)
			end
		end
	end
	if primeiraVez and #disponiveis > 0 then
		task.delay(8, function()
			N.mostrar("Seus monstros têm poderes! Use os botões acima do cartão" .. (mobile and "." or " (Z, X, C...)."), "info", 5)
		end)
	end
	primeiraVez = false
end
player:GetAttributeChangedSignal("EquipeVisual"):Connect(lerEquipe)
task.spawn(lerEquipe)

UserInputService.InputBegan:Connect(function(input, processado)
	if processado then return end
	for _, d in ipairs(disponiveis) do
		if d.tecla and input.KeyCode == d.tecla then usar(d.id) return end
	end
end)

player.CharacterAdded:Connect(function(char)
	pararVoo()
	fimLocal = {}
	local hum = char:WaitForChild("Humanoid", 10)
	if hum then ligarPulo(char, hum) end
end)
if player.Character then
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	if hum then ligarPulo(player.Character, hum) end
end
player:GetAttributeChangedSignal("EmBatalha"):Connect(function()
	if player:GetAttribute("EmBatalha") then pararVoo() fimLocal = {} end
end)

---------------------------------------------------------------------
-- EFEITOS DOS OUTROS JOGADORES (só visual)
---------------------------------------------------------------------
local function ligadoNoOutro(pl, id)
	local ate = pl:GetAttribute("Poder_" .. id)
	return type(ate) == "number" and ate > workspace:GetServerTimeNow()
end

local function ouvirOutro(pl)
	if pl == player then return end
	for _, id in ipairs(Poderes.ORDEM) do
		pl:GetAttributeChangedSignal("Poder_" .. id):Connect(function()
			if not ligadoNoOutro(pl, id) then return end
			local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
			if not hrp or (hrp.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > 250 then return end
			-- aura e estouro animados também aparecem nos outros jogadores
			local forcaOutro = pl:GetAttribute("PoderForca_" .. id) or 1
			local ate = pl:GetAttribute("Poder_" .. id) or 0
			Fx.explosaoPixel(hrp.Position, Fx.ESTILO[id].cores, 10, forcaOutro, pastaLocal)
			ligarAura(pl.Character, id, math.max(0, ate - workspace:GetServerTimeNow()), forcaOutro)
			if id == "Jato" then
				chamasAtras(hrp, 0.9)
			elseif id == "Mola" then
				local f = pl:GetAttribute("PoderForca_Mola") or 1
				local m = Fx.cogumelo(CFrame.new(hrp.Position - Vector3.new(0, 3, 0)), f)
				m.Parent = pastaLocal
				task.delay(10, function() sumir(m, 0.6) end)
			elseif id == "Sombra" then
				sumir(Fx.fumaca(hrp.Position, pastaLocal), 0.8)
				task.delay(0.15, function() sumir(Fx.fumaca(hrp.Position, pastaLocal), 0.8) end)
			end
		end)
	end
end
Players.PlayerAdded:Connect(ouvirOutro)
for _, pl in ipairs(Players:GetPlayers()) do ouvirOutro(pl) end

---------------------------------------------------------------------
-- LAÇO PRINCIPAL
---------------------------------------------------------------------
local ultimoGelo = 0
RunService.RenderStepped:Connect(function(dt)
	atualizarVoo()
	atualizarAuras(dt)
	local char, hum, hrp = personagem()
	atualizarCogumelos(hrp)
	if hrp then atualizarNado(char, hum, hrp, Ctl.ligado("Nado")) end
	-- gelo: 10 vezes por segundo é suficiente
	if os.clock() - ultimoGelo > 0.1 then
		ultimoGelo = os.clock()
		if hrp and Ctl.ligado("Gelo") then congelarPerto(hrp, hum, char, true) end
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl ~= player and ligadoNoOutro(pl, "Gelo") then
				local c = pl.Character
				local h = c and c:FindFirstChild("HumanoidRootPart")
				if h and (h.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < 200 then
					congelarPerto(h, c:FindFirstChildOfClass("Humanoid"), c, false)
				end
			end
		end
		derreterVelhas()
	end
	-- botões: recarga e brilho de "ligado"
	local agora = os.clock()
	for id, b in pairs(botoes) do
		local ativo = (b.ativoAte or 0) > agora
		local resta = (b.libera or 0) - agora
		b.brilho.Thickness = ativo and (3 + math.abs(math.sin(agora * 6)) * 3) or 0
		if ativo then
			b.cobertura.Size = UDim2.fromScale(1, 0)
			b.contador.Text = tostring(math.ceil(b.ativoAte - agora))
			b.contador.TextColor3 = T.cores.verde
		elseif resta > 0 then
			b.cobertura.Size = UDim2.fromScale(1, math.clamp(resta / math.max(b.recargaTotal or 1, 0.1), 0, 1))
			b.contador.Text = tostring(math.ceil(resta))
			b.contador.TextColor3 = T.cores.branco
		else
			b.cobertura.Size = UDim2.fromScale(1, 0)
			b.contador.Text = ""
		end
	end
end)

return Ctl
