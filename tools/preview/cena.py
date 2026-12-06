"""Monta cenas (monstros, NPCs, ilhas) num Lua 5.4 com imitações do Roblox e salva as peças em JSON.

    python3 tools/preview/cena.py tools/preview/cenas.lua saida.json

O arquivo de cenas usa  require(SRC.shared.NPCs)  etc. e define a tabela global CENAS.
"""
import os, re, sys, json
from lupa import lua54, lua_type as lupa_tipo

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, '..', '..'))

def luau2lua(code):
    out = []
    for line in code.split('\n'):
        # "x *= f(" com a chamada continuando nas linhas de baixo
        line = re.sub(r'^(\s*)([\w\.\[\]"]+) ([+\-*/])= (.*\($)', lambda m: f'{m.group(1)}{m.group(2)} = {m.group(2)} {m.group(3)} {m.group(4)}', line)
        line = re.sub(r'([\w\.\[\]"]+) ([+\-*/])= (.+?)(\s+end\b|$)',
                      lambda m: f'{m.group(1)} = {m.group(1)} {m.group(2)} ({m.group(3)}){m.group(4)}', line)
        # tipos do Luau nas funções: function f(a: number, b: string?): number  ->  function f(a, b)
        if re.search(r'\bfunction\b', line):
            line = re.sub(r'(\bfunction\b[^(]*\()([^)]*)\)(\s*:\s*[\w\.\?]+)?',
                          lambda m: m.group(1) + re.sub(r':\s*[\w\.]+\??', '', m.group(2)) + ')', line)
        out.append(line)
    return '\n'.join(out)

L = lua54.LuaRuntime(unpack_returned_tuples=True)
L.execute(open(os.path.join(RAIZ, 'tools', 'teste-monstros', 'mock.lua')).read())
L.execute(open(os.path.join(AQUI, 'mock_extra.lua'), encoding='utf-8').read())

def ler(caminho):
    return luau2lua(open(caminho, encoding='utf-8').read())
L.globals().py_ler = ler
L.globals().py_existe = os.path.exists
L.globals().py_isdir = os.path.isdir
L.globals().RAIZ_SRC = os.path.join(RAIZ, 'src')

L.execute(r'''
local cache = {}
local function no(caminho, pai)
  local o = {_caminho = caminho, _pai = pai}
  return setmetatable(o, {__index = function(t, k)
    if k == "Parent" then return pai end
    if k == "Name" then return (caminho:match("([^/]+)$"):gsub("%.lua$", "")) end
    if k == "FindFirstChild" or k == "WaitForChild" then return function(self, n) return self[n] end end
    if k == "GetFullName" then return function() return caminho:match("src/.*") end end
    if k == "IsA" then return function() return false end end
    local dir = caminho
    if not py_isdir(dir) then dir = caminho:gsub("/init%.lua$", "") end
    local base = py_isdir(caminho) and caminho or caminho:match("^(.*)/[^/]+$")
    -- filhos de um módulo-pasta (init.lua) ficam na mesma pasta
    local alvo = (py_isdir(caminho) and caminho or base)
    if caminho:match("/init%.lua$") then alvo = base end
    if not py_isdir(caminho) and not caminho:match("/init%.lua$") then return nil end
    for _, cand in ipairs({alvo .. "/" .. k .. ".lua", alvo .. "/" .. k}) do
      if py_existe(cand) then
        local filho = no(cand, t)
        rawset(t, k, filho)
        return filho
      end
    end
    return nil
  end})
end
function require(s)
  local p = s._caminho
  if py_isdir(p) then p = p .. "/init.lua" end
  if cache[p] ~= nil then return cache[p] end
  local f, e = load(py_ler(p), "@" .. p:match("src/.*"))
  assert(f, e)
  local scriptObj = s
  if py_isdir(s._caminho) then scriptObj = no(p, s._pai) ; rawset(scriptObj, "_pasta", s) end
  local env = setmetatable({script = scriptObj}, {__index = _G})
  debug.setupvalue(f, 1, env)
  cache[p] = f()
  return cache[p]
end
SRC = { shared = no(RAIZ_SRC .. "/shared"), server = no(RAIZ_SRC .. "/server") }
''')

if os.environ.get('CENA_PRE'):
    L.execute(open(os.environ['CENA_PRE']).read())
L.execute(ler(sys.argv[1]))
cenas = L.globals().CENAS
saida = []
for i in range(1, len(cenas) + 1):
    c = cenas[i]
    mundo = L.eval('Instance.new("Folder")')
    c.montar(mundo, c)
    pecas = L.eval('''function(m) local t = {}
      for _, p in ipairs(m:GetDescendants()) do
        if p.ClassName == "Part" and (p.Transparency or 0) < 1 and p.CFrame then
          local c = p.CFrame
          local forma = p.Shape and tostring(p.Shape) or "Block"
          table.insert(t, {c.p[1],c.p[2],c.p[3], c.r[1],c.r[2],c.r[3],c.r[4],c.r[5],c.r[6],c.r[7],c.r[8],c.r[9],
            p.Size[1],p.Size[2],p.Size[3], p.Color.R,p.Color.G,p.Color.B, p.Transparency or 0, tostring(p.Material), forma, p.Name})
        end
      end
      return t end''')(mundo)
    lista = []
    for j in range(1, len(pecas) + 1):
        r = pecas[j]
        lista.append([r[k] for k in range(1, 23)])
    cam = c.camera
    saida.append({
        'nome': c.nome, 'titulo': c.titulo, 'sub': c.sub or '', 'grupo': c.grupo or '',
        'chao': c.chao, 'ceu': c.ceu or 'dia',
        'camera': {k: (list(v.values()) if 'LuaTable' in type(v).__name__ else v) for k, v in cam.items()} if cam else None,
        'pecas': lista,
        'rotulos': [list(c.rotulos[k].values()) for k in range(1, len(c.rotulos) + 1)] if c.rotulos else None,
    })
    print(f"{c.nome}: {len(lista)} peças")
warns = L.globals().WARNS
for k in range(1, len(warns) + 1):
    print('AVISO', warns[k])
json.dump(saida, open(sys.argv[2], 'w'))
