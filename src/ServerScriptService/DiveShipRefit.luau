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
local beamScale=1.34
local windows={-31,-24,-17,-10,-3,4,11,18,25,32}

local function move(model, position, yaw)
	local center=if model:IsA("BasePart") then model.Position else select(1,model:GetBoundingBox()).Position
	model:PivotTo(CFrame.new(position)*CFrame.Angles(0,yaw,0)*CFrame.new(-center)*model:GetPivot())
end

local function meshHull(group, pose)
	local stretch=V(beamScale,1,1)
	local function point(v)
		return pose:PointToWorldSpace(v*stretch)
	end
	local function frame(cf)
		return pose*(cf.Rotation+cf.Position*stretch)
	end
	local function oval(name,size,cf,color)
		return pill(group,name,size*stretch,frame(cf),color)
	end
	local function box(name,size,x,y,z,col,mat,solid)
		local p=part(group,name,size*stretch,frame(CFrame.new(x,y,z)),col,mat)
		p.CanCollide,p.CanQuery=solid==true,solid==true
		return p
	end
	local function segment(name,a,b,r,col)
		return tube(group,name,point(a),point(b),r,col)
	end
	local function bead(name,a,b,w,h,tint,material)
		return line(group,name,point(a),point(b),w,h,tint,material)
	end
	local function piece(a,b,c,d,col)
		panelTriangle(group,point(a),point(b),point(c),col,true)
		panelTriangle(group,point(c),point(b),point(d),col,true)
	end
	local function cyl(name,diameter,depth,cf,color,material)
		return part(group,name,V(depth,diameter,diameter),frame(cf),color,material,Enum.PartType.Cylinder)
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
	local visor=part(group,"Panoramic bow observation dome",V(10.9*beamScale,10.9,3.95),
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
			pill(group,"Ballast pod end cap",V(3.08,3.08,4.2),frame(CFrame.new(x,-4.7,z)),silver)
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
		local mark=frame(CFrame.new(side*10.84,2.63,-26)*CFrame.Angles(0,-side*math.pi/2,0))
		marking(group,"Hull registration",mark,V(8.75,.8,.1),"KESTREL   04",rubber,chalk)
	end

	-- A flush bridge sail, periscope and rescue deck sit on the narrow centerline.
	box("Surfacing deck",V(9.5,.38,65),0,7.16,-2,silver,Enum.Material.DiamondPlate)
	oval("Bridge sail",V(6.7,7.9,13),CFrame.new(0,9.35,-22)*CFrame.Angles(-.22,0,0),chalk)
	oval("Bridge sail dark visor",V(5.76,2.26,4.3),CFrame.new(0,10.5,-26.65),rubber)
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
	oval("Stern drive fairing",V(12.55,9.25,12.85),CFrame.new(0,-.8,45.5),blue)
	local fore=box("Bow camera dome",V(1.65,.95,1.22),0,4.45,-45.65,rubber)
	local aft=box("Stern camera dome",V(1.65,.95,1.22),0,4.3,50.6,rubber)
	for _,p in {fore,aft} do
		part(group,"Camera lens",V(1.02,.59,.15),p.CFrame*CFrame.new(0,0,(if p==fore then -.67 else .67)),glass,Enum.Material.Glass)
	end
end

local function cabin(group, pose)
	local function room(name)
		local model=Instance.new("Model")
		model.Name=name
		model.Parent=group
		return model
	end
	local function block(parent,name,size,x,y,z,color,mat,solid)
		local p=part(parent,name,size,pose*CFrame.new(x,y,z),color,mat)
		p.CanCollide,p.CanQuery=solid==true,solid==true
		return p
	end
	local function pipe(parent,name,a,b,diameter,color)
		return tube(parent,name,pose:PointToWorldSpace(a),pose:PointToWorldSpace(b),diameter,color)
	end
	local function sign(parent,name,text,frame,width,ink)
		return marking(parent,name,pose*frame,V(width,.67,.08),text,ink,deck)
	end
	local function taskLight(parent,frame,length,color,level)
		part(parent,"Recessed fixture",V(.85,.3,length+.32),pose*frame,deck,Enum.Material.Metal)
		local lens=part(parent,"Work lamp",V(.54,.085,length),pose*frame*CFrame.new(0,-.19,0),color,Enum.Material.Neon)
		lamp(lens,color,15,level)
	end
	local function rail(parent,name,a,b,w,h,color)
		return line(parent,name,pose:PointToWorldSpace(a),pose:PointToWorldSpace(b),w,h,color)
	end

	local passage=room("Pressure partitions")
	for _,z in {-12,12} do
		for _,side in {-1,1} do
			block(passage,"Pressure partition",V(6.7,9.85,.52),side*10.67,.12,z,blue,nil,true)
			block(passage,"Rebated hatch jamb",V(.67,7.9,.91),side*7.05,-.75,z,silver)
			block(passage,"Hatch edge strip",V(.14,7.15,.31),side*6.67,-.83,z,amber)
		end
		block(passage,"Pressure hatch header",V(15.06,1.3,.75),0,4.46,z,blue,nil,true)
	end
	sign(passage,"Bridge wayfinding","OBSERVATION BRIDGE",CFrame.new(0,4.42,-11.54)*CFrame.Angles(0,math.pi,0),9,teal)
	sign(passage,"Suit-up wayfinding","SUIT UP  /  AIRLOCK",CFrame.new(0,4.42,-12.46),9,amber)
	sign(passage,"Engineering wayfinding","DRIVE  /  WET LAB",CFrame.new(0,4.42,11.54),9,teal)
	sign(passage,"Airlock wayfinding","DIVE LOCK  /  FIRST AID",CFrame.new(0,4.42,12.46)*CFrame.Angles(0,math.pi,0),9,amber)

	local bridge=room("Observation gallery")
	local bridgeBlue=rgb(51,84,111)
	local ice=rgb(188,231,246)
	-- The low console faces the raised gallery, with lanes around both sides.
	block(bridge,"Panoramic gallery deck",V(17,.41,6.35),0,-4.03,-36.15,blue,Enum.Material.Metal,true)
	local from,to=V(0,-4.86,-28.9),V(0,-3.84,-33.0)
	local ramp=rail(bridge,"Gallery access ramp",from,to,11.7,.24,silver)
	ramp.CanCollide,ramp.CanQuery=true,true
	for _,side in {-1,1} do
		block(bridge,"Raised gallery bench",V(2.8,.44,4.45),side*6.56,-2.17,-36.25,bridgeBlue,nil,true)
		block(bridge,"Bench riser",V(2.35,1.48,4),side*6.56,-3.1,-36.25,deck)
		rail(bridge,"Gallery step edge",V(side*7.95,-3.79,-33),V(side*7.95,-3.79,-39),.13,.1,amber)
		local a=V(side*3.3,5.67,-34)
		local b=V(side*9.4,4.72,-30.5)
		local c=V(side*11.1,3.45,-22)
		rail(bridge,"Swept bridge eyebrow",a,b,.72,.45,bridgeBlue)
		rail(bridge,"Swept bridge eyebrow",b,c,.72,.42,bridgeBlue)
		taskLight(bridge,CFrame.new(side*6.5,5.04,-27)*CFrame.Angles(0,side*.22,0),7.2,ice,.77)
		local desk=block(bridge,"Console foundation",V(2.15,.19,9.6),side*11.6,-4.75,-25,bridgeBlue,Enum.Material.Metal)
		lamp(desk,ice,8,.29)
	end
	block(bridge,"Chart pedestal",V(3.38,1.46,4.16),0,-4.07,-20.2,bridgeBlue,nil,true)
	block(bridge,"Chart table rim",V(4.8,.38,5.57),0,-3.22,-20.2,deck,nil,true)
	local chart=block(bridge,"Illuminated chart surface",V(4.46,.05,5.26),0,-3.01,-20.2,rgb(64,130,144),Enum.Material.SmoothPlastic)
	local face=Instance.new("SurfaceGui")
	face.Face,face.CanvasSize,face.LightInfluence=Enum.NormalId.Top,Vector2.new(320,380),.45
	face.Parent=chart
	for i=1,7 do
		local stripe=Instance.new("Frame")
		stripe.BorderSizePixel=0
		stripe.BackgroundColor3=ice
		stripe.BackgroundTransparency=.64
		stripe.Position=UDim2.fromScale(.08,i/8)
		stripe.Size=UDim2.fromScale(.84,.005)
		stripe.Parent=face
	end
	local legend=Instance.new("TextLabel")
	legend.Size,legend.BackgroundTransparency=UDim2.fromScale(1,.19),1
	legend.Text,legend.Font,legend.TextScaled,legend.TextColor3="TRENCH PROFILE",Enum.Font.Code,true,ice
	legend.Parent=face
	local profile={{26,110},{58,120},{88,114},{122,170},{156,189},{189,239},{213,260},{243,271},{282,246},{300,226}}
	for i=2,#profile do
		local a,b=Vector2.new(table.unpack(profile[i-1])),Vector2.new(table.unpack(profile[i]))
		local axis=b-a
		local trace=Instance.new("Frame")
		trace.AnchorPoint=Vector2.new(.5,.5)
		trace.Position=UDim2.fromOffset((a.X+b.X)*.5,(a.Y+b.Y)*.5)
		trace.Size,trace.Rotation=UDim2.fromOffset(axis.Magnitude+1,3),math.deg(math.atan2(axis.Y,axis.X))
		trace.BorderSizePixel,trace.BackgroundColor3=0,ice
		trace.Parent=face
	end
	local reading=legend:Clone()
	reading.Name,reading.Position,reading.Size="Chart depth readout",UDim2.fromScale(.12,.86),UDim2.fromScale(.76,.1)
	reading.Text="DEPTH   0 m"
	reading.Parent=face

	local lock=room("Diver staging and triage")
	local orange=rgb(201,119,54)
	local wet=rgb(58,73,76)
	local warm=rgb(255,216,158)
	block(lock,"Recessed wet deck",V(8.82,.085,7.55),9.15,-4.793,4,wet,Enum.Material.DiamondPlate)
	for _,z in {.34,7.66} do
		block(lock,"Drain channel",V(8.68,.09,.46),9.15,-4.74,z,rubber,Enum.Material.Metal)
		for i=0,11 do
			block(lock,"Drain slot rib",V(.08,.036,.39),5.37+i*.69,-4.681,z,silver)
		end
	end
	local rimX=10.86*beamScale
	local center=V(rimX,-.45,4)
	for j=0,15 do
		local a,b=j*math.pi/8,(j+1)*math.pi/8
		local p=center+V(0,3.15*math.sin(a),3.15*math.cos(a))
		local q=center+V(0,3.15*math.sin(b),3.15*math.cos(b))
		rail(lock,"EVA rescue collar",p,q,.67,.51,amber)
	end
	for _,z in {1.05,6.95} do
		block(lock,"EVA pressure jamb",V(.3,8.3,.99),14.23,-.65,z,blue,nil,true)
	end
	block(lock,"EVA hatch sill",V(.31,1,7),14.23,-4.3,4,blue,nil,true)
	block(lock,"EVA hatch header",V(.31,1.02,7),14.23,2.99,4,blue,nil,true)
	for _,x in {4.6,11.85} do
		taskLight(lock,CFrame.new(x,4.29,3.98),6.8,warm,.95)
	end
	for _,z in {-8.7,-5.1,-1.5} do
		block(lock,"Suit drying locker",V(1.52,5.25,3.26),12.82,-2.18,z,wet,nil,true)
		block(lock,"Drying locker door",V(.21,4.84,2.98),11.96,-2.12,z,orange)
		block(lock,"Door pull",V(.18,.94,.17),11.8,-1.63,z+.88,silver)
		for i=0,3 do
			block(lock,"Locker breath vent",V(.25,.08,1.98),11.82,-3.53+i*.14,z,rubber)
		end
	end
	block(lock,"Diver dressing bench",V(3.05,.47,2.94),7.34,-3.31,-2.98,orange,nil,true)
	for _,z in {-4.1,-1.9} do
		block(lock,"Bench pedestal",V(1.25,1.36,.33),7.34,-4.16,z,deck)
	end
	sign(lock,"Staging identification","EVA   /   SUIT STOWAGE",CFrame.new(11.76,1.31,-5.1)*CFrame.Angles(0,math.pi/2,0),7,warm)
	block(lock,"Triage divider",V(.29,3.43,5.8),-6.05,-2.99,-5.54,blue,nil,true)
	local screen=block(lock,"Frosted triage screen",V(.2,1.32,5.8),-6.05,-.62,-5.54,ice,Enum.Material.Glass,true)
	screen.Transparency=.32
	pipe(lock,"Divider hand rail",V(-5.91,-.1,-8.3),V(-5.91,-.1,-2.78),.14,silver)
	block(lock,"First-aid bench",V(2.4,.46,5.02),-10.76,-3.35,-8.89,blue,nil,true)
	block(lock,"First-aid cushion",V(2.29,.17,4.9),-10.76,-3.03,-8.89,ice)
	taskLight(lock,CFrame.new(-9.36,3.42,-4.84),5,ice,.53)
	sign(lock,"Aid station identification","FIRST AID",CFrame.new(-6.03,-.19,-5.46)*CFrame.Angles(0,-math.pi/2,0),4.1,ice)

	local engineering=room("Drive hall")
	local copper=rgb(151,100,67)
	local lime=rgb(116,225,181)
	for _,z in {18,31} do
		rail(engineering,"Machine gantry",V(-13,3.81,z),V(-4.5,3.81,z),.76,.58,deck)
		for _,x in {-12.5,-5.3} do
			pipe(engineering,"Gantry hanger",V(x,3.8,z),V(x,5.1,z),.36,silver)
		end
		taskLight(engineering,CFrame.new(-7.7,3.4,z),5.3,warm,.63)
	end
	block(engineering,"Thrust bed",V(5.88,.33,8.31),-10.27,-4.58,16.68,deck,Enum.Material.DiamondPlate,true)
	pipe(engineering,"Turbine pressure housing",V(-10.22,-2.14,13.16),V(-10.22,-2.14,20.19),4.36,wet)
	for _,z in {13.51,15.28,17.16,19.67} do
		pipe(engineering,"Casing ring",V(-10.22,-2.14,z-.105),V(-10.22,-2.14,z+.105),4.65,silver)
	end
	pipe(engineering,"Forward bearing cap",V(-10.22,-2.14,12.87),V(-10.22,-2.14,13.24),2.46,deck)
	pipe(engineering,"Heat supply elbow",V(-11.94,.24,15),V(-12.62,1.35,15),.62,copper)
	pipe(engineering,"Primary coolant line",V(-12.62,1.35,15),V(-12.62,1.35,32.5),.61,copper)
	pipe(engineering,"Return manifold",V(-10.69,1.38,15),V(-10.69,1.38,32.5),.44,silver)
	for i=1,5 do
		local tag=block(engineering,"Drive running indicator",V(.14,.105,.82),-7.92,-1.58,13.66+i*.91,lime,Enum.Material.Neon)
		tag:SetAttribute("DriveRunningIndicator",true)
	end
	for _,z in {14.2,19.3} do
		block(engineering,"Turbine barrier post",V(.34,2.2,.34),-7.05,-3.7,z,amber)
	end
	pipe(engineering,"Turbine barrier handrail",V(-7.05,-2.68,14.2),V(-7.05,-2.68,19.3),.16,amber)
	sign(engineering,"Engineering identification","PROPULSION",CFrame.new(-12.9,2.53,23.7)*CFrame.Angles(0,-math.pi/2,0),8,warm)

	local lab=room("Wet laboratory")
	local white=rgb(187,206,211)
	local pale=rgb(182,238,220)
	block(lab,"Lab acoustic screen base",V(.29,2.08,11.08),4.95,-3.76,24.7,blue,nil,true)
	local labGlass=block(lab,"Lab acoustic glazing",V(.21,3,11.08),4.95,-1.23,24.7,glass,Enum.Material.Glass,true)
	labGlass.Transparency=.64
	pipe(lab,"Glazing pressure rail",V(4.95,.34,19.2),V(4.95,.34,30.22),.21,silver)
	block(lab,"Wet lab cabinetry",V(2.25,2.89,5.7),12.6,-3.38,35.69,blue,nil,true)
	block(lab,"Sterile counter lip",V(2.45,.25,6.1),12.6,-1.82,35.69,white)
	for i=0,2 do
		local z=33.76+i*1.48
		local jar=block(lab,"Capped core sample",V(.67,1.24,.78),12.24,-1.08,z,glass,Enum.Material.Glass)
		jar.Transparency=.3
		block(lab,"Specimen cap",V(.76,.16,.88),12.24,-.37,z,deck)
		block(lab,"Cabinet latch",V(.15,.18,.49),11.43,-2.92,z,silver)
	end
	block(lab,"Sterile preparation surface",V(4.24,.28,2.34),8.02,-2.06,36.78,white,nil,true)
	block(lab,"Instrument stand",V(1.78,2.68,1.27),8.02,-3.5,36.78,blue)
	taskLight(lab,CFrame.new(9.16,4.63,23.43),8.2,pale,.85)
	taskLight(lab,CFrame.new(9.16,4.63,33.81),6.25,pale,.8)
	sign(lab,"Wet lab identification","WET LAB  /  SAMPLE PREP",CFrame.new(8.72,2.48,38.62)*CFrame.Angles(0,math.pi,0),8,pale)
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

local function widenLayout(world,shell,envelope)
	local pose=envelope.CFrame
	local function shift(object,x,y,z)
		local offset=pose:VectorToWorldSpace(V(x,y,z))
		object:PivotTo(object:GetPivot()+offset)
	end
	for name,delta in {
		ENGINE=V(-3.5,0,0),OPTICS=V(3.4,0,0),SONAR=V(-3.4,0,0),
		["Battery stack"]=V(-3.3,0,0),["CABIN LIGHTS"]=V(-3.5,0,0),
		["LIFE SUPPORT"]=V(3.6,0,0),["Starboard airlock"]=V(3.61,0,0),
		Section1=V(-3.6,0,0),Section2=V(-3.6,0,0),Section3=V(3.6,0,0),
		Sampler=V(4.05,0,-1.55),
	} do shift(world.Stations[name],delta.X,delta.Y,delta.Z) end
	for _,name in {"Legend • CCTV   /   EXTERIOR","Camera desk","Hull status monitor"} do
		shift(shell[name],3.45,0,0)
	end
	for _,p in shell["External ballast and propulsors"]:GetChildren() do
		local x=pose:PointToObjectSpace(p.Position).X
		shift(p,math.sign(x)*2.65,0,0)
	end
	for name,x in {
		TetherAnchor=3.61,InsideLockSpawn=3.61,OutsideSpawn=4.15,
		DiveCamera2=3.72,DiveCamera4=-3.72,WormWindow1=-3.61,WormWindow2=-3.61,WormWindow3=3.61,
	} do shift(world[name],x,0,0) end
	world.CageSpawn.CFrame=pose*CFrame.new(-1.25,-2,-15.55)
	shift(world.DiveCamera3,0,1.05,5)
	shift(world["Dive stage"]["Outer latch"],3.61,0,0)
	shift(world.BarnacleSites.Site1,3.66,0,0)
	shift(world.BarnacleSites.Site3,-3.66,0,0)
	shift(world.BarnacleSites.Site4,-1.2,0,0)
	for name,delta in {
		PlankMount=V(-3.38,0,0), ExtinguisherMount=V(3.54,0,0),
		MedicalMount=V(-3.68,0,1.55),IntercomMount=V(3.58,0,0),SonarBreakerMount=V(-3.55,0,0),
	} do envelope:SetAttribute(name,envelope:GetAttribute(name)+delta) end
	envelope.Size=V(halfWidth*2*beamScale,12,84)
end

function Refit.install(world)
	local shell=world:WaitForChild("Pressure hull • Survey refit")
	local observation=shell:FindFirstChild("Kestrel observation submarine")
	if observation and observation:GetAttribute("CompartmentLayout")==2 then return end
	local envelope=world:WaitForChild("ShipEnvelope")
	local group=Instance.new("Model")
	group.Name="Kestrel observation submarine"
	group:SetAttribute("CompartmentLayout",2)
	meshHull(group,envelope.CFrame)
	cabin(group,envelope.CFrame)
	local storage=game:GetService("ServerStorage")
	if observation then
		observation.Name="Kestrel narrow observation cabin"
		observation.Parent=storage
	else
		local archive=Instance.new("Folder")
		archive.Name="Previous Kestrel geometry"
		local previous=shell:FindFirstChild("Kestrel expedition refit")
		if previous then previous.Parent=archive end
		arrangeEquipment(world,shell,envelope,archive)
		archive.Parent=storage
	end
	widenLayout(world,shell,envelope)
	group.Parent=shell
end

return Refit
