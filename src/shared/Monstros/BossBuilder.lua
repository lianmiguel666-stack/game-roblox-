--[[
	BossBuilder  (ReplicatedStorage.Shared.Monstros.BossBuilder)

		local BossBuilder = require(ReplicatedStorage.Shared.Monstros).BossBuilder
		local chefe = BossBuilder.build("ReiTorradao", CFrame.new(0, 0, 0), { pai = workspace.Bosses })
		...
		BossBuilder.aplicarFase(chefe, 2)   -- chame quando a vida passar do limite da fase

	O modelo segue a mesma estrutura do MonsterBuilder (Raiz + Motor6D), só que gigante.
	Atributos extras: BossId, Fase (1..3), Area, Nivel.
	Cada fase muda a cor dos olhos (neon), liga aura/fogo e na fase 3 o chefe cresce 10%.
]]

local BossData = require(script.Parent.BossData)
local Builder = require(script.Parent.MonsterBuilder)
local Anatomia = require(script.Parent.Anatomia)
local CorposChefes = require(script.Parent.CorposChefes)

local BossBuilder = {}
BossBuilder.FRENTE_MAX = 11 -- studs que o chefe pode passar para a frente do ponto dele

function BossBuilder.build(bossId, cframe, opts)
	local chefe = BossData.get(bossId)
	assert(chefe, "Chefe inexistente: " .. tostring(bossId))
	opts = table.clone(opts or {})
	opts.semAura = true
	-- corpo de bicho de verdade (CorposChefes). opts.anatomico = false volta ao modelo antigo.
	local corpo = opts.anatomico ~= false and CorposChefes.get(chefe.id)
	if corpo then
		local p = table.clone(corpo)
		p.cores = table.clone(corpo.cores)
		local cf0 = cframe or CFrame.new()
		local optsA = { escala = corpo.escala * (opts.escala or 1), pai = false, ancorado = opts.ancorado, nome = "Chefe_" .. chefe.id }
		local ok, model, partes = pcall(Anatomia.build, corpo.plano, p, cf0, optsA)
		-- bichos compridos: empurra para trás para a frente (boca/patas) não passar de FRENTE_MAX studs
		-- do ponto pedido (na arena o monstro do jogador fica a 18 studs na frente)
		if ok and model then
			local frente = Anatomia.frente(model, cf0)
			local limite = opts.frenteMax or BossBuilder.FRENTE_MAX
			if frente > limite then
				model:Destroy()
				ok, model, partes = pcall(Anatomia.build, corpo.plano, p, cf0 * CFrame.new(0, 0, frente - limite), optsA)
			end
		end
		if ok and model then
			model:SetAttribute("BossId", chefe.id)
			model:SetAttribute("Area", chefe.area)
			model:SetAttribute("Nivel", chefe.nivel)
			model:SetAttribute("Elemento", chefe.elemento)
			model:SetAttribute("Raridade", "Mitico")
			model:SetAttribute("Locomocao", (corpo.plano == "ave" or corpo.plano == "manta" or corpo.plano == "abelha") and "voa"
				or ((corpo.plano == "peixe") and "nada" or "anda"))
			model:SetAttribute("Fase", 0)
			local pai = opts.pai
			if pai == nil then pai = workspace end
			if pai then model.Parent = pai end
			BossBuilder.aplicarFase(model, 1)
			return model, partes
		end
		warn("[BossBuilder] corpo anatômico falhou, usando o antigo: " .. tostring(model))
	end
	local spec = table.clone(chefe)
	spec.nomeModelo = "Chefe_" .. chefe.id
	spec.estagioVisual = 3 -- chefes ganham listras, ombreiras e emblema
	-- chefes usam a escala própria; o estágio fica 1 para não multiplicar de novo
	local model, partes = Builder.buildSpec(spec, 1, cframe or CFrame.new(), opts)
	model:SetAttribute("BossId", chefe.id)
	model:SetAttribute("Area", chefe.area)
	model:SetAttribute("Nivel", chefe.nivel)
	model:SetAttribute("Elemento", chefe.elemento)
	model:SetAttribute("Locomocao", chefe.forma == "voador" and "voa" or "anda")
	model:SetAttribute("Fase", 0)
	BossBuilder.aplicarFase(model, 1)
	return model, partes
end

local function limparEfeitosFase(model)
	for _, d in ipairs(model:GetDescendants()) do
		if d:GetAttribute("EfeitoFase") then d:Destroy() end
	end
end

local function marcar(inst)
	inst:SetAttribute("EfeitoFase", true)
	return inst
end

function BossBuilder.aplicarFase(model, fase)
	local chefe = BossData.get(model:GetAttribute("BossId"))
	if not chefe then return end
	fase = math.clamp(fase, 1, #chefe.fases)
	if model:GetAttribute("Fase") == fase then return end
	local def = chefe.fases[fase]
	model:SetAttribute("Fase", fase)
	model:SetAttribute("NomeFase", def.nome)
	limparEfeitosFase(model)

	local escala = model:GetAttribute("Escala") or 1
	local corpo = model:FindFirstChild("Corpo")
	local cabeca = model:FindFirstChild("Cabeca")

	-- olhos brilhando na cor da fase
	for _, nome in ipairs({ "PupilaE", "PupilaD", "PupilaCorE", "PupilaCorD", "PupilaTopo" }) do
		local p = model:FindFirstChild(nome)
		if p then
			p.Color = def.corOlhos or p.Color
			p.Material = fase >= 2 and Enum.Material.Neon or Enum.Material.SmoothPlastic
		end
	end

	if fase >= 2 and corpo then
		local luz = marcar(Instance.new("PointLight"))
		luz.Color = def.corOlhos or Color3.new(1, 1, 1)
		luz.Range = 10 * escala
		luz.Brightness = fase == 3 and 3 or 1.5
		luz.Parent = corpo

		local pe = marcar(Instance.new("ParticleEmitter"))
		pe.Color = ColorSequence.new(def.corOlhos or Color3.new(1, 1, 1))
		pe.LightEmission = 1
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4 * escala), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new(0.1, 1)
		pe.Lifetime = NumberRange.new(0.6, 1.2)
		pe.Rate = fase == 3 and 40 or 15
		pe.Speed = NumberRange.new(2 * escala, 4 * escala)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Parent = corpo
	end

	if fase == 3 then
		if cabeca then
			local fogo = marcar(Instance.new("Fire"))
			fogo.Color = def.corOlhos or Color3.fromRGB(255, 80, 30)
			fogo.SecondaryColor = Color3.fromRGB(255, 220, 120)
			fogo.Size = 4 * escala
			fogo.Heat = 10
			fogo.Parent = cabeca
		end
		if not model:GetAttribute("Cresceu") then
			model:SetAttribute("Cresceu", true)
			pcall(function()
				model:ScaleTo(model:GetScale() * 1.1)
			end)
		end
	end
end

-- Ajuda: qual fase deveria estar ativa com essa vida
function BossBuilder.faseParaVida(bossId, vida, vidaMax)
	local chefe = BossData.get(bossId)
	return BossData.faseParaVida(chefe, vida / math.max(1, vidaMax))
end

return BossBuilder
