-- Holding room client: corner card (credits, trait, cell) with Traits / Guide / Pass or Dock buttons, the on-screen
-- cell panel (owner: difficulty, size, lock, invite, launch), invite popups, and fish outside the glass.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local UI=require(script.Parent.DiveClientStyle)
local c=UI.c
local off=UDim2.fromOffset
local Manual=require(script.Parent.DiveFieldManual)
local guide={{"Onboard reference","The Trench Profile on the Kestrel's bridge records encounters and explains the equipment, systems and mission."}}
local events={}
for _,section in Manual.sections do
	local page=if section[1]=="Events" then events else guide
	for _,item in section[2] do table.insert(page,item) end
end
local DIFFS={"Easy","Normal","Hard","Nightmare"}
local function sized(g,pos,size) g.Position,g.Size=pos,size return g end

return function(screen,send)
	local player=Players.LocalPlayer
	local bunker=workspace:WaitForChild("Lobby bunker",30)
	local remote=game.ReplicatedStorage:WaitForChild("DiveNet"):WaitForChild("CellPanel",30)
	local state={}
	local visible=true
	local view=nil -- TRAITS, TITLES, GUIDE or RESERVE
	local spinUntil,spinStarted=0,0
	local render

	-- corner card
	local card=UI.frame(screen,c.panel,nil,off(280,147),.1)
	card.Name="BunkerCard"
	card.AnchorPoint=Vector2.new(1,0)
	card.Position=UDim2.new(1,-14,0,62)
	UI.edge(card,c.line)
	UI.frame(card,c.green,off(0,0),off(3,147))
	local credits=UI.label(card,"",16,c.white,UI.bold,off(14,6),off(256,22))
	local line1=UI.label(card,"",12,c.green,UI.mono,off(14,30),off(256,18))
	local line2=UI.label(card,"",12,c.soft,UI.mono,off(14,50),off(256,18))
	local function cardButton(text,id,x,w,fn)
		return sized(UI.button(card,text,id,c.black,c.white,fn),off(x,78),off(w,26))
	end
	cardButton("TRAITS","BunkerTraits",10,62,function() view=if view=="TRAITS" then nil else "TRAITS" render() end)
	cardButton("GUIDE","BunkerGuide",143,62,function() view=if view=="GUIDE" then nil else "GUIDE" render() end)
	cardButton("TITLES","BunkerTitles",76,63,function() view="TITLES" render() end)
	local careerButton=sized(UI.button(card,"CAREER","BunkerCareer",c.raised,c.green,function()
		view="CAREER"
		render()
	end),off(10,110),off(260,28))
	careerButton.TextSize=13
	UI.frame(card,c.line,off(10,138),off(260,3))
	local rankBar=UI.frame(card,c.green,off(10,138),off(0,3))
	local dock=cardButton("DOCK","BunkerDock",209,61,function() send("PublicLobby") end)
	-- A pass is a declared benefit, separate from the earned-credit draw.
	-- Fetch the local price on demand. A purchase callback only refreshes
	-- the UI. DiveReserve verifies access on the server for each launch.
	local market=game:GetService("MarketplaceService")
	local price,owned,status,prompting=nil,false,"Checking availability…",false
	local generation=0
	local function refreshReserve()
		generation+=1
		local token,id=generation,state.reserveId
		price,owned,status=nil,false,"Checking availability…"
		if type(id)~="number" then status="Unavailable while connecting." return end
		task.spawn(function()
			local ok,access=pcall(function() return market:UserOwnsGamePassAsync(player.UserId,id) end)
			local found,info=pcall(function() return market:GetProductInfoAsync(id,Enum.InfoType.GamePass) end)
			if token~=generation or id~=state.reserveId then return end
			if ok and access then
				owned,status=true,"ACTIVE   /   Applies at your next launch"
			elseif not ok or not found or type(info)~="table" then
				status="Could not connect. Reopen to retry."
			elseif not info.IsForSale or type(info.PriceInRobux)~="number" then
				status="OFF SALE   /   Unavailable for purchase"
			else
				price=info.PriceInRobux
				status="ONE-TIME PASS    /    "..price.." Robux"
			end
			if view=="RESERVE" then render() end
		end)
	end
	market.PromptGamePassPurchaseFinished:Connect(function(who,id)
		if who==player and id==state.reserveId then
			prompting=false
			refreshReserve()
			if view=="RESERVE" then render() end
		end
	end)
	local function reserveMenu()
		view=if view=="RESERVE" then nil else "RESERVE"
		if view then refreshReserve() end
		render()
	end
	local reserveButton=cardButton("PASS","BunkerReserve",209,61,reserveMenu)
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
	local sheetScale=UI.make("UIScale",sheet,{Scale=1})
	local function fitSheet()
		local area=screen.AbsoluteSize
		local scale=math.clamp((area.X-22)/460,.35,1)
		local height=math.clamp((area.Y-28)/scale,190,452)
		sheetScale.Scale=math.min(scale,math.max(.35,(area.Y-28)/height))
		sheet.Size=off(460,height)
		list.Size=off(432,height-70)
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitSheet)
	fitSheet()
	local rowN=0
	local function row(h)
		rowN+=1
		local f=UI.frame(list,c.panel,nil,UDim2.new(1,-8,0,h),.1)
		f.LayoutOrder=rowN
		return f
	end
	local function entry(head,body,h,button)
		local f=row(h or 62)
		local padding=if button then 120 else 20
		UI.label(f,head,15,c.white,UI.bold,off(10,4),UDim2.new(1,-padding,0,22))
		local d=UI.label(f,body,12,c.soft,UI.body,off(10,26),UDim2.new(1,-padding,1,-28))
		d.TextWrapped,d.TextYAlignment=true,Enum.TextYAlignment.Top
		if button then
			local b=sized(UI.button(f,button[1],button[2],button[4] or c.black,button[5] or c.white,button[3]),UDim2.new(1,-100,.5,-14),off(90,28))
			b.Active=button[3]~=nil
		end
		return f
	end
	local spinName
	local guidePage=1
	local function fillSheet()
		for _,ch in list:GetChildren() do if ch:IsA("GuiObject") then ch:Destroy() end end
		rowN=0
		spinName=nil
		if view=="RESERVE" then
			sheetTitle.Text="RESERVE BERTH"
			local f=row(98)
			UI.frame(f,c.orange,off(0,0),off(3,98))
			UI.label(f,"KESTREL   /   PERSONAL RECOVERY",12,c.orange,UI.mono,off(16,9),off(390,20))
			UI.label(f,"+1 respawn per eligible dive",23,c.white,UI.bold,off(16,30),off(396,34))
			UI.label(f,prompting and "Waiting for Roblox…" or status,14,c.green,UI.mono,off(16,65),off(395,22))
			local canBuy=price~=nil and not prompting and not owned and not state.loading and not state.busy and not state.deploying
			local buy=canBuy and {"BUY","ReservePurchase",function()
				if not price or owned or prompting or state.busy or state.deploying or view~="RESERVE" then return end
				prompting=true
				render()
				local ok=pcall(function() market:PromptGamePassPurchase(player,state.reserveId) end)
				if not ok then
					prompting=false
					status="Purchase unavailable. Reopen to retry."
					price=nil
					render()
				end
			end,c.green,c.black} or nil
			entry("Normal   3 → 4     /     Hard   1 → 2","The extra life belongs to you. Starts next dive and renews on every eligible launch.",82,buy)
			entry("What stays the same","Easy has unlimited lives. Nightmare has none. Losing the Kestrel ends the dive for everyone.",76)
			entry("Earned credits only","Trait spins are separate. This pass never changes your draw or your odds.",68)
			return
		end
		if view=="CAREER" then
			sheetTitle.Text="DIVE CAREER"
			local r=state.career
			if not r then entry("Retrieving record…","",50) return end
			local xp=r.xp%r.step
			local f=row(78)
			UI.frame(f,c.green,off(0,0),off(3,78))
			UI.label(f,"RANK  "..r.rank,22,c.white,UI.bold,off(14,5),off(175,29))
			UI.label(f,xp.." / "..r.step.." XP    ·    "..(state.money or 0).." CR",14,c.green,UI.mono,off(172,7),off(237,24),Enum.TextXAlignment.Right)
			UI.label(f,"EQUIPPED   /   "..string.upper(r.name),13,c.soft,UI.mono,off(14,35),off(382,21))
			UI.frame(f,c.line,off(14,63),off(395,5))
			if xp>0 then UI.frame(f,c.green,off(14,63),off(395*xp/r.step,5)) end
			local order=row(94)
			UI.frame(order,c.orange,off(0,0),off(3,94))
			UI.label(order,"ORDER   /   "..string.upper(r.order),13,c.orange,UI.mono,off(14,6),off(230,19))
			UI.label(order,"+50 XP   +25 CR",13,c.orange,UI.mono,off(246,6),off(162,19),Enum.TextXAlignment.Right)
			local goal=UI.label(order,r.goal,15,c.white,UI.bold,off(14,24),off(396,41))
			goal.TextWrapped=true
			UI.label(order,"Rotates after a dive reaching at least 1,000 m.",12,c.soft,UI.body,off(14,67),off(398,19))
			local legend=row(52)
			local instructions=UI.label(legend,"Pick one automatic ability. It triggers once per dive. Matching ship abilities share one use across the crew.",13,c.soft,UI.body,off(12,0),off(400,52))
			instructions.TextWrapped=true
			for _,k in r.kits do
				local active=r.active==k.id
				local locked=not k.owned and r.xp<k.xp
				local afford=k.owned or (state.money or 0)>=k.cost
				local ready=not (active or locked or state.loading or state.busy or state.deploying) and afford
				local line=row(98)
				local tone=if active then c.green elseif locked then c.soft else c.white
				if active then UI.frame(line,c.green,off(0,0),off(3,98)) end
				UI.label(line,k.name,17,tone,UI.bold,off(12,5),off(260,23))
				local scope=if k.ship then "SHIP" else "PERSONAL"
				local status=if k.owned then "OWNED" else "RANK "..k.rank.."   /   "..k.cost.." CR"
				if k.ship then
					for _,mate in state.party or {} do
						if mate.id~=player.UserId and mate.kit==k.id then
							status="CREW HAS THIS   /   "..(if k.owned then "OWNED" else k.cost.." CR")
							break
						end
					end
				end
				UI.label(line,scope.."   ·   "..status,12,c.soft,UI.mono,off(12,30),off(273,18))
				local details=UI.label(line,k.detail,13,c.white,UI.body,off(12,49),off(395,44))
				details.TextWrapped=true
				local caption=if active then "ACTIVE" elseif locked then "LOCKED" elseif k.owned then "EQUIP" elseif not afford then "NEED CR" else "UNLOCK"
				local b=sized(UI.button(line,caption,"Kit_"..k.id,if ready then c.green else c.black,if ready then c.black else tone,function()
					if view=="CAREER" and ready then send(if k.owned then "EquipKit" else "UnlockKit",k.id) end
				end),off(302,10),off(108,32))
				b.Active,b.Selectable,b.AutoButtonColor=ready,ready,ready
			end
			entry("Service record","Every base credit earns 1 XP, even on a loss. Unlocking a kit equips it immediately. Find career titles at ranks 16, 31 and 61 in TITLES.",84)
			return
		end
		if view=="TITLES" then
			sheetTitle.Text="SERVICE RECORD"
			local record=state.serviceRecord
			if not record then entry("Retrieving record…","",50) return end
			local total,active=0,"No title equipped"
			for _,t in record.rows do
				if t.count>=t.target then total+=1 end
				if record.selected==t.id then active=t.name end
			end
			local f=row(90)
			UI.frame(f,c.green,off(0,0),off(3,90))
			UI.label(f,record.returns..(if record.returns==1 then " RETURN" else " RETURNS").."   /   "..total.." OF "..#record.rows.." TITLES",13,c.green,UI.mono,off(14,6),off(390,20))
			UI.label(f,active,21,c.white,UI.bold,off(14,26),off(390,30))
			UI.label(f,"Shown above your diver in the bunker. Cosmetic only.",13,c.soft,UI.body,off(14,57),off(395,22))
			for _,t in record.rows do
				local selected=record.selected==t.id
				local unlocked=t.count>=t.target
				local action
				if unlocked and not state.loading and not state.deploying and not state.busy then
					action={if selected then "REMOVE" else "EQUIP","Title_"..t.id,function()
						send("Title",if selected then "" else t.id)
					end,if selected then c.orange else c.green,c.black}
				end
				local line=entry(t.name,t.goal,62,action)
				if not action then
					local label=if unlocked then "SYNC" else math.min(t.count,t.target).." / "..t.target
					UI.label(line,label,14,c.soft,UI.mono,off(319,3),off(92,22),Enum.TextXAlignment.Right)
				end
				UI.frame(line,c.line,off(10,54),off(400,3))
				local width=math.floor(400*math.clamp(t.count/t.target,0,1))
				if width>0 then UI.frame(line,if selected then c.orange else c.green,off(10,54),off(width,3)) end
			end
			return
		end
		if view=="GUIDE" then
			sheetTitle.Text="KESTREL   /   FIELD GUIDE"
			local nav=row(36)
			for i,name in {"HOW TO PLAY","EVENTS","MONSTERS"} do
				local selected=i==guidePage
				sized(UI.button(nav,name,"BunkerGuideTab"..i,if selected then c.green else c.black,
					if selected then c.black else c.white,function()
						guidePage=i
						list.CanvasPosition=Vector2.zero
						render()
					end),off(142*(i-1),0),off(138,36)).TextSize=13
			end
			if guidePage==3 then
				for i,contact in Manual.contacts do
					if player:GetAttribute("DiveContact"..contact[1]) then
						entry(contact[2],contact[4],96)
					else
						entry(("FILE %02d   /   UNIDENTIFIED"):format(i),"Encounter this creature to unlock its file.",62)
					end
				end
			else
				local page=if guidePage==2 then events else guide
				for _,g in page do entry(g[1],g[2],if #g[2]>148 then 108 else 84) end
			end
			return
		end
		sheetTitle.Text="TRAIT STATION"
		local cost=state.spinCost or 25
		local busy=os.clock()<spinUntil
		local result
		local count,total=0,#(state.traits or {})
		for _,t in state.traits or {} do
			if t.owned then count+=1 end
			if type(state.spinResult)=="table" and t.id==state.spinResult.trait then result=t end
		end
		local complete=total>0 and count==total
		local free=cost==0 and not complete
		local f=row(99)
		UI.frame(f,c.green,off(0,0),off(3,99))
		local heading=if busy then "SCANNING LOADOUT…" elseif complete then "COLLECTION COMPLETE" elseif result then "LAST DRAW" else "PERSONAL LOADOUT"
		UI.label(f,heading.."    /    "..count.." OF "..total,12,c.green,UI.mono,off(14,6),off(300,18))
		spinName=UI.label(f,if result then result.name elseif free then "First draw is free" else "Find a new trait",21,c.white,UI.bold,off(14,26),off(285,29))
		local balance=if complete then "ALL TRAITS AVAILABLE" else (if free then "FREE  ·  AUTO-EQUIPS" else cost.." CR  ·  NO REPEATS")
		UI.label(f,balance.."   /   "..(state.money or 0).." CR HELD",12,c.soft,UI.mono,off(14,56),off(390,18))
		if total>0 then
			local step=392/total
			for i=1,total do UI.frame(f,i<=count and c.green or c.line,off(14+(i-1)*step,82),off(step-4,5)) end
		end
		local ready=not busy and not complete and total>0 and not state.loading and not state.busy and not state.deploying and (state.money or 0)>=cost
		local b=sized(UI.button(f,if complete then "FULL" elseif busy then "…" elseif free then "FREE" else "SPIN","SpinTrait",ready and c.green or c.black,ready and c.black or c.soft,function()
			if not ready or os.clock()<spinUntil then return end
			spinStarted,spinUntil=os.clock(),os.clock()+1.6
			send("SpinTrait")
			render()
		end),off(319,17),off(92,36))
		b.AutoButtonColor,b.Selectable,b.Active=ready,ready,ready
		if state.party and #state.party>1 then
			local team=row(36+22*#state.party)
			UI.label(team,"HOLDING CELL    /    LOADOUTS",12,c.green,UI.mono,off(10,5),off(398,20))
			local equipment={}
			for _,t in state.traits or {} do equipment[t.id]=t.name end
			for i,member in state.party do
				local y=7+22*i
				local mine=member.id==player.UserId
				UI.label(team,mine and "YOU" or member.name,13,mine and c.green or c.white,UI.bold,off(10,y),off(185,21))
				UI.label(team,equipment[member.trait] or "No trait equipped",13,c.soft,UI.body,off(198,y),off(208,21))
			end
		end
		local hint=row(34)
		UI.label(hint,"Equip one trait. Each crew bonus counts once.",13,c.soft,UI.body,off(10,0),off(408,34))
		for _,t in state.traits or {} do
			local tag=if t.equipped then "EQUIPPED" elseif t.owned then "OWNED" else string.format("%.1f%%",t.odds or 0)
			local item=entry(t.name.."  ·  "..tag,t.description or "",78,t.owned and {t.equipped and "UNEQUIP" or "EQUIP","Trait"..t.id,function()
				if os.clock()>=spinUntil then send("Trait",t.id) end
			end} or nil)
			if t.equipped then UI.frame(item,c.green,off(0,0),off(3,78)) end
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
		local r=state.career
		careerButton.Text=if r then "CAREER   /   R"..r.rank.."   ·   "..r.name else "CAREER"
		rankBar.Size=off(if r then 260*(r.xp%r.step)/r.step else 0,3)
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
		reserveButton.Visible=not dock.Visible
		card.Visible=visible and view==nil
		-- sheet
		sheet.Visible=visible and view~=nil
		if sheet.Visible then
			if sheet:GetAttribute("Page")~=view then
				sheet:SetAttribute("Page",view)
				list.CanvasPosition=Vector2.zero
			end
			fillSheet()
		end
		-- cell panel
		cp.Visible=visible and cell~=nil and view==nil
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

	-- Lobby only. Never reveal crew through walls or label a diver during an encounter.
	local plates={}
	local function clearPlates()
		for _,plate in plates do plate:Destroy() end
		table.clear(plates)
	end
	local timer=0
	Players.PlayerRemoving:Connect(function(p)
		if plates[p] then plates[p]:Destroy() plates[p]=nil end
	end)
	RunService.Heartbeat:Connect(function(dt)
		if not visible then return end
		timer-=dt
		if timer>0 then return end
		timer=.4
		for _,p in Players:GetPlayers() do
			if p==player then continue end
			local title=p:GetAttribute("DiveTitle")
			local head=p.Character and p.Character:FindFirstChild("Head")
			local plate=plates[p]
			if plate and (plate.Parent~=head or not title or not head) then
				plate:Destroy()
				plates[p],plate=nil,nil
			end
			if head and title then
				if not plate then
					plate=UI.make("BillboardGui",head,{Name="ServiceTitle",MaxDistance=38,AlwaysOnTop=false,
						Size=off(212,24),StudsOffsetWorldSpace=Vector3.new(0,2.55,0)})
					local caption=UI.label(plate,"",14,c.green,UI.bold,nil,nil,Enum.TextXAlignment.Center)
					caption.Name="Caption"
					caption.TextStrokeTransparency=.35
					plates[p]=plate
				end
				plate.Caption.Text=title
			end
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
			if not on then view=nil pop.Visible=false clearPlates() end
			render()
		end,
	}
end
