local d=assert(loadstring(game.ServerScriptService.DiveIncidents.Source))()
local Dive=assert(loadstring(game.ServerScriptService.DiveSimulation.Source))()
local f=game.ServerScriptService.DiveSalvage.Source:gsub('local Dive=require[^\n]+','local Dive=...')
local Salvage=assert(loadstring(f))(Dive)
local site=Instance.new("Folder")
local anchor=Instance.new("Part") anchor.Name="HullMotion" anchor.Anchored=true anchor.CFrame=CFrame.new(-12,-87,12) anchor.Parent=site
local function crew(x,z)
	local char=Instance.new("Model")
	local h=Instance.new("Humanoid") h.Parent=char
	local root=Instance.new("Part") root.Name="HumanoidRootPart" root.CFrame=anchor.CFrame*CFrame.new(x,-1.7,z) root.Parent=char
	return {Character=char}
end
local a,b,c=crew(20,4),crew(20,6),crew(-8,-7)
local roster={[a]={alive=true,outside=true,tetherSlot=1},[b]={alive=true,outside=true,tetherSlot=2},[c]={alive=true,outside=false}}
local seen={}
local r=Salvage.new(site,function(p,contact) assert(contact=="Ribbon") seen[p]=true end)
local s=Dive.new("Hard",3,{})
s.depth,s.deepest,s.elapsed=4200,4200,300
local director=d.new()
director:begin(s,"Bell",3)
r:update(s,roster)
for _=1,10 do r:swim(s,roster,.1) end
r:update(s,roster)
assert(r.fish[a] and r.fish[b] and not r.fish[c] and seen[a] and seen[b] and not seen[c])
assert(r.switch.Enabled)
r:interact(s,c,roster[c],r.switch)
assert(r.fish[a].away==307 and r.fish[b].away==307 and seen[c])
r:update(s,roster)
assert(not r.switch.Enabled)
s.elapsed=308
r:swim(s,roster,.1)
local body=r.fish[b].model.PrimaryPart
assert(not r:strike(s,roster[c],"Laser",body))
for i=1,3 do
	assert(r:strike(s,roster[a],"Laser",body))
	s.elapsed+=.5
	r:swim(s,roster,.1)
end
assert(r.fish[b].away>s.elapsed)
roster[b]=nil
r:swim(s,roster,.1)
assert(not r.fish[b])
for q,core in r.cores do
	r:interact(s,a,roster[a],q)
	assert(core.Parent)
	a.Character.HumanoidRootPart.CFrame=core.CFrame
	r:interact(s,a,roster[a],q)
end
assert(s.incident.cores==2)
roster[a].outside=false
r:swim(s,roster,.1)
assert(not s.incident.returned)
s.incident.banked=true
r:swim(s,roster,.1)
director:update(s,{})
r:update(s,roster)
assert(not r.bell and not next(r.fish) and s.incident.done)
s.phase,s.incident="Ascent",nil
s.shark=.8
r:update(s,roster)
assert(r.switch.Enabled)
r:interact(s,c,roster[c],r.switch)
assert(s.shark==0 and s.pulseReady>s.elapsed)
r:destroy()
assert(not site:FindFirstChild("Drift salvage"))
site:Destroy() a.Character:Destroy() b.Character:Destroy() c.Character:Destroy()
return "Two divers and operator: tags, cover, friendly rescue, disconnect, range, banking, ascent and cleanup passed"
