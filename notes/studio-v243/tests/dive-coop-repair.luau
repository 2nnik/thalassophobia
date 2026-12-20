local fs=require("@lune/fs")
local luau=require("@lune/luau")
local roblox=require("@lune/roblox")
local Tandem=require("../src/ServerScriptService/DiveTandem")

local sourceDir="src/ServerScriptService/"
local clock,roll,challengeId=0,0,0
local V=roblox.Vector3
local workspace={GetServerTimeNow=function() return clock end}
local random={}
function random:NextNumber(low,high)
	roll+=1
	return if math.floor((roll-1)/2)%2==0 then low else high
end
local randomType={new=function() return random end}
local exterior=luau.load(fs.readFile(sourceDir.."DiveExterior.luau"),{
	injectGlobals=true,environment={Random=randomType,Vector3=V},
})()
local breach=luau.load(fs.readFile(sourceDir.."DiveBreach.luau"),{
	injectGlobals=true,
	environment={
		Random=randomType,Vector2=roblox.Vector2,workspace=workspace,
		game={GetService=function() return {GenerateGUID=function()
			challengeId+=1
			return tostring(challengeId)
		end} end},
	},
})()

-- Run the production prompt and input handlers with a small engine substitute.
local controller=fs.readFile(sourceDir.."DiveController.server.luau")
local function section(first,last)
	local begin=assert(controller:find(first,1,true),first)
	local finish=assert(controller:find(last,begin+#first,true),last)
	return controller:sub(begin,finish-1)
end
local active={phase="Descent",difficulty="Normal",fault=1,faultSide=2,elapsed=0,engine=false}
local players,site,members={},{},{}
local repaired=0
local handleInput
local usePrompt,sync=luau.load(table.concat({
	section("local function releaseThrusterBrace(","local function releaseGrab("),
	section("local function sync(","local function living("),
	section("local function validPrompt(","local FOAM_RANGE"),
	section("local function interact(","local function updateCrawler("),
	section("local function usePrompt(","Prompts.PromptTriggered:Connect"),
	section("net.Input.OnServerEvent:Connect","local accumulator"),
	"return usePrompt,sync",
},"\n"),{
	injectGlobals=true,
	environment={
		workspace=workspace,Players=players,site=site,members=members,active=active,
		Tandem=Tandem,Exterior=exterior,Breach=breach,throttles={},
		notice=function() end,sendSnapshot=function() end,GuideStation={recordCrew=function() end},
		World={update=function() end},Sensors={pulse=function() return false end},
		Dive={warn=function() end,repairThruster=function(state,side)
			assert(state==active and state.fault>0 and state.faultSide==side)
			repaired+=1
			state.fault=0
			return true
		end},
		net={Input={OnServerEvent={Connect=function(_,callback) handleInput=callback end}}},
	},
})()

local function nozzle(side,position)
	local point={WorldPosition=position,IsA=function(_,class) return class=="Attachment" end}
	function point:IsDescendantOf(ancestor) return ancestor==site end
	return {
		Parent=point,Enabled=true,MaxActivationDistance=6,
		GetAttribute=function() return "Thruster"..side end,
		FindFirstAncestorWhichIsA=function() return {} end,
		IsDescendantOf=function(_,ancestor) return ancestor==site end,
	}
end
local port,starboard=nozzle(1,V.new(-15,0,0)),nozzle(2,V.new(15,0,0))
local function diver(prompt)
	local root={Position=prompt.Parent.WorldPosition,Parent=true,Anchored=false}
	function root:SetAttribute(name,value) self[name]=value end
	function root:CanSetNetworkOwnership() return false end
	local human={Health=100,UnequipTools=function() end}
	local player={Parent=players,GetNetworkPing=function() return .06 end,Character={
		FindFirstChild=function() return root end,
		FindFirstChildOfClass=function() return human end,
	}}
	local member={alive=true,outside=true,lastAction={},tetherSlot=exterior.availableTether(members),
		swim={root=root,velocity={},wasAnchored=false}}
	members[player]=member
	return player,member
end
local first,bracer=diver(port)
local second,calibrator=diver(starboard)
assert(bracer.tetherSlot==1 and calibrator.tetherSlot==2 and not exterior.availableTether(members))

local function press(player,prompt)
	active.elapsed+=1
	usePrompt(prompt,player)
end
local function hit(player,repair,index)
	clock=repair.targets[index].at
	handleInput(player,"BreachHit",{id=repair.id,index=index,time=clock})
end
local function finish(player,repair)
	for index=repair.completed+1,#repair.targets do hit(player,repair,index) end
end

sync(active)
press(second,starboard)
assert(not calibrator.breachRepair,"calibration opened without a brace")
press(first,port)
assert(bracer.swim.root.DiveBracing and bracer.thrusterBrace==port.Parent and bracer.swim.root.Anchored)
press(second,starboard)
local firstAttempt=assert(calibrator.breachRepair)
hit(first,firstAttempt,1)
assert(firstAttempt.completed==0,"the stabilizer could submit the calibrator's hit")
hit(second,firstAttempt,1)
assert(firstAttempt.completed==1 and calibrator.swim.root.Anchored)
press(first,port)
hit(second,firstAttempt,2)
assert(not calibrator.breachRepair and not calibrator.swim.root.Anchored and repaired==0)

press(first,port)
press(second,starboard)
finish(second,assert(calibrator.breachRepair))
assert(repaired==1 and not active.engine and active.thrusterRepair==nil)
assert(not bracer.swim.root.DiveBracing and not bracer.thrusterBrace and not bracer.swim.root.Anchored and not calibrator.swim.root.Anchored)

active.fault=1
sync(active)
press(first,port)
press(second,starboard)
local interrupted=assert(calibrator.breachRepair)
hit(second,interrupted,1)
first.Parent=nil
hit(second,interrupted,2)
assert(interrupted.completed==2 and calibrator.breachRepair==interrupted and not active.thrusterRepair.paired)
assert(not bracer.swim.root.DiveBracing and not bracer.swim.root.Anchored and not Tandem.role(active,1))
finish(second,interrupted)
assert(repaired==2 and not active.engine and not calibrator.swim.root.Anchored)
print("PASS: co-op repair callbacks, separate lifelines, brace gating, cancellation, and disconnect mid-calibration")
