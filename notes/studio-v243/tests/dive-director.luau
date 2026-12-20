-- Synthetic crews respond correctly to threats. Cabin, parasite, character physics
-- and actual client latency are outside this descent simulation.
local fs,luau=require("@lune/fs"),require("@lune/luau")
local function module(name)
	return luau.load(fs.readFile("src/ServerScriptService/Dive"..name..".luau"))()
end
local Dive,Incidents=module("Simulation"),module("Incidents")
local Bloom,Knock=module("JellyBloom"),module("Knockback")
local results,types={},{"shark","squid","crawler","fault","swarm","shoal"}
local stats={}
local function run(seed,difficulty,size)
	local prior,paired,lastPair={},false,-math.huge
	stats[difficulty]=stats[difficulty] or {contacts=0,pairs=0}
	local totals=stats[difficulty]
	local rng={}
	function rng:NextNumber(a,b)
		seed=seed*48271%2147483647
		return (a or 0)+((b or 1)-(a or 0))*seed/2147483647
	end
	function rng:NextInteger(a,b) return math.floor(self:NextNumber(a,b+1)) end
	local s=Dive.new(difficulty,size,{},rng)
	local d,bloom,knock=Incidents.new(rng),Bloom.new(rng),Knock.new(rng)
	local aboard={a={X=0,Y=0,Z=18},b={X=0,Y=0,Z=-40}}
	local pending={}
	for _,slot in d.schedule do results[slot.kind.."Planned"]=(results[slot.kind.."Planned"] or 0)+1 end
	local saw={}
	local function record(key)
		if not saw[key] then results[key]=(results[key] or 0)+1 saw[key]=true end
	end
	for _=1,6000 do
		if s.phase=="Bottom" then break end
		local busy=Dive.trackThreats(s)
		if s.jellyBloom or not busy then bloom:update(s) end
		busy=Dive.trackThreats(s)
		s.sonarOn=true
		if s.knockbackActive or not busy then knock:update(s) end
		Dive.trackThreats(s)
		d:update(s,aboard,nil,nil,function() end)
		local e=s.incident
		if e then
			record(e.kind)
			if e.kind=="Bell" and s.elapsed-e.started>28 then e.returned=true end
		end
		if s.knockbackActive then record("Knockback") end
		if s.jellyBloom then record("Bloom") end
		s.engine=s.shark==0 and s.fault==0
		s.cabinDark=s.shoal>0
		s.light,s.aim=s.squid>0,s.squidSide
		s.cracks={false,false,false}
		-- Draws are evaluated before the quarter-second of depth movement.
		local drawDepth=s.depth
		Dive.step(s,.25)
		local concurrent=(e and 1 or 0)+(s.jellyBloom and 1 or 0)+(s.knockbackActive and 1 or 0)
		for _,name in types do
			if s[name]>0 and not prior[name] then totals.contacts+=1 end
			prior[name]=s[name]>0
			if s[name]>0 then
				record(name)
				concurrent+=1
				if name=="fault" or name=="swarm" then
					pending[name]=pending[name] or s.elapsed+24
					if s.elapsed>=pending[name] then
						s[name]=0
						pending[name]=nil
					end
				end
			end
		end
		assert(concurrent<=2 and not (size==1 and prior.shark and prior.squid))
		if concurrent==2 then
			assert(difficulty~="Easy" and not e and not s.jellyBloom and not s.knockbackActive)
			assert(not prior.fault and not prior.swarm and not (prior.squid and prior.shoal))
			if not paired then
				assert(s.elapsed-lastPair>=90 and drawDepth>=3200 and drawDepth<9000)
				lastPair=s.elapsed
				totals.pairs+=1
			end
		end
		paired=concurrent==2
	end
	assert(s.phase=="Bottom","did not reach seabed")
end
local wide=table.find(require("@lune/process").args,"wide")
local seeds=if wide then 16 else 8
local count=seeds*4
for _,size in (if wide then {1,2,3,4} else {2}) do
	results,stats={},{}
	for i=1,seeds do
		for j,diff in {"Easy","Normal","Hard","Nightmare"} do run(137258*i+719*j,diff,size) end
	end
	assert(stats.Easy.pairs==0)
	for _,diff in {"Normal","Hard","Nightmare"} do assert(stats[diff].pairs>0) end
	for _,name in types do assert(results[name]==count,name.." missed a dive") end
	assert(results.Bell==count and results.Ballast==count and results.Wave==count and results.Watch==results.WatchPlanned)
	assert(results.Knockback>0 and results.Bloom>0)
	print(count,"descents, crew size",size,"contacts / pairs",stats)
end

-- Run the same scheduler section as the live Controller with competing
-- directors all requesting the first available quarter-second.
local controller=fs.readFile("src/ServerScriptService/DiveController.server.luau")
local function section(first,after)
	local i=assert(controller:find(first,1,true))
	local j=assert(controller:find(after,i+1,true))
	return controller:sub(i,j-1)
end
local tick=luau.load("local Dive,s,members,jellyBloom,cabinScares,knockback,parasite=...\n"
	..section("local function occupied(s)","local accumulator = 0")
	..section("s.crewExposed=false","if pressureRig then pressureRig:update"))
local s=Dive.new("Normal",2,{}, {NextNumber=function(_,lo) return lo end})
local crew={{alive=true,outside=false}}
local bloom={update=function() s.jellyBloom=4300 end}
local cabin={update=function(self) self.stalker=true end}
local knock={update=function() s.knockbackActive=true end}
tick(Dive,s,crew,bloom,cabin,knock)
assert(s.jellyBloom and not cabin.stalker and not s.knockbackActive)
bloom.update=function() s.jellyBloom=nil end
s.elapsed=44
tick(Dive,s,crew,bloom,cabin,knock)
assert(not s.jellyBloom and not cabin.stalker and not s.knockbackActive and s.restAfterThreat==54)
s.elapsed=55
tick(Dive,s,crew,nil,cabin,knock)
assert(cabin.stalker and not s.knockbackActive)
cabin.update=function(self) self.stalker=nil end
tick(Dive,s,crew,nil,cabin,knock)
assert(not s.knockbackActive and s.restAfterThreat==65)
s.elapsed=66
crew[1].outside=true
tick(Dive,s,crew,nil,nil,knock)
assert(not s.knockbackActive)
crew[1].outside=false
tick(Dive,s,crew,nil,nil,knock)
assert(s.knockbackActive)
print("PASS: competing Bloom, cabin, Knockback, same-tick EVA and grace periods")
