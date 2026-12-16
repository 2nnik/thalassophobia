local fs=require("@lune/fs")
local luau=require("@lune/luau")
local function load(name)
	return luau.load(fs.readFile("src/ServerScriptService/"..name..".luau"))()
end
local Dive,Incidents=load("DiveSimulation"),load("DiveIncidents")
local rng={NextNumber=function(_,low) return low end,NextInteger=function(_,low) return low end}
local fore={X=0,Y=-2,Z=-39}
local aft={X=0,Y=-2,Z=22}
local pair={pilot=fore,tech=aft}
local solo={pilot=fore}
local function state()
	local s=Dive.new("Normal",2,{},rng)
	s.depth,s.deepest=2800,2800
	return s
end
local s=state()
local d=Incidents.new(rng)
local function idle(cabin,parasite)
	d:update(s,pair,cabin,parasite)
	assert(not s.incident)
end
for _,name in {"shark","squid","swarm","fault","crawler","shoal","pursuer","boarded","systemsOffline","knockbackActive","jellyBloom"} do
	local old=s[name]
	s[name]=1
	idle()
	s[name]=old
end
for _,name in {"bunk","blackout","overheat","stalker"} do idle({[name]={}}) end
idle(nil,{isBusy=function() return true end})
s.engine=false
idle()
s.engine=true
d:update(s,{})
assert(not s.incident)
s.firstDepth={swarm=2920}
idle()
s.firstDepth={swarm=2300}
idle()
s.elapsed+=9
idle({stalker={}})
idle()
s.elapsed+=9
idle()
s.elapsed+=1
d:update(s,pair)
s.firstDepth=nil
local e=s.incident
assert(e.kind=="Wave" and e.room=="Drive" and e.nextRoom=="Bridge")
assert(not Incidents.safe("Bridge",{X=30,Y=-2,Z=-41}))
s.nextThreat,s.nextInfestation=0,0
local exposure=s.pressureExposure
for _=1,12 do Dive.step(s,.25) end
assert(s.nextThreat==3 and s.nextInfestation==3 and s.pressureExposure==exposure)
assert(not Dive.spawn(s,"shark") and not Incidents.vent(s,"Lock"))
local hits={}
local function hit(who,amount) table.insert(hits,who) assert(amount==22) end
s.engine=false
s.elapsed=e.ends
d:update(s,pair,nil,nil,hit)
assert(hits[1]=="pilot" and #hits==1 and e.room=="Bridge" and e.stage==2)
s.elapsed=e.ends
d:update(s,pair,nil,nil,hit)
assert(hits[2]=="tech" and #hits==2 and e.done)
s.elapsed=e.ends
d:update(s,pair)
assert(not s.incident)
s.engine=true
s.depth,s.deepest=7000,7000
idle()
s.elapsed+=52
idle()
s.elapsed+=10
d:update(s,pair)
e=s.incident
assert(e.kind=="Ballast" and e.total==3 and e.open.Drive)
assert(Incidents.vent(s,"Bridge") and not Incidents.vent(s,"Bridge"))
assert(not Incidents.vent(s,"Mess"))
s.elapsed=e.ends-2
d:update(s,solo)
assert(e.ends==s.elapsed+18)
local deadline=e.ends
s.elapsed+=5
d:update(s,solo)
assert(e.ends==deadline)
assert(Incidents.vent(s,"Drive"))
s.elapsed=e.ends
assert(not Incidents.vent(s,"Lock"))
d:update(s,solo)
assert(e.loss==6 and s.hull==94)
s.elapsed+=5
d:update(s,solo)
assert(not s.incident and s.hull==94)
d:begin(s,"Ballast",1)
assert(s.incident.total==2 and Incidents.vent(s,"Lock") and Incidents.vent(s,"Drive"))
assert(s.incident.loss==0 and s.incident.done and s.hull==94)
d:begin(s,"Ballast",2)
s.hull=4
s.elapsed=s.incident.ends
d:update(s,{})
assert(s.hull==1)
s.phase="Results"
d:update(s,{})
assert(not s.incident)
s=state()
d:begin(s,"Watch",2)
local eye=s.incident
local function advance()
	s.elapsed=eye.ends
	d:update(s,pair,nil,nil,hit)
end
advance()
assert(eye.scanning and eye.stage==2)
s.elapsed+=.7
d:update(s,pair)
local damage={}
local function scan(p,n) damage[p]=(damage[p] or 0)+n end
local moved={pilot={X=.3,Y=1,Z=-39},tech=fore}
for _=1,4 do
	s.elapsed+=.25
	d:update(s,moved,nil,nil,scan)
end
assert(not damage.pilot and damage.tech==14)
s.elapsed=eye.ends
d:update(s,moved,nil,nil,scan)
assert(not eye.scanning and eye.stage==3)
local side=eye.side
advance()
assert(eye.side==-side and eye.stage==4)
advance()
assert(not eye.scanning and eye.stage==5)
s.elapsed=eye.ends
d:update(s,{tech={X=2,Y=-2,Z=12},pilot=fore},nil,nil,scan)
assert(eye.done and damage.pilot==20 and damage.tech==14)
print("Stillwater grace, drift, movement cap, second pass and last shelter passed")
print("Incident timing, exclusions, safe rooms, two crew, disconnect, timeout and all-clear passed")
