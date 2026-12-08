-- Mocks mínimos da API do Roblox para testar os módulos fora do Studio
WARNS = {}
function warn(...) local t={} for i,v in ipairs({...}) do t[i]=tostring(v) end table.insert(WARNS, table.concat(t," ")) end
function math.clamp(x,a,b) if x<a then return a elseif x>b then return b end return x end
function table.clone(t) local c={} for k,v in pairs(t) do c[k]=v end return setmetatable(c, getmetatable(t)) end
function table.find(t,v) for i,x in ipairs(t) do if x==v then return i end end return nil end

-- Vector3
local V = {}
V.__index = function(v,k)
  if k=="X" then return v[1] elseif k=="Y" then return v[2] elseif k=="Z" then return v[3]
  elseif k=="Magnitude" then return math.sqrt(v[1]^2+v[2]^2+v[3]^2) end
end
local function vec(x,y,z) return setmetatable({x or 0,y or 0,z or 0},V) end
V.__add=function(a,b) return vec(a[1]+b[1],a[2]+b[2],a[3]+b[3]) end
V.__sub=function(a,b) return vec(a[1]-b[1],a[2]-b[2],a[3]-b[3]) end
V.__unm=function(a) return vec(-a[1],-a[2],-a[3]) end
V.__mul=function(a,b)
  if type(a)=="number" then a,b=b,a end
  if type(b)=="number" then return vec(a[1]*b,a[2]*b,a[3]*b) end
  return vec(a[1]*b[1],a[2]*b[2],a[3]*b[3]) end
V.__div=function(a,b) if type(b)=="number" then return vec(a[1]/b,a[2]/b,a[3]/b) end return vec(a[1]/b[1],a[2]/b[2],a[3]/b[3]) end
V.__tostring=function(v) return string.format("(%.2f,%.2f,%.2f)",v[1],v[2],v[3]) end
Vector3 = {new=vec}
Vector3.xAxis = vec(1,0,0) Vector3.yAxis = vec(0,1,0) Vector3.zAxis = vec(0,0,1) Vector3.zero = vec(0,0,0) Vector3.one = vec(1,1,1)
Vector2 = {new=function(x,y) return {x,y} end}

-- CFrame
local CF = {}
CF.__index = function(c,k)
  if k=="Position" then return vec(c.p[1],c.p[2],c.p[3])
  elseif k=="Inverse" then return function(self)
      local r=self.r
      local t={r[1],r[4],r[7], r[2],r[5],r[8], r[3],r[6],r[9]}
      local p=self.p
      local np={-(t[1]*p[1]+t[2]*p[2]+t[3]*p[3]), -(t[4]*p[1]+t[5]*p[2]+t[6]*p[3]), -(t[7]*p[1]+t[8]*p[2]+t[9]*p[3])}
      return setmetatable({p=np,r=t},CF) end
  elseif k=="X" then return c.p[1] elseif k=="Y" then return c.p[2] elseif k=="Z" then return c.p[3]
  elseif k=="PointToObjectSpace" then return function(self, v) return self:Inverse() * v end
  elseif k=="PointToWorldSpace" then return function(self, v) return self * v end
  end
end
local function cf(p,r) return setmetatable({p=p,r=r},CF) end
local I={1,0,0, 0,1,0, 0,0,1}
local function mm(a,b)
  local r={}
  for i=0,2 do for j=0,2 do
    r[i*3+j+1]=a[i*3+1]*b[j+1]+a[i*3+2]*b[3+j+1]+a[i*3+3]*b[6+j+1]
  end end
  return r
end
local function mv(r,v) return {r[1]*v[1]+r[2]*v[2]+r[3]*v[3], r[4]*v[1]+r[5]*v[2]+r[6]*v[3], r[7]*v[1]+r[8]*v[2]+r[9]*v[3]} end
CF.__mul=function(a,b)
  if getmetatable(b)==V then local q=mv(a.r,b) return vec(q[1]+a.p[1],q[2]+a.p[2],q[3]+a.p[3]) end
  local q=mv(a.r,b.p)
  return cf({q[1]+a.p[1],q[2]+a.p[2],q[3]+a.p[3]}, mm(a.r,b.r))
end
CFrame = {}
CFrame.new=function(x,y,z)
  if type(x)=="table" then return cf({x[1],x[2],x[3]},I) end
  return cf({x or 0,y or 0,z or 0},I) end
CFrame.Angles=function(rx,ry,rz)
  local cx,sx,cy,sy,cz,sz=math.cos(rx),math.sin(rx),math.cos(ry),math.sin(ry),math.cos(rz),math.sin(rz)
  local X={1,0,0, 0,cx,-sx, 0,sx,cx}
  local Y={cy,0,sy, 0,1,0, -sy,0,cy}
  local Z={cz,-sz,0, sz,cz,0, 0,0,1}
  return cf({0,0,0}, mm(mm(X,Y),Z))
end
CFrame.identity=cf({0,0,0},I)

-- Color3
local C = {}
C.__index = {
  Lerp=function(a,b,t) return Color3.new(a.R+(b.R-a.R)*t, a.G+(b.G-a.G)*t, a.B+(b.B-a.B)*t) end,
  ToHSV=function(c)
    local r,g,b=c.R,c.G,c.B local mx,mn=math.max(r,g,b),math.min(r,g,b) local d=mx-mn local h=0
    if d>0 then if mx==r then h=((g-b)/d)%6 elseif mx==g then h=(b-r)/d+2 else h=(r-g)/d+4 end h=h/6 end
    return h, (mx==0) and 0 or d/mx, mx end,
}
Color3 = {}
Color3.new=function(r,g,b) return setmetatable({R=r or 0,G=g or 0,B=b or 0},C) end
Color3.fromRGB=function(r,g,b) return Color3.new(r/255,g/255,b/255) end
Color3.fromHSV=function(h,s,v)
  local i=math.floor(h*6) local f=h*6-i local p,q,t=v*(1-s),v*(1-f*s),v*(1-(1-f)*s) i=i%6
  local m={{v,t,p},{q,v,p},{p,v,t},{p,q,v},{t,p,v},{v,p,q}} local x=m[i+1]
  return Color3.new(x[1],x[2],x[3]) end

ColorSequence={new=function(...) return {...} end}
NumberSequence={new=function(...) return {...} end}
NumberSequenceKeypoint={new=function(...) return {...} end}
NumberRange={new=function(...) return {...} end}
Enum=setmetatable({}, {__index=function(_,a) return setmetatable({}, {__index=function(_,b) return a.."."..b end}) end})

Random={new=function(seed)
  local s=seed or 1
  local o={}
  local function nxt() s=(s*1103515245+12345)%2147483648 return s/2147483648 end
  function o:NextNumber() return nxt() end
  function o:NextInteger(a,b) return a+math.floor(nxt()*(b-a+1)) end
  return o end}

-- Instance
local INST = {}
local function children(self) return rawget(self,"_children") end
INST.__index=function(self,k)
  local props=rawget(self,"_props")
  if props[k]~=nil then return props[k] end
  if k=="Position" and props.CFrame then return props.CFrame.Position end
  if INST[k] then return INST[k] end
  for _,c in ipairs(children(self)) do if c.Name==k then return c end end
  return nil
end
INST.__newindex=function(self,k,v)
  local props=rawget(self,"_props")
  if k=="Parent" then
    local old=props.Parent
    if old then local ch=children(old) for i,c in ipairs(ch) do if c==self then table.remove(ch,i) break end end end
    if v then table.insert(children(v),self) end
  end
  props[k]=v
end
function INST.SetAttribute(self,k,v) rawget(self,"_attr")[k]=v end
function INST.GetAttribute(self,k) return rawget(self,"_attr")[k] end
function INST.GetChildren(self) local t={} for i,c in ipairs(children(self)) do t[i]=c end return t end
function INST.GetDescendants(self) local t={} local function rec(o) for _,c in ipairs(children(o)) do table.insert(t,c) rec(c) end end rec(self) return t end
function INST.FindFirstChild(self,n) for _,c in ipairs(children(self)) do if c.Name==n then return c end end end
function INST.IsA(self,c) return self.ClassName==c or (c=="BasePart" and self.ClassName=="Part") end
function INST.Destroy(self) self.Parent=nil end
function INST.GetScale(self) return rawget(self,"_scale") or 1 end
function INST.ScaleTo(self,s) rawset(self,"_scale",s) end
function INST.GetBoundingBox(self)
  local mn={1e9,1e9,1e9} local mx={-1e9,-1e9,-1e9}
  for _,d in ipairs(self:GetDescendants()) do
    if d.ClassName=="Part" and d.CFrame then
      local s=d.Size
      for _,sx in ipairs({-1,1}) do for _,sy in ipairs({-1,1}) do for _,sz in ipairs({-1,1}) do
        local w=d.CFrame*vec(sx*s[1]/2,sy*s[2]/2,sz*s[3]/2)
        for i=1,3 do mn[i]=math.min(mn[i],w[i]) mx[i]=math.max(mx[i],w[i]) end
      end end end
    end
  end
  return CFrame.new((mn[1]+mx[1])/2,(mn[2]+mx[2])/2,(mn[3]+mx[3])/2), vec(mx[1]-mn[1],mx[2]-mn[2],mx[3]-mn[3])
end
Instance={new=function(class)
  local o=setmetatable({_props={ClassName=class, Name=class}, _children={}, _attr={}}, INST)
  return o end}
workspace=Instance.new("Workspace")
