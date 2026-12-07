import re, sys, os, json
from lupa import lua54
SRC = sys.argv[1]
def luau2lua(code):
    out=[]
    for line in code.split('\n'):
        line=re.sub(r'([\w\.\[\]"]+) ([+\-*/])= (.+?)(\s+end\b|$)', lambda m: f'{m.group(1)} = {m.group(1)} {m.group(2)} ({m.group(3)}){m.group(4)}', line)
        out.append(line)
    return '\n'.join(out)
L = lua54.LuaRuntime(unpack_returned_tuples=True)
L.execute(open(os.path.join(os.path.dirname(__file__),'mock.lua')).read())
# imitações extras (CFrame.lookAt, Enum, Random...) usadas pelas prévias
L.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','preview','mock_extra.lua'), encoding='utf-8').read())
mods = {}
files = {'init':'init.lua','MonsterData':'MonsterData.lua','Habilidades':'Habilidades.lua','BossData':'BossData.lua','MonsterBuilder':'MonsterBuilder.lua','BossBuilder':'BossBuilder.lua','MonstrosNovos':'MonstrosNovos.lua','MonstrosExtras':'MonstrosExtras.lua','MonstrosFeras':'MonstrosFeras.lua','DetalhesElemento':'DetalhesElemento.lua','Anatomia':'Anatomia.lua','CorposChefes':'CorposChefes.lua','ChefesMar':'ChefesMar.lua'}
loaders = {}
for name, f in files.items():
    code = luau2lua(open(os.path.join(SRC,f)).read())
    err = L.execute('return function(n, src, chunk) py_loaders = py_loaders or {} local f,e=load(src,chunk) py_loaders[n]=f return e end')(name, code, '@'+f)
    if err:
        print('SYNTAX', err); sys.exit(1)
L.execute('''
local cache = {}
local scripts = {}
local parent = {}
local function mk(name)
  local s = setmetatable({_name=name}, {__index=function(t,k)
     if k=="Parent" then return parent end
     return scripts[k] end})
  return s
end
for _,n in ipairs({"MonsterData","Habilidades","BossData","MonsterBuilder","BossBuilder","MonstrosNovos","MonstrosExtras","MonstrosFeras","DetalhesElemento","Anatomia","CorposChefes","ChefesMar"}) do scripts[n]=mk(n) end
setmetatable(parent, {__index=function(t,k) return scripts[k] end})
local initScript = setmetatable({_name="init"}, {__index=function(t,k) return scripts[k] end})
local realrequire = require
function require(s)
  local n = s._name
  if cache[n] ~= nil then return cache[n] end
  local f = py_loaders[n]
  local sc = (n=="init") and initScript or scripts[n]
  local env = setmetatable({script=sc}, {__index=_G})
  debug.setupvalue(f, 1, env)
  cache[n] = f()
  return cache[n]
end
MONSTROS = require(initScript)
''')
L.execute(open(os.path.join(os.path.dirname(__file__),'tests.lua')).read())

import json
d=L.globals().DUMP
out={}
for k in d.keys():
    parts=[]
    for _,p in d[k].items():
        row=[p[i] for i in range(1,14)]
        row[4]=[row[4][i] for i in range(1,10)]
        parts.append(row)
    out[k]=parts
json.dump(out, open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'dump.json'),'w'))
