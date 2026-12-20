-- A passing current, not a skybox. Everything follows the moving hull and
-- is local to this camera. The server alone decides when the water is safe.
local Lighting=game:GetService("Lighting")
local GuiService=game:GetService("GuiService")
local Bloom={}
local rgb=Color3.fromRGB
local V=Vector3.new
local Y=Vector3.yAxis
local TAU=math.pi*2
local palettes={
	{rgb(46,184,221),rgb(169,255,250),rgb(94,92,250)},
	{rgb(223,68,152),rgb(255,206,174),rgb(177,64,229)},
	{rgb(142,112,247),rgb(237,185,255),rgb(49,190,246)},
	{rgb(38,193,164),rgb(223,255,154),rgb(36,126,197)},
}
-- x, height at mid-passage, z, bell radius, colour. Clear of both
-- ends of the long Kestrel, including when the trailing arms sweep in.
local school={
	{8,8,-119,33,1},{-58,9,-39,25,2},{54,6,-26,23,4},
	{51,13,36,21,2},{-55,5,24,19,1},{-19,10,111,26,3},
	{86,24,-81,17,3},{-91,-10,-82,16,4},{80,-9,5,14,1},
	{-98,28,8,20,3},{-70,21,86,15,2},{68,1,97,17,1},
	{56,32,-134,11,2},{-49,-8,-129,13,3},{-121,8,-22,9,1},
	{122,21,19,12,4},{-42,38,124,10,4},{38,-20,115,12,2},
}
local field,grade,glow,origin
local actors,lamps,plumes,veils={},{},{},{}
local entry,depth,rising,age,level,nextDraw=nil,0,false,0,0,0
local tide,deep=rgb(52,183,155),rgb(7,52,81)
local function ease(x)
	x=math.clamp(x,0,1)
	return x*x*(3-2*x)
end
local function radial(a) return V(math.cos(a),0,math.sin(a)) end
local function part(parent,name,position,size,color,material,ball)
	local p=Instance.new("Part")
	p.Name,p.CFrame,p.Size,p.Color=name,CFrame.new(position),size,color
	p.Material=material
	if ball then
		local mesh=Instance.new("SpecialMesh")
		mesh.MeshType,mesh.Parent=Enum.MeshType.Sphere,p
	end
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p.Parent=parent
	return p
end

local function anchor(root,position)
	local a=Instance.new("Attachment")
	a.Position,a.Parent=position,root
	return a
end


local function thread(core,name,a,b,w0,w1,c0,c1,curve0,curve1,alpha)
	local line=Instance.new("Beam")
	line.Name,line.Attachment0,line.Attachment1=name,a,b
	line.FaceCamera,line.Segments=true,12
	line.Width0,line.Width1=w0,w1
	line.CurveSize0,line.CurveSize1=curve0,curve1
	line.Color,line.Transparency=ColorSequence.new(c0,c1),alpha
	line.LightEmission,line.LightInfluence,line.Brightness=1,0,0
	line.Enabled=false
	line.Parent=core
	return line
end
local fade=NumberSequence.new({
	NumberSequenceKeypoint.new(0,.22),NumberSequenceKeypoint.new(.45,.46),NumberSequenceKeypoint.new(1,1)})
local vein=NumberSequence.new(.51)
local lace=NumberSequence.new(.24)
local function jelly(i)
	local spec=school[i]
	local r,c=spec[4],palettes[spec[5]]
	local near=i<=6
	local model=Instance.new("Model")
	model.Name="Crown jelly "..i
	local core=part(model,"Crown pivot",Vector3.zero,Vector3.one,c[1],Enum.Material.SmoothPlastic)
	core.Transparency=1
	model.PrimaryPart=core
	local a={model=model,base=V(spec[1],spec[2],spec[3]),radius=r,phase=i*2.39996,
		shells={},lines={},tails={},rim={},near=near}
	local function shell(name,pos,width,height,color,alpha)
		local p=part(model,name,pos*r,V(width,height,width)*r,color,Enum.Material.Neon,true)
		p.Transparency=1
		table.insert(a.shells,{p,alpha})
		return p
	end
	-- Avoid glass occlusion. The fine radial canals and inner petals must
	-- stay visible through both the porthole and the translucent outer bell.
	a.bell=shell("Mantle",Y*.26,1.96,.91,c[1],.84)
	a.skirt=shell("Subumbrella",Y*.035,1.78,.23,c[1],.78)
	shell("Lantern",Y*.15,.4,.27,c[2],.53)
	if near then
		local cells=Instance.new("ParticleEmitter")
		cells.Name,cells.Texture="Chromatophores","rbxasset://textures/particles/sparkles_main.dds"
		cells.Shape,cells.ShapeStyle=Enum.ParticleEmitterShape.Sphere,Enum.ParticleEmitterShapeStyle.Surface
		cells.Speed,cells.Lifetime,cells.Rate=NumberRange.new(.15,.38),NumberRange.new(2,4),0
		cells.Color=ColorSequence.new(c[2],c[1])
		cells.Size=NumberSequence.new(.38,.13)
		cells.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.4,.15),NumberSequenceKeypoint.new(1,1)})
		cells.LightEmission,cells.LightInfluence,cells.LockedToPart=1,0,true
		cells.Parent=a.bell
		a.cells=cells
	end
	local crown=anchor(core,Y*(r*.71))
	local count=if near then 12 else 4
	for j=1,count do
		local angle=j*TAU/count
		local side=radial(angle)
		local edge=anchor(core,side*r*.84)
		edge.Axis=(side*.48-Y).Unit
		table.insert(a.rim,{edge,side})
		if near then
			local top=anchor(core,crown.Position)
			top.Axis=side
			local endVein=anchor(core,side*r*.84)
			endVein.Axis=(-side*.39-Y).Unit
			table.insert(a.lines,thread(core,"Radial canal",top,endVein,.013*r,.005*r,c[2],c[1],.58*r,.43*r,vein))
			a.rim[j][3]=endVein
			local arc=anchor(core,side*r*.84)
			local nextArc=anchor(core,radial(angle+TAU/count)*r*.84)
			arc.Axis=(radial(angle+math.pi/2)-Y).Unit
			nextArc.Axis=(radial(angle+TAU/count+math.pi/2)+Y).Unit
			a.rim[j][4],a.rim[j][5]=arc,nextArc
			table.insert(a.lines,thread(core,"Scalloped fringe",arc,nextArc,.013*r,.013*r,c[2],c[2],r*.21,r*.21,lace))
			if j%2==0 then shell("Petal",side*.29+Y*.23,.14,.24,c[2],.68) end
		end
		local length=r*(1.39+.48*math.sin(2.6*j+i))
		local tip=anchor(core,side*r*.58-Y*length)
		tip.Axis=(-side*.48-Y).Unit
		local line=thread(core,"Silk",edge,tip,(if j%3==0 then .039 else .014)*r,.005*r,c[2],c[3],length*.46,length*.52,fade)
		table.insert(a.lines,line)
		table.insert(a.tails,{tip,side,length,j*.76})
	end
	for j=1,(if near then 4 else 2) do
		local side=radial(TAU*j/4)
		local arm=anchor(core,side*r*.14)
		arm.Axis=(side*.77-Y).Unit
		local tip=anchor(core,-Y*r*1.8)
		tip.Axis=(side*.69-Y).Unit
		table.insert(a.lines,thread(core,"Silken train",arm,tip,r*.107,r*.014,c[1],c[2],r*1.12,r*.64,fade))
		table.insert(a.tails,{tip,side*.55,r*(1.62+.17*j),j*1.4})
	end
	model.Parent=field
	table.insert(actors,a)
end

local function drift(a,basis,t,travel,shine)
	local r,phase=a.radius,a.phase
	local beat=math.sin(t*(1.04+.18*math.cos(phase))+phase)
	-- Cross the bow and stern, stream lengthwise past the cabin windows.
	-- Each bell glides forward between contractions, even at zero thrust.
	local lateral=math.abs(a.base.Z)>90
	local axis=if lateral then Vector3.xAxis*math.sign(-a.base.Z) else Vector3.zAxis*math.sign(a.base.X)
	local slip=(t-20)*(1.45+.38*math.cos(phase))+4*math.sin(t*.21+phase)
	local lift=travel+4*math.sin(t*.22+phase)-beat*.84
	local center=a.base+axis*slip+Y*lift+axis:Cross(Y)*(3*math.sin(t*.13+phase))
	a.model:PivotTo(basis*CFrame.new(center)*CFrame.Angles(.11*math.sin(t*.29+phase),phase+t*.038,.15*math.cos(t*.26+phase)))
	local width=1+.052*beat
	a.bell.Size=V(1.96*width,.91/width,1.96*width)*r
	a.skirt.Size=V(1.78*width,.23,1.78*width)*r
	for _,piece in a.shells do piece[1].Transparency=1-(1-piece[2])*shine end
	for i,p in a.rim do
		local edge=p[2]*r*.84*width
		p[1].Position=edge
		if p[3] then
			p[3].Position,p[4].Position=edge,edge
			p[5].Position=a.rim[i%#a.rim+1][2]*r*.84*width
		end
	end
	local trail=a.model:GetPivot():VectorToObjectSpace(basis:VectorToWorldSpace(-axis))
	for _,f in a.tails do
		local curl=math.sin(t*.74+phase+f[4])
		f[1].Position=(f[2]*(.58+.16*curl)+trail*(.27+.15*math.sin(t*.53+phase+f[4]*.3)))*r-Y*f[3]*(1+.07*curl)
	end
	if a.cells then a.cells.Rate=24*shine end
	local power=shine*(.94+.13*beat)
	for _,line in a.lines do
		line.Enabled=shine>.024
		line.Brightness=power
	end
end
-- The canopy sits beyond the bells. Soft, crossing bands leave gaps of
-- dark water between the colours. Four local particle volumes provide parallax.
local function ocean()
	local mist="rbxasset://textures/particles/smoke_main.dds"
	local veilFade=NumberSequence.new({
		NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,.36),NumberSequenceKeypoint.new(1,1)})
	local sky=part(field,"Aurora",Vector3.zero,Vector3.one,tide,Enum.Material.SmoothPlastic)
	sky.Transparency=1
	for i=1,12 do
		local angle=i*TAU/12
		local first=anchor(sky,radial(angle)*138)
		local last=anchor(sky,radial(angle+1.22)*136)
		first.Axis=(radial(angle+math.pi/2)+Y*.5).Unit
		last.Axis=(radial(angle+1.22+math.pi/2)-Y*.4).Unit
		local band=thread(sky,"Tidal veil",first,last,102,78,tide,deep,68,60,veilFade)
		band.Texture,band.TextureMode,band.TextureSpeed=mist,Enum.TextureMode.Stretch,.018
		veils[i]={band,angle,first,last}
	end
	for i=1,4 do
		local side=i<=2
		local sign=if i%2==0 then -1 else 1
		local pos=if side then V(sign*31,0,0) else V(0,0,sign*81)
		local box=part(field,"Suspended life",pos,if side then V(26,34,118) else V(16,38,82),tide,Enum.Material.SmoothPlastic)
		box.Transparency=1
		local dust=Instance.new("ParticleEmitter")
		dust.Texture="rbxasset://textures/particles/sparkles_main.dds"
		dust.Name="Bioluminescent plankton"
		dust.Rate=0
		dust.EmissionDirection=Enum.NormalId.Top
		dust.Lifetime=NumberRange.new(3.4,6.6)
		dust.SpreadAngle=Vector2.new(38,38)
		dust.Speed=NumberRange.new(1,3.7)
		dust.Rotation=NumberRange.new(0,360)
		dust.RotSpeed=NumberRange.new(-30,30)
		dust.Size=NumberSequence.new({
			NumberSequenceKeypoint.new(0,.06),NumberSequenceKeypoint.new(.48,.45,.31),NumberSequenceKeypoint.new(1,.07)})
		dust.Transparency=NumberSequence.new({
			NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.35,.13),NumberSequenceKeypoint.new(.64,.21),NumberSequenceKeypoint.new(1,1)})
		dust.LockedToPart,dust.LightInfluence,dust.LightEmission=true,0,1
		dust.Brightness=0
		dust.Parent=box
		local cloud=dust:Clone()
		cloud.Name,cloud.Texture="Luminous eddies",mist
		cloud.Size=NumberSequence.new(24,44)
		cloud.Transparency=NumberSequence.new({
			NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,.55),NumberSequenceKeypoint.new(1,1)})
		cloud.Parent=box
		plumes[i]={box,pos,dust,cloud}
	end
	for i=1,6 do
		local lamp=part(field,"Porthole spill",Vector3.zero,Vector3.one,tide,Enum.Material.SmoothPlastic)
		lamp.Transparency=1
		local light=Instance.new("PointLight")
		light.Range,light.Brightness,light.Shadows=31,0,false
		light.Parent=lamp
		lamps[i]={lamp,light}
	end
end

-- Distant bells share a current and one moving pivot per group. No
-- individual heartbeat, lights, physics or particle simulation for these.
local groups={}
local function shoal(i,count)
	local model=Instance.new("Model")
	model.Name="Outer current "..i
	local root=part(model,"Current",Vector3.zero,Vector3.one,tide,Enum.Material.SmoothPlastic)
	root.Transparency=1
	model.PrimaryPart=root
	local seed=Random.new(math.floor(origin)+i*757)
	local band={model=model,phase=i*2.39996,records={},spawn=age}
	for j=1,count do
		local c=palettes[seed:NextInteger(1,#palettes)]
		local radius=seed:NextNumber(1.6,5.8)
		local pos=V(seed:NextNumber(-36,36),seed:NextNumber(-32,30),seed:NextNumber(-14,14))
		local cap=part(model,"Moon bell",pos,V(2,1.05,2)*radius,c[1],Enum.Material.Neon,true)
		cap.Transparency=1
		local start=anchor(root,pos)
		start.Axis=-Y
		local finish=anchor(root,pos+V(-.6,-2.7,.28)*radius)
		finish.Axis=V(.56,-.83,0).Unit
		local tail=thread(root,"Streamer",start,finish,radius*.63,radius*.04,c[2],c[3],radius*1.4,radius*1.7,fade)
		tail.Segments=5
		band.records[j]={cap,tail}
	end
	model.Parent=field
	groups[i]=band
end

local function sweep(basis,t,travel)
	for i,g in groups do
		local a=g.phase+t*(.012+.002*(i%5))
		local altitude=travel*.72+math.sin(g.phase+t*.18)*13+((i%3)-1)*19
		local distance=128+18*(i%3)
		local pos=V(math.sin(a)*distance,altitude,math.cos(a)*(distance+28))
		g.model:PivotTo(basis*CFrame.new(pos)*CFrame.Angles(0,a,math.sin(g.phase+t*.27)*.16))
		local lit=level*ease((age-g.spawn)/2.8)*(.41+.12*math.sin(t*.64+g.phase))
		if not g.lit or math.abs(g.lit-lit)>.025 then
			g.lit=lit
			for _,pair in g.records do
				pair[1].Transparency=1-lit
				pair[2].Enabled=lit>.02
				pair[2].Brightness=lit
			end
		end
	end
end

local smoothed=0
local function build()
	field=Instance.new("Folder")
	field.Name="Kestrel Jelly Bloom"
	field.Parent=workspace.CurrentCamera
	origin=entry
	ocean()
	grade=Instance.new("ColorCorrectionEffect")
	grade.Name,grade.Parent="Bloom water",Lighting
	glow=Instance.new("BloomEffect")
	glow.Name,glow.Intensity,glow.Size,glow.Threshold,glow.Parent="Bloom halo",0,42,1.06,Lighting
end

local function illuminate(basis,t,rose,crest,slow)
	local honey=rgb(255,212,126)
	local spark=rgb(188,255,231):Lerp(rgb(255,206,212),rose)
	for i,f in veils do
		local a=f[2]
		local height=35+17*math.sin(t*.24+i*2.6)
		f[3].Position=radial(a)*138+Y*height
		f[4].Position=radial(a+1.22)*136+Y*(28+23*math.sin(t*.17+i))
		f[1].Enabled=level>.015
		f[1].Brightness=level*(1.8+.27*math.sin(t*.4+i))
		f[1].Color=ColorSequence.new(if i%3==0 then honey else tide,if i%2==0 then spark else deep)
	end
	veils[1][1].Parent.CFrame=basis*CFrame.Angles(0,t*.012,0)
	for i,p in plumes do
		local pos=if i<=2 then CFrame.new(p[2]) else CFrame.new(p[2])*CFrame.Angles(0,math.pi/2,0)
		p[1].CFrame=basis*pos
		local dust,cloud=p[3],p[4]
		dust.Rate=(if slow then 16 else 44+36*crest)*level
		dust.Color=ColorSequence.new(spark,if i%2==1 then honey else tide)
		dust.Brightness=level*(1.8+crest)
		cloud.Color=ColorSequence.new(tide,deep)
		cloud.Brightness=level*1.26
		cloud.Rate=level*4
	end
	for i,l in lamps do
		local z=math.floor((i-1)/2)*43-46
		local side=if i%2==0 then -1 else 1
		local wash=.5+.5*math.sin(t*.72+i*.7)
		l[1].CFrame=basis*CFrame.new(side*16,1,z+6*math.sin(t*.31+i))
		l[2].Brightness=level*(.78+.66*wash+.35*crest)
		l[2].Color=tide:Lerp(spark,.28*wash)
	end
end

function Bloom.update(s)
	if s.ascentPanic or s.phase=="Surface" or (s.phase=="Ascent" and s.depth<=5000) then
		if field or entry then Bloom.reset() end
		return
	end
	depth,entry,rising=s.depth or 0,s.jellyBloom,s.phase=="Ascent"
end

function Bloom.render(dt)
	if not entry and not field then return 0 end
	local camera=workspace.CurrentCamera
	local site=workspace:FindFirstChild("Thalassa")
	local hull=site and site:FindFirstChild("HullMotion")
	if not camera or not hull then
		if field then Bloom.reset() end
		return 0
	end
	if not field then build() end
	if field.Parent~=camera then field.Parent=camera end
	age+=dt
	level+=((if entry then 1 else 0)-level)*(1-math.exp(-dt*(if entry then .71 else 1.58)))
	if not entry and level<.009 then Bloom.reset() return 0 end
	-- Stage creation during the reveal instead of building the swarm in a single frame.
	if entry then
		if #actors<#school then
			jelly(#actors+1)
		elseif #groups<12 then
			shoal(#groups+1,if dt>1/26 then 4 else 8)
		end
	end
	smoothed+=(math.abs(depth-origin)-smoothed)*(1-math.exp(-dt*5))
	if age<nextDraw then return level,tide,deep end
	nextDraw=age+1/30
	local slow=GuiService.ReducedMotionEnabled
	local t=if slow then 20+(age-20)*.42 else age
	local distance=smoothed
	local progress=math.clamp(distance/(if rising then 960 else 460),0,1)
	local reveal=ease((age-2.4)/5)
	local rose=ease((age-10)/9)*(1-ease((age-27)/10))
	local crest=ease((age-14)/7)*(1-ease((age-23)/8))
	tide=rgb(84,218,132):Lerp(rgb(42,175,229),reveal):Lerp(rgb(247,65,112),rose)
	deep=rgb(7,72,68):Lerp(rgb(24,48,123),reveal):Lerp(rgb(110,20,80),rose)
	grade.TintColor=Color3.new(1,1,1):Lerp(tide,.077*level)
	grade.Saturation=.14*level
	glow.Intensity=(.22+.12*crest)*level
	local basis=hull.CFrame
	local travel=(progress-.5)*(if rising then -1 else 1)*(if slow then 19 else 40)
	illuminate(basis,t,rose,crest,slow)
	sweep(basis,t,travel)
	for i,a in actors do
		local wake=ease((age-.32-(i%4)*.53)/3.2)
		local wave=.5+.5*math.cos(t*.75-a.base.Z*.029)
		local shine=level*wake*(.66+.26*wave+.15*crest)*(if a.near then 1 else .76)
		drift(a,basis,t,travel,math.min(1,shine))
	end
	return level,tide,deep
end

function Bloom.reset()
	if field then field:Destroy();grade:Destroy();glow:Destroy() end
	field,grade,glow,origin,entry=nil,nil,nil,nil,nil
	age,level,nextDraw=0,0,0
	smoothed=0
	table.clear(groups)
	table.clear(actors)
	table.clear(lamps)
	table.clear(plumes)
	table.clear(veils)
end

return Bloom
