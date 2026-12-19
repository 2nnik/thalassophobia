local Lighting=game:GetService("Lighting")
local RunService=game:GetService("RunService")
local SoundService=game:GetService("SoundService")
local UI=require(script.Parent.DiveClientStyle)
local c=UI.c
local off=UDim2.fromOffset
local function sound(name,asset,speed,looped,bass,mid,treble)
    local soundId=if type(asset)=="number" then "rbxassetid://"..asset else "rbxasset://sounds/"..asset
    local s=UI.make("Sound",SoundService,{Name="Hydrophone"..name,SoundId=soundId,
        PlaybackSpeed=speed,Looped=looped,Volume=0})
    UI.make("EqualizerSoundEffect",s,{LowGain=bass,MidGain=mid,HighGain=treble})
    return s
end

local function grain(card)
    local texture=UI.frame(card,c.black,nil,nil,1)
    texture.Name="Instrument grain"
    texture.ClipsDescendants=true
    local rng=Random.new(177)
    for _=1,42 do
        local tint=if rng:NextNumber()<.5 then c.soft else c.black
        UI.frame(texture,tint,UDim2.fromScale(rng:NextNumber(),rng:NextNumber()),
            off(rng:NextInteger(1,2),1),rng:NextNumber(.87,.96))
    end
end

local function edgeGrain(screen)
    local rng=Random.new(137)
    for _,right in {false,true} do
        local band=UI.frame(screen,c.black,UDim2.fromScale(right and .83 or 0,0),UDim2.fromScale(.17,1),1)
        band.Name=if right then "Starboard edge grain" else "Port edge grain"
        band.ClipsDescendants=true
        local shade=UI.frame(band,c.black,nil,nil)
        UI.make("UIGradient",shade,{
            Rotation=right and 180 or 0,
            Transparency=NumberSequence.new({
                NumberSequenceKeypoint.new(0,.74),
                NumberSequenceKeypoint.new(.45,.93),
                NumberSequenceKeypoint.new(1,1),
            }),
        })
        for _=1,144 do
            local inward=rng:NextNumber()^1.5
            local tint=if rng:NextNumber()<.56 then c.soft else c.black
            local alpha=math.min(.997,rng:NextNumber(.70,.88)+inward*.27)
            UI.frame(band,tint,UDim2.fromScale(right and 1-inward or inward,rng:NextNumber()),
                off(rng:NextInteger(1,3),rng:NextInteger(1,2)),alpha)
        end
    end
end

return function(gui)
    local seaView=require(script.Parent:WaitForChild("DiveSeascape")).new()
    local frame=UI.frame(gui,c.black,nil,nil,1)
    frame.Name="DiveInstruments"
    frame.Visible=false
    -- Keep controls in safe insets and extend only the water and grain
    -- behind the top bar. Mirror visibility during the intro, CCTV and resets.
    local film=UI.make("ScreenGui",gui.Parent,{Name="DiveLens",ResetOnSpawn=false,
        ScreenInsets=Enum.ScreenInsets.None,DisplayOrder=gui.DisplayOrder-1,Enabled=false})
    local function syncLens() film.Enabled=frame.Visible and gui.Enabled end
    frame:GetPropertyChangedSignal("Visible"):Connect(syncLens)
    gui:GetPropertyChangedSignal("Enabled"):Connect(syncLens)
    gui.Destroying:Connect(function() film:Destroy() end)
    edgeGrain(film)
    -- Power and hull live on the Wet lab "Hull status monitor" (DiveClientFeedback fills it), not on the HUD.
    local top=UI.frame(frame,c.sea,off(14,9),off(252,53),.13)
    top.Name="DepthCard"
    UI.edge(top)
    grain(top)
    local depth=UI.label(top,"",29,c.white,UI.mono,off(12,3),off(153,42))
    depth.RichText=true
    local phase=UI.label(top,"DESCENT",13,c.green,UI.mono,UDim2.new(1,-89,0,12),off(77,23),Enum.TextXAlignment.Right)
    local trenchTrack=UI.frame(top,c.line,UDim2.new(0,12,1,-8),UDim2.new(1,-24,0,2),.24)
    local trenchDepth=UI.frame(trenchTrack,c.green,nil,UDim2.fromScale(0,1))
    local panel=UI.frame(frame,c.sea,nil,nil,.15)
    UI.edge(panel)
    grain(panel)
    local rail=UI.frame(panel,c.orange,nil,UDim2.new(0,3,1,0))
    local signal=UI.label(panel,"",11,c.orange,UI.mono,off(12,4),UDim2.new(1,-24,0,18))
    local message=UI.label(panel,"",15,c.white,UI.bold,off(12,21),UDim2.new(1,-24,1,-25))
    message.TextWrapped=true
    message.TextTruncate=Enum.TextTruncate.None
    local strip=UI.frame(frame,c.sea,nil,off(174,44),.28)
    strip.Name="SystemsCard"
    UI.edge(strip)
    grain(strip)
    local engine=UI.label(strip,"",12,c.white,UI.mono,off(8,3),off(158,19))
    local flood=UI.label(strip,"",12,c.soft,UI.mono,off(8,21),off(158,19))
    local stripScale=UI.make("UIScale",strip,{Scale=1})
    local status=UI.label(frame,"",14,c.orange,UI.bold,nil,nil,Enum.TextXAlignment.Center)
    status.BackgroundColor3=c.sea
    status.BackgroundTransparency=.12
    status.TextWrapped=true
    local toast=UI.label(gui,"",15,c.white,UI.bold,nil,nil,Enum.TextXAlignment.Center)
    toast.Name="TerminalNotice"
    toast.ZIndex=10
    toast.AnchorPoint=Vector2.new(.5,1)
    toast.Position=UDim2.new(.5,0,1,-16)
    toast.Size=UDim2.new(.8,0,0,42)
    UI.make("UISizeConstraint",toast,{MaxSize=Vector2.new(530,55)})
    toast.BackgroundColor3=c.raised
    toast.BackgroundTransparency=.02
    toast.TextWrapped=true
    toast.Visible=false
    local stamp=0
    local function clearNotice()
        stamp+=1
        toast.Visible=false
    end
    local function notify(text)
        if type(text)~="string" or text=="" then return end
        stamp+=1
        local current=stamp
        toast.Visible=true
        toast.Text=text
        task.delay(3,function()
            if stamp==current then toast.Visible=false end
        end)
    end
    local noise=sound("Drive","action_falling.ogg",.37,true,6,-13,-35)
    UI.make("FlangeSoundEffect",noise,{Depth=.5,Mix=.55,Rate=.8})
    local pressure=sound("PressureBed","action_falling.ogg",.71,true,8,2,-17)
    UI.make("FlangeSoundEffect",pressure,{Depth=.6,Mix=.35,Rate=.22})
    local sea=sound("Current","action_swim.mp3",.45,true,2,-14,-31)
    local ping=sound("Sonar","volume_slider.ogg",1.19,false,2,-5,-13)
    UI.make("EchoSoundEffect",ping,{Delay=.23,Feedback=.32,DryLevel=-2,WetLevel=-11})
    local impact=sound("Strain","impact_explosion_03.mp3",.52,false,5,-15,-40)
    local groan=sound("Hull","action_jump_land.mp3",.5,false,4,-12,-32)
    UI.make("ReverbSoundEffect",groan,{DecayTime=2,DryLevel=-4,WetLevel=-10})
    local cable=sound("TetherCreak","action_footsteps_plastic.mp3",.38,false,-7,1,-15)
    UI.make("EchoSoundEffect",cable,{Delay=.17,Feedback=.3,DryLevel=-5,WetLevel=-12})
    local bulkhead=sound("PressureFlex",9116831290,.66,false,4,-7,-20)
    UI.make("ReverbSoundEffect",bulkhead,{DecayTime=2.6,DryLevel=-3,WetLevel=-9})
    local driveShift=sound("DriveShift","action_get_up.mp3",.55,false,7,-2,-12)
    local distant=sound("DeepRumble","impact_water.mp3",.45,false,5,-11,-32)
    local scrape=sound("MetalScrape","impact_explosion_03.mp3",.59,false,0,-12,-23)
    local leak=sound("WaterIngress","action_swim.mp3",.78,true,0,-7,-14)
    local splash=sound("BreachSplash","impact_water.mp3",.83,false,2,-6,-17)
    local bell=sound("StationBell","volume_slider.ogg",.66,false,0,-4,-13)
    local recoveryAlarm=sound("RecoveryAlarm","volume_slider.ogg",.76,false,0,-2,-8)
    UI.make("EchoSoundEffect",recoveryAlarm,{Delay=.28,Feedback=.58,DryLevel=0,WetLevel=-5})
    UI.make("ReverbSoundEffect",distant,{DecayTime=3,DryLevel=-8,WetLevel=-12})
    UI.make("EchoSoundEffect",scrape,{Delay=.23,Feedback=.29,DryLevel=-7,WetLevel=-15})
    local tensionSource=UI.make("Part",workspace,{Name="LocalPressureSource",Anchored=true,CanCollide=false,
        CanQuery=false,CanTouch=false,CastShadow=false,Transparency=1,Size=Vector3.one})
    for _,s in {cable,bulkhead,distant,scrape} do
        s.Parent=tensionSource
        s.RollOffMinDistance,s.RollOffMaxDistance=6,29
    end
    local angler=sound("AnglerGroan",9113980319,.77,false,3,-1,-17)
    UI.make("FlangeSoundEffect",angler,{Depth=.23,Mix=.19,Rate=.28})
    UI.make("ReverbSoundEffect",angler,{DecayTime=3.6,DryLevel=-1,WetLevel=-8})
    local anglerSource=UI.make("Part",workspace,{Name="LocalAnglerHydrophone",Anchored=true,CanCollide=false,
        CanTouch=false,CanQuery=false,CastShadow=false,Transparency=1,Size=Vector3.one})
    local anglerEcho=sound("AnglerBearing",9113980319,.69,false,2,-2,-17)
    anglerEcho.RollOffMinDistance,anglerEcho.RollOffMaxDistance=8,28
    anglerEcho.Parent=anglerSource
    UI.make("EchoSoundEffect",anglerEcho,{Delay=.38,Feedback=.25,DryLevel=-5,WetLevel=-10})
    local wormScrape=sound("WormOutside","action_footsteps_plastic.mp3",1.35,false,-5,1,-8)
    local wormAlarm=sound("WormWindowAlarm","volume_slider.ogg",.95,false,-2,0,-7)
    local wormIngress=sound("WormIngress","impact_water.mp3",.84,false,0,-1,-13)
    UI.make("EchoSoundEffect",wormScrape,{Delay=.15,Feedback=.48,DryLevel=0,WetLevel=-6})
    UI.make("EchoSoundEffect",wormAlarm,{Delay=.25,Feedback=.57,DryLevel=0,WetLevel=-5})
    local shellScrape=sound("BarnacleHullScrape","action_footsteps_plastic.mp3",.48,false,-9,5,-5)
    UI.make("DistortionSoundEffect",shellScrape,{Level=.32})
    UI.make("EchoSoundEffect",shellScrape,{Delay=.13,Feedback=.6,DryLevel=0,WetLevel=-6})
    local shellCreak=sound("BarnacleShellCrack",9116831290,.91,false,-7,3,-11)
    local nextFoulingCue=0
    local hull=workspace:WaitForChild("Thalassa"):WaitForChild("HullMotion")
    local contactAudioOffsets={Vector3.new(0,0,-20),Vector3.new(16,0,0),Vector3.new(0,0,20),Vector3.new(-16,0,0)}
    local squidCall=sound("SquidPressureCall",9120494621,.65,false,5,-1,-11)
    local shoalCall=sound("ShoalRush",9125558763,1.13,false,-3,3,-6)
    local pursuerCall=sound("PursuerPulse","impact_explosion_03.mp3",.36,false,6,-15,-28)
    local calls={
        {field="squid",bearing="squidSide",audio=squidCall,pitch=.65,volume=.56},
        {field="shoal",bearing="shoalSide",audio=shoalCall,pitch=1.13,volume=.43},
        {field="pursuer",audio=pursuerCall,pitch=.36,volume=.27},
    }
    for _,call in calls do
        if call.bearing then
            call.source=UI.make("Attachment",hull,{Name=call.audio.Name.."Bearing"})
            call.audio.RollOffMinDistance,call.audio.RollOffMaxDistance=16,85
            call.audio.Parent=call.source
        end
    end
    UI.make("EchoSoundEffect",squidCall,{Delay=.18,Feedback=.34,DryLevel=-1,WetLevel=-12})
    UI.make("ReverbSoundEffect",pursuerCall,{DecayTime=3.4,DryLevel=-4,WetLevel=-13})
    local beds={noise,pressure,sea,leak}
    local gains={}
    local function loop(s,volume)
        gains[s]=volume
        if volume>0 and not s.IsPlaying then
            s.Volume=0
            s:Play()
        end
    end
    local function play(s,volume,pitch)
        if pitch then s.PlaybackSpeed=pitch end
        s.Volume=volume
        s:Play()
    end
    local grade=UI.make("ColorCorrectionEffect",Lighting,{Name="DiveLocalGrade",Enabled=false})
    local blur=UI.make("DepthOfFieldEffect",Lighting,{Name="DiveTetherHaze",Enabled=false,FocusDistance=5,
        InFocusRadius=46,NearIntensity=0,FarIntensity=.24})
    local haze=UI.frame(film,Color3.new(1,1,1),nil,nil,.78)
    -- A softly graduated scattering layer has no physical back wall to swim into.
    local scatter=UI.make("UIGradient",haze,{Rotation=90,
        Transparency=NumberSequence.new(0,.68)})
    haze.ZIndex=0
    haze.Visible=false
    local previous
    local baselineBrightness,pressureDip=0,nil
    local shownDepth,targetDepth,renderedDepth=0,0,nil
    local maxDepth=10000
    local nextAnglerCue=0
    local nextContact=0
    local nextGroan=0
    local nextScare=nil
    local nextTension=0
    local nextWormCue=0
    local previousLeaks=0
    local rng=Random.new()
    local nextCall=0
    local bearings={"FORE","STARBOARD","AFT","PORT"}
    local function placeTensionSource(outside)
        local camera=workspace.CurrentCamera
        if not camera then return end
        local angle=rng:NextNumber(math.pi*.36,math.pi*1.64)
        local distance=if outside then rng:NextNumber(12,18) else rng:NextNumber(7,11)
        local cf=camera.CFrame
        tensionSource.Position=cf.Position+(cf.RightVector*math.sin(angle)+cf.LookVector*math.cos(angle))*distance
            +Vector3.new(0,if outside then -3 else 2,0)
    end
    local function aimAnglerAudio()
        local camera=workspace.CurrentCamera
        local world=workspace:FindFirstChild("Thalassa")
        local contacts=world and world:FindFirstChild("Contacts")
        local fish=contacts and contacts:FindFirstChild("Leviathan")
        if not camera or not fish then return end
        local origin=camera.CFrame.Position
        local offset=fish:GetPivot().Position-origin
        if offset.Magnitude>.01 then anglerSource.Position=origin+offset.Unit*7.5 end
    end
    local function resize()
        local w=frame.AbsoluteSize.X
        local compact=w<670
        if compact then
            local topWidth=math.clamp(math.floor(w*.55),160,252)
            local stripWidth=math.clamp(w-topWidth-20,112,197)
            top.Position=off(7,4)
            top.Size=off(topWidth,53)
            depth.TextSize=if topWidth<200 then 22 else 26
            depth.Size=off(topWidth-72,42)
            phase.TextSize=if topWidth<200 then 10 else 12
            phase.Position=UDim2.new(1,-67,0,12)
            phase.Size=off(57,23)
            panel.Position=off(7,60)
            panel.Size=off(math.min(math.max(w-14,180),335),70)
            strip.AnchorPoint=Vector2.new(1,0)
            strip.Position=UDim2.new(1,-7,0,4)
            stripScale.Scale=if stripWidth<145 then .83 else .95
            strip.Size=off(stripWidth/stripScale.Scale,42/stripScale.Scale)
            engine.Size=UDim2.new(1,-14,0,19)
            flood.Size=UDim2.new(1,-14,0,19)
            engine.TextSize=11
            flood.TextSize=11
        else
            top.Position=off(14,9)
            top.Size=off(252,53)
            depth.TextSize=29
            depth.Size=off(153,42)
            phase.TextSize=13
            phase.Position=UDim2.new(1,-89,0,12)
            phase.Size=off(77,23)
            panel.AnchorPoint=Vector2.new(0,0)
            panel.Position=UDim2.new(1,-335,0,9)
            panel.Size=off(320,66)
            strip.AnchorPoint=Vector2.new(0,1)
            stripScale.Scale=1
            strip.Position=UDim2.new(0,14,1,-16)
            strip.Size=off(174,44)
            engine.Size=off(158,19)
            flood.Size=off(158,19)
            engine.TextSize=12
            flood.TextSize=12
        end
        status.AnchorPoint=Vector2.new(.5,0)
        status.Position=UDim2.new(.5,0,0,compact and 136 or 12)
        status.Size=off(math.min(300,math.max(145,w-590)),48)
    end
    frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()
    RunService.RenderStepped:Connect(function(dt)
        for _,s in beds do
            if s.IsPlaying then
                local target=gains[s] or 0
                s.Volume+=(target-s.Volume)*(1-math.exp(-dt*(if target<s.Volume then 5.5 else 2.8)))
                if target==0 and s.Volume<.004 then s:Stop() end
            end
        end
        if grade.Enabled then
            local dip=0
            if pressureDip then
                local progress=(os.clock()-pressureDip)/2.1
                if progress>=1 then pressureDip=nil else dip=math.sin(math.pi*progress)^2*.031 end
            end
            grade.Brightness=baselineBrightness-dip
        end
        seaView.step(dt)
        if not frame.Visible then return end
        shownDepth+=(targetDepth-shownDepth)*(1-math.exp(-dt*9))
        local value=math.floor(shownDepth+.5)
        if value~=renderedDepth then
            renderedDepth=value
            local reading=if value<1000 then string.format("%03d",value)
                else string.format("%d,%03d",math.floor(value/1000),value%1000)
            depth.Text=reading..' <font size="13">M</font>'
        end
        trenchDepth.Size=UDim2.fromScale(math.clamp(shownDepth/maxDepth,0,1),1)
    end)
    local function reset()
        seaView.reset()
        previous=nil
        shownDepth,targetDepth,renderedDepth=0,0,nil
        table.clear(gains)
        nextScare,nextTension=nil,0
        pressureDip=nil
        nextCall,nextContact,nextGroan,previousLeaks,nextAnglerCue,nextWormCue=0,0,0,0,0,0
        nextFoulingCue=0
        clearNotice()
        for _,call in calls do call.due=nil call.audio:Stop() end
        frame.Visible=false
        grade.Enabled=false
        blur.Enabled=false
        haze.Visible=false
        for _,s in {noise,pressure,sea,ping,impact,groan,cable,bulkhead,driveShift,distant,scrape,leak,splash,bell,
            recoveryAlarm,angler,anglerEcho,wormScrape,wormAlarm,wormIngress,shellScrape,shellCreak} do s:Stop() end
    end
    local function update(s)
        seaView.update(s)
        frame.Visible=not (s.cameraView or s.searchlightView)
        local at=math.max(0,math.floor((s.depth or 0)+.5))
        targetDepth,maxDepth=at,math.max(1,s.maxDepth or 10000)
        if not previous or math.abs(shownDepth-at)>90 then shownDepth=at end
        phase.Text=string.upper(s.phase=="Bottom" and "SEAFLOOR" or s.phase)
        phase.TextColor3=if s.phase=="Ascent" then c.orange else c.green
        trenchDepth.BackgroundColor3=phase.TextColor3
        engine.Text=s.engine and "ENGINE   RUNNING" or (s.coast or 0)>.2 and "ENGINE   COASTING" or "ENGINE   SILENT"
        flood.Text="LIGHT    "..(s.light and (bearings[s.aim] or "FORE") or "OFF")
        local outside=s.outside
        strip.Visible=s.alive~=false and not outside and (not s.engine or s.light==true or s.systemsOffline==true)
        local tutorial=s.difficulty=="Easy"
        local insideWarning=tutorial and s.warning
        local fouling=(s.swarm or 0)>0 and s.alive~=false
        local guidedFouling=fouling and (tutorial or s.difficulty=="Normal") and not outside
        local locations={}
        if fouling then
            for i,name in {"STARBOARD","KEEL","PORT","STERN"} do
                local cuts=s.cleanSites and s.cleanSites[i]
                if cuts and cuts>=0 and cuts<3 then table.insert(locations,name) end
            end
        end
        local exteriorFouling=outside and #locations>0
        local sonar=s.sonar
        local hint=""
        if s.alive==false then hint=tutorial and "Your crew is still on the dive." or ""
        elseif s.phase=="Surface" then hint="Take the airlock to the surface deck."
        elseif exteriorFouling then hint=table.concat(locations," / ")
        elseif outside then hint=""
        elseif guidedFouling then hint="Growth at "..table.concat(locations," / ")..". Use the hull cutter."
        elseif sonar and sonar~="" then hint=sonar
        elseif insideWarning and insideWarning~="" then hint=insideWarning
        elseif tutorial and s.phase=="Bottom" then hint="Take the airlock and follow the salvage beacon."
        end
        panel.Visible=hint~=""
        signal.Text=if guidedFouling or exteriorFouling then "HULL FOULING" elseif outside then "TETHER LINK" elseif sonar and sonar~="" then "SONAR RETURN" else "CAGE TELEMETRY"
        message.Text=hint
        local alert=guidedFouling or exteriorFouling or (insideWarning and insideWarning~="")
        signal.TextColor3=alert and c.orange or c.green
        rail.BackgroundColor3=signal.TextColor3
        if s.alive==false then status.Text=if s.respawning then "RESPAWNING" else "DIVER LOST"
        elseif outside then status.Text="OXYGEN   "..math.max(0,math.ceil(s.oxygen or 0)).." s"
        elseif s.systemsOffline then status.Text="CAMERAS / SONAR OFFLINE\nPLANKS   "..tostring(s.planks or 0).." / 3"
        elseif s.extinguisherEquipped then status.Text="FOAM EQUIPPED   "
            ..tostring(s.charges or 0).." / "..tostring(s.capacity or 3)
        elseif (s.planks or 0)>0 then status.Text="PLANKS   "..tostring(s.planks).." / 3"
        else status.Text="" end
        status.Visible=status.Text~=""
        grade.Enabled=true
        local darkness=math.sqrt(math.clamp(at/math.max(1,s.maxDepth or 10000),0,1))
        baselineBrightness=if outside then -.012-.035*darkness else .003
        if outside or s.jellyBloom or s.systemsOffline or s.cameraView or s.searchlightView then pressureDip=nil end
        grade.Contrast=outside and .052 or .018
        grade.Saturation=outside and -.19 or -.055
        grade.TintColor=outside and Color3.fromRGB(207,235,235):Lerp(Color3.fromRGB(160,200,215),darkness)
            or Color3.fromRGB(236,248,247)
        blur.Enabled=outside==true
        haze.Visible=outside==true
        if outside then
            local sky=Color3.fromRGB(44,162,194):Lerp(Color3.fromRGB(14,34,57),darkness)
            if s.jellyBloom then sky=Color3.fromRGB(75,87,144) end
            scatter.Color=ColorSequence.new(sky,Color3.fromRGB(3,14,25))
            haze.BackgroundTransparency=if s.jellyBloom then .88 else .73+.09*darkness
        end
        local now=os.clock()
        if not fouling then
            nextFoulingCue=0
        else
            local newPatch=false
            for i,cuts in s.cleanSites or {} do
                local old=previous and previous.cleanSites and previous.cleanSites[i]
                if cuts==0 and old~=0 then newPatch=true break end
            end
            if newPatch or now>=nextFoulingCue then
                play(shellScrape,outside and .61 or .78,rng:NextNumber(.43,.54))
                if newPatch then play(shellCreak,outside and .33 or .49) end
                nextFoulingCue=now+rng:NextNumber(7,10)
            end
        end
        local proximity=s.shark or 0
        local before=previous and previous.shark or 0
        local anglerPresent=s.alive~=false and proximity>0
        local ambience=if anglerPresent then .38 elseif s.knockbackSonar or s.jellyBloom then .53 else 1
        loop(noise,s.alive~=false and s.engine and (outside and .25 or .51)*ambience or 0)
        loop(pressure,s.alive~=false and (.20+.35*darkness)*ambience or 0)
        loop(sea,outside and .20*ambience or 0)
        if anglerPresent then
            aimAnglerAudio()
            local gettingClose=before<.43 and proximity>=.43
            if before==0 or gettingClose or now>=nextAnglerCue then
                local gain=(.59+.23*proximity)*(outside and .88 or 1)
                play(angler,gain,.8-.09*proximity)
                play(anglerEcho,gain*.30,.72-.05*proximity)
                nextAnglerCue=now+(proximity>=.43 and 5.7 or 7.2)
                nextScare=now+8
            end
        else
            nextAnglerCue=0
        end
        local leaks=0
        for _,crack in s.cracks or {} do if crack then leaks+=1 end end
        for _,severity in s.breaches or {} do leaks+=severity*2 end
        local inside=not outside and s.alive~=false
        loop(leak,inside and math.min(.44,leaks*.08) or 0)
        if inside and leaks>previousLeaks then play(splash,.44) end
        if inside and previous and s.engine~=previous.engine then
            play(driveShift,.38,s.engine and .72 or .51)
        end
        previousLeaks=leaks
        if previous and previous.phase~=s.phase and (s.phase=="Bottom" or s.phase=="Ascent") then
            play(bell,.22,s.phase=="Bottom" and .66 or 1)
            if tutorial and s.phase=="Ascent" then notify("Artifact aboard. Keep the cage rising.") end
        end
        if s.alive~=false and s.phase=="Bottom" and (s.pursuer or 0)>0 then
            local last=previous and previous.pursuer or 0
            if last==0 or (last<.68 and s.pursuer>=.68) then
                play(recoveryAlarm,.33,last==0 and .76 or 1.02)
            end
        end
        for _,call in calls do
            local intensity=s[call.field] or 0
            local before=previous and previous[call.field] or 0
            local approach=intensity>0 and before<=0
            if call.source and intensity>0 then call.source.Position=contactAudioOffsets[s[call.bearing]] or contactAudioOffsets[1] end
            if intensity<=0 or s.alive==false then
                if call.due then call.audio:Stop() end
                call.due=nil
            elseif approach then
                play(call.audio,call.volume*(anglerPresent and .72 or 1.25)*(outside and .85 or 1),call.pitch)
                call.due=now+rng:NextNumber(11,24)
                nextCall=now+4
            elseif not call.due then
                call.due=now+rng:NextNumber(2.5,6.5)
            elseif now>=call.due and now>=nextCall and not anglerPresent then
                local strength=(.78+math.min(intensity,1)*.35)*(outside and .8 or 1)
                play(call.audio,call.volume*strength,call.pitch*rng:NextNumber(.93,1.07))
                call.due=now+rng:NextNumber(11,24)
                nextCall=now+4
                nextScare=math.max(nextScare or now,now+4)
            end
        end
        local crawlerActive=s.alive~=false and (s.crawler or 0)>0
        if crawlerActive then
            local wasOutside=previous and (previous.crawler or 0)>0 and not previous.boarded
            if s.boarded and not (previous and previous.boarded) then
                play(wormIngress,outside and .40 or .56)
                nextScare=now+6
            elseif not s.boarded then
                local urgent=s.crawlerEntryWarning and s.cracks and s.cracks[s.crawlerSection]
                local wasUrgent=previous and previous.crawlerEntryWarning
                if urgent and not wasUrgent then
                    play(wormAlarm,outside and .42 or .60)
                    nextWormCue=now+1.9
                    nextScare=now+5
                elseif not wasOutside or now>=nextWormCue then
                    play(wormScrape,outside and .43 or .58,urgent and 1.6 or 1.35)
                    nextWormCue=now+(urgent and 1.55 or 3.6)
                    nextScare=now+4
                end
            end
        end
        local taut=outside and (s.tetherRange or 0)>0 and (s.tetherUsed or 0)>s.tetherRange-2
        local wasTaut=previous and previous.outside and (previous.tetherRange or 0)>0
            and (previous.tetherUsed or 0)>previous.tetherRange-2
        if taut and not wasTaut and now>=nextTension then
            placeTensionSource(true)
            play(cable,.35,.52)
            nextTension=now+4
        end
        local quiet=s.alive~=false and at>850 and not anglerPresent and not s.jellyBloom
            and (s.squid or 0)<=0 and (s.shoal or 0)<=0 and (s.crawler or 0)<=0
            and not s.knockbackSonar and not s.sonarOn and not s.cameraView and not s.searchlightView
        if not quiet then
            nextScare=nil
        elseif not nextScare then
            nextScare=now+rng:NextNumber(13,26)
        elseif now>=nextScare then
            placeTensionSource(outside)
            if outside then
                play(distant,.34,rng:NextNumber(.4,.56))
            else
                -- Real contact bearings remain trustworthy. Freestanding scares use the hull.
                local roll=rng:NextNumber()
                if roll<.34 then play(distant,.22,rng:NextNumber(.40,.57))
                elseif roll<.81 then
                    play(bulkhead,.44,rng:NextNumber(.56,.72))
                    if at>2300 and not s.systemsOffline then pressureDip=now end
                else play(scrape,.21,rng:NextNumber(.48,.67)) end
            end
            nextScare=now+rng:NextNumber(17,35)
        end
        if previous and (s.hull or 100)<(previous.hull or 100)-4 then play(impact,.55) end
        local otherThreat=math.max(s.squid or 0,s.crawler or 0,s.pursuer or 0)
        if otherThreat>0 and now>nextContact and not outside and not anglerPresent then
            play(ping,.29,.8+otherThreat*.38)
            nextContact=now+math.max(2,7-4*otherThreat)
        end
        if now>nextGroan and at>100 and not outside and s.engine then
            if not anglerPresent then play(groan,.27,.43+math.random()*.13) end
            nextGroan=now+math.random(13,26)
        end
        local activation=s.kitEvent
        if activation and not (previous and previous.kitEvent and previous.kitEvent.at==activation.at) then
            notify(activation.text)
        end
        previous=s
    end
    return {update=update,reset=reset,notify=notify,clearNotice=clearNotice}
end
