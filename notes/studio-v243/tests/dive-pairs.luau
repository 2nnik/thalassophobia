-- Force a recurring draw with a predictable choice of follow-up.
local fs,luau=require("@lune/fs"),require("@lune/luau")
local Dive=luau.load(fs.readFile("src/ServerScriptService/DiveSimulation.luau"))()
local rng={}
function rng:NextNumber(a,b) return a or 0 end
function rng:NextInteger(a,b) return b end
local function draw(difficulty,crew,phase,depth)
	local s=Dive.new(difficulty,crew,{},rng)
	s.depth,s.deepest=depth or 5000,depth or 5000
	s.phase=phase or "Descent"
	s.nextThreat=0
	s.bag={"shark"}
	Dive.step(s,.25)
	assert(s.shark>0)
	return s
end
local function advance(s)
	for _=1,21 do Dive.step(s,.25) end
end
local easy=draw("Easy",2)
assert(not easy.followUp)
for _,difficulty in {"Normal","Hard","Nightmare"} do
	local solo=draw(difficulty,1)
	assert(solo.followUp.other=="shoal")
	advance(solo)
	assert(solo.shark>0 and solo.shoal>0 and solo.squid==0)
	local crew=draw(difficulty,2)
	assert(crew.followUp.other=="squid" and crew.squid==0)
	advance(crew)
	assert(crew.shark>0 and crew.squid>0 and not crew.followUp)
	assert(crew.nextThreat<easy.nextThreat)
	for _,change in {
		{ableCrew=1},{crewExposed=true},{occupied=true},{hull=42},{battery=20},
		{shark=0},{systemsOffline=true},{knockbackActive=true},{jellyBloom=5700},
		{pendingContacts={"swarm"}},{cooldowns={squid=200}},{incident={kind="Ballast"}},
	} do
		local s=draw(difficulty,2)
		for k,v in change do s[k]=v end
		advance(s)
		assert(not s.followUp and s.squid==0 and s.shoal==0)
	end
	assert(not draw(difficulty,2,"Ascent").followUp)
	assert(not draw(difficulty,2,"Descent",9150).followUp)
end
local manual=luau.load(fs.readFile("src/StarterPlayerScripts/DiveFieldManual.luau"))()
assert(manual.sections[4][1]=="Events" and #manual.sections[4][2]>=15 and #manual.contacts>=11)
print("PASS: solos, two-player pairs, aborted approaches, resource and recovery guards, manual")
