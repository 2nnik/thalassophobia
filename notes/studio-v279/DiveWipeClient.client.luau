-- Crew-wipe scenes: sound, screen effects and shake layered on DiveCinematics, plus a CREW LOST card.
-- Timing belongs to DiveCinematics; every beat here is a fraction p of the cue's duration.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local SoundService=game:GetService("SoundService")
local feed=game:GetService("ReplicatedStorage"):WaitForChild("DiveNet"):WaitForChild("Feed")
local player=Players.LocalPlayer

-- Roblox-licensed library sounds (APM / Pro Sound Effects), plus one built-in ping.
local SFX={sting=1837950656,hit=1846887425,heart=9043365842,groan=9116638731,bubbles=9120348233,scream=9116454870,
	thud=9113473249,drone=9039981895,alarm=9119661877,chain=9113763639,crunch=9113660780}
local PING="rbxasset://sounds/electronicpingshort.wav"

local gui=Instance.new("ScreenGui")
gui.Name,gui.IgnoreGuiInset,gui.ResetOnSpawn,gui.DisplayOrder="DiveWipe",true,false,52
gui.Parent=player:WaitForChild("PlayerGui")

local function frame(props)
	local f=Instance.new("Frame")
	f.BorderSizePixel=0
	for k,v in props do if k~="Parent" then f[k]=v end end
	f.Parent=props.Parent or gui
	return f
end
local function round(f) local c=Instance.new("UICorner") c.CornerRadius=UDim.new(1,0) c.Parent=f return f end
local function tween(o,t,goal,style,dir)
	local tw=TweenService:Create(o,TweenInfo.new(t,style or Enum.EasingStyle.Quad,dir or Enum.EasingDirection.Out),goal)
	tw:Play()
	return tw
end
local function label(props)
	local l=Instance.new("TextLabel")
	l.BackgroundTransparency,l.TextColor3,l.Font=1,Color3.new(1,1,1),Enum.Font.Montserrat
	for k,v in props do if k~="Parent" then l[k]=v end end
	l.Parent=props.Parent
	return l
end

local layer -- everything a scene makes goes in here, so one Destroy cleans up
local sounds={}
local function sfx(name,volume,speed,looped)
	local s=Instance.new("Sound")
	s.SoundId=if name=="ping" then PING else "rbxassetid://"..SFX[name]
	s.Volume,s.PlaybackSpeed,s.Looped=volume or .8,speed or 1,looped or false
	s.Parent=SoundService
	s:Play()
	if not looped then s.Ended:Once(function() s:Destroy() end) end
	table.insert(sounds,s)
	return s
end
local function fadeOut(s,t) if s and s.Parent then tween(s,t,{Volume=0}).Completed:Once(function() s:Destroy() end) end end

local function flash(color,alpha,t)
	local f=frame({Parent=layer,BackgroundColor3=color,BackgroundTransparency=alpha,Size=UDim2.fromScale(1,1),ZIndex=8})
	tween(f,t,{BackgroundTransparency=1}).Completed:Once(function() f:Destroy() end)
end

-- Four gradient edges that close in toward the middle.
local function makeEdges(color)
	local edges={}
	for i,rot in {90,270,0,180} do
		local f=frame({Parent=layer,BackgroundColor3=color,BackgroundTransparency=0,ZIndex=2,
			Size=if i<=2 then UDim2.fromScale(1,0) else UDim2.fromScale(0,1),
			Position=if i==2 then UDim2.fromScale(0,1) elseif i==4 then UDim2.fromScale(1,0) else UDim2.new(),
			AnchorPoint=if i==2 then Vector2.new(0,1) elseif i==4 then Vector2.new(1,0) else Vector2.zero})
		local g=Instance.new("UIGradient")
		g.Rotation,g.Transparency=rot,NumberSequence.new(0,1)
		g.Parent=f
		edges[i]=f
	end
	return function(depth,alpha,col)
		for i,f in edges do
			f.Size=if i<=2 then UDim2.fromScale(1,depth) else UDim2.fromScale(depth,1)
			f.BackgroundTransparency=alpha
			if col then f.BackgroundColor3=col end
		end
	end
end

local function crack()
	local holder=frame({Parent=layer,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=7})
	local screen=gui.AbsoluteSize
	local centre=Vector2.new(screen.X*(.35+math.random()*.3),screen.Y*(.35+math.random()*.3))
	for i=1,12 do
		local angle=i*30+math.random(-12,12)
		local length=screen.Y*(.2+math.random()*.35)
		local dir=Vector2.new(math.cos(math.rad(angle)),math.sin(math.rad(angle)))
		local mid=centre+dir*length/2 -- GUI rotation turns about the middle, so centre each line on its ray
		local l=frame({Parent=holder,BackgroundColor3=Color3.fromRGB(235,245,255),BackgroundTransparency=.1,AnchorPoint=Vector2.new(.5,.5),
			Position=UDim2.fromOffset(mid.X,mid.Y),Size=UDim2.fromOffset(length,i%3==0 and 3 or 2),Rotation=angle,ZIndex=7})
		local g=Instance.new("UIGradient")
		g.Transparency=NumberSequence.new(0,.95)
		g.Parent=l
	end
	round(frame({Parent=holder,BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.35,AnchorPoint=Vector2.new(.5,.5),
		Position=UDim2.fromOffset(centre.X,centre.Y),Size=UDim2.fromOffset(30,30),ZIndex=7}))
end

-- Squid ink: a smoke cloud held just in front of the camera, so it really billows over the view.
local inkPart,inkEmitter
local function ink(count,size)
	if not inkPart then
		inkPart=Instance.new("Part")
		inkPart.Anchored,inkPart.CanCollide,inkPart.CanQuery,inkPart.CanTouch,inkPart.Transparency=true,false,false,false,1
		inkPart.Size=Vector3.new(3,3,.2)
		inkEmitter=Instance.new("ParticleEmitter")
		inkEmitter.Texture="rbxasset://textures/particles/smoke_main.dds"
		inkEmitter.Color=ColorSequence.new(Color3.fromRGB(14,6,20))
		inkEmitter.LightInfluence,inkEmitter.Enabled=0,false
		inkEmitter.Lifetime,inkEmitter.Speed,inkEmitter.Drag=NumberRange.new(1.6,2.6),NumberRange.new(.6,2),1.5
		inkEmitter.SpreadAngle,inkEmitter.Rotation,inkEmitter.RotSpeed=Vector2.new(180,180),NumberRange.new(0,360),NumberRange.new(-40,40)
		inkEmitter.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.9),NumberSequenceKeypoint.new(.15,.05),NumberSequenceKeypoint.new(1,1)})
		inkEmitter.Parent=inkPart
		inkPart.Parent=workspace -- particles under the Camera or this close to it did not render in testing
	end
	inkEmitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,size*.3),NumberSequenceKeypoint.new(1,size)})
	inkEmitter:Emit(count)
end

-- Long soft shadows sweeping over the visor, like arms passing the lamp.
local function armShadows()
	for i=1,3 do
		local s=frame({Parent=layer,BackgroundColor3=Color3.new(),BackgroundTransparency=.3,ZIndex=3,AnchorPoint=Vector2.new(.5,.5),
			Size=UDim2.fromScale(1.8,.16),Rotation=-35+i*25,Position=UDim2.fromScale(-.6,.2+i*.25)})
		local g=Instance.new("UIGradient")
		g.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,0),NumberSequenceKeypoint.new(1,1)})
		g.Rotation=90
		g.Parent=s
		task.delay(i*.25,function()
			tween(s,1.1,{Position=UDim2.fromScale(1.6,.8-i*.2)},Enum.EasingStyle.Sine,Enum.EasingDirection.InOut)
		end)
	end
end

local function sparks(count)
	local from=UDim2.fromScale(.15+math.random()*.7,.1+math.random()*.4)
	for _=1,count do
		local s=frame({Parent=layer,BackgroundColor3=Color3.fromRGB(255,190+math.random(0,60),90),ZIndex=6,
			AnchorPoint=Vector2.new(.5,.5),Position=from,Size=UDim2.fromOffset(math.random(3,6),math.random(3,6))})
		tween(s,.5+math.random()*.5,{Position=from+UDim2.fromScale((math.random()-.5)*.5,.2+math.random()*.5),BackgroundTransparency=1},
			Enum.EasingStyle.Quad,Enum.EasingDirection.In)
	end
end

local function sonarRing()
	local r=round(frame({Parent=layer,BackgroundTransparency=1,ZIndex=4,AnchorPoint=Vector2.new(.5,.5),
		Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.05,.05)}))
	Instance.new("UIAspectRatioConstraint").Parent=r
	local stroke=Instance.new("UIStroke")
	stroke.Color,stroke.Thickness,stroke.Transparency=Color3.fromRGB(255,60,50),3,.1
	stroke.Parent=r
	tween(r,1.1,{Size=UDim2.fromScale(1.6,1.6)},Enum.EasingStyle.Quad)
	tween(stroke,1.1,{Transparency=1})
end

local scene -- the playing wipe: {kind,started,duration,step,beats,shake}
local offset=CFrame.identity

local function stop()
	if not scene then return end
	scene=nil
	RunService:UnbindFromRenderStep("DiveWipeUndo")
	RunService:UnbindFromRenderStep("DiveWipe")
	offset=CFrame.identity
	if inkPart then inkPart:Destroy() inkPart,inkEmitter=nil,nil end
	for _,s in sounds do fadeOut(s,.6) end
	table.clear(sounds)
	if layer then
		local old=layer
		for _,f in old:GetDescendants() do if f:IsA("Frame") then tween(f,.5,{BackgroundTransparency=1}) end end
		task.delay(.6,function() old:Destroy() end)
		layer=nil
	end
end

local function smooth(x) x=math.clamp(x,0,1) return x*x*(3-2*x) end

-- Each scene: beats fire once at a fraction p; step runs every frame; shake(p) is the camera shake strength.
local SCENES={}
SCENES.Squid=function(s)
	local drone,heart
	s.beats={
		{0,function() drone=sfx("drone",.5,.8,true) end},
		{.035,function() sfx("groan",1,.9) sfx("hit",.9) flash(Color3.new(1,1,1),.4,.5) ink(5,2) end},
		{.09,function() ink(4,3) end},
		{.68,function() armShadows() heart=sfx("heart",.8,1.7,true) end},
		{.715,function() sfx("sting",.9) end},
		{.905,function() sfx("crunch",1,.7) sfx("scream",.8) flash(Color3.fromRGB(200,0,0),.15,.7) crack() end},
		{.93,function() ink(30,10) fadeOut(heart,.4) fadeOut(drone,1.5) end},
	}
	s.shake=function(p) return math.max(1.4*(1-smooth((p-.035)/.12))*(if p>.035 then 1 else 0),1.2*smooth((p-.82)/.14)) end
end
SCENES.Angler=function(s)
	local glow={}
	s.beats={
		{0,function() sfx("heart",.6,.9,true) end},
		{.06,function()
			sfx("thud",1,.6) sfx("hit",1,.8) flash(Color3.new(),0,.8)
			for i=1,7 do -- the lure, seen through the dark: stacked faint rings make a soft glow
				glow[i]=round(frame({Parent=layer,BackgroundColor3=Color3.fromRGB(255,215,140),BackgroundTransparency=1,ZIndex=1,
					AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.62,.3),Size=UDim2.fromScale(.025*i^1.8,.025*i^1.8)}))
				Instance.new("UIAspectRatioConstraint").Parent=glow[i]
			end
		end},
		{.46,function() sfx("groan",.8,.7) flash(Color3.new(),0,.5) end},
		{.86,function() sfx("drone",.7,.7) end},
	}
	s.step=function(p,t)
		local on=smooth((p-.1)/.3)*(1-smooth((p-.86)/.1))
		local pulse=.5+.5*math.sin(t*(3+4*p))
		for i,g in glow do g.BackgroundTransparency=1-on*(if i==1 then .7 else .11)*(.6+.4*pulse) end
	end
	s.shake=function(p) return if p>.06 and p<.42 then .25+.9*(1-smooth((p-.06)/.08)) else 0 end
end
SCENES.Flood=function(s)
	local alarm,edges
	local water=frame({Parent=layer,BackgroundColor3=Color3.fromRGB(30,95,120),BackgroundTransparency=.45,ZIndex=2,
		AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),Size=UDim2.fromScale(1,0)})
	local surf=Instance.new("UIGradient")
	surf.Rotation,surf.Transparency=90,NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.04,.6),NumberSequenceKeypoint.new(1,.2)})
	surf.Parent=water
	edges=makeEdges(Color3.fromRGB(200,20,20))
	s.beats={
		{0,function() alarm=sfx("alarm",.7,1,true) end},
		{.03,function() sfx("groan",1) sfx("hit",.8) sparks(22) end},
		{.07,function() sfx("bubbles",.8) end},
		{.12,function() sfx("chain",.6,.8) sparks(16) end},
		{.2,function() fadeOut(alarm,1.2) tween(water,.8,{BackgroundTransparency=1}) edges(0,1) end},
		{.66,function() sfx("sting",.9) sfx("heart",.8,1.8) end},
		{.69,function() sfx("thud",1,.7) flash(Color3.fromRGB(160,0,0),.3,.4) end},
		{.77,function() sfx("crunch",1,.6) sfx("scream",.7) flash(Color3.new(),0,1.2) end},
	}
	s.step=function(p,t)
		if p<.2 then
			water.Size=UDim2.new(1,0,smooth(p/.2)*.85,math.sin(t*5)*6)
			edges(.28,.55+.4*(.5+.5*math.sin(t*9)))
		end
	end
	s.shake=function(p) return if p<.22 then .5+.6*(1-smooth((p-.03)/.06)) elseif p>.69 then .9*(1-smooth((p-.77)/.1)) else .1 end
end
SCENES.Pursuer=function(s)
	local nextPing=0
	s.beats={
		{0,function() sfx("drone",.6,.75,true) end},
		{.5,function() sfx("chain",.9,.7) sfx("groan",.9,.8) end},
		{.62,function() sfx("chain",.9,.6) end},
		{.8,function() sfx("scream",.7,.9) end},
		{.92,function() sfx("hit",1) flash(Color3.fromRGB(180,0,0),.2,.8) end},
	}
	s.step=function(p,t)
		if p<.9 and t>=nextPing then -- pings come faster as it closes in
			nextPing=t+math.max(.22,1.5*(1-p)^1.5)
			sfx("ping",.6,.55+.3*p)
			sonarRing()
		end
	end
	s.shake=function(p) return .15+1.1*p*p end
end
SCENES.WormDeath=function(s)
	local edges=makeEdges(Color3.fromRGB(25,4,6))
	s.beats={
		{0,function() sfx("sting",.8) sfx("crunch",.9,.8) end},
		{.3,function() sfx("crunch",1,.6) end},
		{.45,function() sfx("scream",.8) flash(Color3.fromRGB(150,0,0),.3,.5) end},
	}
	s.step=function(p,t) edges(.15+.4*smooth(p)+.04*math.sin(t*11),0) end
	s.shake=function(p) return .6+.6*p end
end

local crew={} -- names from the last wipe cue, for the card
local function play(payload)
	stop()
	local build=SCENES[payload.kind]
	if not build or type(payload.duration)~="number" then return end
	if type(payload.crew)=="table" then crew=payload.crew end
	layer=frame({Name="Layer",BackgroundTransparency=1,Size=UDim2.fromScale(1,1)})
	local lag=if type(payload.startedAt)=="number" then math.clamp(workspace:GetServerTimeNow()-payload.startedAt,0,.5) else 0
	local s={kind=payload.kind,started=os.clock()-lag,duration=payload.duration,beats={},shake=function() return 0 end}
	scene=s
	build(s)
	local cam=workspace.CurrentCamera
	-- Undo last frame's shake before DiveCinematics (Camera+7) poses the camera, so it never builds up.
	RunService:BindToRenderStep("DiveWipeUndo",Enum.RenderPriority.Camera.Value+6,function()
		cam.CFrame*=offset:Inverse()
		offset=CFrame.identity
	end)
	RunService:BindToRenderStep("DiveWipe",Enum.RenderPriority.Camera.Value+8,function()
		if scene~=s then return end
		local t=os.clock()-s.started
		local p=t/s.duration
		if p>=1.02 then stop() return end
		while s.beats[1] and p>=s.beats[1][1] do table.remove(s.beats,1)[2]() end
		if inkPart then inkPart.CFrame=cam.CFrame*CFrame.new(0,0,-6) end
		if s.step then s.step(p,t) end
		local a=if game:GetService("GuiService").ReducedMotionEnabled then 0 else s.shake(p)*.48
		if a>0 then
			offset=CFrame.Angles(math.noise(t*16,1)*a*.09,math.noise(t*16,2)*a*.09,math.noise(t*16,3)*a*.06)
			cam.CFrame*=offset
		end
	end)
end

-- CREW LOST: a glitch card over the failed Results screen, then it fades away.
local function card(r)
	stop()
	local back=frame({Name="CrewLost",BackgroundColor3=Color3.new(),BackgroundTransparency=0,Size=UDim2.fromScale(1,1),ZIndex=20})
	local list=Instance.new("UIListLayout")
	list.HorizontalAlignment,list.VerticalAlignment,list.Padding=Enum.HorizontalAlignment.Center,Enum.VerticalAlignment.Center,UDim.new(0,10)
	list.SortOrder=Enum.SortOrder.LayoutOrder
	list.Parent=back
	local function line(order,text,size,color,font)
		return label({Parent=back,LayoutOrder=order,Size=UDim2.new(1,0,0,size+6),Text=text,TextSize=size,TextColor3=color,
			Font=font or Enum.Font.Montserrat,ZIndex=21,TextTransparency=1})
	end
	local head=line(1,"// ALL SIGNALS LOST",18,Color3.fromRGB(140,190,190),Enum.Font.RobotoMono)
	head.TextTransparency,head.MaxVisibleGraphemes=0,0
	local title=line(2,"CREW LOST",64,Color3.fromRGB(235,60,50),Enum.Font.MontserratBlack)
	local ghosts={}
	for i,c in {Color3.fromRGB(255,0,60),Color3.fromRGB(0,230,255)} do
		ghosts[i]=label({Parent=title,Size=UDim2.fromScale(1,1),Text="CREW LOST",TextSize=64,TextColor3=c,Font=Enum.Font.MontserratBlack,
			ZIndex=20,TextTransparency=1})
	end
	local names={}
	for i,n in crew do if i<=4 and type(n)=="string" then table.insert(names,"<s>"..string.upper(n):gsub("[<>&]","").."</s>") end end
	if #names==0 then names={"<s>"..string.upper(player.DisplayName).."</s>"} end
	local roll=line(3,table.concat(names,"      "),20,Color3.fromRGB(230,230,230),Enum.Font.MontserratBold)
	roll.RichText=true -- names struck through
	local depth=(tostring(r.depth or 0):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
	local secs=tonumber(r.duration) or 0
	local detail=line(4,("%s m  ·  %d:%02d"):format(depth,secs//60,secs%60),18,Color3.fromRGB(200,200,200),Enum.Font.MontserratBold)
	local cause=line(5,type(r.reason)=="string" and r.reason or "",16,Color3.fromRGB(150,150,150))
	sfx("drone",.8,.7)
	sfx("hit",.7,.6)
	task.spawn(function()
		for i=1,#head.Text do head.MaxVisibleGraphemes=i task.wait(.025) end
	end)
	task.delay(.45,function()
		title.TextTransparency=0
		local t0=os.clock()
		while back.Parent and os.clock()-t0<.6 do -- glitch jitter, then settle
			for i,g in ghosts do
				g.TextTransparency=.3
				g.Position=UDim2.fromOffset(math.random(-8,8)*(i==1 and 1 or -1),math.random(-3,3))
			end
			task.wait(.04)
		end
		for _,g in ghosts do g.TextTransparency=1 end
	end)
	for i,l in {roll,detail,cause} do task.delay(.9+i*.25,function() tween(l,.4,{TextTransparency=0}) end) end
	task.delay(3.6,function()
		tween(back,.7,{BackgroundTransparency=1})
		for _,l in back:GetDescendants() do if l:IsA("TextLabel") then tween(l,.6,{TextTransparency=1}) end end
		task.delay(.8,function() back:Destroy() end)
	end)
end

feed.OnClientEvent:Connect(function(kind,payload)
	if kind=="Cinematic" and type(payload)=="table" then
		if SCENES[payload.kind] then play(payload) else stop() end
	elseif kind=="Results" and type(payload)=="table" then
		if payload.survived==false then card(payload) else stop() end
		crew={}
	elseif kind=="Lobby" then
		stop()
	end
end)
