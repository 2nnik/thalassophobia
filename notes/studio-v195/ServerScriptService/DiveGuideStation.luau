local Profiles=require(script.Parent.DiveLobbyProfiles)
local TweenService=game:GetService("TweenService")

local Station={}
Station.recordContact=Profiles.recordContact
local readers={}
local chart,projection,boot,light
local layers={}
local nextSession=0
local cyan=Color3.fromRGB(88,226,240)
local contour=Color3.fromRGB(67,159,204)
local marker=Color3.fromRGB(255,201,119)
local tweenTime=TweenInfo.new(.25,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)

local function setPower(active)
	if projection:GetAttribute("HologramActive")==active then return end
	projection:SetAttribute("HologramActive",active)
	for _,layer in layers do
		if layer.tween then layer.tween:Cancel() end
		layer.tween=TweenService:Create(layer.part,tweenTime,{Transparency=if active then layer.opacity else 1})
		layer.tween:Play()
	end
	light.Enabled=active
	if active then
		boot.TimePosition=0
		boot:Play()
	end
end

function Station.install(site)
	local readout=site:FindFirstChild("Chart depth readout",true)
	chart=readout and readout:FindFirstAncestorWhichIsA("BasePart")
	if not chart then
		warn("Field guide requires the bridge's Trench Profile chart.")
		return
	end
	projection=Instance.new("Model")
	projection.Name="Trench Profile Hologram"
	projection:SetAttribute("HologramActive",false)
	local surface=chart.CFrame*CFrame.new(0,chart.Size.Y*.5,0)
	local function piece(name,size,offset,color,transparency)
		local part=Instance.new("Part")
		part.Name,part.Size,part.CFrame=name,size,surface*offset
		part.Color,part.Material=color,Enum.Material.Neon
		part.Massless,part.CanCollide,part.CanTouch,part.CanQuery=true,false,false,false
		part.CastShadow,part.Transparency=false,1
		local weld=Instance.new("WeldConstraint")
		weld.Part0,weld.Part1,weld.Parent=site.HullMotion,part,part
		part.Parent=projection
		table.insert(layers,{part=part,opacity=transparency})
	end
	local function line(name,a,b,color,width,alpha)
		piece(name,Vector3.new(width,width,(b-a).Magnitude),CFrame.lookAt((a+b)*.5,b),color,alpha)
	end
	local V=Vector3.new
	local profile={1.32,1.24,1.46,1.05,.69,.53,.72,1.14,1.40}
	local rows={}
	for section=-2,2 do
		local row={}
		for i,depth in profile do
			row[i]=V((i-5)*.39,.14+depth+.15*math.cos(i*.88+section*.68),section*.57)
			if i>1 then line("Bathymetry",row[i-1],row[i],if section==0 then cyan else contour,.033,if section==0 then .04 else .31) end
			if section>-2 then line("Sounding grid",rows[section-1][i],row[i],contour,.018,.55) end
		end
		rows[section]=row
	end
	local corners={V(-1.88,.27,-1.41),V(1.88,.27,-1.41),V(1.88,.27,1.41),V(-1.88,.27,1.41)}
	for i,a in corners do
		line("Projection bounds",a,corners[i%#corners+1],cyan,.022,.38)
		line("Emitter ray",a-V(0,.21,0),a+V(0,.31,0),cyan,.027,.42)
	end
	local focus=rows[0][6]+V(0,.09,0)
	local radius=.24
	for i=0,11 do
		local a,b=i*math.pi/6,(i+1)*math.pi/6
		line("Recovery waypoint",focus+V(math.cos(a)*radius,0,math.sin(a)*radius),focus+V(math.cos(b)*radius,0,math.sin(b)*radius),marker,.032,.12)
	end
	line("Recovery sounding",focus-V(0,focus.Y-.27,0),focus+V(0,.40,0),marker,.025,.27)

	light=Instance.new("PointLight")
	light.Name,light.Color,light.Brightness,light.Range,light.Enabled="Projection glow",cyan,.52,8,false
	light.Parent=chart
	local emitter=Instance.new("AudioEmitter")
	emitter.Name,emitter.Parent="Chart speaker",chart
	emitter:SetDistanceAttenuation({[0]=1,[7]=.75,[24]=0})
	boot=Instance.new("AudioPlayer")
	boot.Name,boot.Asset,boot.Volume,boot.PlaybackSpeed="Hologram activation","rbxassetid://9117060548",.26,1.16
	boot.Parent=chart
	local wire=Instance.new("Wire")
	wire.SourceInstance,wire.TargetInstance,wire.Parent=boot,emitter,boot
	projection.Parent=site.Stations

	local prompt=Instance.new("ProximityPrompt")
	prompt.Name,prompt.ActionText,prompt.ObjectText="FieldGuidePrompt","Open field guide","Trench Profile"
	prompt.KeyboardKeyCode=Enum.KeyCode.E
	prompt.Style,prompt.RequiresLineOfSight,prompt.MaxActivationDistance=Enum.ProximityPromptStyle.Custom,true,7
	prompt:SetAttribute("Action","FieldGuide")
	prompt.Parent=chart
end

function Station.open(player)
	if not projection or readers[player] then return end
	nextSession+=1
	readers[player]=nextSession
	setPower(true)
	return {session=nextSession,chart=chart}
end

function Station.close(player,session)
	if not readers[player] or (session~=nil and readers[player]~=session) then return end
	readers[player]=nil
	if not next(readers) then setPower(false) end
end

function Station.closeAll()
	if not next(readers) then return end
	table.clear(readers)
	setPower(false)
end

function Station.recordCrew(s,members,site,predatorNear)
	for player in readers do
		local m=members[player]
		local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not player.Parent or not m or not m.alive or m.outside or m.intakeId or m.emerging or m.grab
			or not root or (root.Position-chart.Position).Magnitude>10 then Station.close(player) end
	end
	-- Record real alerts and physical encounters, never an unlocked depth milestone.
	for p,m in members do
		if not m.alive or m.intakeId or not p.Parent then continue end
		if not m.outside then
			if (s.shark or 0)>0 then Profiles.recordContact(p,"Angler") end
			if (s.squid or 0)>0 then Profiles.recordContact(p,"Squid") end
			if (s.shoal or 0)>0 then Profiles.recordContact(p,"Shoal") end
			if s.boarded then Profiles.recordContact(p,"Crawler") end
			if s.knockbackHeard then Profiles.recordContact(p,"Knockback") end
			if site:GetAttribute("StalkerHunting") then Profiles.recordContact(p,"Hollow") end
		else
			if m.cleaning then Profiles.recordContact(p,"Fouling") end
			local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if root then
				if (s.shark or 0)>0 and not p:GetAttribute("DiveContactAngler")
					and predatorNear(site.Contacts.Leviathan,root.Position,32) then Profiles.recordContact(p,"Angler") end
				if (s.squid or 0)>0 and not p:GetAttribute("DiveContactSquid")
					and predatorNear(site.Contacts.GiantSquid,root.Position,28) then Profiles.recordContact(p,"Squid") end
			end
		end
		if s.artifactCarrier==p or (s.artifact and (s.pursuer or 0)>.04) then
			Profiles.recordContact(p,"Pursuer")
		end
	end
end

return Station
