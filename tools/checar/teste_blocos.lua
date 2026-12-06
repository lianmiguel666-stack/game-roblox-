local Blocos = require(SRC.server.Servicos.Blocos)
local Config = require(SRC.shared.Config)
local pasta = Blocos.pasta
local function n() return #pasta:GetChildren() end
print("pecas inicio", n())
local B = Blocos.LARGURA
local cor = Config.CORES_PINCEL[3].cor
local feitos = 0
for i = 0, 7 do for j = 0, 7 do if Blocos.pintarEm(Vector3.new(150 + i * B, 0, 120 + j * B), cor) then feitos += 1 end end end
print("pintados", feitos, "pecas depois de pintar", n())
local q = 0
for i = 0, 3 do if Blocos.quebrarEm(Vector3.new(300 + i * B, 0, 300)) then q += 1 end end
print("quebrados", q, "pecas", n())
local t0 = os.clock() while os.clock() - t0 < 4.5 do end
for i = 1, 5 do TICK(1) end
print("pecas depois de juntar", n())
-- borracha
for i = 0, 7 do for j = 0, 7 do Blocos.pintarEm(Vector3.new(150 + i * B, 0, 120 + j * B), nil) end end
t0 = os.clock() while os.clock() - t0 < 4.5 do end
for i = 1, 5 do TICK(1) end
print("pecas depois da borracha + juntar", n())
