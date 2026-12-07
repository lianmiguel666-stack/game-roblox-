local M = MONSTROS
local fails = 0
local function check(c, msg) if not c then fails = fails + 1 print("FALHA: "..msg) end end
print("monstros:", #M.lista)
-- stats
for _, id in ipairs(M.lista) do
  for est=1,3 do for _,nv in ipairs({1,50,100}) do
    local s = M.statsNoNivel(id, nv, est)
    check(s.vida>0 and s.ataque>0 and s.defesa>0 and s.velocidade>0, "stats "..id)
  end end
  check(#M.habilidadesDisponiveis(id,1)==2 and #M.habilidadesDisponiveis(id,3)==4, "habs "..id)
  local c = M.pontosDeCaptura(id, Random.new(3))
  check(#c.pontos==c.quantidade, "captura "..id)
  local ok, custo = M.podeEvoluir(id, 15, 1)
  check(ok and custo.moedas>0, "evolucao "..id)
end
local s1 = M.statsNoNivel("Torradinho",1,1) local s2 = M.statsNoNivel("Erro404",100,3,true)
print("Torradinho nv1 e1:", s1.vida, s1.ataque, s1.defesa, s1.velocidade, " | Erro404 nv100 e3 shiny:", s2.vida, s2.ataque, s2.defesa, s2.velocidade)
-- spawn
for _, a in ipairs(M.AREAS) do
  local cont = {}
  local rng = Random.new(11)
  for i=1,20000 do local id = M.sortearSpawn(a.id, 1, rng) cont[id]=(cont[id] or 0)+1 end
  local t = {}
  for id,n in pairs(cont) do table.insert(t, string.format("%s=%.1f%%", id, n/200)) end
  table.sort(t)
  print("spawn", a.id, table.concat(t," "))
  check(M.chefeDaArea(a.id)~=nil, "chefe da area "..a.id)
end
print("vantagem Fogo>Planta", M.vantagem("Fogo","Planta"), "Fogo>Agua", M.vantagem("Fogo","Agua"), "Normal>Normal", M.vantagem("Normal","Normal"))
local h = M.Habilidades.get("Tostada")
local d = M.calcularDano(h, {ataque=20, elemento="Fogo"}, {defesa=10, elemento="Planta"}, Random.new(1))
print("dano Tostada:", d)
-- builders
local B = M.Builder
DUMP = {}
local function dump(model, key)
  local parts = {}
  for _, p in ipairs(model:GetDescendants()) do
    if p.ClassName == "Part" and p.Transparency ~= 1 then
      local c = p.CFrame
      table.insert(parts, {p.Name, c.p[1],c.p[2],c.p[3], c.r, p.Size[1],p.Size[2],p.Size[3], p.Color.R,p.Color.G,p.Color.B, p.Transparency or 0, tostring(p.Material)})
    end
  end
  DUMP[key] = parts
end
local motores = {}
for _, id in ipairs(M.lista) do
  for est=1,3 do
    WARNS = {}
    local m, partes = B.build(id, est, CFrame.new(0,0,0), {brilhante = (est==2)})
    check(#WARNS==0, id.." e"..est.." avisos: "..table.concat(WARNS," | "))
    check(m.PrimaryPart and m.PrimaryPart.Name=="Raiz", "raiz "..id)
    check(m:GetAttribute("MonstroId")==id, "attr "..id)
    local nm = {}
    for _, d in ipairs(m:GetDescendants()) do if d.ClassName=="Motor6D" then table.insert(nm, d.Name) check(d.Part0 and d.Part1, "motor "..id) end end
    table.sort(nm)
    motores[M.get(id).forma] = table.concat(nm, ",")
    for _, pn in ipairs(M.PARTES_POR_FORMA[M.get(id).forma]) do check(partes[pn], "parte captura "..pn.." em "..id) end
    local n=0 for _,d in ipairs(m:GetDescendants()) do if d.ClassName=="Part" then n=n+1 end end
    if est==1 then dump(m, id.."_1") elseif est==3 then dump(m, id.."_3") end
    if est==3 then print(string.format("%-16s partes=%3d altura e3=%.1f", id, n, m:GetAttribute("Tamanho"))) end
  end
end
for f, n in pairs(motores) do print("juntas", f, n) end
local BB = M.BossBuilder
for _, c in ipairs(M.Bosses.LISTA) do
  WARNS = {}
  local m = BB.build(c.id, CFrame.new(0,0,0))
  check(m:GetAttribute("Fase")==1, "fase1 "..c.id)
  BB.aplicarFase(m, 2) check(m:GetAttribute("Fase")==2, "fase2 "..c.id)
  BB.aplicarFase(m, 3) check(m:GetAttribute("Fase")==3, "fase3 "..c.id)
  check(BB.faseParaVida(c.id, 50, 100)==2 and BB.faseParaVida(c.id, 10, 100)==3 and BB.faseParaVida(c.id, 100, 100)==1, "faseParaVida "..c.id)
  check(#WARNS==0, c.id.." avisos: "..table.concat(WARNS," | "))
  print(string.format("chefe %-15s altura=%.1f", c.id, m:GetAttribute("Tamanho")))
  pcall(dump, m, "chefe_"..c.id)
end
print("FALHAS:", fails)
