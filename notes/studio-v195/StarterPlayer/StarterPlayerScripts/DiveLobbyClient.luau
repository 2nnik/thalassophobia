-- Holding room client: corner card (credits, trait, cell) with Traits / Guide / Dock buttons, the on-screen
-- cell panel (owner: difficulty, size, lock, invite, launch), invite popups, and fish outside the glass.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local UI=require(script.Parent.DiveClientStyle)
local c=UI.c
local off=UDim2.fromOffset
local Manual=require(script.Parent.DiveFieldManual)
local guide={{"Onboard reference","The Trench Profile on the Kestrel's bridge records encounters and explains the equipment, systems and mission."}}
for _,section in Manual.sections do
	for _,item in section[2] do table.insert(guide,item) end
end
local DIFFS={"Easy","Normal","Hard","Nightmare"}
local function sized(g,pos,size) g.Position,g.Size=pos,size return g end

return function(screen,send)
	local player=Players.LocalPlayer
	local bunker=workspace:WaitForChild("Lobby bunker",30)
	local remote=game.ReplicatedStorage:WaitForChild("DiveNet"):WaitForChild("CellPanel",30)
	local state={}
	local visible=true
	local view=nil -- "TRAITS" | "GUIDE" | nil
	local spinUntil,spinStarted=0,0
	local render

	-- corner card
	local card=UI.frame(screen,c.panel,nil,off(280,112),.1)
	card.Name="BunkerCard"
	card.AnchorPoint=Vector2.new(1,0)
	card.Position=UDim2.new(1,-14,0,62)
	UI.edge(card,c.line)
	UI.frame(card,c.green,off(0,0),off(3,112))
	local credits=UI.label(card,"",16,c.white,UI.bold,off(14,6),off(256,22))
	local line1=UI.label(card,"",12,c.green,UI.mono,off(14,30),off(256,18))
	local line2=UI.label(card,"",12,c.soft,UI.mono,off(14,50),off(256,18))
	local function cardButton(text,id,x,w,fn)
		return sized(UI.button(card,text,id,c.black,c.white,fn),off(x,78),off(w,26))
	end
	cardButton("TRAITS","BunkerTraits",14,80,function() view=if view=="TRAITS" then nil else "TRAITS" render() end)
	cardButton("GUIDE","BunkerGuide",100,80,function() view=if view=="GUIDE" then nil else "GUIDE" render() end)
	local dock=cardButton("DOCK","BunkerDock",186,80,function() send("PublicLobby") end)
	if not bunker or not remote then return {update=function() end,show=function() end} end
	local cells=bunker:WaitForChild("Cells")

	-- Traits / Guide sheet (Modal frees the first-person mouse while it is open)
	local sheet=UI.frame(screen,c.surface,nil,off(460,420),.04)
	sheet.Name="BunkerSheet"
	sheet.AnchorPoint=Vector2.new(.5,.5)
	sheet.Position=UDim2.fromScale(.5,.5)
	UI.edge(sheet,c.line)
	UI.frame(sheet,c.green,off(0,0),off(50,4))
	local sheetTitle=UI.label(sheet,"",24,c.white,Enum.Font.GothamBlack,off(18,12),off(360,32))
	local close=sized(UI.button(sheet,"X","BunkerClose",c.black,c.white,function() view=nil render() end),off(414,12),off(32,32))
	close.Modal=true
	local list=UI.make("ScrollingFrame",sheet,{BorderSizePixel=0,BackgroundTransparency=1,Position=off(14,56),Size=off(432,350),
		ScrollBarThickness=4,ScrollBarImageColor3=c.line,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y})
	UI.make("UIListLayout",list,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,6)})
	local rowN=0
	local function row(h)
		rowN+=1
		local f=UI.frame(list,c.panel,nil,UDim2.new(1,-8,0,h),.1)
		f.LayoutOrder=rowN
		return f
	end
	local function entry(head,body,h,button)
		local f=row(h or 62)
		UI.label(f,head,15,c.white,UI.bold,off(10,4),UDim2.new(1,-120,0,22))
		local d=UI.label(f,body,12,c.soft,UI.body,off(10,26),UDim2.new(1,-120,1,-28))
		d.TextWrapped,d.TextYAlignment=true,Enum.TextYAlignment.Top
		if button then
			local b=sized(UI.button(f,button[1],button[2],button[4] or c.black,button[5] or c.white,button[3]),UDim2.new(1,-100,.5,-14),off(90,28))
			b.Active=button[3]~=nil
		end
		return f
	end
	local spinName
	local function fillSheet()
		for _,ch in list:GetChildren() do if ch:IsA("GuiObject") then ch:Destroy() end end
		rowN=0
		spinName=nil
		if view=="GUIDE" then
			sheetTitle.Text="EMERGENCY PROCEDURES"
			for _,g in guide do entry(g[1],g[2],70) end
			return
		end
		sheetTitle.Text="TRAIT STATION"
		local cost=state.spinCost or 50
		local busy=os.clock()<spinUntil
		local result
		for _,t in state.traits or {} do if type(state.spinResult)=="table" and t.id==state.spinResult.trait then result=t end end
		local f=row(70)
		UI.label(f,if busy then "SCANNING LOADOUT…" elseif result then "LAST SPIN" else "TRAIT DRAW",11,c.green,UI.mono,off(10,4),off(250,18))
		spinName=UI.label(f,if result then result.name else "Awaiting spin",22,c.white,UI.bold,off(10,22),off(260,30))
		UI.label(f,string.format("COST %d CR · BALANCE %s",cost,state.money and tostring(state.money) or "—"),11,c.soft,UI.mono,off(10,50),off(280,16))
		local ready=not busy and not state.loading and not state.busy and not state.deploying and (state.money or 0)>=cost
		local b=sized(UI.button(f,"SPIN","SpinTrait",ready and c.green or c.black,ready and c.black or c.soft,function()
			if not ready or os.clock()<spinUntil then return end
			spinStarted,spinUntil=os.clock(),os.clock()+1.6
			send("SpinTrait")
			render()
		end),UDim2.new(1,-100,.5,-14),off(90,28))
		b.AutoButtonColor=ready
		for _,t in state.traits or {} do
			local odds=type(t.weight)=="number" and ("  ·  "..t.weight.."%") or ""
			local tag=if t.equipped then "  ·  EQUIPPED" elseif not t.owned then "  ·  LOCKED" else ""
			entry(t.name..odds..tag,t.description or "",62,t.owned and {t.equipped and "UNEQUIP" or "EQUIP","Trait"..t.id,function() send("Trait",t.id) end} or nil)
		end
	end

	-- Cell panel
	local cp=UI.frame(screen,c.surface,nil,off(420,176),.06)
	cp.Name="CellPanel"
	cp.AnchorPoint=Vector2.new(.5,1)
	cp.Position=UDim2.new(.5,0,1,-18)
	UI.edge(cp,c.line)
	UI.frame(cp,c.orange,off(0,0),off(50,4))
	local cpHead=UI.label(cp,"",18,c.white,UI.bold,off(14,8),off(392,24))
	local cpCrew=UI.label(cp,"",12,c.soft,UI.mono,off(14,32),off(392,18))
	local ownerBox=UI.frame(cp,c.surface,off(0,54),off(420,122),1)
	ownerBox.Name="CellOwner"
	local waitText=UI.label(cp,"",14,c.soft,UI.mono,off(14,70),off(392,60))
	waitText.TextWrapped=true
	local diffButtons,sizeButtons={},{}
	for i,d in DIFFS do
		diffButtons[d]=sized(UI.button(ownerBox,string.upper(d),"CellDiff"..d,c.black,c.white,function() remote:FireServer("Difficulty",d) end),off(14+(i-1)*99,4),off(95,26))
	end
	UI.label(ownerBox,"CREW",12,c.soft,UI.mono,off(14,38),off(50,26))
	for n=2,4 do
		sizeButtons[n]=sized(UI.button(ownerBox,tostring(n),"CellSize"..n,c.black,c.white,function() remote:FireServer("Size",n) end),off(60+(n-2)*40,38),off(36,26))
	end
	local lockButton=sized(UI.button(ownerBox,"LOCK","CellLock",c.black,c.white,function()
		local cell=nil
		for _,m in cells:GetChildren() do if m:GetAttribute("Owner")==player.UserId then cell=m end end
		remote:FireServer("Lock",not (cell and cell:GetAttribute("Locked")))
	end),off(190,38),off(100,26))
	local inviteButton
	local launchButton=sized(UI.button(ownerBox,"LAUNCH","CellLaunch",c.green,c.black,function() remote:FireServer("Launch") end),off(296,38),off(110,60))
	launchButton.Modal=true
	-- invite picker
	local picker=UI.frame(screen,c.surface,nil,off(240,220),.04)
	picker.Name="InvitePicker"
	picker.AnchorPoint=Vector2.new(.5,1)
	picker.Position=UDim2.new(.5,330,1,-18)
	picker.Visible=false
	UI.edge(picker,c.line)
	UI.label(picker,"INVITE A DIVER",14,c.white,UI.bold,off(12,6),off(216,22))
	local pickList=UI.make("ScrollingFrame",picker,{BorderSizePixel=0,BackgroundTransparency=1,Position=off(8,32),Size=off(224,180),
		ScrollBarThickness=4,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y})
	UI.make("UIListLayout",pickList,{Padding=UDim.new(0,4)})
	local function fillPicker(crew)
		for _,ch in pickList:GetChildren() do if ch:IsA("GuiObject") then ch:Destroy() end end
		local any=false
		for _,p in Players:GetPlayers() do
			if p~=player and not table.find(crew,tostring(p.UserId)) then
				any=true
				local b=UI.button(pickList,p.DisplayName,"Invite"..p.UserId,c.black,c.white,function() remote:FireServer("Invite",p.UserId) picker.Visible=false end)
				b.Size=UDim2.new(1,-8,0,28)
			end
		end
		if not any then UI.label(pickList,"No other divers on this server.",12,c.soft,UI.mono,nil,UDim2.new(1,-8,0,28)) end
	end
	inviteButton=sized(UI.button(ownerBox,"INVITE","CellInvite",c.black,c.white,function()
		picker.Visible=not picker.Visible
		if picker.Visible then
			local crew={}
			for _,m in cells:GetChildren() do if m:GetAttribute("Owner")==player.UserId then crew=string.split(m:GetAttribute("Members") or "",",") end end
			fillPicker(crew)
		end
	end),off(14,72),off(272,26))
	-- invite popup
	local pop=UI.frame(screen,c.surface,nil,off(320,96),.04)
	pop.Name="CellInvite"
	pop.AnchorPoint=Vector2.new(.5,0)
	pop.Position=UDim2.new(.5,0,0,90)
	pop.Visible=false
	UI.edge(pop,c.line)
	UI.frame(pop,c.orange,off(0,0),off(3,96))
	local popText=UI.label(pop,"",14,c.white,UI.bold,off(14,8),off(296,40))
	popText.TextWrapped=true
	local popToken=0
	local function answer(a) pop.Visible=false popToken+=1 remote:FireServer(a) end
	local accept=sized(UI.button(pop,"ACCEPT","InviteAccept",c.green,c.black,function() answer("Accept") end),off(14,56),off(140,30))
	accept.Modal=true
	sized(UI.button(pop,"DECLINE","InviteDecline",c.black,c.white,function() answer("Decline") end),off(166,56),off(140,30))
	remote.OnClientEvent:Connect(function(kind,data)
		if kind~="Invite" or type(data)~="table" then return end
		popToken+=1
		local token=popToken
		popText.Text=tostring(data.from).." invites you to CELL "..tostring(data.cell)
		pop.Visible=visible
		task.delay(tonumber(data.expires) or 30,function() if popToken==token then pop.Visible=false end end)
	end)

	local function myCell()
		local id=tostring(player.UserId)
		for _,cell in cells:GetChildren() do
			if table.find(string.split(cell:GetAttribute("Members") or "",","),id) then return cell end
		end
	end
	local function names(ids)
		local out={}
		for _,id in ids do
			local p=Players:GetPlayerByUserId(tonumber(id) or 0)
			if p then table.insert(out,p.DisplayName) end
		end
		return table.concat(out,", ")
	end
	render=function()
		local money=state.money
		local equipped=""
		for _,t in state.traits or {} do if t.equipped then equipped=t.name end end
		credits.Text=(if money then string.format("%d CR",money) else "—").."   ·   "..(if equipped~="" then equipped else "No trait equipped")
		local cell=myCell()
		if state.loading or not state.hostId then
			line1.Text,line2.Text="CONNECTING TO DOCK",""
		elseif cell then
			local st=cell:GetAttribute("Status") or ""
			line1.Text=string.format("CELL %d  ·  %s",cell:GetAttribute("Cell"),string.upper(cell:GetAttribute("Difficulty") or ""))
			line2.Text=if st~="" then st elseif cell:GetAttribute("Owner")==player.UserId then "YOU OWN THIS CELL" else "WAITING FOR OWNER"
		else
			line1.Text="NO CREW"
			line2.Text="STEP INTO A HOLDING CELL TO DIVE"
		end
		dock.Visible=state.reserved==true and not state.busy and not state.deploying and state.hostId==player.UserId
		card.Visible=visible
		-- sheet
		sheet.Visible=visible and view~=nil
		if sheet.Visible then fillSheet() end
		-- cell panel
		cp.Visible=visible and cell~=nil
		if not cp.Visible then picker.Visible=false end
		if cell then
			local ids=string.split(cell:GetAttribute("Members") or "",",")
			local st=cell:GetAttribute("Status") or ""
			local owner=cell:GetAttribute("Owner")==player.UserId
			local diff=cell:GetAttribute("Difficulty") or "Normal"
			local cap=cell:GetAttribute("Capacity") or 4
			local locked=cell:GetAttribute("Locked")==true
			cpHead.Text=string.format("CELL %d  ·  %s  ·  %d/%d%s",cell:GetAttribute("Cell"),string.upper(diff),#ids,cap,locked and "  ·  LOCKED" or "")
			cpCrew.Text="CREW: "..names(ids)
			ownerBox.Visible=owner and st==""
			waitText.Visible=not ownerBox.Visible
			waitText.Text=if st~="" then st elseif owner then "" else "Waiting for "..(cell:GetAttribute("OwnerName") or "the owner").." to launch."
			cp.Size=off(420,if ownerBox.Visible then 176 else 120)
			for d,b in diffButtons do b.BackgroundColor3=if d==diff then c.soft else c.black b.TextColor3=if d==diff then c.black else c.white end
			for n,b in sizeButtons do b.BackgroundColor3=if n==cap then c.soft else c.black b.TextColor3=if n==cap then c.black else c.white end
			lockButton.Text=if locked then "UNLOCK" else "LOCK"
			launchButton.Text=if #ids<=1 then "LAUNCH\nSOLO" else "LAUNCH\nCREW"
			if not ownerBox.Visible then picker.Visible=false end
		end
	end
	for _,cell in cells:GetChildren() do cell.AttributeChanged:Connect(render) end
	Players.PlayerAdded:Connect(function() if picker.Visible then picker.Visible=false end end)
	RunService.RenderStepped:Connect(function()
		if spinName and spinName.Parent and os.clock()<spinUntil and state.traits and #state.traits>0 then
			spinName.Text=state.traits[math.floor((os.clock()-spinStarted)*12)%#state.traits+1].name
		elseif spinUntil>0 and os.clock()>=spinUntil then
			spinUntil=0
			render()
		end
	end)

	-- Fish drifting past the viewing glass (client only). Glass is at local z=-50; seabed runs to z=-120.
	local origin=CFrame.new(0,150,650)
	local fish={}
	local school=Instance.new("Folder")
	school.Name="BunkerFish"
	school.Parent=workspace.CurrentCamera
	local rng=Random.new()
	for i=1,9 do
		local body=Instance.new("Part")
		body.Anchored,body.CanCollide,body.CanQuery,body.CanTouch,body.CastShadow=true,false,false,false,false
		local shape=Instance.new("SpecialMesh")
		shape.MeshType=Enum.MeshType.Sphere
		shape.Parent=body
		local size=rng:NextNumber(.8,2.6)
		body.Size=Vector3.new(size*2.4,size,size)
		body.Color=Color3.fromRGB(40+i*6,70+i*4,80)
		body.Material=Enum.Material.SmoothPlastic
		body.Parent=school
		local eye=Instance.new("Part")
		eye.Anchored,eye.CanCollide,eye.CanQuery,eye.CanTouch,eye.CastShadow=true,false,false,false,false
		eye.Shape=Enum.PartType.Ball
		eye.Size=Vector3.one*size*.22
		eye.Material=Enum.Material.Neon
		eye.Color=Color3.fromRGB(150,255,230)
		eye.Parent=school
		table.insert(fish,{body=body,eye=eye,z=rng:NextNumber(-105,-60),y=rng:NextNumber(0,12),r=rng:NextNumber(25,38),
			speed=rng:NextNumber(.04,.12)*(rng:NextNumber()<.5 and -1 or 1),phase=rng:NextNumber(0,6.28),size=size})
	end
	local t=0
	RunService.RenderStepped:Connect(function(dt)
		if not visible then return end
		t+=dt
		for _,f in fish do
			local a=f.phase+t*f.speed
			local x=math.sin(a)*f.r
			local z=f.z+math.cos(a*.7)*6
			local y=f.y+math.sin(a*2.3)*1.2
			local pos=origin*Vector3.new(x,y,z)
			local heading=origin:VectorToWorldSpace(Vector3.new(math.cos(a)*f.r,0,-math.sin(a*.7)*6*.7)*math.sign(f.speed))
			local cf=CFrame.lookAt(pos,pos+heading)*CFrame.Angles(0,math.pi/2,0)
			f.body.CFrame=cf
			f.eye.CFrame=cf*CFrame.new(f.size*.95,f.size*.15,f.size*.25)
		end
	end)
	render()
	return {
		update=function(s)
			state=s
			render()
		end,
		show=function(on)
			visible=on
			if not on then view=nil pop.Visible=false end
			render()
		end,
	}
end
