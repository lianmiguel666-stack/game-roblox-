RAIZ_SRC = RAIZ_SRC or "src"
WARNS = {}
local function no(caminho, pai)
  local o = {_caminho = caminho, _pai = pai}
  return setmetatable(o, {__index = function(t, k)
    if k == "Parent" then return pai end
    if k == "Name" then return (string.gsub(string.match(caminho, "([^/]+)$"), "%.lua$", "")) end
    if k == "FindFirstChild" or k == "WaitForChild" then return function(self, n) return self[n] end end
    if k == "GetFullName" then return function() return string.match(caminho, "src/.*") end end
    if k == "IsA" then return function() return false end end
    if k == "GetChildren" then return function() return {} end end
    local base = py_isdir(caminho) and caminho or string.match(caminho, "^(.*)/[^/]+$")
    local alvo = base
    if not py_isdir(caminho) and not string.match(caminho, "/init%.lua$") then return nil end
    for _, cand in ipairs({alvo .. "/" .. k .. ".lua", alvo .. "/" .. k .. ".server.lua", alvo .. "/" .. k .. ".client.lua", alvo .. "/" .. k}) do
      if py_existe(cand) then
        local filho = no(cand, t)
        rawset(t, k, filho)
        return filho
      end
    end
    return nil
  end})
end
NO = no
local cache = {}
function require(s)
  assert(type(s) == "table" and s._caminho, "require de algo que não é módulo: " .. tostring(s))
  local p = s._caminho
  if py_isdir(p) then p = p .. "/init.lua" end
  if cache[p] ~= nil then return cache[p] end
  local scriptObj = s
  if py_isdir(s._caminho) then scriptObj = no(p, s._pai) end
  local env = setmetatable({script = scriptObj}, {__index = _G, __newindex = function(t,k,v) rawset(t,k,v) end})
  local f, e = luau_load(py_ler(p), "@" .. string.match(p, "src/.*"), env)
  assert(f, e)
  cache[p] = f()
  return cache[p]
end
SRC = { shared = no(RAIZ_SRC .. "/shared"), server = no(RAIZ_SRC .. "/server"), client = no(RAIZ_SRC .. "/client") }
