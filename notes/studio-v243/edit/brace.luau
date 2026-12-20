assert(game.PlaceId==133428803360145 and not game.RunService:IsRunning())
local scripts=game.StarterPlayer.StarterPlayerScripts
-- Unparented test scene. No physics, network traffic, or edits to the real camera.
local world=Instance.new("Folder")
local camera=Instance.new("Camera",world)
camera.CFrame=CFrame.identity
local worldProxy={CurrentCamera=camera}
local character=Instance.new("Model",world)
local root=Instance.new("Part",character)
root.Name="HumanoidRootPart"
local human=Instance.new("Humanoid",character)
for _,side in {"Right","Left"} do
	local hand=Instance.new("Part",character)
	hand.Name=side.."Hand"
	hand.Position=Vector3.new(if side=="Right" then .72 else -.72,.8,-2)
	for _,joint in {"Shoulder","Elbow","Wrist"} do
		local motor=Instance.new("Motor6D",character)
		motor.Name=side..joint
	end
end
local run={}
for _,key in {"PreAnimation","PreSimulation","PreRender"} do
	run[key]={Connect=function(_,callback) run[key.."Tick"]=callback end}
end
function run:BindToRenderStep(_,_,func) run.render=func end
function run:UnbindFromRenderStep() run.render=nil end
local players={LocalPlayer={Character=character},GetPlayers=function() return {{Character=character}} end}
local time=10
local src=scripts.DiveRepairArms.Source:gsub('local Players = game:GetService%("Players"%)','local Players,RunService,workspace,world,clock=...')
	:gsub('local RunService = game:GetService%("RunService"%)','')
	:gsub('IsDescendantOf%(workspace%)','IsDescendantOf(world)')
	:gsub('os.clock%(%)','clock()')
local arms=assert(loadstring(src))(players,run,worldProxy,world,function() return time end)
local feedback=scripts.DiveClientFeedback.Source
local start=assert(feedback:find("-- The prompt starts",1,true))
local finish=assert(feedback:find("arms.stop(false,true)\n\t\tend",feedback:find("elseif p.outside and held",start,true),true))
local update=assert(loadstring("local arms,p,was=... local repairNow=p.breachRepair\n"..feedback:sub(start,finish-1).."arms.stop(false,true) end"))
local p={outside=true,alive=true,bracing=true,fault=1}
root:SetAttribute("DiveBracing",5)
update(arms,p,p)
local rig=assert(camera:FindFirstChild("RepairArms"))
local low=rig.Glove.Position.Y
for i=1,12 do
	time+=.05
	run.PreAnimationTick()
	run.PreSimulationTick(.05)
	run.PreRenderTick()
	run.render()
	update(arms,p,p)
end
assert(arms.kind()=="brace" and rig==camera.RepairArms and rig.Glove.Position.Y>low+1)
assert(character.RightShoulder.Transform.LookVector.Y>.8 and camera:FindFirstChild("Thruster stabilizer"))
assert(camera["Thruster stabilizer"].Piston.Size.Z>2)
p.bracing=false
root:SetAttribute("DiveBracing",nil)
update(arms,p,p)
time+=.5
run.render()
run.PreAnimationTick()
run.PreSimulationTick(.5)
run.PreRenderTick()
assert(not camera:FindFirstChild("RepairArms") and not camera:FindFirstChild("Thruster stabilizer"))
assert(character.RightShoulder.Transform==CFrame.identity)
p.breachRepair={kind="Thruster"}
update(arms,p,p)
assert(arms.kind()=="calibrator")
p.alive=false
update(arms,p,p)
assert(not arms.kind() and not run.render)
world:Destroy()
return "PASS: sustained two-hand lift, observer arm pose and nozzle piston, release, calibration, death cleanup"
