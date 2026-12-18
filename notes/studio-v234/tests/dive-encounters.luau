local fs,luau=require("@lune/fs"),require("@lune/luau")
local function module(name)
	return luau.load(fs.readFile("src/ServerScriptService/Dive"..name..".luau"))()
end
local Dive,Incidents=module("Simulation"),module("Incidents")
local rng={NextInteger=function(_,lo) return lo end,NextNumber=function(_,lo) return lo end}
local function fresh(difficulty,size)
	local s=Dive.new(difficulty or "Normal",size or 2,{},rng)
	s.depth,s.deepest,s.battery=4300,4300,61
	return s,Incidents.new(rng)
end
for _,difficulty in {"Easy","Normal","Hard","Nightmare"} do
	for crew=1,4 do
		for _,case in {"fast","late","timeout","cover"} do
			local s,d=fresh(difficulty,crew)
			d:begin(s,"Bell",crew)
			local e=s.incident
			assert(not Incidents.cover(s))
			assert(Incidents.recoverCore(s) and not e.snapAt)
			s.elapsed=e.ends-.25
			assert(Incidents.recoverCore(s) and not Incidents.recoverCore(s))
			assert(e.snapAt>=s.elapsed+9 and e.ends>=e.snapAt+6)
			local snap=e.snapAt
			if case=="cover" then
				assert(Incidents.cover(s) and not Incidents.cover(s) and e.snapAt==snap+4)
				s.elapsed=snap+1
			elseif case=="late" or case=="timeout" then
				s.elapsed=snap
				d:update(s,{})
				assert(e.taken and not e.done and s.battery==61 and not Incidents.cover(s))
				s.elapsed=if case=="timeout" then e.ends else e.ends-1
			end
			e.returned=case~="timeout"
			d:update(s,{})
			assert(e.done and not Incidents.cover(s))
			assert(s.battery==(if case=="late" then 69 elseif case=="timeout" then 61 else 73))
			assert(s.hull==(if case=="timeout" then 95 else 100))
			d:update(s,{})
			assert(e.taken and e.fast==(case=="fast" or case=="cover"))
		end
	end
end
local s,d=fresh()
s.battery=98
d:begin(s,"Bell",1)
Incidents.recoverCore(s)
Incidents.recoverCore(s)
s.incident.returned=true
d:update(s,{})
assert(s.battery==100 and s.incident.reward==2)
for _,key in {"occupied","incident","jellyBloom","knockbackActive","systemsOffline","boarded"} do
	local run=fresh()
	run[key]=true
	assert(Dive.trackThreats(run))
	run[key]=nil
	run.pendingContacts={"squid"}
	run.nextThreat=0
	Dive.step(run,.25)
	assert(run.restAfterThreat and run.squid==0)
	for _=1,39 do Dive.step(run,.25) end
	assert(run.squid==0 and run.shark==0 and run.shoal==0)
	Dive.step(run,.25)
	assert(run.squid>0 and #run.pendingContacts==0)
end
s=fresh()
s.incident={}
Dive.trackThreats(s)
s.incident=nil
s.restAfterThreat=18
Dive.trackThreats(s)
assert(s.restAfterThreat==18)
s=fresh()
s.lastContact="shark"
s.bag={"squid","shark"}
s.nextThreat=0
Dive.step(s,.25)
assert(s.shark==0 and s.squid>0)
s=fresh()
assert(Dive.spawn(s,"shark") and s.passSide==-1)
s.engine=false
for _=1,97 do Dive.step(s,.25) end
assert(s.sharkPass>0 and s.shark>0)
s.engine=true
Dive.step(s,.25)
assert(s.anglerStrikes==1 and s.shark==0)
assert(Dive.spawn(s,"shark") and s.passSide==1 and s.sharkPass==0)
print("PASS: 64 salvage races, partial credit cap, queued threats, protected gaps, variety and premature restart")
