-- Config.lua
-- Configurações das animações procedurais (personagem, água e monstros).
-- As outras partes do jogo podem mudar esses valores antes de os scripts
-- de animação rodarem, ou editar direto aqui.

local Config = {}

Config.Character = {
	-- Inclinação do corpo ao correr / virar
	LeanForward = 0.11, -- radianos de inclinação para frente na velocidade normal
	LeanTurn = 0.07, -- inclinação lateral ao fazer curvas
	LeanStrafe = 0.06, -- inclinação lateral ao andar de lado

	-- Corrida com Shift (sprint). Desligue se outro sistema controlar a velocidade.
	Sprint = true,
	SprintKey = Enum.KeyCode.LeftShift,
	SprintMultiplier = 1.55,
	SprintFovBoost = 8,

	-- O pulo duplo como MECÂNICA é da thread principal (ela chama CharacterFx.playDoubleJump).
	-- Ligue isto só se quiser que o sistema de animação também faça a mecânica.
	DoubleJumpMechanic = false,
	DoubleJumpPower = 1.0,

	-- Efeitos
	RunDust = true,
	RunDustMinSpeed = 13,
	LandingDustMinFall = 28, -- velocidade de queda mínima para levantar poeira
	CameraShake = true,
	EffectsMaxDistance = 160, -- outros jogadores longe disso não geram efeitos
}

Config.Water = {
	-- Parts com esta tag (CollectionService) contam como água.
	Tag = "Agua",
	-- Parts cujo nome contém algum destes trechos (minúsculo) também contam.
	NameMatches = { "agua", "água", "water", "lago", "lagoa", "mar", "rio" },
	-- Profundidade mínima (studs) para nadar em água feita de Part. Mais raso = andar na água.
	MinSwimDepth = 4.5,
	-- Animações de natação padrão do Roblox (R15).
	SwimAnimation = "rbxassetid://507784897",
	SwimIdleAnimation = "rbxassetid://507785072",
	DiveKey = Enum.KeyCode.LeftControl,
	DiveKeyAlt = Enum.KeyCode.C,
	SurfaceColor = Color3.fromRGB(120, 205, 255),
	FoamColor = Color3.fromRGB(235, 250, 255),
}

Config.Monster = {
	-- Modelos com esta tag OU com o atributo "Locomocao" são animados automaticamente no cliente.
	Tag = "Monstro",
	MaxAnimDistance = 320, -- além disso o monstro não é atualizado (economia de desempenho)
	WalkSpeedThreshold = 0.6,
	RunSpeedThreshold = 15,
}

-- Cores por elemento (mesmos ids do src/shared/LAYOUT.md)
Config.ElementColors = {
	Fogo = Color3.fromRGB(255, 120, 40),
	Agua = Color3.fromRGB(70, 170, 255),
	Planta = Color3.fromRGB(90, 220, 90),
	Gelo = Color3.fromRGB(170, 235, 255),
	Eletrico = Color3.fromRGB(255, 230, 60),
	Sombra = Color3.fromRGB(150, 70, 220),
	Terra = Color3.fromRGB(170, 120, 70),
	Normal = Color3.fromRGB(245, 245, 245),
}

return Config
