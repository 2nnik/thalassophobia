-- Created lazily, only when the server includes an admin round in a dive snapshot.
local UI=require(script.Parent.DiveClientStyle)
local input=game:GetService("UserInputService")
local gui=game:GetService("GuiService")
local c,off=UI.c,UDim2.fromOffset
local pages={
	{"VOYAGE",{
		{"Bloom","Jellyfish Bloom","Let the luminous swarm pass. Once per dive, including early ascent."},
		{"Bell","Drift Bell","Stop at FD-09. Send divers out to recover both cores."},
		{"Wave","Pressure surge","Send the crew running for shelter through two pressure waves."},
		{"Ballast","Ballast rupture","Vent the marked lines before the pressure timer expires."},
		{"Watch","Stillwater","Reach the pipe room on green. Freeze on red."},
		{"Knockback","The Knockback","Activate sonar first. The next sweeps will draw it to the hull."},
	}},
	{"SHIP",{
		{"Blackout","Cabin blackout","Trip the cabin breaker. Restore the lights at the accumulators."},
		{"Bunk","Knocking bunk","Draw a curtain in the berths. Opening it may wound a diver."},
		{"Overheat","Drive overheat","Vent coolant at the red valve or stop the engine to cool it."},
		{"Thruster","Thruster stall","Seize a nozzle. Brace and calibrate outside, then restart the drive."},
		{"Crack","Window crack","Open one window seal. Hold the repair prompt to close it."},
		{"Breach","Hull breach","Open a major leak and knock out instruments until the crew patches it."},
	}},
	{"CREATURES",{
		{"Angler","Leviathan angler","Cut propulsion before the angler reaches the hull."},
		{"Squid","Giant squid","Train the searchlight on its approach."},
		{"Crawler","Hull crawler","Send worms toward a seal. A cracked window allows entry."},
		{"Barnacles","Barnacle colony","Seed one patch on the hull and let the colony spread."},
		{"Shoal","Fangtooth shoal","Darken the cabin and switch off the searchlight."},
		{"Hollow","The Hollow","Start the vent warning and cabin hunt."},
	}},
}

return function(screen,net,onChanged)
	local panel={}
	local open,free,busy=false,false,false
	local round,rising,selected,page=nil,false,nil,1
	local prior
	local controls=UI.frame(screen,c.black,nil,nil,1)
	controls.Name,controls.ZIndex,controls.Visible="DiveCommands",36,false
	local shade=UI.frame(controls,c.black,nil,nil,.28)
	shade.Visible=false
	shade.Active=true
	local card=UI.frame(shade,c.sea,UDim2.fromScale(.5,.5),off(514,376))
	card.AnchorPoint=Vector2.new(.5,.5)
	UI.edge(card,c.line)
	UI.frame(card,c.green,off(0,0),off(76,3))
	local scale=UI.make("UIScale",card,{})
	local function fit()
		local size=screen.AbsoluteSize
		scale.Scale=math.clamp(math.min((size.X-20)/514,(size.Y-34)/376),.35,1)
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	local function label(value,x,y,w,h,size,color,font)
		return UI.label(card,value,size,color,font or UI.mono,off(x,y),off(w,h))
	end
	label("KESTREL   /   GROUP ADMIN",18,11,300,17,12,c.green)
	label("Event control",18,30,280,28,23,c.white,UI.bold)
	local status=label("",269,31,174,22,13,c.soft)
	local hint=label("",18,273,477,41,15,c.soft,UI.body)
	hint.TextWrapped,hint.TextTruncate=true,Enum.TextTruncate.None
	local start,toggle,close
	local buttons,tabs={},{}
	local function button(text,id,x,y,w,h,fn)
		local b=UI.button(card,text,id,c.panel,c.white,fn)
		b.Position,b.Size=off(x,y),off(w,h)
		return b
	end
	local function paint()
		status.Text=if rising then "ASCENT  /  BLOOM ONLY" else "DESCENT   /   LIVE"
		for i,tab in tabs do
			tab.BackgroundColor3=if i==page then c.raised else c.black
			tab.TextColor3=if i==page then c.green else c.soft
		end
		for i,b in buttons do
			local item=pages[page][2][i]
			local allowed=not rising or item[1]=="Bloom"
			b.Text=item[2]
			b.BackgroundColor3=if item==selected then c.green else c.panel
			b.TextColor3=if item==selected then c.black elseif allowed then c.white else c.line
			b.Selectable=allowed
		end
		start.Text=if busy then "REQUESTING..." elseif selected then "START  /  "..string.upper(selected[2]) else "SELECT AN EVENT"
		start.BackgroundColor3=if selected and not busy then c.orange else c.raised
		start.TextColor3=if selected and not busy then c.black else c.soft
		hint.TextColor3=c.soft
		hint.Text=if selected then selected[3] elseif rising then "Only the Bloom can start on return. Commands lock during the final 5,000 m." else "Start the engine and bring everyone aboard. Commands affect the whole crew."
	end
	local function display(value)
		open,free=value,false
		toggle.Modal=false
		shade.Visible,toggle.Visible=value,not value
		if value then
			selected=nil
			if rising then page=1 end
			paint()
			prior=gui.SelectedObject
			if input.PreferredInput==Enum.PreferredInput.Gamepad then gui.SelectedObject=buttons[1] end
		elseif gui.SelectedObject and gui.SelectedObject:IsDescendantOf(controls) then
			gui.SelectedObject=if prior and prior.Parent then prior else nil
		end
	end
	local function show(value)
		display(value)
		onChanged()
	end
	toggle=UI.button(controls,if input.KeyboardEnabled then "COMMANDS  [P]" else "COMMANDS","EventButton",c.sea,c.green,function() show(true) end)
	toggle.Position,toggle.Size=UDim2.new(1,-150,0,70),off(134,34)
	toggle.Font,toggle.TextSize=UI.mono,14
	UI.edge(toggle,c.line)
	close=button("X","CloseCommands",456,15,40,36,function() show(false) end)
	close.Modal=true
	for i,category in pages do
		tabs[i]=button(category[1],"Category"..i,17+(i-1)*162,68,156,34,function()
			if busy then return end
			page,selected=i,nil
			paint()
		end)
		tabs[i].TextSize=13
	end
	for i=1,6 do
		buttons[i]=button("","Event"..i,17+(i-1)%2*243,114+math.floor((i-1)/2)*52,237,45,function()
			if busy then return end
			local item=pages[page][2][i]
			selected=if rising and item[1]~="Bloom" then nil else item
			paint()
		end)
	end
	start=button("","StartEvent",17,320,480,40,function()
		if busy or not open or not selected or not round then return end
		local sent,choice=round,selected
		busy=true
		paint()
		local ok,accepted,message=pcall(function()
			return net.StartDiveEvent:InvokeServer(choice[1],sent)
		end)
		busy=false
		if round~=sent or not open then return end
		if ok and accepted then
			show(false)
		else
			paint()
			hint.TextColor3=c.orange
			hint.Text=if ok then message or "Command declined." else "Command unavailable. Try again."
		end
	end)
	input.InputBegan:Connect(function(key,used)
		if used or not controls.Visible or input:GetFocusedTextBox() then return end
		if key.KeyCode==Enum.KeyCode.P or key.KeyCode==Enum.KeyCode.DPadRight then
			show(not open)
		elseif open and (key.KeyCode==Enum.KeyCode.ButtonB or key.KeyCode==Enum.KeyCode.Backspace) then
			show(false)
		elseif not open and key.KeyCode==Enum.KeyCode.LeftAlt then
			free,toggle.Modal=true,true
			onChanged()
		end
	end)
	local function release()
		toggle.Modal=false
		if free then free=false onChanged() end
	end
	input.InputEnded:Connect(function(key) if key.KeyCode==Enum.KeyCode.LeftAlt then release() end end)
	input.WindowFocusReleased:Connect(release)
	function panel:update(token,ascent)
		if token~=round or rising~=ascent then
			display(false)
			round,rising=token,ascent
		end
		controls.Visible=token~=nil
		return open or free
	end
	return panel
end
