-- teste do Aura Guardians: todos os guardiões, todos os poderes, loja, códigos, renascer, fragmentos
local RunS = game:GetService("RunService")
rawget(RunS, "_props").IsServer = function() return true end
local SV = RAIZ_SRC .. "/server/Servicos/"
local pasta = NO(RAIZ_SRC .. "/server/Servicos", SRC.server)
local function mod(n) return require(NO(SV .. n .. ".lua", pasta)) end
local Dados, Combate, Jogadores = mod("Dados"), mod("Combate"), mod("Jogadores")
local G = require(NO(RAIZ_SRC .. "/shared/Guardioes.lua", SRC.shared))
local rem = game:GetService("ReplicatedStorage").Remotes
local p = Dados.get(LOCAL)
print("perfil:", p ~= nil, "guardiao inicial:", p and p.guardiao and p.guardiao.id)
local ch = LOCAL.Character
local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
print("char:", ch ~= nil, "hrp:", hrp ~= nil)
-- perto dos bonecos
local alvos = 0
for m, info in pairs(Combate.alvos) do alvos += 1 end
print("alvos registrados:", alvos)
local boneco
for m, info in pairs(Combate.alvos) do if info.tipo == "boneco" then boneco = m break end end
if hrp and boneco then hrp.CFrame = boneco.PrimaryPart.CFrame * CFrame.new(0, 0, -5) end
local moedas0 = p.moedas
for _, def in ipairs(G.LISTA) do
	Jogadores.darGuardiao(LOCAL, def, false)
	Combate.invocar(LOCAL)
	local e = Combate.estado[LOCAL]
	for _, slot in ipairs({ "Z", "E", "R", "F" }) do
		if e then e.cd = {} e.energia = 100 e.rajadaAte = 0 end
		rem.Habilidade.OnServerEvent:Fire(LOCAL, slot, Vector3.new(0, 0, 1))
		for i = 1, 5 do RunS.Heartbeat:Fire(0.03) RunS.RenderStepped:Fire(0.03) TICK(2) end
	end
	if e then e.ultimoSoco = 0 end
	rem.Soco.OnServerEvent:Fire(LOCAL, Vector3.new(0, 0, 1))
	TICK(5)
end
print("moedas ganhas nos bonecos:", p.moedas - moedas0, "indice:", (function() local n=0 for _ in pairs(p.indice) do n+=1 end return n end)())
print("armazem:", #p.armazem)
-- loja / codigos / fragmentos / renascer
p.moedas = 100000 p.gemas = 1000
print("comprar:", rem.Comprar:InvokeServer("Fragmento5"))
print("comprar sorte:", rem.Comprar:InvokeServer("FragmentoSorte"))
print("comprar pocao:", rem.Comprar:InvokeServer("Pocao"))
print("codigo:", rem.UsarCodigo:InvokeServer("release"))
print("codigo de novo:", rem.UsarCodigo:InvokeServer("RELEASE"))
print("fragmento:", rem.UsarFragmento:InvokeServer(false))
print("sorte:", rem.UsarFragmento:InvokeServer(true))
print("equipar 1:", rem.EquiparArmazem:InvokeServer(1))
print("vender 1:", rem.SoltarArmazem:InvokeServer(1))
print("renascer sem poder:", rem.Renascer:InvokeServer())
p.stats.Forca = 2000
print("renascer:", rem.Renascer:InvokeServer(), "renasc=", p.renasc, "forca=", p.stats.Forca)
rem.EscolherStat.OnServerEvent:Fire(LOCAL, "Espirito")
for i = 1, 5 do rem.Treinar.OnServerEvent:Fire(LOCAL) end
print("treino espirito:", p.stats.Espirito, "sel", p.statSel)
-- sorteio estatístico
local cont = {}
for i = 1, 20000 do local d, r = Jogadores.sortear(require(NO(RAIZ_SRC .. "/shared/Config.lua", SRC.shared)).CHANCES.Fragmento, false) cont[d.raridade] = (cont[d.raridade] or 0) + 1 end
for k, v in pairs(cont) do print("  ", k, v / 200 .. "%") end
for i = 1, 30 do RunS.Heartbeat:Fire(0.03) RunS.RenderStepped:Fire(0.03) TICK(2) end
