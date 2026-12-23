-- Client-only. Authored pose samples, interpolated in scene time, never integrated.
local RS=game:GetService("ReplicatedStorage")
local clips=require(script.Parent:WaitForChild("DiveMotionCurves"))
local M={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local rad=math.rad
local flip=A(0,math.pi,0)
local function smooth(x)
	x=math.clamp(x,0,1)
	return x*x*(3-2*x)
end

function M.sample(name,frame)
	local keys=clips[name]
	local f=math.clamp(frame,0,#keys-1)
	local i=math.floor(f)
	local a,b=keys[i+1],keys[math.min(i+2,#keys)]
	local v=table.create(#a)
	for k,x in a do v[k]=x+(b[k]-x)*(f-i) end
	return table.unpack(v)
end

function M.mesh(folder,name)
	local kit=RS:FindFirstChild("Kestrel Last Breath")
	local src=kit and kit:FindFirstChild(name,true)
	if not src or not src:IsA("MeshPart") then return nil end
	local p=src:Clone()
	p.Transparency=1
	p.Parent=folder
	return p
end

-- The importer's glTF forward is +Z. Rebase at each wrist rather than rotating
-- about the bounding box. Pin the other end of each sleeve below the lens.
function M.hands(folder,action)
	local arms={}
	for _,side in {-1,1} do
		local hand=M.mesh(folder,side<0 and "GloveL" or "GloveR")
		local cuff=M.mesh(folder,"Seal")
		local arm=M.mesh(folder,"Sleeve")
		if not hand or not cuff or not arm then return function() end end
		local lamp=Instance.new("PointLight")
		lamp.Color=if action=="burn" then Color3.fromRGB(255,155,62) else Color3.fromRGB(169,222,242)
		local bounce=Instance.new("Attachment")
		bounce.Position=V(0,.15,-.82)
		bounce.Parent=cuff
		lamp.Range,lamp.Brightness,lamp.Parent=3.4,0,bounce
		table.insert(arms,{hand,cuff,arm,lamp,side,hand.Size})
	end
	return function(view,t,alpha,aspect)
		local width=math.clamp((aspect or 1.6)*.86,.56,1)
		for _,pair in arms do
			local hand,cuff,arm,lamp,s,rest=table.unpack(pair)
			local lag=if s<0 then (action=="drown" and 6 or action=="crush" and 1 or 3) else 0
			local x,y,d,pitch,yaw,roll,curl=M.sample(action,t*24-lag)
			local spread=if action=="fight" then .28 elseif action=="drown" then .12 else 0
			local wrist=view*C((x+spread)*s*width,y-(s<0 and .07 or 0)-(action=="fight" and .17 or 0),-d)
			local shoulder=view*V(.99*s*width,-1.27,.08)
			local delta=wrist.Position-shoulder
			local sleeve=CFrame.lookAt(wrist.Position,shoulder,view.UpVector)*A(math.pi*.5,0,0)
			arm.CFrame=sleeve*C(0,-delta.Magnitude*.5,0)*flip
			arm.Size=V(.57,delta.Magnitude+.18,.51)
			cuff.CFrame=sleeve*C(0,-.13,0)*flip
			local turn=wrist*A(rad(pitch-23*curl),s*rad(yaw),s*rad(roll))
			hand.CFrame=turn*C(-s*.071,.37-.067*curl,-.045)*flip
			hand.Size=rest*V(1,1-.15*curl,1+.12*curl)
			hand.Transparency,cuff.Transparency,arm.Transparency=1-alpha,1-alpha,1-alpha
			lamp.Brightness=alpha*(if action=="burn" then 2+.7*math.sin(t*27) else .95)
		end
	end
end

function M.personal(camera,kind)
	local folder=Instance.new("Folder")
	folder.Name,folder.Parent="Last breath",camera
	local action=({crush="crush",burn="burn",drown="drown",creature="fight"})[kind] or "fall"
	local hands=M.hands(folder,action)
	local ribs={}
	if kind=="crush" then
		for i=1,10 do
			local rib=Instance.new("Part")
			rib.Name="Buckling visor"
			rib.Anchored,rib.CanCollide,rib.CanTouch,rib.CanQuery,rib.CastShadow=true,false,false,false,false
			rib.Color,rib.Material=Color3.fromRGB(35,52,58),Enum.Material.Metal
			rib.Parent=folder
			ribs[i]=rib
		end
	end
	local function draw(t)
		local aspect=camera.ViewportSize.X/math.max(1,camera.ViewportSize.Y)
		hands(camera.CFrame,t,1-smooth((t-2.08)/.4),aspect)
		for i,part in ribs do
			local a=i*.2*math.pi
			local x=smooth((t-.48-.028*(i%3))/.41)
			local distance=1.34-x*1.24
			part.CFrame=camera.CFrame*C(math.cos(a)*distance*aspect,math.sin(a)*distance,-1.16)
				*A(0,.43*x,a+math.pi/2+.55*x)
			part.Size=V(.6*math.max(1,aspect),.65,.18)
		end
	end
	return draw,function() folder:Destroy() end
end

-- Use only the visible imported surfaces, never constraints, collision or AI.
function M.predator(scene,squid)
	local world=workspace:FindFirstChild("Thalassa")
	local contacts=world and world:FindFirstChild("Contacts")
	local library=RS:FindFirstChild("DiveStuntDoubles") or contacts
	local model=library and library:FindFirstChild(squid and "GiantSquid" or "Leviathan")
	if not model or not model.PrimaryPart then return false end
	local shape=model:FindFirstChild(squid and "Squid Body" or "01 Hide - Basalt hide",true)
	if not shape or not shape:IsA("MeshPart") then return false end
	local root=model.PrimaryPart.CFrame
	local scale=(squid and 43 or 46)/shape.Size.Z
	local body={}
	for _,p in model:GetDescendants() do
		if not p:IsA("MeshPart") or not p.Archivable then continue end
		if squid and (p.Name:find("Arm") or p.Name:find("Tentacle")) then continue end
		local clone=p:Clone()
		for _,child in clone:GetChildren() do
			if not child:IsA("SurfaceAppearance") then child:Destroy() end
		end
		clone.Anchored,clone.CanCollide,clone.CanTouch,clone.CanQuery,clone.CastShadow=true,false,false,false,false
		clone.LocalTransparencyModifier,clone.Transparency=0,1
		clone.Size=p.Size*scale
		local offset=root:ToObjectSpace(p.CFrame)
		offset=offset.Rotation+offset.Position*scale
		local key=string.sub(p.Name,1,2)
		if key=="17" or key=="07" then clone.Material=Enum.Material.Neon end
		if key=="17" then
			local lamp=Instance.new("PointLight")
			lamp.Color,lamp.Range,lamp.Brightness,lamp.Parent=Color3.fromRGB(98,210,245),32,0,clone
			scene.pursuerLight=lamp
		end
		clone.Parent=scene.folder
		table.insert(body,{part=clone,offset=offset,key=key})
	end
	scene.bodyMeshes=true
	scene.predator=body
	return true
end

function M.hunt(scene,p,t,view,squid)
	local e=scene.escape
	local f=if squid then (p-.34)*100 else (p-.36)*136
	local pitch,bank,yaw,dash,splay,bite=M.sample(squid and "jet" or "strike",f)
	local alpha=smooth((p-.355)/.13)
	local side=e.heading:Cross(Vector3.yAxis)
	local start=squid and 88 or 95
	local finish=squid and 19 or 25
	local gap=start+(finish-start)*dash
	local center=e.position:Lerp(e.origin,1-math.clamp(dash+.14,0,1))
	local flank=(1-dash)*(squid and -26 or 30)
	local target=center+e.heading*gap+side*flank+V(0,(squid and 6 or -9)*(1-dash)+2,0)
	local actor=CFrame.lookAt(target,e.position)*A(rad(pitch),rad(yaw),rad(bank))
	for _,piece in scene.predator do
		local cf=piece.offset
		if piece.key=="02" then
			cf=C(0,-5,-9)*A(-.075*splay,0,0)*C(0,5,9)*cf
		elseif piece.key=="15" or piece.part.Name:find("Squid Fin") then
			cf=A(0,.12*math.sin(3.4*t),.07*math.sin(5*t))*cf
		end
		piece.part.CFrame=actor*cf
		local glow=piece.key=="17" or piece.key=="07"
		piece.part.Transparency=1-(glow and smooth((p-.265)/.12) or alpha)
	end
	if scene.pursuerLight then scene.pursuerLight.Brightness=3*smooth((p-.29)/.13) end
	local focus=smooth((p-(squid and .645 or .64))/(squid and .09 or .046))
	view=view:Lerp(CFrame.lookAt(view.Position,target),focus)
	return view,actor,alpha,splay,bite
end

-- Fluted muscle rings contract in sequence, pulled towards the swallowing wave.
function M.throat(scene)
	local rings={}
	for i=0,6 do
		local ring=M.mesh(scene.folder,"Crop")
		if not ring then break end
		local barb=i%2==0 and M.mesh(scene.folder,"Rasp")
		table.insert(rings,{ring,barb,i})
	end
	return function(q)
		for _,r in rings do
			local ring,barb,i=r[1],r[2],r[3]
			local wave=math.exp(-((i-7*q-1.8)^2)*1.1)
			local size=(19-i*1.53)*(1-.42*wave)
			ring.Size=V(size,size*.78,3.3)
			ring.CFrame=scene.mouth*C(1.45*math.sin(i*.8),-.29*i,-4.9*i)*A(.08,.13,i*.41+.32*wave)
			ring.Transparency=0
			if barb then
				barb.Size=V(size*.83,size*.64,2.2)
				barb.CFrame=ring.CFrame*A(0,math.pi,-wave*.34)
				barb.Transparency=0
			end
		end
	end
end
function M.ship(folder)
	local library=RS:FindFirstChild("DiveStuntDoubles")
	local model=library and library:FindFirstChild("Kestrel")
	if not model then return end
	local hull=model:Clone()
	local lights={}
	for _,side in {-1,1} do
		for i=-3,3 do
			local p=Instance.new("Part")
			p.Name,p.Size="Distress strip",V(.28,.47,2.8)
			p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
			p.CFrame=C(side*14.05,-1,i*10)
			p.Color,p.Material=Color3.fromRGB(255,91,51),Enum.Material.Neon
			p.Parent=hull
			table.insert(lights,p)
		end
	end
	hull.Parent=folder
	return hull,lights
end

function M.belly(scene)
	local ship=scene.belly.ship
	local hull,lights=M.ship(scene.folder)
	local shift=V(3100,0,3100)
	local start=(ship+shift)*C(0,0,-9)
	if hull then hull:ScaleTo(.59) hull:PivotTo(start) end
	local set={}
	for _,p in scene.folder:GetChildren() do
		if p:IsA("BasePart") and (p.Name=="Muscle fold" or p.Name=="Belly wall" or p.Name=="Closed stomach passage" or p.Name=="Reflected cabin light") then
			table.insert(set,p)
		end
	end
	local folds={}
	for i=-3,3 do
		local muscle=M.mesh(scene.folder,"Crop")
		if muscle then table.insert(folds,{muscle,i}) end
	end
	local hands=M.hands(scene.folder,"crush")
	local exterior=false
	return function(p,t,view,aspect)
		if p<.46 then
			hands(view,math.clamp((p-.06)*1.34,0,.53),smooth(p/.11)*(1-smooth((p-.37)/.07)),aspect)
			return
		end
		if not exterior then
			exterior=true
			hands(view,0,0,aspect)
			-- Isolate the exterior on the cut so the actual cabin won't protrude.
			ship+=shift
			scene.belly.stage=ship
			for _,part in set do part.CFrame+=shift end
			for _,entry in scene.belly.folds do entry.rest+=shift end
		end
		local u=smooth((p-.48)/.45)
		local kick=smooth((p-.69)/.052)-smooth((p-.742)/.12)
		if hull then
			hull:PivotTo(start*C(-2*u,-5*u+1.9*kick,10*u)*A(.11*u,.025,.18*u+.095*kick))
			for i,light in lights do light.Transparency=smooth((p-.66-.018*(i%7))/.06) end
		end
		for _,entry in folds do
			local ring,index=entry[1],entry[2]
			local clamp=math.exp(-((index+4-u*8)^2)*.86)
			local close=1-.37*clamp
			ring.Size=V(67*close,61*close,14)
			ring.CFrame=ship*C(0,-1,index*19)*A(.07*clamp,.04,index*.48+.25*u)
			ring.Color=Color3.fromRGB(106+26*clamp,37,55)
			ring.Transparency=0
		end
	end
end

function M.bindWorm(folder)
	local collar=M.mesh(folder,"Crop")
	local teeth=M.mesh(folder,"Rasp")
	local lamp=Instance.new("PointLight")
	lamp.Range,lamp.Color=6,Color3.fromRGB(249,159,111)
	lamp.Parent=collar
	return function(view,p)
		if not collar or not teeth then return end
		local jab=smooth((p-.22)/.28)
		local reach=smooth((p-.49)/.27)
		local alpha=smooth((p-.14)/.23)
		local radius=.62+1.4*jab+1.6*reach
		local cf=view*C(.26*(1-jab),.19*(1-jab),-4.3+2.35*jab+reach)*A(.16*(1-jab),0,-.38*jab)
		collar.Size=V(radius,radius*.85,.9)
		teeth.Size=V(radius*.84,radius*.71,.66)
		collar.CFrame=cf
		teeth.CFrame=cf*C(0,0,.19)*A(0,math.pi,p*2)
		teeth.Transparency,collar.Transparency=1-alpha,1-alpha
		lamp.Brightness=1.72*alpha
	end
end

function M.wrapping(scene)
	local limbs={}
	for i=1,4 do
		local chain={}
		for j=1,16 do
			local part=Instance.new("Part")
			part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch,part.CastShadow=true,false,false,false,false
			part.Material=Enum.Material.Slate
			part.Color=Color3.fromRGB(46+j,69,78)
			local mesh=Instance.new("SpecialMesh")
			mesh.MeshType,mesh.Parent=Enum.MeshType.Sphere,part
			part.Transparency,part.Parent=1,scene.folder
			chain[j]=part
		end
		limbs[i]=chain
	end
	return function(p,split)
		local fade=smooth((p-.158)/.04)
		for i,chain in limbs do
			local half=i%2+1
			local grip=smooth((p-(i-1)*.008)/.071)
			local dir=half==1 and -1 or 1
			local pivot=scene.halves[half]:GetPivot()*C(0,0,dir*(i<=2 and 3 or 22))
			local function point(u)
				local angle=-1.45+u*(2.3+2.79*grip)
				local x=(17+13*(1-grip))*math.cos(angle)
				local y=(10+18*(1-grip))*math.sin(angle)
				return pivot*V(x,y-39*(1-u)^7,dir*(u*12-6))
			end
			local from=point(0)
			for j,part in chain do
				local u=j/#chain
				local to=point(u)
				local r=(6+split)*(1-u*.86)
				part.CFrame=CFrame.lookAt((from+to)*.5,to)
				part.Size=V(r,r,(from-to).Magnitude+r*.83)
				part.Transparency=fade
				from=to
			end
		end
	end
end
return M
