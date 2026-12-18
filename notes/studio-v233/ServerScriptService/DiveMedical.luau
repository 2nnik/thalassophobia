-- Expedition medical locker. Health and all supplies are owned by the server.
local Medical = {}
local RunService=game:GetService("RunService")
local V = Vector3.new
local steel = Color3.fromRGB(59,82,85)
local chalk = Color3.fromRGB(211,224,198)
local copper = Color3.fromRGB(197,98,52)
local mint = Color3.fromRGB(101,240,208)
local labels = {Axe="Rescue axe", Laser="Survey laser", Bandage="Pressure dressing"}
local rates = {Easy=2.5, Normal=2, Hard=1.5, Nightmare=1}
local bonus = {Easy=2, Normal=2, Hard=1, Nightmare=1}
local healInterval,bleedDelay,healAmount=1.5,5,4
local function piece(parent,name,size,cf,color,base,material,className)
	local p=Instance.new(className or "Part")
	p.Name,p.Size,p.CFrame,p.Color=name,size,cf,color
	p.Material=material or Enum.Material.Metal
	p.CanCollide,p.CanTouch,p.CanQuery,p.Massless=false,false,false,true
	if base then
		local weld=Instance.new("WeldConstraint")
		weld.Part0,weld.Part1,weld.Parent=base,p,p
	end
	p.Parent=parent
	return p
end
local function buildAxe(parent,handle,cf)
	-- The head is in the Y/Z plane and the cutting edge points along local -Z.
	local metal=Enum.Material.Metal
	local alloy=Color3.fromRGB(158,178,182)
	local edge=Color3.fromRGB(215,229,225)
	local lacquer=Color3.fromRGB(171,75,45)
	local rubber=Color3.fromRGB(24,34,38)
	local function rod(name,length,width,depth,at,color,material)
		local section=piece(parent,name,V(length,width,depth),cf*at*CFrame.Angles(0,0,math.pi/2),color,handle,material)
		section.Shape=Enum.PartType.Cylinder
	end
	handle.Transparency=1
	rod("Composite haft",1.82,.224,.26,CFrame.new(0,-.08,0),Color3.fromRGB(58,71,72),metal)
	rod("Upper grip",.47,.285,.303,CFrame.new(0,-.002,0),rubber,Enum.Material.Rubber)
	rod("Lower grip",.54,.289,.312,CFrame.new(0,-.605,.014),rubber,Enum.Material.Rubber)
	for _,y in {-.87,-.79,-.69,-.57,-.48,-.38,-.22,-.10,.04,.18} do
		rod("Grip rib",.028,.3,.32,CFrame.new(0,y,.008),rubber,Enum.Material.Rubber)
	end
	rod("Grip pommel",.12,.37,.36,CFrame.new(0,-.97,.025),lacquer,metal)
	rod("Haft ferrule",.25,.32,.325,CFrame.new(0,.59,0),alloy,metal)

	local function triangle(name,a,b,c,thickness,color)
		-- Split the face along its altitude into two right-angled wedges.
		local ab,ac,bc=b-a,c-a,c-b
		if ab.Magnitude>ac.Magnitude and ab.Magnitude>bc.Magnitude then
			a,c=c,a
		elseif ac.Magnitude>bc.Magnitude then
			a,b=b,a
		end
		ab,ac,bc=b-a,c-a,c-b
		local normal=ac:Cross(ab)
		if normal.Magnitude<.0001 then return end
		local right=normal.Unit
		local back=bc.Unit
		local up=back:Cross(right).Unit
		local height=math.abs(ab:Dot(up))
		local function wedge(y,z,orientation)
			if z<.001 or y<.001 then return end
			piece(parent,name,V(thickness,y,z),cf*orientation,color,handle,metal,"WedgePart")
		end
		wedge(height,math.abs(ab:Dot(back)),CFrame.fromMatrix((a+b)*.5,right,up,back))
		wedge(height,math.abs(ac:Dot(back)),CFrame.fromMatrix((a+c)*.5,-right,up,-back))
	end
	local function profile(name,points,thickness,color)
		for i=2,#points-1 do triangle(name,points[1],points[i],points[i+1],thickness,color) end
	end
	profile("Dressed steel bit",{
		V(0,.96,.10),V(0,1.10,-.54),V(0,1.02,-.73),V(0,.75,-.84),
		V(0,.46,-.80),V(0,.33,-.59),V(0,.62,.10),
	},.17,alloy)
	profile("Ground cutting bevel",{
		V(0,1.10,-.54),V(0,1.08,-.67),V(0,.98,-.83),V(0,.72,-.93),
		V(0,.44,-.87),V(0,.33,-.59),V(0,.53,-.76),V(0,.83,-.79),
	},.085,edge)
	profile("Forged cheek",{
		V(0,.955,.33),V(0,.975,-.23),V(0,.855,-.54),V(0,.58,-.41),V(0,.57,.33),
	},.268,lacquer)
	profile("Rear pry hook",{
		V(0,.93,.14),V(0,.91,.44),V(0,.76,.67),V(0,.55,.73),V(0,.63,.44),V(0,.65,.15),
	},.205,steel)
	for _,z in {-.24,.04,.29} do
		local pin=piece(parent,"Steel rivet",V(.292,.096,.096),cf*CFrame.new(0,.77,z),alloy,handle,metal)
		pin.Shape=Enum.PartType.Cylinder
	end
end
local function toolSound(parent,name,asset,volume,speed)
	local sound=Instance.new("Sound")
	sound.Name,sound.SoundId=name,"rbxassetid://"..asset
	sound.Volume,sound.PlaybackSpeed=volume,speed
	sound.RollOffMinDistance,sound.RollOffMaxDistance=7,42
	sound.Parent=parent
	return sound
end

local function buildItem(parent,kind,cf,anchor)
	local handle=piece(parent,"Handle",if kind=="Bandage" then V(.62,.72,.60) else V(.23,1.12,.26),cf,if kind=="Bandage" then chalk else steel,anchor)
	local function detail(name,size,offset,color,material)
		return piece(parent,name,size,cf*offset,color,handle,material)
	end
	if kind=="Axe" then
		buildAxe(parent,handle,cf)
	elseif kind=="Laser" then
		local graphite=Color3.fromRGB(27,38,42)
		local alloy=Color3.fromRGB(111,133,135)
		local enamel=Color3.fromRGB(163,104,58)
		handle.Transparency=1
		local function barrel(name,length,diameter,z,color,material)
			local part=detail(name,V(length,diameter,diameter),
				CFrame.new(0,.52,z)*CFrame.Angles(0,math.pi/2,0),color,material)
			part.Shape=Enum.PartType.Cylinder
		end
		barrel("Pulse chamber",1.20,.58,-.38,alloy,Enum.Material.Metal)
		barrel("Insulated emitter",.48,.47,-1.08,graphite,Enum.Material.Metal)
		barrel("Copper collar",.13,.62,-.85,enamel,Enum.Material.Metal)
		barrel("Muzzle shroud",.15,.53,-1.32,alloy,Enum.Material.Metal)
		barrel("Muzzle insert",.06,.37,-1.40,graphite,Enum.Material.Metal)
		barrel("Lens",.045,.25,-1.437,mint,Enum.Material.Neon)
		barrel("Rear bumper",.20,.62,.26,graphite,Enum.Material.Rubber)
		detail("Rear charge indicator",V(.20,.052,.035),CFrame.new(0,.49,.369),
			Color3.fromRGB(68,152,134),Enum.Material.Neon)
		detail("Sight rib",V(.115,.085,.63),CFrame.new(0,.83,-.47),graphite,Enum.Material.Metal)
		detail("Sight marker",V(.08,.03,.10),CFrame.new(0,.88,-.73),enamel,Enum.Material.Metal)
		detail("Angled grip",V(.32,.85,.37),CFrame.new(0,-.045,.13)*CFrame.Angles(.14,0,0),graphite,Enum.Material.Rubber)
		detail("Grip heel",V(.37,.12,.42),CFrame.new(0,-.49,.18)*CFrame.Angles(.14,0,0),alloy,Enum.Material.Metal)
		detail("Guard front",V(.11,.35,.10),CFrame.new(0,.03,-.50)*CFrame.Angles(-.22,0,0),alloy,Enum.Material.Metal)
		detail("Guard rail",V(.11,.09,.43),CFrame.new(0,-.16,-.32)*CFrame.Angles(-.09,0,0),alloy,Enum.Material.Metal)
		for _,side in {-1,1} do
			detail("Reinforced rail",V(.065,.23,.87),CFrame.new(side*.27,.54,-.34),graphite,Enum.Material.Metal)
			detail("Charge slit",V(.024,.047,.32),CFrame.new(side*.312,.56,-.12),mint,Enum.Material.Neon)
		end
	else
		detail("Seal",V(.66,.18,.64),CFrame.identity,mint)
	end
	return handle
end
function Medical.start(playerList,difficulty,site,onStrike,canRest,medic)
	local self={}
	local allowed,tools,connections,bleeding,regen={},{},{},{},{}
	local resting={}
	local dead=false
	local stock=math.ceil(#playerList*(rates[difficulty] or 1.5))+(bonus[difficulty] or 0)+(if medic then 2 else 0)
	local function clearBleeding(p)
		bleeding[p]=nil
		p:SetAttribute("DiveBleeding",false)
	end
	local function stopRest(p,stepOut)
		local rest=resting[p]
		if not rest then return end
		resting[p]=nil
		rest.weld:Destroy()
		rest.character:SetAttribute("DiveSleeping",nil)
		if rest.prompt.Parent then rest.prompt.Enabled=true end
		if stepOut and p.Character==rest.character and rest.root.Parent and rest.h.Health>0 then
			local frame=site.ShipEnvelope.CFrame
			local x,z=rest.side*5.28,frame:PointToObjectSpace(rest.pan.CFrame.Position).Z
			local exit=frame:PointToWorldSpace(V(x,-1.8,z))
			rest.character:PivotTo(CFrame.lookAt(exit,exit-frame.RightVector*rest.side))
		end
	end
	local function watch(character)
		local function disable(child)
			if child.Name=="Health" and child:IsA("Script") and child.Enabled then
				regen[child]=true
				child.Enabled=false
			end
		end
		table.insert(connections,character.ChildAdded:Connect(disable))
		for _,child in character:GetChildren() do disable(child) end
	end
	for _,p in playerList do
		allowed[p]=true
		p:SetAttribute("DiveBleeding",false)
		if p.Character then watch(p.Character) end
		table.insert(connections,p.CharacterAdded:Connect(function(character)
			if not allowed[p] then return end
			stopRest(p,false)
			clearBleeding(p)
			watch(character)
		end))
	end
	local function vital(p)
		local char=p.Character
		local h=char and char:FindFirstChildOfClass("Humanoid")
		local root=char and char:FindFirstChild("HumanoidRootPart")
		if allowed[p] and root and h and h.Health>0 then return h,root end
	end
	local function equip(player,kind)
		local pack=player:FindFirstChildOfClass("Backpack")
		if not pack or pack:FindFirstChild(labels[kind]) or player.Character:FindFirstChild(labels[kind]) then return false end
		local tool=Instance.new("Tool")
		tool.Name,tool.CanBeDropped,tool.ToolTip=labels[kind],false,if kind=="Bandage" then "Aim at a crewmate or use on yourself" else labels[kind]
		tool:SetAttribute("DiveMedicalKind",kind)
		local handle=buildItem(tool,kind,CFrame.identity,nil)
		local shot=if kind=="Laser" then toolSound(handle,"Laser discharge",9116274415,.43,1.15) else nil
		local swing=if kind=="Axe" then toolSound(handle,"Axe swing",9119467149,.33,1.25) else nil
		local chop=if kind=="Axe" then toolSound(handle,"Axe contact",9116333867,.45,1.08) else nil
		local aim=Instance.new("RemoteEvent")
		aim.Name,aim.Parent="Aim",tool
		if shot then
			local pose=Instance.new("UnreliableRemoteEvent")
			pose.Name,pose.Parent="AimPose",tool
			local nextPose=0
			pose.OnServerEvent:Connect(function(sender,point)
				if sender~=player or dead or tool.Parent~=player.Character
					or time()<nextPose or typeof(point)~="Vector3" then return end
				local _,root=vital(player)
				if not root then return end
				nextPose=time()+.075
				local distance=(point-root.Position).Magnitude
				if distance>.01 and distance<225 then tool:SetAttribute("SurveyAimPoint",point) end
			end)
			tool:GetPropertyChangedSignal("Parent"):Connect(function()
				if tool.Parent~=player.Character then tool:SetAttribute("SurveyAimPoint",nil) end
			end)
			tool:AddTag("DiveSurveyLaser")
		else
			tool:AddTag("DiveFieldTool")
			tool.Unequipped:Connect(function() tool:SetAttribute("DiveToolAction",nil) end)
		end
		local nextUse=0
		aim.OnServerEvent:Connect(function(sender,point)
			local h,root=vital(player)
			if dead or sender~=player or not h or tool.Parent~=player.Character or time()<nextUse or typeof(point)~="Vector3" then return end
			local origin=(player.Character:FindFirstChild("Head") or root).Position
			local delta=point-origin
			if not (delta.Magnitude<1e6 and delta.Magnitude>.001) then return end
			nextUse=time()+(if kind=="Laser" then .40 elseif kind=="Bandage" then 1.25 else .7)
			local params=RaycastParams.new()
			params.FilterType=Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances={player.Character,site.ShipEnvelope}
			local range=if kind=="Laser" then 90 else 9
			local direction=delta.Unit*range
			local hit=workspace:Raycast(origin,direction,params)
			if kind=="Bandage" then
				local target=player
				for mate in allowed do
					if hit and mate.Character and hit.Instance:IsDescendantOf(mate.Character) then target=mate;break end
				end
				local recipient,targetRoot=vital(target)
				if not recipient then return end
				local healthy=if target==player then "You already feel pretty healthy." else "Your crewmate already looks healthy."
				local function needsDressing()
					return bleeding[target] or recipient.Health<=recipient.MaxHealth*.9
				end
				if not needsDressing() then aim:FireClient(player,"DressingNotice",healthy);return end
				local started=workspace:GetServerTimeNow()
				tool:SetAttribute("DiveTreatingMate",target~=player)
				tool:SetAttribute("DiveToolAction",started)
				task.delay(1.13,function()
					if dead or tool.Parent~=player.Character or tool:GetAttribute("DiveToolAction")~=started
						or vital(player)~=h or vital(target)~=recipient then return end
					tool:SetAttribute("DiveToolAction",nil)
					if target~=player then
						local source=(player.Character:FindFirstChild("Head") or root).Position
						local offset=targetRoot.Position-source
						local obstruction=workspace:Raycast(source,offset,params)
						if offset.Magnitude>9 or (obstruction and not obstruction.Instance:IsDescendantOf(target.Character)) then
							aim:FireClient(player,"DressingNotice","Move closer to dress your crewmate's wound.")
							return
						end
					end
					if not needsDressing() then aim:FireClient(player,"DressingNotice",healthy);return end
					clearBleeding(target)
					recipient.Health=math.min(recipient.MaxHealth,recipient.Health+55)
					tools[tool]=nil
					tool:Destroy()
				end)
			else
				if shot then
					local struck=hit and onStrike(player,kind,hit.Instance)
					shot:Play()
					local to=if hit then hit.Position else origin+direction
					tool:SetAttribute("SurveyAimPoint",to)
					aim:FireAllClients(to,hit~=nil,struck==true,workspace:GetServerTimeNow())
				elseif swing then
					local started=workspace:GetServerTimeNow()
					tool:SetAttribute("DiveToolAction",started)
					task.delay(.18,function()
						if dead or tool.Parent~=player.Character or tool:GetAttribute("DiveToolAction")~=started or vital(player)~=h then return end
						swing:Play()
						local head=(player.Character:FindFirstChild("Head") or root).Position
						local contact=workspace:Raycast(head,direction,params)
						if contact and onStrike(player,kind,contact.Instance) and chop then chop:Play() end
					end)
				end
			end
		end)
		tools[tool]=player
		tool.Parent=pack
		return true
	end
	local locker=Instance.new("Model")
	locker.Name,locker.Parent="Emergency locker",site.Stations
	local cf=site.HullMotion.CFrame*(site.ShipEnvelope:GetAttribute("MedicalMount") or CFrame.new(-11,-2.4,20.35))
	local case=piece(locker,"Locker",V(6,4.7,.55),cf,steel,site.HullMotion)
	local medPrompt
	local function update()
		site:SetAttribute("DiveBandageStock",stock)
		if medPrompt then medPrompt.ObjectText="Medkit • "..stock.." dressings" end
	end
	for index,kind in {"Axe","Bandage","Laser"} do
		local display=cf*CFrame.new((index-2)*2,.1,-.56)
		if kind=="Axe" then display*=CFrame.Angles(0,math.pi/2,-.1) end
		local handle=buildItem(locker,kind,display,case)
		local prompt=Instance.new("ProximityPrompt")
		prompt.Style=Enum.ProximityPromptStyle.Custom
		prompt.UIOffset=Vector2.new(0,(index-2)*61)
		prompt.ActionText,prompt.ObjectText="Take "..labels[kind],labels[kind]
		prompt.RequiresLineOfSight,prompt.MaxActivationDistance=false,7
		prompt.KeyboardKeyCode=({Enum.KeyCode.E,Enum.KeyCode.F,Enum.KeyCode.R})[index]
		prompt.Parent=handle
		if kind=="Bandage" then medPrompt=prompt end
		prompt.Triggered:Connect(function(p)
			local _,root=vital(p)
			if dead or not root or (root.Position-handle.Position).Magnitude>8 or (kind=="Bandage" and stock<=0) then return end
			if equip(p,kind) and kind=="Bandage" then stock-=1;update() end
		end)
	end
	update()
	local bunkPrompts={}
	local refit=site:FindFirstChild("Pressure hull • Survey refit")
	local cabin=refit and refit:FindFirstChild("Kestrel observation submarine")
	local berths=cabin and cabin:FindFirstChild("Crew berths")
	if berths then
		for _,pan in berths:GetChildren() do
			if not pan:IsA("BasePart") or pan.Name~="Welded bunk pan" then continue end
			local frame=site.ShipEnvelope.CFrame
			local localPos=frame:PointToObjectSpace(pan.CFrame.Position)
			local side=math.sign(localPos.X)
			local mount=Instance.new("Attachment")
			mount.Name="Bunk interaction"
			mount.Position=pan.CFrame:PointToObjectSpace(frame:PointToWorldSpace(localPos+V(-side*3.48,.55,0)))
			mount.Parent=pan
			bunkPrompts[#bunkPrompts+1]=mount
			local prompt=Instance.new("ProximityPrompt")
			prompt.Name,prompt.Style="SleepPrompt",Enum.ProximityPromptStyle.Custom
			prompt.ActionText="Sleep"
			prompt.ObjectText=(if side<0 then "Port" else "Starboard")..(if localPos.Y<-2 then " lower bunk" else " upper bunk")
			prompt.KeyboardKeyCode,prompt.GamepadKeyCode=Enum.KeyCode.E,Enum.KeyCode.ButtonX
			prompt.MaxActivationDistance,prompt.RequiresLineOfSight=6,true
			prompt.ClickablePrompt=true
			prompt.Parent=mount
			table.insert(connections,prompt.Triggered:Connect(function(p)
				local h,root=vital(p)
				if dead or not prompt.Enabled or not root or root.Anchored or not h.AutoRotate
					or not h.EvaluateStateMachine or h.Sit or resting[p]
					or (canRest and not canRest(p)) or (root.Position-mount.WorldPosition).Magnitude>6.1 then return end
				local envelope=site.ShipEnvelope.CFrame
				local z=envelope:PointToObjectSpace(root.Position).Z
				if z< -32.75 or z> -23.45 then return end
				prompt.Enabled=false
				local character=p.Character
				local position=pan.Position+envelope.UpVector*.91
				local aim=position-envelope.RightVector*side
				h:UnequipTools()
				character:PivotTo(CFrame.lookAt(position,aim)*CFrame.Angles(math.pi/2,0,0))
				root.AssemblyLinearVelocity,root.AssemblyAngularVelocity=Vector3.zero,Vector3.zero
				local weld=Instance.new("WeldConstraint")
				weld.Name,weld.Part0,weld.Part1,weld.Parent="DiveBunkHold",pan,root,root
				local now=workspace:GetServerTimeNow()
				resting[p]={character=character,root=root,h=h,weld=weld,pan=pan,prompt=prompt,side=side,
					started=now,ticks=0}
				character:SetAttribute("DiveSleeping",true)
			end))
		end
	end
	table.insert(connections,RunService.Heartbeat:Connect(function()
		local now=workspace:GetServerTimeNow()
		for p,rest in resting do
			if not p.Parent or vital(p)~=rest.h or not rest.weld.Parent or not rest.pan.Parent
				or not rest.h.AutoRotate or (canRest and not canRest(p)) then
				stopRest(p,false)
				continue
			end
			local elapsed=now-rest.started
			if elapsed>=bleedDelay and bleeding[p] then clearBleeding(p) end
			local ticks=math.floor(elapsed/healInterval)
			if ticks>rest.ticks then
				rest.h.Health=math.min(rest.h.MaxHealth,rest.h.Health+(ticks-rest.ticks)*healAmount)
				rest.ticks=ticks
			end
		end
	end))
	function self:outfitDiver(p)
		if not dead and vital(p) then equip(p,"Laser") end
	end
	function self:wake(p,stepOut)
		stopRest(p,stepOut)
	end
	function self:wound(p)
		local h=vital(p)
		if not h or bleeding[p] then return end
		bleeding[p]=h
		h.Health=math.max(1,math.min(h.Health,60))
		p:SetAttribute("DiveBleeding",true)
	end
	task.spawn(function()
		while not dead do
			task.wait(2)
			if dead then break end
			for p,h in bleeding do
				if vital(p)==h then h:TakeDamage(2) else clearBleeding(p) end
			end
		end
	end)
	function self:remove(player)
		stopRest(player,false)
		allowed[player]=nil
		bleeding[player]=nil
		player:SetAttribute("DiveBleeding",nil)
		for t,owner in tools do
			if owner==player then tools[t]=nil;t:Destroy() end
		end
	end
	-- A respawned diver rejoins medical. Roblox may already have loaded the new body while they were out, so watch it now.
	function self:readmit(player)
		if dead then return end
		allowed[player]=true
		bleeding[player]=nil
		player:SetAttribute("DiveBleeding",false)
		if player.Character then watch(player.Character) end
	end
	function self:destroy()
		dead=true
		for p in resting do stopRest(p,true) end
		for _,c in connections do c:Disconnect() end
		for _,mount in bunkPrompts do mount:Destroy() end
		for t in tools do t:Destroy() end
		for s in regen do if s.Parent then s.Enabled=true end end
		for p in allowed do p:SetAttribute("DiveBleeding",nil) end
		site:SetAttribute("DiveBandageStock",nil)
		locker:Destroy()
	end
	return self
end
return Medical
