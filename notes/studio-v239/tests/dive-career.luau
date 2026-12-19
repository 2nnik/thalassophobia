local fs = require("@lune/fs")
local luau = require("@lune/luau")
local receipt = 0
local entropyCalls = 0
local persisted = {}
local store = {}
function store:GetAsync(key) return persisted[key] end
function store:UpdateAsync(key, write)
	-- Simulate an optimistic write retried against the same uncommitted profile.
	local function copy(record)
		if type(record) ~= "table" then return record end
		local result = {}
		for k, v in pairs(record) do result[k] = copy(v) end
		return result
	end
	write(copy(persisted[key]))
	persisted[key] = write(copy(persisted[key]))
	return persisted[key]
end
local services = {
	Players = {},
	RunService = {IsStudio = function() return false end},
	DataStoreService = {GetOrderedDataStore = function() return {} end, GetDataStore = function() return store end},
	HttpService = {GenerateGUID = function()
		receipt += 1
		return tostring(receipt)
	end},
}
local function session()
	return luau.load(fs.readFile("src/ServerScriptService/DiveLobbyProfiles.luau"),{
		injectGlobals=true,environment={
			script={Parent={DiveCareer="career"}},
			require=function() return luau.load(fs.readFile("src/ServerScriptService/DiveCareer.luau"))() end,
			game={GameId=1,GetService=function(_,k) return services[k] end},
			typeof=type,Random={new=function() return {} end},
			task={spawn=function(fn) fn() end},
		}
	})()
end
local p={UserId=71,Parent=true,SetAttribute=function(self,k,v) self[k]=v end,
	GetAttribute=function(self,k) return self[k] end}
local profiles=session()
local function record() return select(6,profiles.view(p)) end

local C=luau.load(fs.readFile("src/ServerScriptService/DiveCareer.luau"))()
local function career() return select(7,profiles.view(p)) end
profiles.load(p)
assert(career().rank==1 and career().active=="Air" and career().order=="Sounding")
profiles.selectKit(p,"Wake",true)
profiles.selectKit(p,"Trauma",false)
assert(receipt==0)
local short=profiles.award(p,5,nil,{depth=900})
assert(short.xp==5 and short.bonus==0 and career().order=="Sounding")
local clear=profiles.award(p,215,"Normal",{depth=10000,artifact=true,win=true})
assert(clear.rank==2 and clear.xp==265 and clear.bonus==25 and career().order=="Lock cycle")
assert(profiles.view(p)==245 and career().xp==270)
profiles.selectKit(p,"Trauma",true)
profiles.selectKit(p,"Trauma",true)
assert(profiles.view(p)==145 and profiles.kit(p)=="Trauma" and career().xp==270)
profiles.selectKit(p,"Air",false)
profiles.selectKit(p,"Trauma",false)
profiles=session()
profiles.load(p)
assert(career().active=="Trauma" and profiles.view(p)==145 and record().returns==1)
local miss=profiles.award(p,10,nil,{depth=1500})
assert(not miss.done and career().order=="Hold fast")
local lost=profiles.award(p,40,nil,{depth=5500,down=true})
assert(not lost.done and career().order=="Damage control")
assert(profiles.award(p,40,nil,{depth=5000,repaired=true}).done)
assert(profiles.award(p,100,nil,{depth=10000,artifact=true}).done)
assert(not profiles.award(p,100,nil,{depth=10000,artifact=true}).done)
assert(career().order=="Sounding")
local legacy={returns=5,bestDepth=10000,money=12,kit="Wake",kits={}}
C.normalize(legacy)
assert(legacy.xp==850 and legacy.kit=="Air")
C.select(legacy,"Power",true)
assert(legacy.kit=="Air" and legacy.money==12)
legacy.money=500
C.select(legacy,"Power",true)
legacy.returns=20
C.normalize(legacy)
assert(legacy.xp==850 and legacy.money==275 and legacy.kit=="Power")
local d={returns=0,bestDepth=0,money=0}
C.normalize(d)
for i=1,12 do
	local result=C.score(d,215,{depth=10000,artifact=true,eva=true,repaired=true,win=true})
	assert(result.done)
	C.apply(d,result)
	d.money+=215+result.bonus
	for _,kit in C.view(d).kits do
		if not kit.owned then C.select(d,kit.id,true) end
	end
end
for _,kit in C.view(d).kits do assert(kit.owned) end
assert(d.money==12*240-1925)
local s={phase="Descent",battery=24,hull=39,cracks={true,true,true},breaches={1,0,0},catchup=.83}
local function member(id) return {kit=id,alive=true,oxygen=17,maxOxygen=80} end
local a=member("Air")
assert(not C.trigger(s,a))
a.outside=true
assert(C.trigger(s,a) and a.oxygen==35)
a.oxygen=10
a.alive=false
a.alive=true
assert(not C.trigger(s,a) and a.oxygen==10)
local h={Health=0,MaxHealth=100}
local m=member("Trauma")
assert(not C.trigger(s,m,h))
h.Health=35
assert(C.trigger(s,m,h) and h.Health==60)
assert(C.trigger(s,member("Power")) and s.battery==34)
s.battery=20
assert(not C.trigger(s,member("Power")) and s.battery==20)
assert(C.trigger(s,member("Brace")) and s.hull==53)
assert(C.trigger(s,member("Seal")) and s.cracks[1] and not s.cracks[2] and s.cracks[3])
local w=member("Wake")
assert(not C.trigger(s,w))
s.phase="Ascent"
w.intakeId=1
assert(not C.trigger(s,w))
w.intakeId=nil
assert(C.trigger(s,w) and math.abs(s.catchup-.63)<.00001)
assert(not C.trigger(s,member("Wake")))
print("PASS: orders, credit/XP math, migration, all unlocks, reconnect, team caps and six ability triggers")

