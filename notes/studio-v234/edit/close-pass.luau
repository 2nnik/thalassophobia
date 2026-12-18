assert(game.PlaceId==133428803360145 and game.GameId==10777975725 and not game:GetService("RunService"):IsRunning(),"Expected Thalassa Edit")
-- Step the live effect against an unparented ship with a controllable clock.
local source=game.StarterPlayer.StarterPlayerScripts.DiveClosePass.Source
source=source:gsub('local Run=game:GetService%("RunService"%)','local Run,workspace,readTime=...')
source=source:gsub("workspace:GetServerTimeNow%(%)","readTime()"):gsub('a:Play%(%)','')
local root=Instance.new("Folder")
local site=Instance.new("Folder",root)
site.Name="Thalassa"
local hull=Instance.new("Part",site)
hull.Name="HullMotion"
local tick,clock=nil,100
local hook={Heartbeat={Connect=function(_,f) tick=f return {Disconnect=function() tick=nil end} end}}
local fx=assert(loadstring(source))(hook,root,function() return clock end)()
local function parts(folder)
	local count=0
	for _,p in folder:GetDescendants() do
		if p:IsA("BasePart") then
			count+=1
			assert(p.Anchored and not p.CanQuery and not p.CanCollide and not p.CanTouch)
			assert(p.Position.Magnitude<225)
		end
	end
	return count
end
local a,b
for _,side in {-1,1} do
	clock=100
	fx.update({passSide=side,passStart=99.75})
	local flank=root:FindFirstChild("Deep water / Pass")
	assert(flank and tick)
	a=parts(flank)
	local body=flank:FindFirstChildWhichIsA("Model").PrimaryPart
	assert(body.Position.Z*side>0 and body.Position.X*side==28)
	clock=102.1
	hull.CFrame=CFrame.new(0,-21,0)
	tick()
	assert(body.Position.Z*side<0 and body.Position.Y< -20)
	fx.update({})
	assert(not tick and not flank.Parent)
end
clock=201
local info={start=200,deadline=211}
fx.update({undertow=info})
local scene=root:FindFirstChild("Deep water / Bell")
b=parts(scene)
assert(#scene:GetChildren()==7)
local mouth=scene.Siphon.PrimaryPart
local y=mouth.Position.Y
clock=207 tick()
assert(mouth.Position.Y>y)
info.covered,info.deadline=true,215
fx.update({undertow=info}) tick()
local pushed=mouth.Position.Y
clock=209 tick()
assert(mouth.Position.Y>pushed)
info.snap=210
clock=210.5 tick()
assert(mouth.Position.Y>y and #scene:GetChildren()==7)
clock=212.5 tick()
assert(not tick and not scene.Parent)
fx.update({undertow=info})
assert(not tick)
fx.reset()
root:Destroy()
return {passParts=a,jawParts=b,cleanup=true}
