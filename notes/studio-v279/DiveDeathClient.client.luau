-- Death scenes (server feed "Death"), crewmate deaths nearby ("CrewDeath") and the respawns label.
-- Each kind of death gets its own ~2.6 s scene, then a shared death card until the server's DEATH_TIME:
--   creature  camera whips to the killer, red hit flash, cracked visor, sting + scream, dragged into the dark
--   drown     view tilts up to the light, blur and blue fade, bubbles from the mouth, heartbeat slows, sinks
--   crush     metal groan, shaking, the view squeezes in, white flash, hard cut to silence
--   burn      orange flare, embers, shaking
--   other     pull back from the body, red heartbeat vignette
-- Card: "DIVER LOST" with a glitch, depth and cause; with a respawn left, a heartbeat restarts instead.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local SoundService=game:GetService("SoundService")
local player=Players.LocalPlayer
local feed=game.ReplicatedStorage:WaitForChild("DiveNet"):WaitForChild("Feed")

-- Roblox-licensed library sounds (APM Music, Pro Sound Effects)
local SFX={
	sting="rbxassetid://1837950656", hit="rbxassetid://1846887425", heart="rbxassetid://9043365842",
	groan="rbxassetid://9116638731", bubbles="rbxassetid://9120348233", scream="rbxassetid://9116454870",
	thud="rbxassetid://9113473249", drone="rbxassetid://9039981895",
}
local CREATURE={"predator","worm","creature","squid","shark","hollow","crawler","pursuer","swarm","shoal","angler",
	"limpet","skater","ribbon","stalker","parasite","took","bite","dragged","seized"}
local KINDS={
	{"drown",{"oxygen","air","breath","drown","suffocat"}},
	{"crush",{"pressure","hull","implod","crush","flood","breach","collapse"}},
	{"burn",{"fire","burn","smoke","heat","flame"}},
	{"creature",CREATURE},
}
local TAGS={creature="TAKEN",drown="DROWNED",crush="CRUSHED",burn="BURNED",other="KILLED IN ACTION"}

local gui=Instance.new("ScreenGui")
gui.Name="DiveDeath"
gui.IgnoreGuiInset=true
gui.ResetOnSpawn=false
gui.DisplayOrder=50
gui.Parent=player:WaitForChild("PlayerGui")

local function frame(props)
	local f=Instance.new("Frame")
	f.BorderSizePixel=0
	for k,v in props do f[k]=v end
	f.Parent=props.Parent or gui
	return f
end
local function text(parent,size,y,font,color)
	local t=Instance.new("TextLabel")
	t.BackgroundTransparency=1
	t.AnchorPoint=Vector2.new(.5,.5)
	t.Size=UDim2.new(1,-80,0,size+10)
	t.Position=UDim2.new(.5,0,.5,y)
	t.Font,t.TextSize,t.TextColor3,t.TextTransparency=font,size,color,1
	t.TextWrapped=true
	t.Parent=parent
	return t
end
local function tween(obj,t,props,style,dir)
	local tw=TweenService:Create(obj,TweenInfo.new(t,style or Enum.EasingStyle.Sine,dir or Enum.EasingDirection.Out),props)
	tw:Play()
	return tw
end

-- edge vignette (four gradients), colour set per scene
local vignette=frame({Name="Vignette",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Visible=false})
local edges={}
for _,e in {{90,UDim2.fromScale(1,.4),UDim2.fromScale(0,0)},{270,UDim2.fromScale(1,.4),UDim2.fromScale(0,.6)},
	{0,UDim2.fromScale(.35,1),UDim2.fromScale(0,0)},{180,UDim2.fromScale(.35,1),UDim2.fromScale(.65,0)}} do
	local f=frame({Parent=vignette,BackgroundColor3=Color3.fromRGB(150,0,0),Size=e[2],Position=e[3],BackgroundTransparency=1})
	local g=Instance.new("UIGradient")
	g.Rotation=e[1] -- transparency 0 sits on the screen edge
	g.Transparency=NumberSequence.new(0,1)
	g.Parent=f
	table.insert(edges,f)
end
local flash=frame({Name="Flash",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Visible=false})
local crack=frame({Name="VisorCrack",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Visible=false})
local black=frame({Name="Black",BackgroundColor3=Color3.new(),BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Visible=false})
local header=text(black,16,-78,Enum.Font.Code,Color3.fromRGB(120,170,165))
local verdict=text(black,58,-24,Enum.Font.GothamBlack,Color3.fromRGB(240,70,55))
local ghostA=text(black,58,-24,Enum.Font.GothamBlack,Color3.fromRGB(255,0,60)) -- glitch colour split
local ghostB=text(black,58,-24,Enum.Font.GothamBlack,Color3.fromRGB(0,230,255))
ghostA.ZIndex,ghostB.ZIndex,verdict.ZIndex=1,1,2
local detail=text(black,20,34,Enum.Font.GothamBold,Color3.fromRGB(225,225,225))
local cause=text(black,16,66,Enum.Font.Gotham,Color3.fromRGB(150,150,150))

-- respawns left, shown during dives while you have any
local lives=Instance.new("TextLabel")
lives.Name="Respawns"
lives.BackgroundTransparency=1
lives.AnchorPoint=Vector2.new(.5,0)
lives.Position=UDim2.new(.5,0,0,8)
lives.Size=UDim2.fromOffset(260,22)
lives.Font=Enum.Font.Code
lives.TextSize=15
lives.TextColor3=Color3.fromRGB(150,220,215)
lives.TextStrokeTransparency=.6
lives.Visible=false
lives.Parent=gui

-- crewmate toast
local toast=text(gui,20,0,Enum.Font.GothamBlack,Color3.fromRGB(240,80,60))
toast.Position=UDim2.new(.5,0,0,58)
toast.TextStrokeTransparency=.4

local playing=0
local depth=0
local lostShown=false
local function sound(id,volume,speed,parent)
	local s=Instance.new("Sound")
	s.SoundId,s.Volume,s.PlaybackSpeed=id,volume or .8,speed or 1
	s.Parent=parent or SoundService
	s:Play()
	return s
end
local function classify(reason)
	local r=string.lower(tostring(reason or ""))
	for _,k in KINDS do
		for _,word in k[2] do if string.find(r,word,1,true) then return k[1] end end
	end
	return "other"
end
-- The nearest creature model around the body, by name. nil when none is close.
local function findKiller(focus,range)
	local best,bestDistance=nil,range
	for _,m in workspace:GetDescendants() do
		if m:IsA("Model") and not Players:GetPlayerFromCharacter(m) then
			local name=string.lower(m.Name)
			for _,word in CREATURE do
				if #word>4 and string.find(name,word,1,true) then
					local ok,pivot=pcall(m.GetPivot,m)
					local d=ok and (pivot.Position-focus).Magnitude
					if d and d<bestDistance then best,bestDistance=pivot.Position,d end
					break
				end
			end
		end
	end
	return best
end
local function drawCrack()
	crack:ClearAllChildren()
	-- GUI rotation turns a frame about its middle, so each line is centred halfway along its ray.
	local screen=gui.AbsoluteSize
	local centre=Vector2.new(screen.X*(.3+math.random()*.4),screen.Y*(.3+math.random()*.35))
	local function line(from,angle,length,width,alpha)
		local dir=Vector2.new(math.cos(math.rad(angle)),math.sin(math.rad(angle)))
		local mid=from+dir*length/2
		local l=frame({Parent=crack,BackgroundColor3=Color3.fromRGB(235,245,255),BackgroundTransparency=alpha,
			AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(mid.X,mid.Y),Size=UDim2.fromOffset(length,width),Rotation=angle})
		local fade=Instance.new("UIGradient")
		fade.Transparency=NumberSequence.new(0,.95)
		fade.Parent=l
		return from+dir*length
	end
	for i=1,12 do
		local angle=i*30+math.random(-12,12)
		local length=screen.Y*(.18+math.random()*.35)
		line(centre,angle,length,i%3==0 and 3 or 2,.1)
		-- a short side branch partway along
		local fork=centre+Vector2.new(math.cos(math.rad(angle)),math.sin(math.rad(angle)))*length*(.35+math.random()*.3)
		line(fork,angle+math.random(25,50)*(i%2==0 and 1 or -1),length*.3,1,.3)
	end
	local core=frame({Parent=crack,BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=.35,
		AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(centre.X,centre.Y),Size=UDim2.fromOffset(30,30)})
	local round=Instance.new("UICorner")
	round.CornerRadius=UDim.new(1,0)
	round.Parent=core
end
local function particles(origin,colour,count,rise,material)
	for i=1,count do
		local b=Instance.new("Part")
		b.Shape=Enum.PartType.Ball
		b.Anchored,b.CanCollide,b.CanQuery,b.CanTouch,b.CastShadow=true,false,false,false,false
		b.Material=material
		b.Transparency=.35
		b.Color=colour
		b.Size=Vector3.one*(.12+math.random()*.28)
		b.Position=origin+Vector3.new(math.random()-.5,math.random()*.4,math.random()-.5)
		b.Parent=workspace.CurrentCamera
		task.delay(i*.06,function()
			tween(b,2,{Position=b.Position+Vector3.new((math.random()-.5)*2,rise+math.random()*3,(math.random()-.5)*2),Transparency=1})
			task.delay(2.1,function() b:Destroy() end)
		end)
	end
end
local function pulseEdges(id,colour,gaps)
	for _,e in edges do e.BackgroundColor3,e.BackgroundTransparency=colour,1 end
	vignette.Visible=true
	task.spawn(function()
		for _,gap in gaps do
			if playing~=id then return end
			for _,e in edges do tween(e,.1,{BackgroundTransparency=.15}) end
			task.wait(.12)
			for _,e in edges do tween(e,gap*.8,{BackgroundTransparency=.7}) end
			task.wait(gap)
		end
	end)
end
local function hitFlash(colour,from,duration)
	flash.BackgroundColor3,flash.BackgroundTransparency,flash.Visible=colour,from,true
	tween(flash,duration,{BackgroundTransparency=1})
end

local function card(id,kind,data)
	if playing~=id then return end
	black.Visible=true
	black.BackgroundTransparency=if kind=="crush" then 0 else black.BackgroundTransparency
	tween(black,.5,{BackgroundTransparency=0})
	local lost=not data.respawn
	lostShown=lost
	header.Text=if lost then "// SIGNAL LOST" else "// VITALS CRITICAL"
	header.MaxVisibleGraphemes=0
	tween(header,.2,{TextTransparency=0})
	tween(header,.5,{MaxVisibleGraphemes=#header.Text},Enum.EasingStyle.Linear)
	verdict.Text=if lost then "DIVER LOST" else "RESUSCITATING"
	verdict.TextColor3=if lost then Color3.fromRGB(240,70,55) else Color3.fromRGB(120,235,215)
	ghostA.Text,ghostB.Text=verdict.Text,verdict.Text
	local digits=tostring(depth):reverse():gsub("(%d%d%d)","%1,"):reverse()
	digits=(digits:gsub("^,",""))
	detail.Text=("%s m   ·   %s"):format(digits,TAGS[kind])
	if not lost then
		detail.Text=if data.left==-1 then "RESPAWNS  UNLIMITED" else ("%d RESPAWN%s LEFT"):format(tonumber(data.left) or 0,data.left==1 and "" or "S")
	end
	cause.Text=tostring(data.reason or "")
	task.delay(.35,function()
		if playing~=id then return end
		verdict.TextTransparency=0
		-- glitch in: jitter with a red/cyan split, then settle
		ghostA.TextTransparency,ghostB.TextTransparency=.35,.35
		for i=1,9 do
			if playing~=id then return end
			local j=math.floor((10-i)*1.3)
			verdict.Position=UDim2.new(.5,math.random(-j,j),.5,-24+math.random(-j,j)*.4)
			ghostA.Position=UDim2.new(.5,-j-2,.5,-24)
			ghostB.Position=UDim2.new(.5,j+2,.5,-24)
			task.wait(.035)
		end
		verdict.Position=UDim2.new(.5,0,.5,-24)
		tween(ghostA,.4,{TextTransparency=1})
		tween(ghostB,.4,{TextTransparency=1})
		tween(detail,.5,{TextTransparency=0})
		task.delay(.3,function() if playing==id then tween(cause,.5,{TextTransparency=0}) end end)
		if lost then
			local d=sound(SFX.drone,.55)
			task.delay(6,function() d:Destroy() end)
		else
			-- the heart starts again: two quick thumps
			local h=sound(SFX.heart,1.1,1.6)
			task.delay(1.4,function() h:Destroy() end)
		end
	end)
end

local Breath=require(script.Parent:WaitForChild("DiveLastBreath"))
local GuiService=game:GetService("GuiService")
local clearShot
local function play(data)
	if clearShot then clearShot() end
	playing+=1
	local id=playing
	local kind=classify(data.reason)
	local total=tonumber(data.time) or 4.2
	local cam=workspace.CurrentCamera
	local start=cam.CFrame
	local fov=cam.FieldOfView
	local character=player.Character
	local head=character and character:FindFirstChild("Head")
	local focus=if head then head.Position else start.Position
	local params=RaycastParams.new()
	params.FilterDescendantsInstances={character,cam}
	params.FilterType=Enum.RaycastFilterType.Exclude
	local function clear(from,offset)
		local hit=workspace:Raycast(from,offset,params)
		return if hit then from+offset.Unit*math.max(.6,(hit.Position-from).Magnitude-.8) else from+offset
	end
	local flat=Vector3.new(start.LookVector.X,0,start.LookVector.Z)
	flat=if flat.Magnitude>.01 then flat.Unit else Vector3.zAxis

	-- camera path per scene: shot(t) returns a CFrame and a field of view, shake(t) an amplitude in studs
	local shot,shake
	-- Every health death reads "lost under pressure", so a creature right beside the body wins over the crush scene.
	local killer=if kind=="creature" then findKiller(focus,140) elseif kind~="drown" then findKiller(focus,35) else nil
	if killer then kind="creature" end
	if kind=="creature" then
		local eye=clear(focus,-flat*2.2+Vector3.new(0,.8,0))
		local target=killer or (focus+flat*12)
		local close=CFrame.lookAt(eye,target)
		local dragged=CFrame.lookAt(clear(eye,Vector3.new(0,-5,0)+(eye-target).Unit*4),target)*CFrame.Angles(0,0,math.rad(28))
		shot=function(t)
			if t<.22 then return start:Lerp(close,TweenService:GetValue(t/.22,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)),fov-14*t/.22 end
			if t<1.6 then return close*CFrame.new(0,0,-(t-.22)*.9),fov-14 end
			local a=TweenService:GetValue(math.min(1,(t-1.6)/1),Enum.EasingStyle.Quad,Enum.EasingDirection.In)
			return (close*CFrame.new(0,0,-1.25)):Lerp(dragged,a),fov-14+30*a
		end
		shake=function(t) return if t<.5 then 1.1*(1-t/.5)+.12 elseif t>1.6 then .35 else .12 end
		hitFlash(Color3.fromRGB(200,0,0),.05,.45)
		drawCrack()
		crack.Visible=true
		task.delay(.7,function() for _,l in crack:GetChildren() do if l:IsA("Frame") then tween(l,.8,{BackgroundTransparency=.6}) end end end)
		sound(SFX.sting,1)
		sound(SFX.scream,.7,.92)
		pulseEdges(id,Color3.fromRGB(150,0,0),{.35,.45,.6})
	elseif kind=="drown" then
		local eye=clear(focus,Vector3.new(0,.3,0))
		shot=function(t)
			local a=TweenService:GetValue(math.min(1,t/2.6),Enum.EasingStyle.Sine,Enum.EasingDirection.Out)
			local look=CFrame.lookAt(eye,eye+flat*4+Vector3.new(0,1+5*a,0))
			return look*CFrame.new(0,-2.5*a,0)*CFrame.Angles(0,0,math.rad(math.sin(t*1.7)*6)),fov-18*a
		end
		shake=function() return .03 end
		particles(focus,Color3.fromRGB(200,240,255),22,5,Enum.Material.Glass)
		local s=sound(SFX.bubbles,.9,.85)
		local h=sound(SFX.heart,.9,1.15)
		tween(h,2.6,{PlaybackSpeed=.55,Volume=.35},Enum.EasingStyle.Linear)
		task.delay(2.7,function() s:Destroy() h:Destroy() end)
		pulseEdges(id,Color3.fromRGB(0,20,40),{.5,.7,.9,1.2})
		-- the light above fades away while bubbles stream up past the visor
		local fx=frame({Name="DrownFx",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=0})
		fx.Parent=gui
		local glow=frame({Parent=fx,BackgroundColor3=Color3.fromRGB(170,230,255),BackgroundTransparency=.25,Size=UDim2.fromScale(1,.75)})
		local fade=Instance.new("UIGradient")
		fade.Rotation=90
		fade.Transparency=NumberSequence.new(0,1)
		fade.Parent=glow
		tween(glow,2.6,{BackgroundTransparency=1,Size=UDim2.fromScale(1,.2)},Enum.EasingStyle.Quad,Enum.EasingDirection.In)
		for i=1,30 do
			local size=math.random(6,24)
			local bubble=frame({Parent=fx,BackgroundColor3=Color3.fromRGB(220,245,255),BackgroundTransparency=.85,
				AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.3+math.random()*.4,0,1.05,0),Size=UDim2.fromOffset(size,size)})
			local round=Instance.new("UICorner")
			round.CornerRadius=UDim.new(1,0)
			round.Parent=bubble
			local rim=Instance.new("UIStroke")
			rim.Color,rim.Transparency,rim.Thickness=Color3.fromRGB(235,250,255),.25,1.5
			rim.Parent=bubble
			task.delay(i*.05,function()
				tween(bubble,1+math.random()*1.2,{Position=UDim2.new(bubble.Position.X.Scale+(math.random()-.5)*.25,0,-.1,0)},Enum.EasingStyle.Quad,Enum.EasingDirection.In)
			end)
		end
		task.delay(3.2,function() fx:Destroy() end)
	elseif kind=="crush" then
		shot=function(t) return start,fov-math.min(1,t/.9)^2*38 end
		shake=function(t) return math.min(1,t/.9)*.9 end
		local g=sound(SFX.groan,1.2,.8)
		pulseEdges(id,Color3.new(),{.25,.25,.2})
		task.delay(.9,function()
			if playing~=id then return end
			hitFlash(Color3.new(1,1,1),0,.15)
			sound(SFX.hit,1.2,.7)
		end)
		task.delay(1.05,function()
			g:Destroy()
			if playing~=id then return end
			black.Visible,black.BackgroundTransparency=true,0 -- hard cut, then silence until the card
		end)
	elseif kind=="burn" then
		shot=function(t) return start*CFrame.new(0,-math.min(1,t/2)*1.5,0)*CFrame.Angles(math.rad(-10*math.min(1,t/2)),0,math.rad(12*math.min(1,t/2))),fov end
		shake=function() return .4 end
		hitFlash(Color3.fromRGB(255,140,40),.1,.6)
		particles(focus,Color3.fromRGB(255,150,50),26,4,Enum.Material.Neon)
		sound(SFX.scream,.7,.9)
		pulseEdges(id,Color3.fromRGB(200,70,0),{.4,.5,.7})
	else
		local back=clear(focus,-flat*7+Vector3.new(0,4,0))
		shot=function(t)
			local a=TweenService:GetValue(math.min(1,t/2.6),Enum.EasingStyle.Sine,Enum.EasingDirection.Out)
			return start:Lerp(CFrame.lookAt(back,focus),a),fov
		end
		shake=function(t) return if t<.3 then .5 else .05 end
		sound(SFX.thud,1)
		hitFlash(Color3.fromRGB(150,0,0),.3,.6)
		pulseEdges(id,Color3.fromRGB(150,0,0),{.55,.7,.9,1.25})
		local h=sound(SFX.heart,.9,1)
		tween(h,2.6,{PlaybackSpeed=.5,Volume=.3},Enum.EasingStyle.Linear)
		task.delay(2.7,function() h:Destroy() end)
	end
	if data.outside and kind~="drown" then particles(focus,Color3.fromRGB(200,240,255),14,5,Enum.Material.Glass) end

	-- colour grade
	local cc=Instance.new("ColorCorrectionEffect")
	cc.Name="DeathGrade"
	cc.Parent=cam
	local blur=Instance.new("BlurEffect")
	blur.Name="DeathBlur"
	blur.Size=0
	blur.Parent=cam
	local grade={
		creature={Saturation=-.35,TintColor=Color3.fromRGB(255,215,210),Contrast=.25,Brightness=.04},
		drown={Saturation=-.4,TintColor=Color3.fromRGB(170,215,240),Contrast=.1,Brightness=-.02},
		crush={Saturation=-1,TintColor=Color3.fromRGB(230,230,230),Contrast=.6,Brightness=-.1},
		burn={Saturation=.3,TintColor=Color3.fromRGB(255,175,110),Contrast=.3,Brightness=.12},
		other={Saturation=-1,TintColor=Color3.fromRGB(255,205,200),Contrast=.15,Brightness=-.08},
	}
	tween(cc,if kind=="creature" then .25 else 1.6,grade[kind])
	tween(blur,2.6,{Size=if kind=="drown" then 11 elseif kind=="creature" then 3 else 2})

	local draw,cleanup=Breath.personal(cam,kind)
	local began=os.clock()
	cam.CameraType=Enum.CameraType.Scriptable
	local bind="DiveDeathCam"..id
	RunService:BindToRenderStep(bind,Enum.RenderPriority.Camera.Value+5,function()
		if playing~=id then return end
		local t=os.clock()-began
		if t>2.6 or (kind=="crush" and t>1.06) then return end
		local cf,f=shot(t)
		local reduced=GuiService.ReducedMotionEnabled
		if reduced then cf=start:Lerp(cf,.18) f=fov end
		local a=if reduced then 0 else shake(t)*.49
		cam.CFrame=cf*CFrame.new((math.random()-.5)*a*.3,(math.random()-.5)*a*.3,0)*CFrame.Angles(0,0,math.rad((math.random()-.5)*a*4))
		cam.FieldOfView=math.clamp(f,20,110)
		draw(t)
	end)

	task.delay(if kind=="crush" then 1.9 else 2.6,function() cleanup() card(id,kind,data) end)
	local function teardown()
		if clearShot~=teardown then return end
		clearShot=nil
		RunService:UnbindFromRenderStep(bind)
		cc:Destroy()
		blur:Destroy()
		cleanup()
		cam.FieldOfView=fov
		cam.CameraType=Enum.CameraType.Custom
	end
	clearShot=teardown
	local function finish()
		if playing~=id or clearShot~=teardown then return end
		teardown()
		vignette.Visible,crack.Visible,flash.Visible=false,false,false
		cam.FieldOfView=fov
		cam.CFrame=start -- wake facing where you were looking, not where the scene ended
		cam.CameraType=Enum.CameraType.Custom
		for _,l in {header,verdict,detail,cause,ghostA,ghostB} do tween(l,.5,{TextTransparency=1}) end
		if data.respawn then hitFlash(Color3.new(1,1,1),.2,.5) end
		tween(black,.7,{BackgroundTransparency=1}).Completed:Once(function() if playing==id then black.Visible=false end end)
	end
	task.delay(total+(if data.respawn then .3 else 1.4),finish)
end

-- A crewmate went down: their scream from where they fell, a red edge flash and a name.
local function crewDeath(data)
	local at=typeof(data.at)=="Vector3" and data.at
	local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not at or not root or (root.Position-at).Magnitude>90 then return end
	local spot=Instance.new("Part")
	spot.Anchored,spot.CanCollide,spot.CanQuery,spot.CanTouch,spot.Transparency=true,false,false,false,1
	spot.Size,spot.Position=Vector3.one*.2,at
	spot.Parent=workspace.CurrentCamera
	local s=sound(SFX.scream,1,1.05,spot)
	s.RollOffMaxDistance=90
	sound(SFX.thud,.7,1,spot)
	task.delay(4,function() spot:Destroy() end)
	toast.Text=("%s IS DOWN"):format(string.upper(tostring(data.name or "CREWMATE")))
	toast.TextTransparency=0
	task.delay(2.2,function() tween(toast,.6,{TextTransparency=1}) end)
	if playing==0 or not black.Visible then
		hitFlash(Color3.fromRGB(170,0,0),.6,.5)
	end
end

feed.OnClientEvent:Connect(function(kind,payload)
	if kind=="Death" and type(payload)=="table" then
		play(payload)
	elseif kind=="CrewDeath" and type(payload)=="table" then
		crewDeath(payload)
	elseif kind=="Dive" and type(payload)=="table" then
		if type(payload.depth)=="number" then depth=math.floor(payload.depth) end
		-- Revived after "DIVER LOST" (Emergency Revive): clear the card with a white flash.
		if lostShown and payload.alive~=false and black.Visible then
			lostShown=false
			if clearShot then clearShot() end
			playing+=1
			for _,l in {header,verdict,detail,cause,ghostA,ghostB} do l.TextTransparency=1 end
			vignette.Visible,crack.Visible=false,false
			hitFlash(Color3.new(1,1,1),0,.6)
			tween(black,.4,{BackgroundTransparency=1}).Completed:Once(function() black.Visible=false end)
			local cam=workspace.CurrentCamera
			cam.CameraType=Enum.CameraType.Custom
			cam.FieldOfView=70
			for _,e in cam:GetChildren() do if e.Name=="DeathGrade" or e.Name=="DeathBlur" then e:Destroy() end end
		end
		local n=payload.lives
		lives.Visible=payload.phase~="Results" and payload.phase~="Lobby" and payload.alive~=false and not payload.intakeId and type(n)=="number" and n~=0
		lives.Text=if n==-1 then "RESPAWNS  UNLIMITED" else ("RESPAWNS  %s"):format(tostring(n))
	elseif kind=="Lobby" or kind=="Results" then
		if clearShot then
			playing+=1
			clearShot()
			black.Visible,vignette.Visible,crack.Visible,flash.Visible=false,false,false,false
			for _,label in {header,verdict,detail,cause,ghostA,ghostB} do label.TextTransparency=1 end
		end
		lives.Visible=false
		lostShown=false
	end
end)
