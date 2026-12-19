local Players=game:GetService("Players")
local GuiService=game:GetService("GuiService")
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local UI=require(script.Parent.DiveClientStyle)
local Passage=require(script.Parent:WaitForChild("DivePassage"))
local Manual=require(script.Parent.DiveFieldManual)
local c=UI.c
local off=UDim2.fromOffset
local scale=UDim2.fromScale
local color=Color3.fromRGB
local function gradient(parent,colors,rotation,alpha)
    return UI.make("UIGradient",parent,{Color=ColorSequence.new(colors),Rotation=rotation or 0,
        Transparency=alpha or NumberSequence.new(0)})
end

-- A separate, client-only title scene keeps the lobby independent of the dive camera and lighting.
local function titleScene(parent)
    gradient(parent,{
        ColorSequenceKeypoint.new(0,color(72,137,140)),
        ColorSequenceKeypoint.new(.32,color(20,79,89)),
        ColorSequenceKeypoint.new(.72,color(5,37,52)),
        ColorSequenceKeypoint.new(1,color(2,12,23)),
    },86)
    local viewport=UI.make("ViewportFrame",parent,{
        Name="UnderwaterScene",BackgroundTransparency=1,Size=scale(1,1),
        Ambient=color(75,103,111),LightColor=color(232,232,203),LightDirection=Vector3.new(-.6,-1,-.4),
        ImageColor3=color(223,236,231),
    })
    local world=UI.make("WorldModel",viewport)
    local camera=UI.make("Camera",viewport,{FieldOfView=43})
    viewport.CurrentCamera=camera
    local function solid(where,class,name,size,pose,shade,shape)
        local p=UI.make(class,where,{Name=name,Anchored=true,CanCollide=false,
            Size=size,CFrame=pose,Color=shade,CastShadow=false})
        if shape then p.Shape=shape end
        return p
    end
    local function oval(where,name,size,pose,shade)
        return solid(where,"Part",name,size,pose,shade,Enum.PartType.Ball)
    end
    local function bar(where,name,a,b,width,shade)
        return solid(where,"Part",name,Vector3.new(width,width,(a-b).Magnitude),
            CFrame.lookAt((a+b)*.5,b),shade)
    end
    local function v(x,y,z) return Vector3.new(x,y,z) end
    local rng=Random.new(180)
    for i=1,32 do
        local x=rng:NextNumber(-59,55)
        local z=rng:NextNumber(-55,40)
        local h=rng:NextNumber(1,4)+(math.abs(x)>28 and rng:NextNumber(2,11) or 0)
        local rock=solid(world,"WedgePart","Basalt",v(rng:NextNumber(5,18),h,rng:NextNumber(6,21)),
            CFrame.new(x,-8+h/3,z)*CFrame.Angles(rng:NextNumber(-.3,.3),rng:NextNumber(0,6),0),
            color(12+i%4*6,25+i%5*5,35+i%6*4))
        rock.Transparency=math.clamp((-z-8)/62,.06,.65)
    end
    local vessel=UI.make("Model",world,{Name="Kestrel survey bell"})
    local steel,rim,light=color(77,113,110),color(20,46,51),color(128,247,212)
    oval(vessel,"Pressure hull",v(7.4,6.4,18),CFrame.new(),steel)
    local ochre=color(217,124,56)
    oval(vessel,"Rescue orange crown",v(6.95,3.15,15.25),CFrame.new(0,1.62,.4),ochre)
    local collar=solid(vessel,"Part","Hatch coaming",v(.58,3.1,3.1),CFrame.new(0,3.28,.75)*CFrame.Angles(0,0,math.pi/2),rim,Enum.PartType.Cylinder)
    solid(vessel,"Part","Rescue hatch",v(.15,2.7,2.7),collar.CFrame*CFrame.new(.35,0,0),ochre,Enum.PartType.Cylinder)
    for _,x in {-1,1} do
        bar(vessel,"Lifting eye",v(.92*x,3.25,2.7),v(.92*x,3.95,2.7),.19,rim)
    end
    bar(vessel,"Lift crossbar",v(-.92,3.95,2.7),v(.92,3.95,2.7),.19,rim)
    for _,s in {-1,1} do
        for i=0,3 do
            local z=-3.5+i*2
            local x=s*3.57*math.sqrt(1-(z/9)^2)
            local pose=CFrame.new(x,.62,z)
            oval(vessel,"Porthole collar",v(.44,1.3,1.4),pose,rim)
            oval(vessel,"Lamp-lit porthole",v(.16,.92,1.03),pose*CFrame.new(.23*s,0,0),color(246,192,108))
        end
    end
    oval(vessel,"Forward window",v(6.25,5.2,4.5),CFrame.new(0,.18,-7.25),color(16,44,58))
    oval(vessel,"Window reflection",v(4.3,.28,2),CFrame.new(-.15,1.58,-8.5)*CFrame.Angles(.3,0,.14),color(117,204,201))
    for i=-2,2 do
        local z=i*2.45
        local radius=math.sqrt(1-(z/9)^2)
        for j=0,15 do
            local a,b=j*math.pi/8,(j+1)*math.pi/8
            bar(vessel,"Hull hoop",v(3.82*radius*math.cos(a),3.27*radius*math.sin(a),z),
                v(3.82*radius*math.cos(b),3.27*radius*math.sin(b),z),.23,rim)
        end
    end
    for _,s in ipairs({-1,1}) do
        oval(vessel,"Ballast tank",v(2.1,1.9,13),CFrame.new(3.8*s,-1.65,1),color(43,75,76))
        solid(vessel,"Part","Landing skid",v(.92,.43,12),CFrame.new(3.4*s,-3.85,0),rim)
        for _,z in ipairs({-3.65,3.65}) do
            bar(vessel,"Skid truss",v(2.4*s,-2.2,z),v(3.4*s,-3.85,z+.65),.31,rim)
        end
        oval(vessel,"Floodlight shroud",v(1.35,1.35,2.1),CFrame.new(2.7*s,-.78,-6.2),rim)
        oval(vessel,"Floodlight",v(.96,.96,.37),CFrame.new(2.7*s,-.78,-7.23),light)
        for i=-1,1 do
            oval(vessel,"Navigation lamp",v(.18,.18,.71),CFrame.new(3.66*s,.55,i*.85+1.25),light)
        end
    end
    local origin=CFrame.new(0,.7,-4)*CFrame.Angles(0,-1.25,-.10)
    vessel:PivotTo(origin)
    -- A disused mooring recedes behind the vessel. Its broken chain gives the bell a scale reference.
    local footing=v(13,-7,-25)
    for level=0,3 do
        local a=footing+v(level*.86,level*4,0)
        local b=a+v(.86,4,0)
        for _,side in {-1,1} do
            bar(world,"Mooring upright",a+v(2*side,0,0),b+v(2*side,0,0),.45,color(49,75,74))
            bar(world,"Mooring lattice",a+v(2*side,0,0),b-v(2*side,0,0),.18,color(41,68,69))
        end
    end
    local boom=footing+v(3.44,16,0)
    bar(world,"Cantilever",boom-v(6,0,0),boom+v(2,0,0),.58,rim)
    for i=1,10 do
        local p=boom+v(-5.4+(i/10)^2*.7,-i*.56,0)
        oval(world,"Chain link",v(if i%2==0 then .17 else .32,.7,.19),CFrame.new(p),rim)
    end
    local shoal=UI.make("Model",world,{Name="Lanternfish shoal"})
    for i=1,13 do
        local p=v(rng:NextNumber(-7,7),rng:NextNumber(-1.1,1.1),rng:NextNumber(-2,2))
        oval(shoal,"Lanternfish",v(.8,.21,.22),CFrame.new(p),color(65,115,124))
        solid(shoal,"WedgePart","Caudal fin",v(.12,.32,.32),CFrame.new(p-v(.42,0,0))*CFrame.Angles(0,math.pi/2,0),rim)
    end
    local dust=UI.frame(parent,Color3.new(),nil,nil,1)
    local particles={}
    for _=1,39 do
        local x,y=rng:NextNumber(),rng:NextNumber()
        local d=UI.frame(dust,color(156,213,206),scale(x,y),off(rng:NextInteger(1,3),rng:NextInteger(1,3)),rng:NextNumber(.38,.84))
        table.insert(particles,{d,x,y,rng:NextNumber(.007,.025)})
    end
    local shade=UI.frame(parent,Color3.new(1,1,1))
    gradient(shade,{ColorSequenceKeypoint.new(0,c.black),ColorSequenceKeypoint.new(1,color(3,19,25))},0,
        NumberSequence.new({
            NumberSequenceKeypoint.new(0,.05),NumberSequenceKeypoint.new(.37,.13),
            NumberSequenceKeypoint.new(.70,.9),NumberSequenceKeypoint.new(1,.64),
        }))
    local t=0
    local step
    step=RunService.RenderStepped:Connect(function(dt)
        if not parent.Parent then step:Disconnect() return end
        if not parent.Visible then return end
        t+=dt
        local ratio=parent.AbsoluteSize.X/math.max(1,parent.AbsoluteSize.Y)
        local wide=ratio>1.28
        camera.CFrame=CFrame.lookAt(v(19+math.sin(t*.18)*.65,5,wide and 26 or 34),
            v(wide and -6.4 or -.2,wide and -.8 or 1.4,-4))
        vessel:PivotTo(origin*CFrame.new(0,math.sin(t*.62)*.38,0)*CFrame.Angles(0,math.sin(t*.23)*.09,math.sin(t*.36)*.025))
        shoal:PivotTo(CFrame.new(4+math.sin(t*.1)*9,6+math.sin(t*.34)*.65,-22)*CFrame.Angles(0,t*.1,0))
        for _,p in ipairs(particles) do
            p[1].Position=scale((p[2]+t*p[4]*.7)%1,(p[3]-t*p[4])%1)
        end
    end)
end
local function chart(parent)
    local f=UI.frame(parent,c.sea,off(22,99),off(352,369))
    f.ClipsDescendants=true
    UI.edge(f,c.grid)
    for x=0,352,32 do UI.frame(f,c.grid,off(x,0),off(1,369),.35) end
    for y=0,369,32 do UI.frame(f,c.grid,off(0,y),off(352,1),.35) end
    UI.label(f,"BATHYMETRIC SECTION",12,c.soft,UI.mono,off(16,12),off(222,20))
    -- Depth profile with a steep continental shelf and a trench cut.
    local ridge={141,145,150,148,156,159,176,181,199,206,235,251,259,277,294,292,304,302,290,276,269,252,243,236,230,219,203,196,191,177,174,160,152,148,143,139}
    for level=0,6 do
        local prev
        for i,h in ipairs(ridge) do
            local y=h+level*9+math.sin(i*.58+level*.8)*level*1.6
            if prev then UI.line(f,(i-2)*10.3,prev,(i-1)*10.3,y,level==0 and c.soft or c.line,level==0 and 2 or 1) end
            prev=y
        end
    end
    for y=60,264,10 do UI.frame(f,c.green,off(169,y),off(1,5)) end
    UI.frame(f,c.green,off(31,57),off(285,1),.35)
    for i,label in ipairs({"0 M","2,500 M","5,000 M","7,500 M","10,000 M"}) do
        local y=55+(i-1)*55
        UI.frame(f,c.soft,off(4,y+2),off(5,1))
        UI.label(f,label,10,c.soft,UI.mono,off(11,y-7),off(62,18))
    end
    UI.line(f,159,74,169,64,c.green,2)
    UI.line(f,179,74,169,64,c.green,2)
    local cage=UI.frame(f,c.panel,off(154,74),off(30,17))
    UI.edge(cage,c.green)
    for i=1,3 do UI.frame(cage,c.green,off(i*7,1),off(1,15)) end
    local target=UI.frame(f,c.orange,off(166,277),off(7,7))
    target.Rotation=45
    local artifactLabel=UI.label(f,"ARTIFACT",11,c.orange,UI.mono,off(181,268),off(78,22))
    UI.frame(f,c.line,off(15,333),off(322,1))
    UI.label(f,"TARGET DEPTH",12,c.soft,UI.mono,off(15,341),off(145,20))
    UI.label(f,"10,000 M",15,c.white,UI.mono,off(220,340),off(114,23),Enum.TextXAlignment.Right)
    local route=UI.frame(f,c.green,off(168,57),off(3,0))
    local marker=UI.frame(f,c.orange,off(169,57),off(10,10))
    marker.AnchorPoint=Vector2.new(.5,.5)
    marker.Rotation=45
    UI.edge(marker,c.black)
    local box=UI.frame(f,c.black,off(182,57),off(151,25),.06)
    local reading=UI.label(box,"",12,c.white,UI.mono,off(6,0),off(141,25))
    local function plot(r)
        route.Visible,marker.Visible,box.Visible=r~=nil,r~=nil,r~=nil
        target.Visible=not r or (r.depth or 0)<9600
        artifactLabel.Visible=not r or (r.depth or 0)<8900
        if not r then return end
        local depth=math.clamp(r.depth or 0,0,10000)
        local y=57+math.floor(depth*.022)
        route.Size=off(3,y-57)
        marker.Position=off(169,y)
        marker.Rotation=if depth>=10000 then 45 else 0
        box.Position=off(182,y-12)
        reading.Text=("DEEPEST  %d M"):format(depth)
        marker.BackgroundColor3=if r.survived then c.green else c.orange
    end
    plot(nil)
    return f,plot
end
local function menuScore(parent)
    local function layer(name,asset,looped,rate,volume)
        local sound=UI.make("Sound",parent,{Name=name,SoundId="rbxasset://sounds/"..asset,Looped=looped,
            PlaybackSpeed=rate,Volume=volume})
        UI.make("EqualizerSoundEffect",sound,{LowGain=5,MidGain=-10,HighGain=-31})
        return sound
    end
    local drone=layer("MenuDrone","action_falling.ogg",true,.29,0)
    local pulse=layer("MenuPulse","volume_slider.ogg",false,.48,.11)
    local pressure=layer("MenuPressure","impact_water.mp3",false,.33,.10)
    UI.make("ReverbSoundEffect",pulse,{DecayTime=4.2,DryLevel=-5,WetLevel=-8})
    UI.make("ReverbSoundEffect",pressure,{DecayTime=4,DryLevel=-8,WetLevel=-10})
    local playing=false
    local fade
    return function(enabled)
        if enabled==playing then return end
        playing=enabled
        if fade then fade:Cancel() end
        if enabled and not drone.Playing then drone:Play() end
        if not enabled then pulse:Stop() pressure:Stop() end
        fade=TweenService:Create(drone,TweenInfo.new(enabled and 1.65 or .5),{Volume=enabled and .12 or 0})
        local transition=fade
        transition.Completed:Once(function()
            if not playing and transition==fade then drone:Stop() end
        end)
        transition:Play()
        if enabled then
            task.spawn(function()
                local beat=1
                while playing and transition==fade and parent.Parent do
                    task.wait(beat==4 and 3.8 or 1.8)
                    if not playing or transition~=fade or not parent.Parent then break end
                    pulse.PlaybackSpeed=if beat==2 then .51 else .48
                    pulse:Play()
                    if beat==3 then pressure:Play() end
                    beat=beat%4+1
                end
            end)
        end
    end
end

return function(gui,send)
    local backdrop=UI.frame(gui,c.black)
    backdrop.Name="CrewTerminal"
    titleScene(backdrop)
    local score=menuScore(backdrop)
    local home=UI.frame(backdrop,c.black,nil,nil,1)
    local hero=UI.frame(home,c.black,nil,off(520,495),1)
    local heroZoom=UI.make("UIScale",hero,{Scale=1})
    UI.frame(hero,c.green,off(0,8),off(26,2))
    UI.label(hero,"KESTREL 04  /  SURVEY BELL",14,c.green,UI.mono,off(39,-3),off(370,26))
    local heroTitle=UI.label(hero,"THALASSO\nPHOBIA",81,c.white,Enum.Font.GothamBlack,off(-3,22),off(520,180))
    heroTitle.LineHeight=.77
    local heroBrief=UI.label(hero,"Artifact recovery  •  10,000 m",17,c.soft,UI.body,off(0,192),off(390,28))
    local heroStatus=UI.label(hero,"",14,c.orange,UI.mono,off(0,462),off(510,30))
    local heroButtons={}
    local function heroButton(value,detail,id,top,callback,primary)
        local b=UI.button(hero,"",id,primary and c.green or c.black,c.white,callback)
        b.Position,b.Size=off(0,top),off(340,49)
        b.BackgroundTransparency=primary and .03 or .30
        local foreground=primary and c.black or c.white
        if not primary then UI.edge(b,c.grid) end
        UI.frame(b,primary and c.black or c.green,off(0,0),off(2,49),primary and .7 or .1)
        local caption=UI.label(b,value,18,foreground,UI.bold,off(14,3),off(280,26))
        local sub=UI.label(b,detail,12,primary and c.surface or c.soft,UI.mono,off(14,25),off(286,20))
        UI.label(b,"›",24,foreground,UI.body,off(302,5),off(26,36),Enum.TextXAlignment.Right)
        table.insert(heroButtons,b)
        return b,caption,sub
    end
    local homeWallet=UI.label(home,"",14,c.soft,UI.mono,nil,nil,Enum.TextXAlignment.Right)
    local shell=UI.frame(backdrop,c.surface)
    shell.AnchorPoint=Vector2.new(.5,.5)
    shell.Position=UDim2.fromScale(.5,.5)
    UI.edge(shell,c.line)
    local zoom=UI.make("UIScale",shell,{Scale=1})
    UI.frame(shell,c.green,off(0,0),off(50,4))
    local name=UI.label(shell,"DIVE TERMINAL",35,c.white,Enum.Font.GothamBlack,off(21,15),off(488,47))
    local subtitle=UI.label(shell,"KESTREL 04",13,c.green,UI.mono,off(23,61),off(345,21))
    local wallet=UI.label(shell,"",13,c.soft,UI.mono,nil,nil,Enum.TextXAlignment.Right)
    local divider=UI.frame(shell,c.line,off(0,88),UDim2.new(1,0,0,1))
    local left,plot=chart(shell)
    local nav=UI.frame(shell,c.surface,nil,nil,1)
    local content=UI.make("ScrollingFrame",shell,{Name="TerminalContent",BorderSizePixel=0,BackgroundTransparency=1,
        ScrollBarThickness=4,ScrollBarImageColor3=c.line,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,
        ScrollingDirection=Enum.ScrollingDirection.Y,VerticalScrollBarInset=Enum.ScrollBarInset.Always})
    UI.make("UIPadding",content,{PaddingBottom=UDim.new(0,5),PaddingRight=UDim.new(0,6),PaddingLeft=UDim.new(0,2),PaddingTop=UDim.new(0,2)})
    local layout=UI.make("UIListLayout",content,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,8)})
    local footer=UI.label(shell,"",12,c.soft,UI.mono,off(23,477),off(852,26))
    local modal=UI.make("TextButton",backdrop,{Text="",BackgroundTransparency=1,Size=off(1,1),Modal=true,Selectable=false,
        AutoButtonColor=false,Active=true})
    local tab="HOME"
    local state={}
    local report=nil
    local spinUntil=0
    local spinStarted=0
    local spinResultId
    local spinPreview
    local selectedResult
    local render
    local navItems={}
    local difficultyOptions={"Easy","Normal","Hard","Nightmare"}
    local soloDifficulty,createDifficulty,capacity="Normal","Normal",4
    local createPassword,joinPassword="", ""
    local joinTarget
    local order=0
    local function row(height)
        order+=1
        local f=UI.frame(content,c.surface,nil,UDim2.new(1,0,0,height),1)
        f.LayoutOrder=order
        return f
    end
    local function title(text)
        UI.label(row(30),text,22,c.white,UI.bold)
    end
    local function para(text,height)
        local t=UI.label(row(height or 40),text,15,c.soft)
        t.TextWrapped=true
        t.TextTruncate=Enum.TextTruncate.None
    end
    local function label(text)
        UI.label(row(18),text,12,c.green,UI.mono)
    end
    local function buttonRow(items,height)
        local f=row(height or 42)
        for i,v in ipairs(items) do
            local b=UI.button(f,v[1],v[2],v[4] or c.raised,v[5] or c.white,v[3])
            b.Position=UDim2.new((i-1)/#items,i==1 and 0 or 3,0,0)
            b.Size=UDim2.new(1/#items,#items==1 and 0 or -4,1,0)
        end
    end
    local function entry(nameText,detail,caption,id,onClick)
        local f=row(60)
        f.BackgroundTransparency=0
        f.BackgroundColor3=c.panel
        f.Name="Entry_"..nameText
        f.Selectable=caption==nil
        local pad=caption and 116 or 16
        UI.label(f,nameText,15,c.white,UI.bold,off(10,5),UDim2.new(1,-pad,0,22))
        local d=UI.label(f,detail,12,c.soft,UI.body,off(10,27),UDim2.new(1,-pad,0,30))
        d.TextWrapped=true
        d.TextTruncate=Enum.TextTruncate.None
        if caption then
            local b=UI.button(f,caption,id,c.raised,c.green,onClick)
            b.Position=UDim2.new(1,-99,0,10)
            b.Size=off(90,40)
            b.TextSize=13
        end
    end
    local function isHost()
        return state.hostId==Players.LocalPlayer.UserId
    end
    local function passwordField(id,placeholder,value,onChange)
        local f=row(43)
        local field=UI.make("TextBox",f,{Name=id,Size=scale(1,1),ClearTextOnFocus=false,Text=value,
            PlaceholderText=placeholder,PlaceholderColor3=c.soft,TextColor3=c.white,BackgroundColor3=c.panel,
            BorderSizePixel=0,Font=UI.mono,TextSize=15,TextXAlignment=Enum.TextXAlignment.Left})
        UI.edge(field,c.line)
        UI.make("UIPadding",field,{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)})
        field:GetPropertyChangedSignal("Text"):Connect(function()
            if #field.Text>24 then field.Text=field.Text:sub(1,24) end
            onChange(field.Text)
        end)
    end
    local function difficultyPicker(selected,selectDifficulty)
        label("DIVE DIFFICULTY")
        local options={}
        for _,diff in difficultyOptions do
            table.insert(options,{diff,"Difficulty"..diff,function() selectDifficulty(diff) render() end,
                selected==diff and c.soft or c.raised,selected==diff and c.black or c.white})
        end
        buttonRow(options,36)
    end
    local function crew()
        local party=state.party or {}
        title("Your lobby")
        para(state.difficulty.."  ·  "..#party.." / "..(state.capacity or 4).." divers  ·  "..(state.locked and "Password required" or "Open lobby"),28)
        for _,p in ipairs(party) do
            entry(p.name,p.id==state.hostId and "Lobby owner" or "Crew member")
        end
        if state.deploying then
            para("Preparing departure…",32)
        elseif state.busy then
            para("Cage in use. Stand by at the dock.",32)
        else
            if isHost() then
                buttonRow({{"Launch dive","Launch",function() send("Launch") end,c.green,c.black}})
            else
                para("Waiting for the lobby owner to launch.",32)
            end
            buttonRow({{isHost() and "Close lobby" or "Leave lobby","LeaveParty",function() send("LeaveParty") end}})
        end
    end
    local function create()
        if state.lobbyId then crew() return end
        if state.loading or not state.hostId then title("Connecting to dock") return end
        title("Create lobby")
        if #(state.party or {})>1 then para("Return to the public dock to create a lobby.") return end
        difficultyPicker(createDifficulty,function(diff) createDifficulty=diff end)
        label("MAXIMUM DIVERS")
        local slots={}
        for size=2,4 do
            table.insert(slots,{tostring(size),"Capacity"..size,function() capacity=size render() end,
                capacity==size and c.soft or c.raised,capacity==size and c.black or c.white})
        end
        buttonRow(slots,36)
        label("OPTIONAL PASSWORD")
        passwordField("CreatePassword","4–24 letters or numbers",createPassword,function(value) createPassword=value end)
        if not state.busy and not state.deploying then
            buttonRow({{"Create lobby","CreateLobby",function()
                send("CreateLobby",{difficulty=createDifficulty,capacity=capacity,password=createPassword})
            end,c.green,c.black}})
        end
    end
    local function browse()
        if state.lobbyId then crew() return end
        local rooms=state.lobbies or {}
        if joinTarget then
            local room
            for _,candidate in rooms do if candidate.id==joinTarget then room=candidate break end end
            if room then
                title(room.hostName.."'s lobby")
                para(room.difficulty.."  ·  "..room.count.." / "..room.capacity.." divers",24)
                label("LOBBY PASSWORD")
                passwordField("JoinPassword","Enter lobby password",joinPassword,function(value) joinPassword=value end)
                buttonRow({{"Back","CancelPassword",function() joinTarget,joinPassword=nil,"" render() end},
                    {"Join lobby","JoinProtectedLobby",function() send("JoinLobby",{id=room.id,password=joinPassword}) end,c.green,c.black}})
                return
            end
            joinTarget,joinPassword=nil,""
        end
        title("Join a lobby")
        para("Lobbies on this server",24)
        if state.loading or not state.hostId then para("Connecting to dock…") return end
        for _,room in rooms do
            local full=room.count>=room.capacity
            entry(room.hostName.."'s lobby",room.difficulty.."  ·  "..room.count.." / "..room.capacity.."  ·  "..
                (full and "Full" or room.locked and "Password required" or "Open"),
                not full and (room.locked and "Password" or "Join") or nil,"Join"..room.id,function()
                    if room.locked then
                        joinTarget,joinPassword=room.id,""
                        content.CanvasPosition=Vector2.zero
                        render()
                    else send("JoinLobby",{id=room.id}) end
                end)
        end
        if #rooms==0 then para("No lobbies are open on this server.",32) end
        if state.reserved and not state.busy and not state.deploying and isHost() then
            buttonRow({{"Return to public dock","PublicLobby",function() send("PublicLobby") end}})
        end
    end
    local function gear()
        title("Trait station")
        local cost=state.spinCost
        local busy=os.clock()<spinUntil
        local display=row(84)
        display.BackgroundTransparency=0
        display.BackgroundColor3=c.panel
        UI.edge(display,c.line)
        UI.frame(display,c.green,off(0,0),off(4,84))
        local result
        for _,trait in ipairs(state.traits or {}) do
            if selectedResult and trait.id==selectedResult.trait then result=trait break end
        end
        local status=if busy then "SCANNING LOADOUT…" elseif result then "LAST SPIN" else "TRAIT DRAW"
        UI.label(display,status,11,c.green,UI.mono,off(13,5),UDim2.new(1,-26,0,20))
        spinPreview=UI.label(display,if result then result.name else "Awaiting spin",25,c.white,UI.bold,
            off(13,24),UDim2.new(1,-26,0,34))
        local caption=if result and selectedResult.duplicate then "Already owned  •  +"..selectedResult.refund.." CR returned"
            elseif result then "Unlocked in your loadout" else "Equip one unlocked trait per dive"
        UI.label(display,caption,12,c.soft,UI.mono,off(13,58),UDim2.new(1,-26,0,18))
        if type(cost)=="number" then
            local ready=not busy and not state.loading and not state.deploying and not state.busy
            if ready and (state.money or 0)>=cost then
                buttonRow({{"Spin  ·  "..cost.." CR","SpinTrait",function()
                    if os.clock()<spinUntil then return end
                    spinStarted=os.clock()
                    spinUntil=spinStarted+6
                    send("SpinTrait")
                    render()
                    task.delay(6,function()
                        if spinUntil>0 and os.clock()>=spinUntil then spinUntil=0 render() end
                    end)
                end,c.green,c.black}})
            else
                para(if busy then "Selecting a trait…" elseif (state.money or 0)<cost
                    then "Earn credits on dives. A spin costs "..cost.." CR."
                    else "Spins are available at the dock when the crew is idle.",42)
            end
        elseif state.loading then
            para("Loading your credit ledger…")
        end
        label("TRAITS & ODDS")
        for _,t in ipairs(state.traits or {}) do
            local caption=t.owned and (t.equipped and "Unequip" or "Equip") or nil
            local odds=type(t.weight)=="number" and string.format("  ·  %d%%",t.weight) or ""
            local suffix=if t.equipped then "  ·  EQUIPPED" elseif not t.owned then "  ·  LOCKED" else ""
            entry(t.name..odds..suffix,t.description,caption,"Trait"..t.id,function() send("Trait",t.id) end)
        end
    end
    local function solo()
        if state.lobbyId then crew() return end
        if state.loading or not state.hostId then title("Connecting to dock") return end
        title("Solo dive")
        if #(state.party or {})>1 then para("Return to the public dock to launch solo.") return end
        difficultyPicker(soloDifficulty,function(diff) soloDifficulty=diff end)
        if soloDifficulty=="Nightmare" then
            para("A single angler hit or squid grab sinks the cage. Worms and barnacles appear more often.",42)
        end
        if state.deploying then
            para("Preparing departure…",32)
        elseif state.busy then
            para("Cage in use. Stand by at the dock.",32)
        else
            buttonRow({{"Launch solo","LaunchSolo",function() send("LaunchSolo",soloDifficulty) end,c.green,c.black}})
        end
    end
    local function guide()
        title("Field guide")
        para("Use the Trench Profile on the Kestrel's bridge to read contact files after encountering them.",62)
        for _,section in Manual.sections do
            for _,item in section[2] do entry(item[1],item[2]) end
        end
    end
    local function results()
        local accent=report.survived and c.green or c.orange
        local duration=math.max(0,math.floor(report.duration or 0))
        local stamp=("%02d:%02d"):format(math.floor(duration/60),duration%60)
        local headline=row(32)
        UI.label(headline,report.survived and "Crew recovered" or "Contact lost",23,c.white,UI.bold,nil,UDim2.new(1,-94,1,0))
        UI.label(headline,stamp,18,accent,UI.mono,UDim2.new(1,-90,0,0),off(86,32),Enum.TextXAlignment.Right)
        para(tostring(report.reason or ""),38)
        local log=row(58)
        log.BackgroundTransparency=.05
        log.BackgroundColor3=c.panel
        local readings={{"DEEPEST",("%d m"):format(report.depth or 0)},{"ARTIFACT",report.artifact and "ABOARD" or "LOST"},{"PAYOUT",("+%d CR"):format(report.money or 0)}}
        for i,item in readings do
            local x=(i-1)/3
            if i>1 then UI.frame(log,c.grid,UDim2.new(x,0,0,8),off(1,42)) end
            UI.label(log,item[1],11,c.soft,UI.mono,UDim2.new(x,12,0,5),UDim2.new(1/3,-14,0,17))
            UI.label(log,item[2],17,c.white,UI.mono,UDim2.new(x,12,0,23),UDim2.new(1/3,-14,0,26))
        end
        local recap=report.career
        if recap then
            local record=row(92)
            record.BackgroundTransparency=.06
            record.BackgroundColor3=c.panel
            local rank=if recap.rank>recap.before then "RANK UP   /   "..recap.rank else "RANK "..recap.rank
            UI.label(record,rank.."     +"..recap.xp.." XP",15,c.green,UI.bold,off(12,2),UDim2.new(1,-20,0,20))
            local fraction=recap.total%recap.step/recap.step
            UI.frame(record,c.line,off(12,25),UDim2.new(1,-24,0,4))
            if fraction>0 then UI.frame(record,c.green,off(12,25),UDim2.new(fraction,-24*fraction,0,4)) end
            local reward=if recap.done then "   +50 XP / +25 CR included" else "   /   Missed"
            UI.label(record,recap.order..reward,13,if recap.done then c.orange else c.soft,UI.bold,off(12,32),UDim2.new(1,-22,0,21))
            local nextStep=UI.label(record,recap.unlock or ("Next order   /   "..recap.nextGoal),13,c.white,UI.body,off(12,53),UDim2.new(1,-24,0,37))
            nextStep.TextWrapped=true
        end
        local tip=row(90)
        tip.Name="Recorder"
        UI.frame(tip,accent,off(0,5),off(2,76))
        UI.label(tip,report.survived and "RECOVERY LOG" or "NEXT DIVE",12,accent,UI.mono,off(12,3),off(170,19))
        local note=UI.label(tip,Passage.lesson(report),15,c.white,UI.body,off(12,25),UDim2.new(1,-20,0,62))
        note.TextTruncate, note.TextWrapped, note.TextYAlignment=Enum.TextTruncate.None,true,Enum.TextYAlignment.Top
        buttonRow({{"Return to dock","DismissResults",function() send("DismissResults") end,c.green,c.black}})
    end
    local pages={SOLO=solo,CREATE=create,LOBBIES=browse,TRAITS=gear,GUIDE=guide}
    local function open(key)
        if tab==key then return end
        tab=key
        content.CanvasPosition=Vector2.zero
        render()
        if UIS.PreferredInput==Enum.PreferredInput.Gamepad then
            GuiService.SelectedObject=if key=="HOME" then heroButtons[1] else navItems[key] or navItems.LOBBIES
        end
    end
    local _,launchCaption,launchSub=heroButton("Solo dive","Choose difficulty","HomeLaunch",231,function()
        open(state.lobbyId and "LOBBIES" or "SOLO")
    end,true)
    heroButton("Create lobby","Set difficulty and optional password","HomeCreate",288,function() open("CREATE") end)
    heroButton("Join a lobby","Browse this server","HomeJoin",345,function()
        joinTarget,joinPassword=nil,""
        open("LOBBIES")
    end)
    heroButton("Trait station","Spin for a loadout upgrade","HomeTraits",402,function() open("TRAITS") end)
    for i,b in ipairs(heroButtons) do
        b.NextSelectionUp=heroButtons[i-1]
        b.NextSelectionDown=heroButtons[i+1]
    end
    local keys={"HOME","SOLO","LOBBIES","TRAITS","GUIDE"}
    for idx,key in ipairs(keys) do
        local b=UI.button(nav,key,"Tab"..key,c.panel,c.soft,function() open(key) end)
        b.Size=UDim2.new(1/#keys,-4,1,0)
        b.Position=UDim2.new((idx-1)/#keys,0,0,0)
        b.Font=UI.mono
        b.TextSize=15
        navItems[key]=b
    end
    for i,key in ipairs(keys) do
        navItems[key].NextSelectionLeft=navItems[keys[(i-2)%#keys+1]]
        navItems[key].NextSelectionRight=navItems[keys[i%#keys+1]]
    end
    render=function()
        local onHome=tab=="HOME" and not report
        home.Visible,shell.Visible=onHome,not onHome
        homeWallet.Text=state.money and string.format("%d  CR",state.money) or ""
        launchCaption.Text=state.lobbyId and "Your lobby" or "Solo dive"
        launchSub.Text=state.lobbyId and "View the crew and departure status" or "Choose difficulty"
        score(backdrop.Visible and not report and not state.deploying)
        heroStatus.Text=if state.loading or not state.hostId then "CONNECTING TO DOCK"
            elseif state.deploying then "PREPARING DEPARTURE"
            elseif state.busy then "CAGE IN USE" else ""
        if onHome then
            if backdrop.Visible and UIS.PreferredInput==Enum.PreferredInput.Gamepad then
                local selected=GuiService.SelectedObject
                if not selected or not selected:IsDescendantOf(home) then GuiService.SelectedObject=heroButtons[1] end
            end
            return
        end
        local inputField=UIS:GetFocusedTextBox()
        if inputField and inputField:IsDescendantOf(content)
            and (tab=="CREATE" or (tab=="LOBBIES" and joinTarget)) and not state.lobbyId then return end
        local selectedNav=navItems[tab] or navItems.LOBBIES
        local focused=GuiService.SelectedObject
        local selected=focused and focused:IsDescendantOf(content) and focused.Name or nil
        local scroll=content.CanvasPosition
        for _,child in ipairs(content:GetChildren()) do
            if child:IsA("GuiObject") then child:Destroy() end
        end
        order=0
        spinPreview=nil
        wallet.Text=state.money and string.format("%d  CR",state.money) or ""
        for key,btn in pairs(navItems) do
            btn.BackgroundColor3=(btn==selectedNav and not report) and c.soft or c.panel
            btn.TextColor3=(btn==selectedNav and not report) and c.black or c.soft
        end
        nav.Visible=report==nil
        plot(report)
        name.Text=if report then "DIVE RECORDER" else "DIVE TERMINAL"
        subtitle.Text=if report then ("KESTREL 04  /  %s   /   END %d M"):format(string.upper(report.difficulty or "Normal"),report.lastDepth or report.depth or 0) else "KESTREL 04"
        if report then wallet.Text="" end
        if report then
            results()
        else
            pages[tab]()
        end
        if report then
            footer.Text="DIVE OPERATIONS   /   RECOVERY REPORT"
        else
            footer.Text=state.studio and "LOCAL DOCK   /   STUDIO SESSION" or "DIVE OPERATIONS   /   SURFACE DOCK"
        end
        content.CanvasPosition=scroll
        -- Anchor gamepad navigation even when network snapshots recreate the controls.
        local first=nil
        for _,f in ipairs(content:GetChildren()) do
            if f:IsA("GuiObject") then
                local target=f.Selectable and f or f:FindFirstChildWhichIsA("TextButton",true)
                if target and not first then first=target end
            end
        end
        for _,btn in pairs(navItems) do btn.NextSelectionDown=first end
        if first and not report then first.NextSelectionUp=selectedNav end
        if backdrop.Visible and UIS.PreferredInput==Enum.PreferredInput.Gamepad then
            if report then
                GuiService.SelectedObject=content:FindFirstChild("DismissResults",true)
            elseif selected then
                GuiService.SelectedObject=content:FindFirstChild(selected,true) or first or selectedNav
            elseif not GuiService.SelectedObject or not GuiService.SelectedObject:IsDescendantOf(backdrop) then
                GuiService.SelectedObject=selectedNav
            end
        end
    end
    local function resize()
        local v=backdrop.AbsoluteSize
        if v.X<1 or v.Y<1 then return end
        local narrow=v.X/v.Y<1.36
        heroZoom.Scale=if narrow then math.min(1,(v.X-36)/360,(v.Y-42)/515)
            else math.min(1.28,v.X/1240,v.Y/625)
        hero.Position=if narrow then off(18,math.max(25,(v.Y-495*heroZoom.Scale)*.65))
            else off(v.X*.078,math.max(24,(v.Y-495*heroZoom.Scale)*.5))
        homeWallet.Position=UDim2.new(1,-140,0,12)
        homeWallet.Size=off(118,24)
        heroTitle.Size=off(narrow and 380 or 520,180)
        heroTitle.TextSize=narrow and 74 or 81
        heroBrief.Size=off(narrow and 350 or 390,28)
        local w,h=narrow and 424 or 900,narrow and 582 or 508
        shell.Size=off(w,h)
        zoom.Scale=math.min(1.23,(v.X-12)/w,(v.Y-12)/h)
        name.TextSize=narrow and 29 or 36
        name.Size=off(narrow and 412 or 510,47)
        left.Visible=not narrow
        wallet.Position=off(w-149,narrow and 59 or 26)
        wallet.Size=off(126,22)
        local x=narrow and 20 or 414
        nav.Position=off(x,99)
        nav.Size=off(w-x-21,34)
        content.Position=off(x,145)
        content.Size=off(w-x-19,h-190)
        footer.Position=off(22,h-35)
        footer.Size=off(w-44,28)
    end
    backdrop:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    UIS.LastInputTypeChanged:Connect(function()
        if backdrop.Visible and UIS.PreferredInput==Enum.PreferredInput.Gamepad and not GuiService.SelectedObject then
            GuiService.SelectedObject=if report then content:FindFirstChild("DismissResults",true)
                elseif tab=="HOME" then heroButtons[1] else navItems[tab] or navItems.LOBBIES
        end
    end)
    local spinStep
    spinStep=RunService.RenderStepped:Connect(function()
        if not backdrop.Parent then spinStep:Disconnect() return end
        local choices=state.traits
        if backdrop.Visible and tab=="TRAITS" and not report and spinPreview and spinPreview.Parent
            and os.clock()<spinUntil and choices and #choices>0 then
            local index=math.floor((os.clock()-spinStarted)*10)%#choices+1
            spinPreview.Text=choices[index].name
        end
    end)
    resize()
    render()
    return {
        show=function(visible)
            backdrop.Visible=visible
            score(visible and not report and not state.deploying)
            if not visible then GuiService.SelectedObject=nil end
        end,
        lobby=function(s)
            if s.lobbyId~=state.lobbyId then
                tab="LOBBIES"
                createPassword,joinPassword,joinTarget="","",nil
                content.CanvasPosition=Vector2.zero
            end
            state=s
            report=nil
            backdrop.Visible=true
            local result=s.spinResult
            if type(result)=="table" and result.id~=spinResultId then
                spinResultId=result.id
                selectedResult=result
                if os.clock()<spinUntil then
                    spinUntil=math.max(spinStarted+1.2,os.clock()+.18)
                    task.delay(spinUntil-os.clock(),function()
                        if spinUntil>0 and os.clock()>=spinUntil then spinUntil=0 render() end
                    end)
                end
            end
            render()
        end,
        results=function(s)
            report=s
            content.CanvasPosition=Vector2.zero
            backdrop.Visible=true
            render()
        end
    }
end
