local luau,fs=require("@lune/luau"),require("@lune/fs")
local Dive=luau.load(fs.readFile("src/ServerScriptService/DiveSimulation.luau"))()
local Incidents=luau.load(fs.readFile("src/ServerScriptService/DiveIncidents.luau"))()
local rng={NextInteger=function(_,a)return a end,NextNumber=function(_,a)return a end}
local function boarded(diff,size)
	local s=Dive.new(diff,size,{},rng)
	s.phase,s.depth,s.deepest="Bottom",10000,10000
	s.nextThreat,s.nextInfestation,s.nextCrack=0,0,math.huge
	for i=1,3 do
		assert(Dive.releaseSeal(s,i,1))
		s.elapsed=s.sealWave.ends
		assert(Dive.resolveSeal(s))
	end
	assert(Dive.pickup(s))
	s.elapsed=s.recoveryDeadline-.5
	s.pursuer=.95
	assert(Dive.reboard(s))
	assert(s.nextThreat==s.elapsed+42 and s.nextInfestation==math.huge)
	return s
end
local function advance(s,seconds)
	for _=1,seconds*4 do Dive.step(s,.25) end
end
for _,diff in {"Easy","Normal","Hard","Nightmare"} do
	for size=1,4 do
		for _,depth in {9500,4200} do
			local s=boarded(diff,size)
			s.depth=depth
			s.nextThreat=math.huge
			s.launchUntil=nil
			s.catchup=.91
			assert(Dive.spawn(s,"shark"))
			s.engine=false
			local start=s.elapsed
			repeat Dive.step(s,.25) until s.shark==0 or s.phase=="Results" or s.elapsed-start>40
			assert(s.phase=="Ascent" and s.shark==0 and s.catchup==.91 and s.anglerStrikes==0)
			advance(s,7)
			assert(s.catchup==.91)
			s.engine=true
			advance(s,11)
			assert(s.catchup==0 and s.phase=="Ascent")
		end
		local s=boarded(diff,size)
		advance(s,41)
		assert(s.shark==0 and s.squid==0 and s.swarm==0 and s.crawler==0 and (s.shoal or 0)==0)
		s.nextThreat=math.huge
		assert(Dive.spawn(s,"shark") and Dive.pulse(s) and s.shark==0)
		assert(Dive.spawn(s,"squid") and not Dive.pulse(s))
		s.elapsed+=32
		assert(Dive.pulse(s) and s.squid==0)
		s.elapsed+=32
		s.catchup=.7
		s.engine=false
		assert(Dive.pulse(s))
		advance(s,6)
		assert(s.catchup<.43)
		advance(s,8)
		assert(s.catchup>.43)
	end
end
local s=Dive.new("Normal",1,{},rng)
local d=Incidents.new(rng)
s.depth,s.deepest,s.battery=4500,4500,60
d:begin(s,"Bell",1)
advance(s,15)
assert(s.depth==4500 and not Dive.spawn(s,"shark"))
s.incident.returned=true
local battery=s.battery
d:update(s,{})
assert(s.battery==battery+8)
advance(s,5)
d:update(s,{})
assert(not s.incident)
advance(s,1)
assert(s.depth>4500)
d:begin(s,"Bell",2)
s.elapsed=s.incident.ends
d:update(s,{})
assert(s.hull==95 and s.incident.done)
print("Salvage stop, reward, timeout and restart, 32 protected angler passes and 16 ascent pulse/cooldown cases passed")
