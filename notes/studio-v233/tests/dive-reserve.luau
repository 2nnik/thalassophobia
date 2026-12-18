local fs=require("@lune/fs")
local luau=require("@lune/luau")
local calls,errors,owned,live=0,0,true,true
local market={}
function market:UserOwnsGamePassAsync(userId,pass)
	assert(userId==73 and pass==2132768447)
	calls+=1
	if errors>0 then errors-=1 error("offline") end
	if owned=="stale" then live=false return true end
	return owned
end
local Reserve=luau.load(fs.readFile("src/ServerScriptService/DiveReserve.luau"),{
	injectGlobals=true,environment={
		game={GetService=function(_,name) assert(name=="MarketplaceService") return market end},
		task={spawn=function(f) f() end,wait=function() end},warn=function() end,
	}
})()
local player={UserId=73,reserveGranted=true}
local function current() return live end
local function check(mode,lives,expected,queries)
	local before=calls
	local m={lives=lives,alive=true}
	for _=1,2 do Reserve.check(player,m,mode,current) end
	assert(m.lives==expected and calls-before==queries,mode)
	assert((m.reserveGranted==true)==(expected>lives))
end
check("Easy",math.huge,math.huge,0)
check("Nightmare",0,0,0)
check("Normal",3,4,1)
check("Hard",1,2,1)
owned=false
check("Normal",3,3,1)
owned,errors=true,2
check("Hard",1,2,3)
errors=3
check("Hard",1,1,3)
owned="stale"
check("Hard",1,1,1)
check("Normal",3,3,0)
print("PASS: ownership, difficulty, duplicates, failed lookups, retries and stale launches")

local Dive=luau.load(fs.readFile("src/ServerScriptService/DiveSimulation.luau"))()
local rng={NextNumber=function(_,lo) return lo end}
local normal=Dive.new("Normal",1,{},rng)
local crew=Dive.new("Normal",2,{Battery=true,Baffle=true,Relay=true},rng)
for _,s in {normal,crew} do Dive.step(s,1) end
assert(math.abs((100-crew.battery)/(100-normal.battery)-.8)<.0001)
assert(math.abs(crew.depth/normal.depth-.95)<.0001)
for _,s in {normal,crew} do
	s.phase,s.depth,s.shark="Ascent",9000,.5
	assert(Dive.pulse(s) and s.shark==0)
	Dive.step(s,1)
	s.squid=.5
	s.elapsed=24.99
	assert(not Dive.pulse(s))
	s.elapsed=25
	assert((Dive.pulse(s)~=false)==(s==crew))
end
assert(crew.depth==normal.depth)
normal.elapsed=33
assert(Dive.pulse(normal))
print("PASS: power savings, baffle speed, base and shortened pulse recharge")
