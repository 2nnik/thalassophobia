local CollectionService=game:GetService("CollectionService")
local Debris=game:GetService("Debris")
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local Motion=require(script.Parent.DiveFieldToolMotion)

local Laser={}
local tag="DiveSurveyLaser"
local fieldTag="DiveFieldTool"
local mint=Color3.fromRGB(101,240,208)
local core=Color3.fromRGB(231,250,234)
local contact=Color3.fromRGB(255,185,104)

function Laser.aimPoint(character,camera)
	local ray=camera:ViewportPointToRay(camera.ViewportSize.X*.5,camera.ViewportSize.Y*.5)
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	local ship=workspace:FindFirstChild("Thalassa")
	local envelope=ship and ship:FindFirstChild("ShipEnvelope")
	params.FilterDescendantsInstances=if envelope then {character,envelope} else {character}
	local hit=workspace:Raycast(ray.Origin,ray.Direction*150,params)
	return if hit then hit.Position else ray.Origin+ray.Direction*150
end

local function flashPart(name,size,frame,color)
	local part=Instance.new("Part")
	part.Name,part.Size,part.CFrame=name,size,frame
	part.Material,part.Color=Enum.Material.Neon,color
	part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch,part.CastShadow=true,false,false,false,false
	return part
end

local function showShot(tool,to,hit,struck)
	local lens=tool:FindFirstChild("Lens")
	if not lens or not lens:IsA("BasePart") then return end
	local from=lens.Position
	local length=(to-from).Magnitude
	if length>.01 then
		local line=CFrame.lookAt((from+to)*.5,to)
		local pulse=flashPart("Survey pulse",Vector3.new(.07,.07,length),line,core)
		local glow=flashPart("Pulse glow",Vector3.new(.20,.20,length),line,mint)
		glow.Transparency,glow.Parent=.62,pulse
		pulse.Parent=workspace
		Debris:AddItem(pulse,.11)
	end
	if hit then
		local spark=flashPart("Survey impact",Vector3.one*.29,CFrame.new(to),if struck then contact else mint)
		spark.Shape,spark.Parent=Enum.PartType.Ball,workspace
		Debris:AddItem(spark,.16)
	end
end

local function joint(part,name)
	local object=part:FindFirstChild(name)
	if not object then return end
	if object:IsA("AnimationConstraint") and object.Attachment0 and object.Attachment1 then
		return {object=object,from=object.Attachment0.CFrame,to=object.Attachment1.CFrame}
	end
	if object:IsA("Motor6D") then return {object=object,from=object.C0,to=object.C1} end
end

local function boneFrame(start,finish,right)
	local up=(start-finish).Unit
	local side=(right-up*right:Dot(up)).Unit
	return CFrame.fromMatrix(start,side,up)
end

local function arm(character,side)
	local upper=character:FindFirstChild(side.."UpperArm")
	local lower=character:FindFirstChild(side.."LowerArm")
	local hand=character:FindFirstChild(side.."Hand")
	if not upper or not lower or not hand then return end
	local shoulder=joint(upper,side.."Shoulder")
	local elbow=joint(lower,side.."Elbow")
	local wrist=joint(hand,side.."Wrist")
	if not shoulder or not elbow or not wrist then return end
	local upperLength=(shoulder.to.Position-elbow.from.Position).Magnitude
	local lowerLength=(elbow.to.Position-wrist.from.Position).Magnitude
	if upperLength<.1 or lowerLength<.1 then return end
	return {
		hand=hand,shoulder=shoulder,elbow=elbow,wrist=wrist,
		upperLength=upperLength,lowerLength=lowerLength,
		upperBasis=boneFrame(shoulder.to.Position,elbow.from.Position,Vector3.xAxis):Inverse(),
		lowerBasis=boneFrame(elbow.to.Position,wrist.from.Position,Vector3.xAxis):Inverse(),
	}
end

local function clearPose(entry)
	if not entry.rig then return end
	for _,armPose in {entry.rig.right,entry.rig.left} do
		for _,j in {armPose.shoulder,armPose.elbow,armPose.wrist} do
			if j.object.Parent then j.object.Transform=CFrame.identity end
		end
	end
	local grip=entry.rig.grip
	if grip.Parent then grip.C0=entry.rig.gripBase end
	if entry.visibleArms then
		for part,last in entry.visibleArms do
			if part.Parent then part.LocalTransparencyModifier=last end
		end
		entry.visibleArms=nil
	end
	entry.rig,entry.lastSent,entry.lastPoint=nil,nil,nil
end

local function attachPose(tool,character,humanoid)
	if humanoid.RigType~=Enum.HumanoidRigType.R15 then return end
	local torso=character:FindFirstChild("UpperTorso")
	local right,left=arm(character,"Right"),arm(character,"Left")
	if not torso or not right or not left then return end
	local grip=right.hand:FindFirstChild("RightGrip")
	if not grip or not grip:IsA("JointInstance") or grip.Part0~=right.hand
		or grip.Part1~=tool:FindFirstChild("Handle") then return end
	local toTool=grip.C0*grip.C1:Inverse()
	return {
		character=character,humanoid=humanoid,torso=torso,scale=torso.Size.Y/1.6,blend=0,grip=grip,gripBase=grip.C0,
		toTool=toTool,toHand=toTool:Inverse(),right=right,left=left,
	}
end

local function writeJoint(j,parent,child,weight)
	local pose=j.from:Inverse()*parent:ToObjectSpace(child)*j.to
	j.object.Transform=if weight>=1 then pose else j.object.Transform:Lerp(pose,weight)
end

local function poseArm(armPose,torso,desiredHand,pole,weight)
	local shoulder=torso:PointToWorldSpace(armPose.shoulder.from.Position)
	local wantedWrist=desiredHand:PointToWorldSpace(armPose.wrist.to.Position)
	local offset=wantedWrist-shoulder
	if offset.Magnitude<.02 then return desiredHand end
	local axis=offset.Unit
	local upperLength,lowerLength=armPose.upperLength,armPose.lowerLength
	local reach=math.clamp(offset.Magnitude,math.abs(upperLength-lowerLength)+.015,upperLength+lowerLength-.015)
	local bend=pole-axis*pole:Dot(axis)
	if bend.Magnitude<.02 then bend=axis:Cross(torso.RightVector) end
	if bend.Magnitude<.02 then bend=axis:Cross(torso.UpVector) end
	bend=bend.Unit
	local along=(upperLength^2-lowerLength^2+reach^2)/(2*reach)
	local elbow=shoulder+axis*along+bend*math.sqrt(math.max(0,upperLength^2-along^2))
	local wrist=shoulder+axis*reach
	local sideways=bend:Cross(axis).Unit
	local upper=boneFrame(shoulder,elbow,sideways)*armPose.upperBasis
	local lower=boneFrame(elbow,wrist,sideways)*armPose.lowerBasis
	local hand=CFrame.new(wrist)*desiredHand.Rotation*CFrame.new(-armPose.wrist.to.Position)
	writeJoint(armPose.shoulder,torso,upper,weight)
	writeJoint(armPose.elbow,upper,lower,weight)
	writeJoint(armPose.wrist,lower,hand,weight)
	return hand
end

local function fieldPose(entry,kind,now,dt,tool)
	local rig=entry.rig
	local torso=rig.torso.CFrame
	local shoulders=torso:PointToWorldSpace((rig.right.shoulder.from.Position+rig.left.shoulder.from.Position)*.5)
	local frame=CFrame.new(shoulders)*torso.Rotation
	local handle,palm=Motion.pose(kind,now-(tool:GetAttribute("DiveToolAction") or -10),
		tool:GetAttribute("DiveTreatingMate")==true)
	local function scaled(relative)
		return frame*CFrame.new(relative.Position*rig.scale)*relative.Rotation
	end
	rig.blend=math.min(1,rig.blend+dt*8)
	poseArm(rig.right,torso,scaled(handle)*rig.toHand,torso.RightVector*.6-torso.UpVector,rig.blend)
	poseArm(rig.left,torso,scaled(palm),-torso.RightVector*.65-torso.UpVector,rig.blend)
end

local function recoilAmount(shotAt,now)
	local elapsed=math.max(0,now-(shotAt or -1))
	return if elapsed<.045 then elapsed/.045
		elseif elapsed<.24 then ((.24-elapsed)/.195)^2 else 0
end

local function pointWeapon(rig,root,point,shotAt,now,dt)
	local basis=root.CFrame
	local torso=rig.torso.CFrame
	local shoulders=torso:PointToWorldSpace((rig.right.shoulder.from.Position+rig.left.shoulder.from.Position)*.5)
	local delta=point-shoulders
	local direction=if delta.Magnitude>.5 then delta.Unit else basis.LookVector
	local sight=shoulders+(basis.RightVector*.30-basis.UpVector*.12+direction*.57)*rig.scale
	local target=if (point-sight):Dot(direction)>1.5 then point else sight+direction*3
	local axis=(target-sight).Unit
	local right=basis.RightVector-axis*basis.RightVector:Dot(axis)
	local up=if right.Magnitude>.1 then right.Unit:Cross(axis) else basis.UpVector
	local aligned=CFrame.lookAt(sight,target,up)
	local recoil=recoilAmount(shotAt,now)
	local weapon=aligned*CFrame.new(0,-.52,.14*recoil)*CFrame.Angles(math.rad(6)*recoil,0,0)
	rig.blend=math.min(1,rig.blend+dt*8)
	local hand=poseArm(rig.right,torso,weapon*rig.toHand,basis.RightVector*.64-basis.UpVector,rig.blend)
	local held=if rig.shownFrame then root.CFrame*rig.shownFrame else hand*rig.toTool
	local support=held*CFrame.new(-.24,.27,-.53)*CFrame.Angles(-.12,.25,-1.12)
	poseArm(rig.left,torso,support,-basis.RightVector*.65-basis.UpVector,rig.blend)
end

local function aimGrip(rig,root,point,shotAt,now)
	-- Keep the grip in the hand while correcting the barrel after avatar joint limits.
	local hand=rig.right.hand.CFrame
	local pivot=hand:PointToWorldSpace(rig.toTool.Position)
	local delta=point-pivot
	local axis=if delta.Magnitude>1.7 then delta.Unit else root.CFrame.LookVector
	local right=root.CFrame.RightVector-axis*root.CFrame.RightVector:Dot(axis)
	local up=if right.Magnitude>.1 then right.Unit:Cross(axis) else root.CFrame.UpVector
	local frame=CFrame.lookAt(pivot,pivot+axis,up)
	if delta.Magnitude>1.7 then
		-- The laser channel runs above the grip. Correct the parallax at cover.
		for _=1,3 do
			local ray=point-frame:PointToWorldSpace(Vector3.new(0,.52,0))
			frame=CFrame.lookAt(pivot,pivot+ray,up)
		end
	end
	frame*=CFrame.Angles(math.rad(6)*recoilAmount(shotAt,now),0,0)
	rig.grip.C0=hand:ToObjectSpace(frame)*rig.grip.C1
	rig.shownFrame=root.CFrame:ToObjectSpace(frame)
end

function Laser.start(canAim)
	local player=Players.LocalPlayer
	local tracked={}
	local function watch(tool)
		if tool:IsA("Tool") and not tracked[tool] then
			tracked[tool]={kind=tool:GetAttribute("DiveMedicalKind") or "Laser"}
		end
	end
	local function unwatch(tool)
		local entry=tracked[tool]
		if not entry then return end
		clearPose(entry)
		if entry.shots then entry.shots:Disconnect() end
		tracked[tool]=nil
	end
	for _,toolTag in {tag,fieldTag} do
		CollectionService:GetInstanceAddedSignal(toolTag):Connect(watch)
		CollectionService:GetInstanceRemovedSignal(toolTag):Connect(unwatch)
		for _,tool in CollectionService:GetTagged(toolTag) do watch(tool) end
	end

	RunService.PreSimulation:Connect(function(dt)
		local camera=workspace.CurrentCamera
		local now=workspace:GetServerTimeNow()
		for tool,entry in tracked do
			if entry.kind=="Laser" and not entry.shots then
				local aim=tool:FindFirstChild("Aim")
				if aim then
					entry.shots=aim.OnClientEvent:Connect(function(to,hit,struck,shotAt)
						entry.shotAt=shotAt
						showShot(tool,to,hit,struck)
					end)
				end
			end
			local character=tool.Parent
			local humanoid=character and character:FindFirstChildOfClass("Humanoid")
			local root=humanoid and character:FindFirstChild("HumanoidRootPart")
			local owned=character==player.Character
			if not camera or not root or humanoid.Health<=0
				or (not owned and (root.Position-camera.CFrame.Position).Magnitude>110) then
				clearPose(entry)
				continue
			end
			if entry.rig and entry.rig.character~=character then clearPose(entry) end
			entry.rig=entry.rig or attachPose(tool,character,humanoid)
			if not entry.rig then continue end

			if entry.kind~="Laser" then
				fieldPose(entry,entry.kind,now,dt,tool)
				continue
			end
			local point=tool:GetAttribute("SurveyAimPoint")
			if owned and canAim() and camera.CameraSubject==humanoid and camera.CameraType==Enum.CameraType.Custom then
				point=Laser.aimPoint(character,camera)
				local pose=tool:FindFirstChild("AimPose")
				if pose and now-(entry.lastSent or 0)>=.095
					and (not entry.lastPoint or (entry.lastPoint-point).Magnitude>.3 or now-entry.lastSent>.45) then
					pose:FireServer(point)
					entry.lastSent,entry.lastPoint=now,point
				end
			end
			pointWeapon(entry.rig,root,point or (root.Position+root.CFrame.LookVector*35),entry.shotAt,now,dt)
		end
	end)
	RunService:BindToRenderStep("DiveLaserSight",Enum.RenderPriority.Camera.Value+4,function()
		local camera=workspace.CurrentCamera
		if not camera then return end
		local now=workspace:GetServerTimeNow()
		for tool,entry in tracked do
			local rig=entry.rig
			local root=rig and rig.character:FindFirstChild("HumanoidRootPart")
			if not root or tool.Parent~=rig.character or not rig.grip.Parent then continue end
			if entry.kind~="Laser" then
				local head=rig.character:FindFirstChild("Head")
				local firstPerson=rig.character==player.Character and head and canAim()
					and camera.CameraType==Enum.CameraType.Custom and camera.CameraSubject==rig.humanoid
					and (camera.CFrame.Position-head.Position).Magnitude<1.9
				if firstPerson then
					entry.visibleArms=entry.visibleArms or {}
					for _,side in {rig.right,rig.left} do
						for _,part in {side.elbow.object.Parent,side.hand} do
							if entry.visibleArms[part]==nil then entry.visibleArms[part]=part.LocalTransparencyModifier end
							part.LocalTransparencyModifier=0
						end
					end
				elseif entry.visibleArms then
					for part,last in entry.visibleArms do
						if part.Parent then part.LocalTransparencyModifier=last end
					end
					entry.visibleArms=nil
				end
				continue
			end
			local point=tool:GetAttribute("SurveyAimPoint")
			if rig.character==player.Character and canAim() and camera.CameraSubject==rig.humanoid
				and camera.CameraType==Enum.CameraType.Custom then
				point=Laser.aimPoint(rig.character,camera)
			end
			aimGrip(rig,root,point or (root.Position+root.CFrame.LookVector*35),entry.shotAt,now)
		end
	end)
end

return Laser
