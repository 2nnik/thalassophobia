-- Installed once before DiveWorld gathers ship parts and work lamps.
-- No hitboxes, gameplay tags, per-frame loop or independent moving assemblies.
local V,F,R,C = Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local steel,grip,cloth = Enum.Material.Metal,Enum.Material.DiamondPlate,Enum.Material.Fabric
local ink,slate,edge,bone = C(22,34,41),C(53,78,87),C(128,155,157),C(232,227,198)
local amber,ice = C(234,145,54),C(104,208,214)
local function water(world)
    -- A transparent Part still draws its SurfaceGui. Switch the dock sky with
    -- its backing so the original 500-stud box can't cut across open water.
    local ocean=world:FindFirstChild("Ocean")
    local shell=ocean and ocean:FindFirstChild("Pelagic darkness")
    if not shell then return end
    for _,p in shell:GetDescendants() do
        if not p:IsA("BasePart") then continue end
        local g=p:FindFirstChild("Pelagic scattering")
        if g and g:IsA("SurfaceGui") and g.Enabled then
            local function match() g.Enabled=p.Transparency<1 end
            p:GetPropertyChangedSignal("Transparency"):Connect(match)
            match()
        end
    end
end

local function plate(part,side,copy,fg,scale)
    local gui=Instance.new("SurfaceGui")
    gui.Face=side
    gui.Name="Enamel"
    gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
    gui.PixelsPerStud=62
    gui.MaxDistance=52
    gui.LightInfluence=.31
    gui.Active=false
    gui.Parent=part
    local text=Instance.new("TextLabel")
    text.Size=UDim2.fromScale(scale,scale)
    text.Position=UDim2.fromScale(.5,.5)
    text.AnchorPoint=Vector2.new(.5,.5)
    text.BackgroundTransparency=1
    text.TextColor3=fg
    text.TextScaled=true
    text.Font=Enum.Font.GothamBold
    text.Text=copy
    text.Parent=gui
end

-- The mess has a printed reminder of home, visible only in the room.
local function printArt(board)
    local gui=Instance.new("SurfaceGui")
    gui.Name="Shore leave"
    gui.Face=Enum.NormalId.Front
    gui.CanvasSize=Vector2.new(400,500)
    gui.LightInfluence=.48
    gui.MaxDistance=35
    gui.Active=false
    gui.Parent=board
    local function paint(x,y,w,h,tint,copy)
        local p=Instance.new(if copy then "TextLabel" else "Frame")
        p.Size,p.Position=UDim2.fromOffset(w,h),UDim2.fromOffset(x,y)
        p.BorderSizePixel=0
        p.BackgroundColor3=tint
        if copy then
            p.BackgroundTransparency=1
            p.Text,p.Font,p.TextColor3,p.TextScaled=copy,Enum.Font.GothamBlack,tint,true
        end
        p.Parent=gui
        return p
    end
    paint(0,0,400,500,bone)
    paint(14,14,372,372,C(224,117,63))
    local sun=paint(111,95,178,178,C(255,219,136))
    local corner=Instance.new("UICorner")
    corner.CornerRadius=UDim.new(.5,0)
    corner.Parent=sun
    for _,s in {{25,128,109},{217,177,162},{23,184,59},{102,198,120}} do
        paint(s[1],s[2],s[3],5,bone)
    end
    for i=0,4 do
        local t=C(59,143,148):Lerp(ink,i/4)
        paint(14,224+i*32,372,34,t)
        paint(151+i*8,228+i*32,95-i*16,5,C(230,161,89))
        paint(174+i*4,238+i*32,52-i*9,2,bone)
    end
    paint(25,30,350,42,bone,"S H O R E   L E A V E")
    paint(26,401,348,52,ink,"RETURN TO DAYLIGHT")
    paint(40,460,320,18,slate,"K E S T R E L     /     W E L F A R E")
end

return function(world)
    local hull=world:FindFirstChild("Pressure hull • Survey refit")
    if not hull or hull:FindFirstChild("K04 • Yard finish") then return end
    water(world)
    local base=world.ShipEnvelope.CFrame
    local set=Instance.new("Model")
    set.Name="K04 • Yard finish"
    local function part(name,cf,size,color,material)
        local p=Instance.new("Part")
        p.Name,p.CFrame,p.Size=name,base*cf,size
        p.Color,p.Material=color,material or steel
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
        p.Parent=set
        return p
    end
    local function wash(cf,size,tint,reach,power)
        local diffuser=part("Work lamp",cf,size,tint,Enum.Material.Neon)
        diffuser.Transparency=.28
        local light=Instance.new("PointLight")
        light.Color,light.Range,light.Brightness=tint,reach,power
        light:SetAttribute("OutputScale",power)
        light.Parent=diffuser
    end

    -- Laminated oval pressure collar. Keep the inside edge clear of the sightline.
    local function oval(i,step)
        local a=i*math.pi/16
        return V((7.02+step)*math.cos(a),.16+(5.13+step)*math.sin(a),-63.38)
    end
    for i=0,31 do
        local a,b=oval(i,0),oval(i+1,0)
        local mid=(a+b)*.5
        if mid.Y< -4.1 or mid.Y>5.42 then continue end
        local tangent=b-a
        local cf=F(mid)*R(0,0,math.atan2(tangent.Y,tangent.X))
        part("Porthole jaw",cf,V(tangent.Magnitude+.055,.66,.67),slate)
        part("Brass seal",cf*F(0,.218,.35),V(tangent.Magnitude-.02,.065,.05),amber)
        local bolt=part("Stud",cf*F(0,-.045,.36)*R(0,math.pi/2,0),V(.11,.185,.185),edge)
        bolt.Shape=Enum.PartType.Cylinder
    end
    for _,side in {-1,1} do
        local post=F(side*8.74,.06,-61.2)*R(0,side*-.47,0)
        part("View bay upright",post,V(1.02,8.5,.43),ink)
        part("Brushed rib",post*F(0,0,.235),V(.71,8.38,.16),edge)
        part("Signal band",post*F(0,0,.35),V(.74,2.25,.075),amber)
        wash(post*F(0,1.88,.42),V(.24,1.24,.12),C(255,186,102),7,.83)
        part("Sill edge",F(side*4.85,-3.735,-57.08),V(.11,.048,5.8),amber)
        for j=0,3 do
            part("Bench securing band",F(side*6.4,-2.44,-59.58+j*1.43),V(2.14,.075,.105),slate)
        end
        -- Break up the continuous backlit ceiling strips.
        for j=-3,3 do
            part("Lamp guard",F(side*5.3,3.96,-47+j*1.8),V(.66,.18,.085),ink)
        end
    end
    -- Different paint for every threshold. Shipboard frame numbers are fixed
    -- regardless of travel direction. Labels and live alarm strips stay clear.
    for i,d in {{-2.35,-33,ice},{2.35,-23,C(217,156,85)},{-2.35,-12,C(120,177,140)},
        {2.35,7,C(241,135,59)},{2.35,17.45,C(215,100,63)}} do
        local x,z,tint=d[1],d[2],d[3]
        local side=math.sign(x)
        for _,dir in {-1,1} do
            if (i==4 and dir==1) or (i==5 and dir==-1) then continue end
            local frame=F(x+side*5.72,0,z+dir*.615)*R(0,dir==1 and math.pi or 0,0)
            part("Door reveal",frame*F(0,-.2,0),V(2.43,8.96,.13),slate)
            local sign=part("Number board",frame*F(0,.68,-.083),V(2.34,2.28,.055),tint,Enum.Material.SmoothPlastic)
            plate(sign,Enum.NormalId.Front,"0"..i,bone,.88)
            part("Frame footing",frame*F(0,-3.89,-.098),V(2.36,1.51,.12),ink,grip)
            for j=0,3 do
                part("Extractor slot",frame*F(0,-1.05-j*.24,-.093),V(1.88,.11,.07),ink)
            end
            local sill=F(x,-4.73,z+dir*1.06)
            part("Sill tread",sill,V(7.32,.044,.83),slate,grip)
            for _,s in {-1,1} do
                part("Sill paint",sill*F(s*2.96,.028,0),V(1.19,.026,.62),tint)
            end
            part("Work lamp",frame*F(0,2.27,-.21),V(1.62,.095,.23),tint,Enum.Material.Neon).Transparency=.28
        end
    end

    -- Fabric, locker numbers and trim are fitted to the furnished parts,
    -- independent of the bunk triggers, tools and service panels.
    for _,p in hull:GetDescendants() do
        if not p:IsA("BasePart") then continue end
        local cf=base:ToObjectSpace(p.CFrame)
        if p.Name=="Canvas mattress" then
            local side=math.sign(cf.X)
            local tint=if cf.Y< -1 then C(43,96,102) else C(137,76,51)
            part("Wool cover",cf*F(-side*.97,.225,0),V(4.31,.125,2.96),tint,cloth)
            part("Folded corner",cf*F(side*.91,.31,0),V(.58,.11,2.99),bone,cloth)
            for _,offset in {1.8,2.06} do
                part("Linen stripe",cf*F(-side*offset,.294,0),V(.105,.025,2.98),bone,cloth)
            end
        elseif p.Name=="Drying locker door" then
            local n=math.round((-cf.Z-1.5)/3.6)+1
            p.Color=C(175,78,35)
            local label=part("Locker ID",cf*F(-.124,1.55,0),V(.05,.92,2.66),ink)
            plate(label,Enum.NormalId.Left,"EVA   /   0"..n,bone,.79)
            part("Reflective trim",cf*F(-.13,-.33,0),V(.055,.12,2.84),amber)
        elseif p.Name=="Work lamp" and p.Material==Enum.Material.Neon then
            p.Color=p.Color:Lerp(C(101,133,136),.33)
        elseif p.Name=="Kestrel deck__deck" then
            p.Color=C(57,71,77)
            p.Material=steel
        elseif p.Name=="Gallery access ramp" then
            p.Material=grip
            p.Color=C(48,71,78)
        end
    end
    for _,side in {-1,1} do
        wash(F(side*11.02,-4.46,-46),V(.08,.07,4.5),ice,5,.49)
    end
    local poster=F(9.2,.27,-12.69)*R(0,0,.035)
    printArt(part("Daylight",poster,V(3.64,4.55,.087),bone,Enum.Material.Fabric))
    for _,s in {-1,1} do
        part("Tape",poster*F(s*1.57,2.12,-.057)*R(0,0,-s*.58),V(.74,.23,.025),C(198,165,121),cloth)
    end

    -- Diffuse cabin fill replaces individual point lights at door markers.
    -- DiveWorld already drives work lamps through dimming, outages and alarms.
    for _,spec in {
        {-39,18,1.16,C(154,197,219)}, {-54,18,1.06,C(145,188,207)},
        {-28,14,.84,C(238,182,135)}, {-17,14,.78,C(240,197,144)},
        {0,17,1.22,C(153,204,218)}, {12,7,.66,C(255,163,80)},
        {25,21,1.26,C(152,193,202)}, {35,12,.72,C(234,168,105)}
    } do
        local p=part("Work lamp",F(0,1,spec[1]),V(.1,.1,.1),ink)
        p.Transparency=1
        local l=Instance.new("PointLight")
        l.Range,l.Color,l.Brightness=spec[2],spec[4],spec[3]
        l:SetAttribute("OutputScale",spec[3])
        l.Parent=p
    end
    set.Parent=hull
end
