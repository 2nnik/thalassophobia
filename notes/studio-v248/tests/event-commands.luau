-- Offline, no real players, group service or Studio session required.
local fs,luau=require("@lune/fs"),require("@lune/luau")
local function read(name)
	return fs.readFile("src/ServerScriptService/Dive"..name..".luau")
end
local function module(name) return luau.load(read(name))() end
local Commands,Dive=module("EventCommands"),module("Simulation")
local Bloom,Knockback,Incidents=module("JellyBloom"),module("Knockback"),module("Incidents")
local rng={NextNumber=function(_,a) return a or .1 end,NextInteger=function(_,a) return a end}
local p,other={},{}
local function scene(duo)
	local s=Dive.new("Normal",duo and 2 or 1,{},rng)
	s.sonarOn,s.depth=true,10
	local crew={[p]={alive=true}}
	if duo then crew[other]={alive=true} end
	local cabin={stalkerAts={.5,.8}}
	for method,flag in {startBunk="bunk",startOverheat="overheat",startBlackout="blackout",startStalker="stalker"} do
		cabin[method]=function(self,state) assert(state==s) self[flag]={} end
	end
	return {state=s,round=9,members=crew,dive=Dive,cabin=cabin,parasite={isBusy=function() return false end},
		rig={director=Incidents.new(rng),position=function(_,_,m) return m.alive and not m.outside end},
		bloom=Bloom.new(rng),knockback=Knockback.new(rng)}
end
local contacts={Angler="shark",Squid="squid",Crawler="crawler",Barnacles="swarm",Shoal="shoal",Thruster="fault"}
local cabins={Bunk="bunk",Overheat="overheat",Blackout="blackout",Hollow="stalker"}
local seen,n={},0
local panel=fs.readFile("src/StarterPlayerScripts/DiveEventPanel.luau")
for key in panel:gmatch('%{"(%w+)","') do
	assert(not seen[key] and Commands.known(key),key)
	seen[key],n=true,n+1
	for _,duo in {true,false} do
		local ctx=scene(duo)
		local s=ctx.state
		assert(Commands.start(ctx,p,key,9))
		if contacts[key] then
			assert(s[contacts[key]]>0,key)
			if key=="Thruster" then assert(not s.engine and Dive.repairThruster(s,s.faultSide)) end
		elseif cabins[key] then assert(ctx.cabin[cabins[key]])
		elseif key=="Bloom" then assert(s.jellyBloom==10 and ctx.bloom.used)
		elseif key=="Knockback" then assert(s.knockbackActive and ctx.knockback.stage=="Stalking")
		elseif key=="Crack" then assert(table.find(s.cracks,true))
		elseif key=="Breach" then assert(s.systemsOffline and Dive.patchBreach(s,1))
		else
			assert(s.incident.kind==key)
			if key=="Ballast" then assert(s.incident.total==(duo and 3 or 2)) end
			for _,slot in ctx.rig.director.schedule do assert(slot.kind~=key) end
		end
		assert(not Commands.start(ctx,p,"Wave",9))
	end
end
assert(n==18,tostring(n))
local ctx=scene()
assert(not Commands.start(ctx,p,"Wave",8))
assert(not Commands.start(ctx,other,"Wave",9))
assert(not Commands.start(ctx,p,{},9))
assert(not Commands.start(ctx,p,"SetDepth",9))
assert(not Dive.spawn(ctx.state,"shark"))
for k,v in {boarding=true,pendingIntakes=true,phase="Results",shark=.1,jellyBloom=500,incident={},systemsOffline=true,engine=false,depth=9500} do
	local x=scene()
	x.state[k]=v
	assert(not Commands.start(x,p,"Wave",9),k)
end
ctx.members[p].alive=false
assert(not Commands.start(ctx,p,"Wave",9))
ctx=scene(true)
ctx.members[other].outside=true
assert(not Commands.start(ctx,p,"Wave",9))
ctx.members[other].outside=false
ctx.state.sonarOn=false
assert(not Commands.start(ctx,p,"Knockback",9))
ctx.parasite.isBusy=function() return true end
assert(not Commands.start(ctx,p,"Bloom",9))
ctx=scene()
ctx.state.phase,ctx.state.depth="Ascent",5000
assert(not Commands.start(ctx,p,"Bloom",9))
ctx.state.depth=8000
assert(not Commands.start(ctx,p,"Squid",9))
assert(Commands.start(ctx,p,"Bloom",9))
ctx.state.depth=5200
ctx.bloom:update(ctx.state,ctx.parasite)
assert(not ctx.state.jellyBloom)
ctx=scene()
assert(Commands.start(ctx,p,"Bell",9))
ctx.state.elapsed,ctx.state.incident=9,nil
assert(not Commands.start(ctx,p,"Bell",9))
ctx=scene()
assert(Commands.start(ctx,p,"Crack",9))
ctx.state.elapsed=7
assert(Commands.start(ctx,p,"Wave",9))

local service={}
local member,rank=true,253
function service:GetRolesInGroupAsync(user,group)
	assert(user==17 and group==80)
	if rank==0 then error("unavailable") end
	return {IsMember=member,Roles={{Rank=5},{Rank=rank}}}
end
local function groupAdmin() return Commands.groupAdmin(service,17,80,254) end
assert(not groupAdmin())
rank=254 assert(groupAdmin())
rank=255 assert(groupAdmin())
member=false assert(not groupAdmin())
member,rank=true,0 assert(not groupAdmin())

-- Exercise the actual remote callback, including a stale admin flag.
local bridge=read("Cmdr.server"):match("(local remote=Instance.new.-)remote%.Parent=")
local calls=0
local players={PlayerRemoving={Connect=function() end}}
local game={GetService=function() return {FindFirstChild=function() return {
	Invoke=function(_,action,key,user,round)
		assert(action=="StartEvent" and key=="Wave" and user.UserId==17 and round==9)
		calls+=1
		return true,"ok"
	end} end} end}
local function request(flag)
	local handler=luau.load("local Events,Players,Instance,groupAdmin,game=...\n"..bridge.."\nreturn remote.OnServerInvoke")(Commands,players,{new=function()return {} end},groupAdmin,game)
	local user={UserId=17,Parent=players,GetAttribute=function()return flag end}
	return function(key) return handler(user,key,9) end
end
rank=253 assert(not request(true)("Wave"))
rank=254 assert(not request(false)("Wave"))
local go=request(true)
assert(not go("Unknown"))
assert(go("Wave"))
assert(not go("Wave"))
assert(calls==1)
print(n,"buttons passed in solo + duo fixtures, permission and round checks passed")
