local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local Actions=game:GetService("ContextActionService")
local Input=game:GetService("UserInputService")
local GuiService=game:GetService("GuiService")
local Movement=require(ReplicatedStorage:WaitForChild("DiveLocomotion"))
local UI=require(script.Parent.DiveClientStyle)
local player=Players.LocalPlayer
local intent=ReplicatedStorage:WaitForChild("DiveSprintIntent")
local action="DiveSprint"
local held=false

local function setHeld(value)
	if held==value then return end
	held=value
	intent:FireServer(value)
end
Actions:BindAction(action,function(_,state)
	if state==Enum.UserInputState.Begin then
		if Input:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
		setHeld(true)
	elseif state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel then
		setHeld(false)
	end
	return Enum.ContextActionResult.Sink
end,true,Enum.KeyCode.LeftShift,Enum.KeyCode.RightShift,Enum.KeyCode.ButtonL3)
Actions:SetTitle(action,"RUN")
Actions:SetPosition(action,UDim2.new(1,-170,1,-190))
Input.WindowFocusReleased:Connect(function()setHeld(false)end)
Input.TextBoxFocused:Connect(function()setHeld(false)end)
player.CharacterAdded:Connect(function()setHeld(false)end)

local gui=UI.make("ScreenGui",player:WaitForChild("PlayerGui"),{
	Name="DiveStaminaMeter",ResetOnSpawn=false,DisplayOrder=10,
	ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets,
})
local meter=UI.frame(gui,UI.c.sea,UDim2.new(.5,0,1,-49),UDim2.fromOffset(174,30),.18)
meter.AnchorPoint=Vector2.new(.5,1)
UI.edge(meter)
local caption=UI.label(meter,"STAMINA",11,UI.c.soft,UI.mono,UDim2.fromOffset(8,1),UDim2.new(1,-16,0,15))
local track=UI.frame(meter,UI.c.raised,UDim2.fromOffset(8,19),UDim2.new(1,-16,0,4))
local fill=UI.frame(track,UI.c.green)
meter.Visible=false

local gait={}
local joints={
	Root=true,Waist=true,Neck=true,LeftHip=true,RightHip=true,LeftKnee=true,RightKnee=true,LeftAnkle=true,RightAnkle=true,
	LeftShoulder=true,RightShoulder=true,LeftElbow=true,RightElbow=true,
}
local upper={LeftShoulder=true,RightShoulder=true,LeftElbow=true,RightElbow=true}
local function axes(joint)
	if joint:IsA("AnimationConstraint") then
		local a,b=joint.Attachment0,joint.Attachment1
		if not a or not b then return end
		return a.CFrame.Rotation,b.CFrame.Rotation
	end
	return joint.C0.Rotation,joint.C1.Rotation
end
local function watch(p)
	local function register(character)
		local h=character:WaitForChild("Humanoid",8)
		local root=character:WaitForChild("HumanoidRootPart",8)
		if not h or not root or character~=p.Character or p.Parent~=Players then return end
		local rig={}
		local function consider(item)
			local name=if item.Name=="RootJoint" then "Root" else item.Name
			if joints[name] and (item:IsA("AnimationConstraint") or item:IsA("Motor6D")) then rig[name]=item end
		end
		for _,item in character:GetDescendants() do consider(item) end
		local previous=gait[p]
		if previous then previous.connection:Disconnect() end
		gait[p]={h=h,root=root,rig=rig,phase=0,weight=0,run=0,speed=0,connection=character.DescendantAdded:Connect(consider)}
	end
	p.CharacterAdded:Connect(register)
	if p.Character then task.spawn(register,p.Character) end
end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(function(p)
	if gait[p] then gait[p].connection:Disconnect();gait[p]=nil end
end)
for _,p in Players:GetPlayers() do watch(p) end

local angle=CFrame.Angles
local function balanceHead(rig,weight)
	local root,waist,neck=rig.Root,rig.Waist,rig.Neck
	if not root or not waist or not neck then return end
	local ra,rb=axes(root)
	local wa,wb=axes(waist)
	local na,nb=axes(neck)
	if not ra or not wa or not na then return end
	-- Solve the neck in the torso's animated space so the eyes stay level through shoulder rotation.
	local neutral=ra*rb:Inverse()*wa*wb:Inverse()*na*nb:Inverse()
	local animated=ra*root.Transform.Rotation*rb:Inverse()*wa*waist.Transform.Rotation*wb:Inverse()
	local pose=na:Inverse()*animated:Inverse()*neutral*nb
	neck.Transform=neck.Transform:Lerp(pose,weight)
end

RunService.PreSimulation:Connect(function(dt)
	local camera=workspace.CurrentCamera
	for p,g in gait do
		local h,root=g.h,g.root
		local character=p.Character
		if not character or h.Parent~=character or not root.Parent then continue end
		if p~=player and camera and (camera.CFrame.Position-root.Position).Magnitude>110 then continue end
		local animator=h:FindFirstChildOfClass("Animator")
		if animator and animator.EvaluationThrottled then continue end
		local v=root.AssemblyLinearVelocity
		local speed=Vector2.new(v.X,v.Z).Magnitude
		local state=h:GetState()
		local grounded=h.FloorMaterial~=Enum.Material.Air or (p~=player and state==Enum.HumanoidStateType.Running)
		if not Movement.available(h,root) or not grounded then g.weight=0;continue end
		local walking=speed>1 and (p~=player or h.MoveDirection.Magnitude>.05)
		local ease=1-math.exp(-dt*14)
		g.weight+=( (walking and math.min(speed/4,1) or 0)-g.weight)*ease
		if g.weight<.005 then continue end
		g.speed+=(speed-g.speed)*ease
		local running=character:GetAttribute("DiveRunning")==true
		g.run+=((running and 1 or 0)-g.run)*ease
		local stride=6.75+3.05*g.run
		g.phase=(g.phase+math.pi*2*dt*math.min(g.speed,20)/stride)%(math.pi*2)
		local walkingPose=Movement.sample(g.phase,false)
		local runningPose=Movement.sample(g.phase,true)
		for name,value in walkingPose do walkingPose[name]=value+(runningPose[name]-value)*g.run end
		local s=walkingPose
		local hipHinge=.52-.32*g.run
		local armClearance=.095+.065*g.run
		local targets={
			Root=CFrame.new(0,s.lift,0)*angle(s.lean*hipHinge,s.pelvis,0),
			Waist=angle(s.lean*(1-hipHinge),s.chest,0),
			LeftHip=angle(s.leftHip,0,-.012),RightHip=angle(s.rightHip,0,.012),
			LeftKnee=angle(s.leftKnee,0,0),RightKnee=angle(s.rightKnee,0,0),
			LeftAnkle=angle(s.leftAnkle,0,0),RightAnkle=angle(s.rightAnkle,0,0),
			LeftShoulder=angle(s.leftArm,0,-armClearance),RightShoulder=angle(s.rightArm,0,armClearance),
			LeftElbow=angle(s.leftElbow,0,0),RightElbow=angle(s.rightElbow,0,0),
		}
		local tool=character:FindFirstChildOfClass("Tool")
		for name,pose in targets do
			local joint=g.rig[name]
			if joint and joint.Parent and not (tool and upper[name]) then
				joint.Transform=joint.Transform:Lerp(pose,g.weight)
			end
		end
		balanceHead(g.rig,1-(1-g.weight)^4)
	end
end)

local shakeWeight=0
local cameraPriority=Enum.RenderPriority.Camera.Value
local shakenCamera,baseFrame,shakenFrame
RunService:BindToRenderStep("RestoreDiveSprintCamera",cameraPriority-1,function()
	-- The stock camera can read the previous frame's CFrame. Give it the unshaken view.
	if shakenCamera and shakenCamera==workspace.CurrentCamera and shakenCamera.CameraType==Enum.CameraType.Custom
		and shakenCamera.CFrame==shakenFrame then
		shakenCamera.CFrame=baseFrame
	end
	shakenCamera,baseFrame,shakenFrame=nil,nil,nil
end)
RunService:BindToRenderStep("DiveSprintCamera",cameraPriority+2,function(dt)
	local g=gait[player]
	local character=player.Character
	local camera=workspace.CurrentCamera
	if not g or not character or g.h.Parent~=character or not camera
		or camera.CameraType~=Enum.CameraType.Custom or camera.CameraSubject~=g.h
		or GuiService.ReducedMotionEnabled or GuiService.MenuIsOpen or Input:GetFocusedTextBox()
		or not g.root.Parent or not Movement.available(g.h,g.root) or g.h.FloorMaterial==Enum.Material.Air then
		shakeWeight=0
		return
	end
	local running=character:GetAttribute("DiveRunning")==true
		and g.h.MoveDirection.Magnitude>.05 and g.speed>Movement.WalkSpeed
	if not running then
		shakeWeight=0
		return
	end
	shakeWeight+=(1-shakeWeight)*(1-math.exp(-dt*13))
	local step=math.sin(g.phase)
	local landing=((1+math.cos(2*g.phase-.5))*.5)^3
	shakenCamera,baseFrame=camera,camera.CFrame
	camera.CFrame=baseFrame*CFrame.new(.019*step*shakeWeight,-.041*landing*shakeWeight,0)
		*angle(math.rad(.31)*landing*shakeWeight,math.rad(.10)*step*shakeWeight,math.rad(-.35)*step*shakeWeight)
	shakenFrame=camera.CFrame
end)

local bar=1
RunService.RenderStepped:Connect(function(dt)
	local g=gait[player]
	local stamina=player:GetAttribute("DiveStamina") or 1
	bar+=(stamina-bar)*(1-math.exp(-dt*14))
	fill.Size=UDim2.fromScale(bar,1)
	local exhausted=player:GetAttribute("DiveExhausted")==true
	caption.Text=if exhausted then "CATCHING BREATH" else "STAMINA"
	fill.BackgroundColor3=if exhausted then UI.c.orange else UI.c.green
	local free=g and g.root.Parent and Movement.available(g.h,g.root)
	meter.Visible=free and (held or bar<.992) or false
end)
