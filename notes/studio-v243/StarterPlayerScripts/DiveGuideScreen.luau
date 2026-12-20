local Actions=game:GetService("ContextActionService")
local GuiService=game:GetService("GuiService")
local Players=game:GetService("Players")
local Input=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local Manual=require(script.Parent.DiveFieldManual)
local UI=require(script.Parent.DiveClientStyle)
local c,off=UI.c,UDim2.fromOffset
local cyan=Color3.fromRGB(100,217,238)
local navy=Color3.fromRGB(8,23,33)

local function trace(parent)
	local plot=UI.frame(parent,navy,UDim2.new(1,-214,0,14),off(111,56))
	UI.edge(plot,c.grid)
	for row=1,3 do UI.frame(plot,c.grid,off(4,row*13),off(103,1)) end
	for column=1,5 do UI.frame(plot,c.grid,off(column*18,4),off(1,45)) end
	local points={{4,13},{16,11},{28,17},{42,17},{52,29},{63,39},{77,37},{92,27},{106,19}}
	for i=2,#points do
		local a,b=points[i-1],points[i]
		UI.line(plot,a[1],a[2],b[1],b[2],cyan,1.5)
	end
	local pin=UI.frame(plot,c.orange,off(61,37),off(5,5))
	pin.Rotation=45
	return plot
end

local function diagram(parent,form,known)
	local sketch=UI.frame(parent,Color3.fromRGB(47,65,67),off(9,9),off(109,70))
	UI.edge(sketch,c.grid)
	local color=if known then c.green else Color3.fromRGB(4,9,11)
	local function oval(x,y,w,h,angle)
		local a=UI.frame(sketch,color,off(x,y),off(w,h))
		a.AnchorPoint,a.Rotation=Vector2.new(.5,.5),angle or 0
		UI.make("UICorner",a,{CornerRadius=UDim.new(1,0)})
	end
	local function limb(x,y,tx,ty,width)
		UI.line(sketch,x,y,tx,ty,color,width)
		oval(tx,ty,width,width)
	end
	if form=="fish" or form=="school" then
		oval(49,35,56,28)
		oval(79,34,33,13)
		oval(89,28,18,8,-48)
		oval(89,41,18,8,48)
		if form=="fish" then
			limb(38,26,40,12,3)
			limb(40,12,22,13,3)
			oval(18,17,8,8)
		else
			oval(27,16,22,8,8)
			oval(31,53,23,9,-14)
		end
	elseif form=="squid" then
		oval(53,25,31,45,12)
		for i=1,5 do
			limb(31+i*7,32,13+i*14,48,6)
			limb(13+i*14,48,8+i*16,55+(i%2)*9,4)
		end
	elseif form=="limpet" or form=="ray" then
		oval(54,33,if form=="ray" then 54 else 29,36)
		for side=-1,1,2 do
			for i=1,4 do
				limb(54,21+i*6,54+side*(16+i*5),14+i*8,5)
			end
		end
		limb(54,44,61,59,5)
		limb(61,59,75,64,3)
	elseif form=="colony" then
		for _,p in {{29,44,22,22},{45,30,29,33},{62,45,30,24},{78,30,23,26},{81,51,24,13}} do
			oval(table.unpack(p))
		end
	elseif form=="skater" then
		for i=1,9 do
			local x,y=19+i*8,34+math.sin(i*.62)*11
			oval(x,y,19,22-i)
			limb(x,y,x-4,y+13,3)
		end
	else
		oval(52,16,17,19)
		oval(53,34,27,24,9)
		limb(41,27,29,42,7)
		limb(29,42,24,56,5)
		limb(62,27,76,37,7)
		limb(76,37,85,51,5)
		limb(48,42,38,61,7)
		limb(58,43,71,64,7)
	end
end

return function(screen,onChanged,send)
	local player=Players.LocalPlayer
	local modal=UI.frame(screen,c.black,nil,nil,.24)
	modal.Name,modal.Visible,modal.ZIndex="FieldGuide",false,28
	local panel=UI.frame(modal,navy,UDim2.fromScale(.5,.5),UDim2.fromScale(.94,.89))
	panel.AnchorPoint=Vector2.new(.5,.5)
	UI.make("UISizeConstraint",panel,{MaxSize=Vector2.new(860,673)})
	UI.edge(panel,c.line)
	local scale=UI.make("UIScale",panel,{Scale=1})
	local header=UI.frame(panel,c.surface,nil,UDim2.new(1,0,0,82))
	UI.make("UIGradient",header,{Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(145,178,195)),Rotation=26})
	UI.frame(panel,cyan,off(0,0),UDim2.new(1,0,0,2))
	UI.label(panel,"KESTREL 04   /   FIELD GUIDE",11,cyan,UI.mono,off(17,13),UDim2.new(1,-99,0,16))
	local title=UI.label(panel,"Trench Profile",30,c.white,UI.bold,off(16,28),UDim2.new(1,-113,0,35))
	local plot=trace(panel)
	local depth=UI.label(panel,"",10,c.soft,UI.mono,off(18,61),UDim2.new(1,-110,0,14))
	local footer=UI.label(panel,"",11,cyan,UI.mono,off(17,131),UDim2.new(1,-36,0,17))
	local tabsRule=UI.frame(panel,c.grid,off(10,121),UDim2.new(1,-20,0,1))
	tabsRule.Name="Section divider"
	local sheet=UI.make("ScrollingFrame",panel,{
		Name="Entries",Position=off(12,154),Size=UDim2.new(1,-24,1,-166),
		BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,
		ScrollBarImageColor3=c.line,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,
		ScrollingDirection=Enum.ScrollingDirection.Y,
	})
	local tabs={}
	local cursor,priorSelection=1,nil
	local openSession,follow
	local scaleTween
	local device=UI.make("AudioDeviceOutput",modal,{Name="Field guide audio"})
	local function cue(name,asset,volume,speed,duration)
		local audio=UI.make("AudioPlayer",modal,{
			Name=name,Asset=asset,Volume=volume,PlaybackSpeed=speed,PlaybackRegion=NumberRange.new(0,duration),
		})
		UI.make("Wire",audio,{SourceInstance=audio,TargetInstance=device})
		return function()
			audio:Stop()
			audio.TimePosition=0
			audio:Play()
		end
	end
	local click=cue("Menu click","rbxassetid://9120090466",.27,1.17,.26)
	local opening=cue("Menu activation","rbxassetid://9118971641",.24,1.21,.55)
	local api={}
	local function addRow(order,title,value,form,known)
		local row=UI.frame(sheet,if order%2==0 then Color3.fromRGB(13,34,46) else c.panel,nil,UDim2.new(1,-9,0,0))
		row.Name,row.LayoutOrder,row.AutomaticSize=title,order,Enum.AutomaticSize.Y
		UI.frame(row,if known==false then c.grid elseif known then cyan else c.line,off(0,0),UDim2.new(0,2,1,0))
		local column=if form then 130 else 17
		local detail=UI.frame(row,c.panel,off(column,9),UDim2.new(1,-column-11,0,0),1)
		detail.AutomaticSize=Enum.AutomaticSize.Y
		UI.make("UIListLayout",detail,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,5)})
		UI.make("UIPadding",detail,{PaddingBottom=UDim.new(0,12)})
		local heading=UI.label(detail,title,16,if known==false then c.soft else c.white,UI.bold,nil,UDim2.new(1,0,0,20))
		heading.LayoutOrder=1
		local text=UI.label(detail,value,14,c.soft,UI.body,nil,UDim2.new(1,0,0,0))
		text.LayoutOrder,text.AutomaticSize,text.TextWrapped,text.TextTruncate=2,Enum.AutomaticSize.Y,true,Enum.TextTruncate.None
		if form then
			UI.make("UISizeConstraint",row,{MinSize=Vector2.new(0,88)})
			diagram(row,form,known)
		end
	end
	local function repaint(reset)
		sheet:ClearAllChildren()
		UI.make("UIListLayout",sheet,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,7)})
		if reset then sheet.CanvasPosition=Vector2.zero end
		for i,tab in tabs do
			tab.BackgroundColor3,tab.TextColor3=if i==cursor then Color3.fromRGB(21,69,85) else c.panel,if i==cursor then cyan else c.soft
			tab.Indicator.Visible=i==cursor
		end
		if cursor>#Manual.sections then
			local found=0
			for i,contact in Manual.contacts do
				local known=player:GetAttribute("DiveContact"..contact[1])==true
				if known then found+=1 end
				addRow(i,if known then contact[2] else "Unidentified contact",
					if known then contact[4] else "Encounter this creature to unlock its file.",contact[3],known)
			end
			footer.Text=("%d / %d MONSTERS RECORDED"):format(found,#Manual.contacts)
		else
			footer.Text=string.upper(Manual.sections[cursor][1])
			for i,item in Manual.sections[cursor][2] do addRow(i,item[1],item[2]) end
		end
	end
	function api:isOpen() return modal.Visible end
	function api:close(quiet)
		if not modal.Visible then return end
		if not quiet then click() end
		modal.Visible=false
		if follow then follow:Disconnect();follow=nil end
		if openSession then send("CloseFieldGuide",openSession);openSession=nil end
		Actions:UnbindAction("CloseDiveFieldGuide")
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(modal) then
			GuiService.SelectedObject=if priorSelection and priorSelection.Parent then priorSelection else nil
		end
		onChanged()
	end
	local close=UI.button(panel,"CLOSE","CloseFieldGuide",c.panel,c.white,function() api:close() end)
	close.Position,close.Size=UDim2.new(1,-86,0,21),off(69,34)
	close.TextSize=12
	close.Modal=true
	for i,name in {"MISSION","SYSTEMS","GEAR","EVENTS","MONSTERS"} do
		local tab=UI.button(panel,name,"GuideTab"..i,c.panel,c.white,function()
			click()
			if cursor~=i then cursor=i;repaint(true) end
		end)
		tab.Position,tab.Size=UDim2.new((i-1)*.2,13-5*(i-1),0,90),UDim2.new(.2,-11,0,30)
		tab.TextScaled=true
		UI.make("UITextSizeConstraint",tab,{MinTextSize=8,MaxTextSize=13})
		local indicator=UI.frame(tab,cyan,UDim2.new(0,0,1,-2),UDim2.new(1,0,0,2))
		indicator.Name="Indicator"
		tabs[i]=tab
	end
	local function layout()
		local wide=panel.AbsoluteSize.X>=470
		plot.Visible=wide
		title.TextSize=if wide then 30 else 24
		title.Size=UDim2.new(1,if wide then -225 else -113,0,35)
	end
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	function api:open(payload)
		if modal.Visible then return end
		openSession=payload.session
		cursor=1
		priorSelection=GuiService.SelectedObject
		modal.Visible=true
		repaint(true)
		layout()
		opening()
		if scaleTween then scaleTween:Cancel() end
		scale.Scale=1
		if not GuiService.ReducedMotionEnabled then
			scale.Scale=.985
			scaleTween=TweenService:Create(scale,TweenInfo.new(.18,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Scale=1})
			scaleTween:Play()
		end
		Actions:BindActionAtPriority("CloseDiveFieldGuide",function(_,state)
			if state==Enum.UserInputState.Begin then self:close() end
			return Enum.ContextActionResult.Sink
		end,false,2900,Enum.KeyCode.Q,Enum.KeyCode.ButtonB)
		if Input.PreferredInput==Enum.PreferredInput.Gamepad then GuiService.SelectedObject=tabs[1] end
		onChanged()
		local chart=payload.chart
		local camera=workspace.CurrentCamera
		if chart and camera then
			local view=chart.CFrame:ToObjectSpace(camera.CFrame)
			local readout=chart:FindFirstChild("Chart depth readout",true)
			follow=RunService.RenderStepped:Connect(function()
				if chart.Parent and workspace.CurrentCamera==camera and camera.CameraType==Enum.CameraType.Scriptable then
					camera.CFrame=chart.CFrame*view
					depth.Text=if readout then readout.Text else ""
				end
			end)
		end
	end
	for _,contact in Manual.contacts do
		player:GetAttributeChangedSignal("DiveContact"..contact[1]):Connect(function()
			if modal.Visible and cursor>#Manual.sections then repaint(false) end
		end)
	end
	return api
end
