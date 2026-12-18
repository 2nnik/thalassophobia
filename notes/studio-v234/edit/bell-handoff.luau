assert(game.PlaceId==133428803360145 and game.GameId==10777975725 and not game:GetService("RunService"):IsRunning(),"Expected Thalassa Edit")
local r=game.ServerScriptService
local Dive=assert(loadstring(r.DiveSimulation.Source))()
local Incidents=assert(loadstring(r.DiveIncidents.Source))()
local code=r.DiveSalvage.Source
code='local Dive, Incidents=...\n'..code:sub((assert(code:find('local TweenService=',1,true))))
code=code:gsub("a:Play%(%)","")
local Salvage=assert(loadstring(code))(Dive,Incidents)
local function actor()
	local p={Character=Instance.new("Model")}
	Instance.new("Humanoid",p.Character)
	local root=Instance.new("Part",p.Character)
	root.Name="HumanoidRootPart"
	return p
end
local function test(late)
	local scene=Instance.new("Folder")
	local hull=Instance.new("Part",scene)
	hull.Name="HullMotion"
	local s=Dive.new("Normal",3,{})
	local d=Incidents.new()
	s.elapsed,s.depth,s.deepest,s.battery=220,4470,4470,66
	d:begin(s,"Bell",3)
	local e=s.incident
	local a,b,c=actor(),actor(),actor()
	local members={[a]={alive=true,outside=true,tetherSlot=1},[b]={alive=true,outside=true,tetherSlot=2},[c]={alive=true}}
	local rig=Salvage.new(scene,function() end)
	rig:update(s,members)
	a.Character.HumanoidRootPart.Position=Vector3.new(25,0,0)
	b.Character.HumanoidRootPart.Position=Vector3.new(28,0,0)
	rig:swim(s,members,.1)
	rig:update(s,members)
	assert(rig.fish[a] and rig.fish[b] and rig.switch.Enabled)
	c.Character.HumanoidRootPart.CFrame=rig.switch.Parent.CFrame
	rig:interact(s,c,members[c],rig.switch)
	assert(rig.ready==234)
	local first=next(rig.cores)
	rig:interact(s,a,members[a],first)
	assert(e.cores==0)
	for _,p in {a,b} do
		local q,core=next(rig.cores)
		p.Character.HumanoidRootPart.CFrame=core.CFrame
		rig:interact(s,p,members[p],q)
		rig:interact(s,p,members[p],q)
	end
	assert(e.cores==2 and e.rising and e.snapAt==231)
	rig:swim(s,members,.1)
	rig:update(s,members)
	assert(rig.switch.Enabled and rig.ready==s.elapsed)
	rig:interact(s,c,members[c],rig.switch)
	assert(e.covered and e.snapAt==235)
	rig:interact(s,c,members[c],rig.switch)
	assert(e.snapAt==235)
	members[a].outside=false
	e.banked=true
	rig:swim(s,members,.1)
	assert(not e.returned)
	if late then
		s.elapsed=235
		d:update(s,{})
		rig:update(s,members)
		assert(e.taken and not e.done and rig.bell and not next(rig.fish))
		s.elapsed+=.6
		rig:update(s,members)
		assert(not rig.bell)
	else
		s.elapsed=234.75
	end
	members[b].outside=false
	rig:swim(s,members,.1)
	d:update(s,{})
	rig:update(s,members)
	assert(e.returned and e.fast==not late and e.done and not rig.switch.Enabled)
	assert(s.battery==(if late then 74 else 78))
	rig:destroy()
	for p in members do p.Character:Destroy() end
	scene:Destroy()
end
test(false)
test(true)
return "Passed two simulated divers plus pulse operator, missed grabs, stale prompts, early pulse, bonus pulse, waiting for teammate, fast and late rewards"
