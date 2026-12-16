-- Local porthole pass. The server decides when it is safe to move.
local RunService=game:GetService("RunService")
local Players=game:GetService("Players")
local Stillwater={}
local model,connection,side
local rgb,cf,v=Color3.fromRGB,CFrame.new,Vector3.new

local function oval(name,at,size,color,glow)
	local p=Instance.new("Part")
	p.Name,p.Size=name,size
	local mesh=Instance.new("SpecialMesh")
	mesh.MeshType,mesh.Parent=Enum.MeshType.Sphere,p
	p.Anchored,p.CanQuery,p.CanCollide,p.CanTouch,p.CastShadow=true,false,false,false,false
	p.Material=if glow then Enum.Material.Neon else Enum.Material.Slate
	p.Color,p.CFrame,p.Parent=color,at,model
	return p
end

local function clear()
	if connection then connection:Disconnect() connection=nil end
	if model then model:Destroy() model=nil end
	side=nil
end

function Stillwater.update(direction,start)
	if not direction or not start then clear() return end
	if side==direction then return end
	clear()
	local ship=workspace:FindFirstChild("Thalassa")
	local hull=ship and ship:FindFirstChild("HullMotion")
	if not hull then return end
	side=direction
	model=Instance.new("Model")
	model.Name="Stillwater"
	local skin=rgb(13,19,23)
	model.PrimaryPart=oval("Mantle",cf(),v(6,10,23),skin)
	oval("Orbit",cf(-2,0,0),v(2.4,7.7,8.5),rgb(55,14,20))
	oval("Iris",cf(-3,0,0),v(.95,5.75,6.4),rgb(143,23,13),true)
	for i=1,24 do
		local angle=math.pi*i/12
		oval("Ray",cf(-3.36,0,0)*CFrame.Angles(angle,0,0)*cf(0,1.82,0),v(.12,1.2+.4*math.sin(i*6),.13),
			if i%3==0 then rgb(98,14,9) else rgb(255,92,24),true)
	end
	oval("Inner ring",cf(-3.43,0,0),v(.32,4.7,2.6),rgb(230,89,18),true)
	oval("Slit",cf(-3.63,0,0),v(.25,4.85,1.7),rgb(3,2,7))
	oval("Glint",cf(-3.8,.98,.43),v(.12,.48,.38),rgb(255,227,175),true)
	for _,sign in {-1,1} do
		oval("Lid",cf(-2.83,sign*3.47,0)*CFrame.Angles(.12*sign,0,0),v(1.46,2.4,10),skin)
	end
	local light=Instance.new("PointLight")
	light.Brightness,light.Color,light.Range,light.Parent=2.1,rgb(255,34,21),16,model.PrimaryPart
	local sound=Instance.new("Sound")
	sound.SoundId,sound.Volume,sound.PlaybackSpeed="rbxassetid://9113980319",.66,.62
	sound.RollOffMinDistance,sound.RollOffMaxDistance,sound.Parent=15,75,model.PrimaryPart

	-- Linger at the nearest porthole, then slip past the opposite end.
	local char=Players.LocalPlayer.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	local z=if root then hull.CFrame:PointToObjectSpace(root.Position).Z else 0
	local stop=math.clamp(math.round((z+52)/7)*7-52,-52,32)
	local function move()
		local t=math.max(0,workspace:GetServerTimeNow()-start)
		if t>5.3 or not hull.Parent then clear() return end
		local distance=if t<2 then -((2-t)/2)^2*126 else (math.max(0,t-3)/2)^2*126
		local y=.2+math.sin(t*2.2)*.33
		model:PivotTo(hull.CFrame*cf(19.35*side,y,stop+side*distance)*CFrame.Angles(0,if side>0 then 0 else math.pi,0))
	end
	connection=RunService.Heartbeat:Connect(move)
	move()
	if model then model.Parent=workspace sound:Play() end
end

return Stillwater
