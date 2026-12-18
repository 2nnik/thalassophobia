assert(game.PlaceId==133428803360145 and game.GameId==10777975725 and not game:GetService("RunService"):IsRunning(),"Expected Thalassa Edit")
local root=game.ServerScriptService
local medical=root.DiveMedical.Source
local head=medical:sub(1,assert(string.find(medical,"local function clearBleeding",1,true))-1)
local Medical=assert(loadstring(head.."return stock end return Medical"))()
local Breach=assert(loadstring(root.DiveBreach.Source))()
local controller=root.DiveController.Source
local patches={}
for line,boost in controller:gmatch("(m%.breachRepair=Breach%.newChallenge[^\n]+)%s+(if m%.trait==\"Welder\"[^\n]+)") do
	table.insert(patches,assert(loadstring("local Breach,s,m,patchSection,thrusterSide=... "..line.." "..boost.." return m.breachRepair")))
end
assert(#patches==2)
for _,diff in {"Easy","Normal","Hard","Nightmare"} do
	for n=1,4 do
		local crew=table.create(n,true)
		assert(Medical.start(crew,diff,nil,nil,nil,true)==Medical.start(crew,diff,nil,nil,nil,false)+2)
	end
	for _,patch in patches do
		local normal=patch(Breach,{difficulty=diff},{trait=""},1,1)
		local welder=patch(Breach,{difficulty=diff},{trait="Welder"},1,1)
		assert(welder.window==normal.window*1.25)
		for _,challenge in {normal,welder} do
			local strike=challenge.targets[1].at+normal.window*1.12
			local result=Breach.hit(challenge,{id=challenge.id,index=1,time=strike},strike,0)
			assert(result==(challenge==welder and "Hit" or "Miss"))
		end
	end
end
return "Passed isolated stock formula for 1–4 players plus hull and thruster hit validation on all difficulties"
