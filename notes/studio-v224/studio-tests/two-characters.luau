local d=assert(loadstring(game.ServerScriptService.DiveIncidents.Source))()
local f=game.ServerScriptService.DivePressureRig.Source:gsub('local Incidents=require[^\n]+','local Incidents=...')
local rig=assert(loadstring(f))(d)
local site=Instance.new("Folder")
local anchor=Instance.new("Part") anchor.Name="HullMotion" anchor.Anchored=true anchor.CFrame=CFrame.new(-12,-87,12) anchor.Parent=site
local function crew(z)
	local char=Instance.new("Model")
	local h=Instance.new("Humanoid") h.Parent=char
	local root=Instance.new("Part") root.Name="HumanoidRootPart" root.CFrame=anchor.CFrame*CFrame.new(0,-1.7,z) root.Parent=char
	return {Character=char}
end
local a,b=crew(-37),crew(22)
local roster={[a]={alive=true},[b]={alive=true}}
local r=rig.new(site)
local s={phase="Descent",depth=3010,engine=true,difficulty="Hard",elapsed=0,nextThreat=3,nextInfestation=2,hull=100}
r.director.schedule={{at=2500,stop=3700,kind="Ballast"}}
r:update(s,roster,{stalker=true})
s.elapsed=4 r:update(s,roster)
assert(s.nextThreat==15 and s.nextInfestation==15)
s.elapsed=13.9 r:update(s,roster)
assert(not s.incident)
s.elapsed=14 r:update(s,roster)
assert(s.incident.total==3 and not r:order(s,a,roster[a]))
r:vent(s,a,roster[a],r.valves.Drive.prompt)
assert(s.incident.open.Drive)
r:vent(s,a,roster[a],r.valves.Bridge.prompt)
r:vent(s,b,roster[b],r.valves.Drive.prompt)
assert(s.incident.open.Lock and not s.incident.open.Bridge and not s.incident.open.Drive)
roster[b]=nil s.elapsed=37 r:update(s,roster)
assert(s.incident.ends==55)
a.Character.HumanoidRootPart.CFrame=anchor.CFrame*CFrame.new(3,-1.7,-7)
r:vent(s,a,roster[a],r.valves.Lock.prompt)
assert(s.incident.done and s.hull==100)
s.elapsed=60 r:update(s,roster)
assert(not s.incident and not r.signs[1].heading.Parent.Enabled)
r:destroy()
assert(not site:FindFirstChild("Pressure network"))
site:Destroy() a.Character:Destroy() b.Character:Destroy()
return "Two character rigs: delay, hard guide, cross-room rejection, parallel vents, disconnect, final valve and cleanup passed"
