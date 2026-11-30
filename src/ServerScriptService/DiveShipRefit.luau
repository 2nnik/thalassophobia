-- Kestrel pressure shell and cabin fittings. Station transforms remain the gameplay reference.
local Refit = {}
local V = Vector3.new
local rgb = Color3.fromRGB
local amber = rgb(239, 188, 106)
local teal = rgb(162, 233, 216)

local function part(parent, name, size, frame, color, material, shape)
	local item = Instance.new("Part")
	item.Name, item.Size, item.CFrame = name, size, frame
	item.Color, item.Material, item.Shape = color, material or Enum.Material.Metal, shape or Enum.PartType.Block
	item.Anchored, item.Massless = true, true
	item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
	item.CastShadow = false
	item.Parent = parent
	return item
end

local function line(parent, name, from, to, width, height, color, material)
	return part(parent, name, V(width, height, (to-from).Magnitude), CFrame.lookAt((from+to)*.5, to), color, material)
end

local function tube(parent, name, from, to, diameter, color)
	local frame = CFrame.lookAt((from+to)*.5, to)*CFrame.Angles(0, math.pi*.5, 0)
	return part(parent, name, V((to-from).Magnitude, diameter, diameter), frame, color, nil, Enum.PartType.Cylinder)
end

local function pill(parent, name, size, frame, color)
	local item = part(parent, name, size, frame, color)
	local shape = Instance.new("SpecialMesh")
	shape.MeshType = Enum.MeshType.Sphere
	shape.Parent = item
	return item
end

local function marking(parent, name, frame, size, value, textColor, fillColor)
	local item = part(parent, name, size, frame, fillColor, Enum.Material.SmoothPlastic)
	local face = Instance.new("SurfaceGui")
	face.Name, face.Face = "Paint", Enum.NormalId.Front
	face.CanvasSize, face.LightInfluence = Vector2.new(720, 130), .8
	face.Parent = item
	local text = Instance.new("TextLabel")
	text.Name, text.Size, text.BackgroundTransparency = "Stencilled text", UDim2.fromScale(1, 1), 1
	text.Font, text.TextScaled, text.TextColor3, text.Text = Enum.Font.GothamBold, true, textColor, value
	text.Parent = face
	return item
end

local function lamp(parent, color, range, power)
	local source = Instance.new("PointLight")
	source.Color, source.Range, source.Brightness = color, range, power
	source.Parent = parent
	return source
end

local function panelTriangle(parent, a, b, c, tint, solid)
	-- Split the triangle along the altitude to its longest edge.
	if (b-a).Magnitude>(c-b).Magnitude and (b-a).Magnitude>(a-c).Magnitude then
		a,b,c=c,a,b
	elseif (c-a).Magnitude>(c-b).Magnitude then
		a,b,c=b,c,a
	end
	local ab,ac,bc=b-a,c-a,c-b
	local cross=ac:Cross(ab)
	if cross.Magnitude<.0001 then return end
	local right,back=cross.Unit,bc.Unit
	local up=back:Cross(right).Unit
	local height=math.abs(ab:Dot(up))
	for _,edge in {{b,c,ab,right,back},{c,b,ac,-right,-back}} do
		local length=math.abs(edge[3]:Dot(back))
		if length<.025 then continue end
		local wedge=Instance.new("WedgePart")
		wedge.Name,wedge.Size="Rolled pressure plate",V(.24,height,length)
		wedge.CFrame=CFrame.fromMatrix((a+edge[1])*.5,edge[4],up,edge[5])
		wedge.Color,wedge.Material=tint,Enum.Material.Metal
		wedge.Anchored,wedge.Massless=true,true
		wedge.CanCollide,wedge.CanTouch,wedge.CanQuery=solid,false,solid
		wedge.CastShadow=false
		wedge.Parent=parent
	end
end

local chalk=rgb(200,216,219)
local blue=rgb(55,105,129)
local rubber=rgb(18,28,34)
local glass=rgb(102,182,211)
local silver=rgb(122,151,159)
local deck=rgb(39,59,68)
local halfWidth=10.6
local windows={-31,-24,-17,-10,-3,4,11,18,25,32}

local function move(model, position, yaw)
	local center=if model:IsA("BasePart") then model.Position else select(1,model:GetBoundingBox()).Position
	model:PivotTo(CFrame.new(position)*CFrame.Angles(0,yaw,0)*CFrame.new(-center)*model:GetPivot())
end

local function meshHull(group, pose)
	local function box(name,size,x,y,z,col,mat,solid)
		local p=part(group,name,size,pose*CFrame.new(x,y,z),col,mat)
		p.CanCollide,p.CanQuery=solid==true,solid==true
		return p
	end
	local function segment(name,a,b,r,col)
		return tube(group,name,pose:PointToWorldSpace(a),pose:PointToWorldSpace(b),r,col)
	end
	local function bead(name,a,b,w,h,tint,material)
		return line(group,name,pose:PointToWorldSpace(a),pose:PointToWorldSpace(b),w,h,tint,material)
	end
	local function piece(a,b,c,d,col)
		panelTriangle(group,pose:PointToWorldSpace(a),pose:PointToWorldSpace(b),pose:PointToWorldSpace(c),col,true)
		panelTriangle(group,pose:PointToWorldSpace(c),pose:PointToWorldSpace(b),pose:PointToWorldSpace(d),col,true)
	end
	local function cyl(name,diameter,depth,cf,color,material)
		return part(group,name,V(depth,diameter,diameter),pose*cf,color,material,Enum.PartType.Cylinder)
	end
	local function porthole(side,z)
		local x=side*halfWidth
		local mid=.2
		local radius=2.13
		local count=12
		for i=0,count-1 do
			local a,b=2*math.pi*i/count,2*math.pi*(i+1)/count
			local function points(theta)
				local s,c=math.sin(theta),math.cos(theta)
				local d=math.min(3.5/math.max(.0001,math.abs(c)),(if s>=0 then 3.5-mid else 4.8+mid)/math.max(.0001,math.abs(s)))
				return V(x,mid+s*radius,z+c*radius),V(x,mid+s*d,z+c*d)
			end
			local aIn,aOut=points(a)
			local bIn,bOut=points(b)
			piece(aIn,aOut,bIn,bOut,chalk)
			local t=V(side*.2,0,0)
			bead("Forged porthole bezel",aIn+t,bIn+t,.44,.43,if i<6 then silver else rubber)
		end
		local pane=cyl("Laminated observation glass",4.24,.31,CFrame.new(x,mid,z),glass,Enum.Material.Glass)
		pane.Transparency,pane.Reflectance=.79,.13
		pane.CanCollide,pane.CanQuery=true,true
	end

	-- The visible sides form the actual pressure room and have open cut-outs for the glass.
	for _,side in {-1,1} do
		for _,z in windows do
			if side==1 and z==4 then continue end
			porthole(side,z)
		end
		box("Deck overhang",V(.65,.35,71.3),side*10.67,3.54,.5,rubber)
		box("Lower rubbing strip",V(.61,.44,71.3),side*10.67,-4.64,.5,rubber)
		box("Blue cabin belt",V(.19,.27,71),side*10.78,2.97,.5,blue)
		local spans=if side==-1 then {{-34.5,35.5}} else {{-34.5,.5},{7.5,35.5}}
		for _,span in spans do
			local z=(span[1]+span[2])*.5
			local depth=span[2]-span[1]
			box("Upper window rail plating",V(.27,1.10,depth),side*10.66,2.95,z,chalk,nil,true)
			box("Lower window rail plating",V(.27,2.70,depth),side*10.66,-3.43,z,chalk,nil,true)
		end
		for i=1,#windows-1 do
			local z=(windows[i]+windows[i+1])*.5
			box("Port frame splice",V(.28,5.0,.43),side*10.66,0,z,chalk,nil,true)
		end
		box("Aft side closure",V(.29,8.35,3.9),side*10.6,-.65,37.4,chalk,nil,true)
		box("Forward side closure",V(.29,8.35,4.2),side*10.6,-.65,-36.65,chalk,nil,true)
	end
	-- A repeatable set of transverse hull curves makes one long, level cabin.
	for _,upper in {true,false} do
		local slices=10
		local y=if upper then 3.5 else -4.8
		local rise=if upper then 3.65 else -2.22
		local function cross(i,z)
			local angle=math.pi*i/slices
			return V(halfWidth*math.cos(angle),y+rise*math.sin(angle),z)
		end
		for i=0,slices-1 do
			for _,span in {{-39,-15},{-15,15},{15,39}} do
				piece(cross(i,span[1]),cross(i+1,span[1]),cross(i,span[2]),cross(i+1,span[2]),
					if upper then chalk:Lerp(silver,i%2*.045) else blue:Lerp(deck,i%3*.08))
			end
		end
	end
	box("Continuous tread deck",V(20.92,.43,77.9),0,-5.08,0,deck,Enum.Material.DiamondPlate,true)
	box("Central walkway",V(4.8,.045,76),0,-4.84,0,rgb(75,96,105),Enum.Material.Metal)
	for _,x in {-2.54,2.54} do
		box("Walkway edge stripe",V(.12,.028,76),x,-4.804,0,amber,Enum.Material.SmoothPlastic)
	end
	box("Machinery end pressure wall",V(21.0,10.93,.45),0,.58,38.9,chalk,Enum.Material.Metal,true)

	-- Bridge window and taper run all the way across the bow.
	local rimZ=-38.85
	local capRadius=5.6
	local function capPoint(i,r,z)
		local theta=2*math.pi*i/20
		return V(math.cos(theta)*r,math.sin(theta)*r,z)
	end
	for i=0,19 do
		local function backPoint(j)
			local theta=2*math.pi*j/20
			local x=math.cos(theta)*10.6
			local y=math.sin(theta)*(if math.sin(theta)>0 then 7.12 else 6.75)
			return V(x,y,rimZ)
		end
		local a,b=capPoint(i,capRadius,-42.8),capPoint(i+1,capRadius,-42.8)
		piece(backPoint(i),backPoint(i+1),a,b,chalk)
		bead("Bow observation flange",a,b,.63,.56,rubber)
	end
	local visor=part(group,"Panoramic bow observation dome",V(10.9,10.9,3.95),
		pose*CFrame.new(0,0,-42.98),glass,Enum.Material.Glass,Enum.PartType.Ball)
	visor.Transparency,visor.Reflectance=.72,.16
	visor.CanCollide,visor.CanQuery=true,true
	for _,side in {-1,1} do
		segment("Bow fender leg",V(side*10.2,-3.84,-32),V(side*8.4,-4.65,-44),.53,silver)
		segment("Bow fender leg",V(side*8.4,-4.65,-44),V(side*5.2,-4.72,-48.2),.6,silver)
		segment("Dome cage stanchion",V(side*5.3,3.7,-42.1),V(side*5.2,-4.72,-48.2),.43,silver)
		segment("Recessed bow light frame",V(side*5.2,-4.72,-48.2),V(side*2.6,-4.72,-48.7),.67,rubber)
		local light=box("Bow floodlight",V(2.6,.7,.37),side*3.8,-4.62,-48.52,teal,Enum.Material.Neon)
		lamp(light,teal,17,.76)
	end
	segment("Forward rescue bumper",V(-2.6,-4.72,-48.7),V(2.6,-4.72,-48.7),.66,rubber)

	for _,side in {-1,1} do
		local x=side*12.2
		segment("External buoyancy pod",V(x,-4.7,-29),V(x,-4.7,31),3.08,silver)
		for _,z in {-29,31} do
			pill(group,"Ballast pod end cap",V(3.08,3.08,4.2),pose*CFrame.new(x,-4.7,z),silver)
		end
		for _,z in {-27,-13,1,15,29} do
			segment("Ballast pod retaining band",V(x,-4.7,z-.35),V(x,-4.7,z+.35),3.27,rubber)
			segment("Hull saddle",V(side*8.5,-5.36,z),V(x,-5.36,z),.53,silver)
		end
		segment("Landing skid",V(side*11.8,-7.24,-30),V(side*11.8,-7.24,32),.72,rubber)
		local a=V(side*7.6,-2.8,33)
		local b=V(side*16.5,-2.8,37)
		local c=V(side*13.5,-2.8,44)
		local d=V(side*2.5,-2.8,40)
		piece(a,b,d,c,blue)
		segment("Hydroplane edge",a,b,.55,silver)
		segment("Hydroplane tip",b,c,.51,chalk)
		local nav=box("Navigation lamp",V(.34,.48,.84),side*11,3.35,30,
			if side==1 then teal else rgb(244,103,80),Enum.Material.Neon)
		lamp(nav,nav.Color,9,.32)
		local mark=pose*CFrame.new(side*10.84,2.63,-26)*CFrame.Angles(0,-side*math.pi/2,0)
		marking(group,"Hull registration",mark,V(8.75,.8,.1),"KESTREL   04",rubber,chalk)
	end

	-- A flush bridge sail, periscope and rescue deck sit on the narrow centerline.
	box("Surfacing deck",V(9.5,.38,65),0,7.16,-2,silver,Enum.Material.DiamondPlate)
	pill(group,"Bridge sail",V(6.7,7.9,13),pose*CFrame.new(0,9.35,-22)*CFrame.Angles(-.22,0,0),chalk)
	pill(group,"Bridge sail dark visor",V(5.76,2.26,4.3),pose*CFrame.new(0,10.5,-26.65),rubber)
	box("Periscope base",V(1.85,1,2.25),0,12.39,-22.6,blue)
	segment("Periscope mast",V(0,12.15,-22.6),V(0,15.7,-22.6),.57,silver)
	segment("Periscope head",V(0,15.7,-22.6),V(0,15.7,-24),.69,rubber)
	local hatch=cyl("Surface escape hatch",3.4,.32,CFrame.new(0,7.61,6)*CFrame.Angles(0,0,math.pi/2),blue)
	hatch.Reflectance=.1
	for _,side in {-1,1} do
		local x=side*4.52
		segment("Recovery deck handrail",V(x,9,-12),V(x,9,20),.22,silver)
		for _,z in {-12,-4,4,12,20} do
			segment("Handrail stanchion",V(x,7.36,z),V(x,9,z),.23,silver)
		end
	end
	pill(group,"Stern drive fairing",V(12.55,9.25,12.85),pose*CFrame.new(0,-.8,39),blue)
	local fore=box("Bow camera dome",V(1.65,.95,1.22),0,4.45,-45.65,rubber)
	local aft=box("Stern camera dome",V(1.65,.95,1.22),0,3.25,45.6,rubber)
	for _,p in {fore,aft} do
		part(group,"Camera lens",V(1.02,.59,.15),p.CFrame*CFrame.new(0,0,(if p==fore then -.67 else .67)),glass,Enum.Material.Glass)
	end
end

local function cabin(group, pose)
	local function block(name,size,x,y,z,color,mat,solid)
		local p=part(group,name,size,pose*CFrame.new(x,y,z),color,mat)
		p.CanCollide,p.CanQuery=solid==true,solid==true
		return p
	end
	for _,room in {
		{z=-12,name="OBSERVATION BRIDGE",color=teal},
		{z=12,name="DIVER LOCK  /  LAB",color=amber},
	} do
		for _,side in {-1,1} do
			block("Watertight compartment bulkhead",V(6.15,10.17,.43),side*7.47,.2,room.z,blue,nil,true)
			block("Pressure hatch jamb",V(.61,8.86,.83),side*4.3,-.16,room.z,silver)
			block("Cabin kick rail",V(6.2,.43,.53),side*7.49,-4.07,room.z,rubber)
		end
		block("Pressure hatch lintel",V(8.84,1.6,.69),0,4.66,room.z,blue,nil,true)
		marking(group,"Compartment sign",pose*CFrame.new(0,4.5,room.z+.37)*CFrame.Angles(0,math.pi,0),
			V(6.9,.77,.09),room.name,room.color,deck)
		marking(group,"Compartment sign",pose*CFrame.new(0,4.5,room.z-.37),
			V(6.9,.77,.09),room.name,room.color,deck)
	end
	for _,z in {-32,-22,-6,5,19,30} do
		for _,side in {-1,1} do
			local mount=block("Practical task rail",V(1.1,.42,7.3),side*5.1,5.07,z,deck)
			local bulb=part(group,"Work lamp",V(.68,.116,6.73),mount.CFrame*CFrame.new(0,-.26,0),
				if z<0 then rgb(190,232,238) else rgb(247,216,163),Enum.Material.Neon)
			lamp(bulb,bulb.Color,14,.85)
		end
		local a=pose:PointToWorldSpace(V(-7.5,5.63,z))
		local b=pose:PointToWorldSpace(V(7.5,5.63,z))
		line(group,"Cabin hoop crossmember",a,b,.36,.28,silver)
	end
	for _,side in {-1,1} do
		local x=side*9.85
		for _,segment in {{-33,-13},{-10,1},{7,11},{13,35}} do
			tube(group,"Warm copper conduit",pose:PointToWorldSpace(V(x,2.56,segment[1])),
				pose:PointToWorldSpace(V(x,2.56,segment[2])),.23,rgb(154,108,74))
			tube(group,"Window base rail",pose:PointToWorldSpace(V(x,-2.72,segment[1])),
				pose:PointToWorldSpace(V(x,-2.72,segment[2])),.21,silver)
		end
	end
	-- Fixed furniture hugs the ends and the wall. The center lane stays open.
	for _,side in {-1,1} do
		block("Observation perch",V(3.5,.44,4.3),side*6.9,-3.28,-37.1,blue,nil,true)
		block("Perch support",V(2.2,1.5,3.2),side*6.9,-4.12,-37.1,deck)
	end
	block("Wet lab cabinet",V(6,2.7,2.3),5.6,-3.48,36.88,blue,nil,true)
	block("Wet lab work surface",V(6.3,.26,2.55),5.6,-2,36.88,silver)
	for i=0,2 do
		local x=3.65+i*1.6
		local sample=block("Capped core specimen",V(.63,1.22,.65),x,-1.24,37.12,glass,Enum.Material.Glass)
		sample.Transparency=.34
		block("Specimen retaining clip",V(.79,.18,.78),x,-.62,37.12,deck)
		block("Cabinet handle",V(.65,.12,.16),x,-2.99,35.66,silver)
	end
	-- The pressure door remains the interaction point inside this recessed outer hatch.
	local center=V(10.86,-.45,4)
	for j=0,15 do
		local a,b=j*math.pi/8,(j+1)*math.pi/8
		local p=center+V(0,3.15*math.sin(a),3.15*math.cos(a))
		local q=center+V(0,3.15*math.sin(b),3.15*math.cos(b))
		line(group,"EVA rescue collar",pose:PointToWorldSpace(p),pose:PointToWorldSpace(q),.67,.51,amber)
	end
	for _,z in {1.05,6.95} do
		block("EVA pressure jamb",V(.3,8.3,.99),10.61,-.65,z,blue,nil,true)
	end
	block("EVA hatch sill",V(.31,1,7),10.61,-4.3,4,blue,nil,true)
	block("EVA hatch header",V(.31,1.02,7),10.61,2.99,4,blue,nil,true)
end

local function arrangeEquipment(world, shell, envelope, archive)
	local pose=envelope.CFrame
	local stations=world.Stations
	for name,spec in {
		ENGINE={-8.55,-2.385,23,math.pi/2},
		OPTICS={8.57,-2.385,-25,-math.pi/2},
		SONAR={-8.57,-2.385,-25,math.pi/2},
		["Battery stack"]={-8.82,-2.745,31,math.pi/2},
		["CABIN LIGHTS"]={-9.01,-2.71,3,math.pi/2},
		["LIFE SUPPORT"]={8.63,-2.385,19,-math.pi/2},
		["Starboard airlock"]={10.38,-.95,4,0},
		Section1={-9.64,-2.565,-17,math.pi/2},
		Section2={-9.64,-2.565,18,0},
		Section3={9.64,-2.565,25,math.pi/2},
		Sampler={7.8,-2.94,32,0},
	} do
		move(stations[name],pose:PointToWorldSpace(V(spec[1],spec[2],spec[3])),spec[4])
	end

	local computer=shell["Legend • CCTV   /   EXTERIOR"]
	local desk=shell["Camera desk"]
	computer.CFrame=pose*CFrame.new(8.77,-1.60,-34)*CFrame.Angles(0,-math.pi/2,0)*computer.CFrame.Rotation
	desk.CFrame=pose*CFrame.new(9.02,-3.7,-34)*CFrame.Angles(0,-math.pi/2,0)
	local lab=shell["Wet lab"]
	local monitor=lab:FindFirstChild("Hull status monitor",true)
	assert(monitor,"The live hull readout is required")
	monitor.Parent=shell
	move(monitor,pose:PointToWorldSpace(V(8.9,0,15)),-math.pi/2)
	for _,group in {lab,shell["Diver service"],shell["Drive gallery"],shell["Observation glazing"],
		shell["Watertight passages"],shell["Hull survey gear"]} do
		group.Parent=archive
	end
	local legacy=world["Bell • KESTREL 04"]
	for _,p in legacy:GetChildren() do p.Parent=archive end

	local propulsion=shell["External ballast and propulsors"]
	for _,p in propulsion:GetChildren() do
		if p:IsA("BasePart") and (p.Name:find("Nozzle",1,true) or p.Name:find("Rotor",1,true) or p.Name=="Shrouded aft thruster") then
			local side=math.sign(pose:PointToObjectSpace(p.Position).X)
			p.CFrame+=pose:VectorToWorldSpace(V(-side*10.45,-1.4,17.5))
			if p.Name=="Shrouded aft thruster" then p.Color=silver end
		else
			p.Parent=archive
		end
	end

	local frame={
		CageSpawn=CFrame.new(0,-2,-18),
		InsideLockSpawn=CFrame.new(6.6,-2,4)*CFrame.Angles(0,math.pi/2,0),
		OutsideSpawn=CFrame.new(16,-2.2,4)*CFrame.Angles(0,-math.pi/2,0),
		TetherAnchor=CFrame.new(11.1,-2,4)*CFrame.Angles(0,-math.pi/2,0),
		DiveCamera1=CFrame.new(0,4.46,-46.44)*CFrame.Angles(math.rad(-4),0,0),
		DiveCamera2=CFrame.new(11.5,3.3,-2)*CFrame.Angles(0,-math.pi/2,0),
		DiveCamera3=CFrame.new(0,3.28,46.37)*CFrame.Angles(math.rad(-4),math.pi,0),
		DiveCamera4=CFrame.new(-11.5,3.1,-2)*CFrame.Angles(0,math.pi/2,0),
		WormWindow1=CFrame.new(-10.73,.22,-17)*CFrame.Angles(0,math.pi/2,0),
		WormWindow2=CFrame.new(-10.73,.22,18)*CFrame.Angles(0,math.pi/2,0),
		WormWindow3=CFrame.new(10.73,.22,25)*CFrame.Angles(0,-math.pi/2,0),
	}
	for name,cf in frame do world[name].CFrame=pose*cf end
	local latch=world["Dive stage"]["Outer latch"]
	latch.CFrame=pose*CFrame.new(11.12,-1.45,4)*CFrame.Angles(0,-math.pi/2,0)
	local patches={V(11.2,-2.85,13),V(2.7,-7.18,7),V(-11.2,-2.85,-12),V(-7.1,-1.65,39.24)}
	for i,pos in patches do
		local site=world.BarnacleSites["Site"..i]
		site:PivotTo(site:GetPivot()+(pose:PointToWorldSpace(pos)-site.PrimaryPart.Position))
	end
	envelope.Size=V(21.2,12,84)
	for name,cf in {
		PlankMount=CFrame.new(-9.17,-3,8)*CFrame.Angles(0,math.pi/2,0),
		ExtinguisherMount=CFrame.new(9.67,-1.9,8.8)*CFrame.Angles(0,-math.pi/2,0),
		MedicalMount=CFrame.new(-9.39,-2.4,-4)*CFrame.Angles(0,-math.pi/2,0),
		IntercomMount=CFrame.new(9.54,-.23,-18)*CFrame.Angles(0,-math.pi/2,0),
		SonarBreakerMount=CFrame.new(-9.48,-.35,-20.35)*CFrame.Angles(0,math.pi/2,0),
	} do envelope:SetAttribute(name,cf) end
end

function Refit.install(world)
	local shell=world:WaitForChild("Pressure hull • Survey refit")
	if shell:FindFirstChild("Kestrel observation submarine") then return end
	local envelope=world:WaitForChild("ShipEnvelope")
	local storage=game:GetService("ServerStorage")
	local archive=Instance.new("Folder")
	archive.Name="Previous Kestrel geometry"
	local previous=shell:FindFirstChild("Kestrel expedition refit")
	if previous then previous.Parent=archive end
	local group=Instance.new("Model")
	group.Name="Kestrel observation submarine"
	meshHull(group,envelope.CFrame)
	cabin(group,envelope.CFrame)
	arrangeEquipment(world,shell,envelope,archive)
	group.Parent=shell
	archive.Parent=storage
end

return Refit
