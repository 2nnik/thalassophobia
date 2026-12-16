-- Cosmetic only. The imported bunker, collision, cell sensors and lobby flow stay intact.
local bunker=workspace:FindFirstChild("Lobby bunker")
if not bunker or bunker:FindFirstChild("Site 7 briefing") then return end
local meshes=bunker:FindFirstChild("Meshes")
local plate=meshes and meshes:FindFirstChild("Aisle plate")
local chart=meshes and meshes:FindFirstChild("Table chart")
if not plate or not chart then return end

local C,V,F=Color3.fromRGB,Vector3.new,CFrame.new
local sea,steel,teal,gold=C(16,37,43),C(70,92,98),C(72,191,194),C(255,170,63)
local metal,neon=Enum.Material.Metal,Enum.Material.Neon
local set=Instance.new("Model")
set.Name="Site 7 briefing"
local function part(name,size,pose,color,material,alpha,shape)
    local p=Instance.new("Part")
    p.Name,p.Size,p.CFrame=name,size,pose
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Color,p.Material,p.Transparency=color,material,alpha or 0
    if shape then p.Shape=shape end
    p.Parent=set
    return p
end
local function bar(a,b,width,color,alpha,material)
    return part("Trace",V(width,width,(a-b).Magnitude),CFrame.lookAt((a+b)/2,b),color,material or neon,alpha)
end

-- Pools of light with a continuous painted route, even at low graphics settings.
plate.Color=C(34,48,53)
local lights=bunker:FindFirstChild("Lights")
if lights then
    for _,source in lights:GetChildren() do
        if source.Name~="Aisle light" and source.Name~="Table lamp" then continue end
        local overTable=source.Name=="Table lamp"
        local warm=not overTable and math.floor(source.Position.Z/10)%2==0
        for _,light in source:GetChildren() do
            if light:IsA("Light") then
                light.Color=if warm then C(255,172,102) else C(127,201,222)
                light.Brightness*=if overTable then .59 elseif warm then .41 else .64
            end
        end
    end
end
local deck=plate.Position+V(0,plate.Size.Y/2+.011,0)
for _,side in {-1,1} do
    part("Drain",V(.43,.02,99),F(deck+V(side*10.8,0,0)),sea,metal)
    part("Inset strip",V(.065,.022,99),F(deck+V(side*10.4,0,0)),steel,metal)
    for i=-6,6 do
        part("Deck seam",V(10.45,.02,.055),F(deck+V(side*5.56,0,i*7.5)),sea,metal)
        part("Path light",V(.12,.03,1.7),F(deck+V(side*10.8,.01,i*7.5)),gold,neon,.18)
    end
    for i=0,2 do
        local z=30-i*1.75
        bar(deck+V(side*.35,.025,z-1),deck+V(side*1.9,.025,z),.09,gold,.12)
    end
end

-- Tilted survey miniature over a bathymetric section on the existing table.
chart.Color=C(8,42,54)
local base=F(chart.Position+V(0,chart.Size.Y/2+.04,0))
for i=-2,2 do
    local prev
    for step=-8,8 do
        local y=.22+1.04*math.min(1,math.abs(step)/5)+.19*math.sin(step*1.6+i*.53)
        local tip=base*V(i*.99,y,step*1.08)
        if prev then bar(prev,tip,.034,teal,.35) end
        if step%2==0 then bar(base*V(i*.99,0,step*1.08),tip,.021,teal,.75) end
        prev=tip
    end
end
local ship=base*CFrame.Angles(0,math.rad(49),0)*F(0,3,0)
local cylinder=Enum.PartType.Cylinder
local axis=CFrame.Angles(0,math.pi/2,0)
part("Pressure shell",V(5,1.48,1.48),ship*axis,teal,neon,.65,cylinder)
for _,side in {-1,1} do
    part("End cap",V(1.48,1.48,1.96),ship*F(0,0,side*2.5),teal,neon,.64,Enum.PartType.Ball)
    part("Pontoon",V(5,.25,.25),ship*F(side*.78,-.53,0)*axis,teal,neon,.3,cylinder)
    for i=-3,3 do
        part("Observation port",V(.08,.21,.21),ship*F(side*.74,.06,i*.64),C(165,222,213),neon,.13,cylinder)
    end
end
part("Sail",V(.6,.65,1.15),ship*F(0,.94,.66),teal,neon,.42)
part("Aerial",V(.07,.82,.07),ship*F(0,1.51,.76),teal,neon,.24)
part("Diving planes",V(2.6,.1,.68),ship*F(0,0,-2.61),teal,neon,.3)
for i=1,5 do
    part("Sounding",V(.055,.22,.055),base*F(0,.26+i*.34,0),gold,neon)
end
part("Salvage beacon",V(.34,.34,.34),base*F(0,.29,0)*CFrame.Angles(.6,0,.7),gold,neon)

-- Deep structural arches break up the long holding block. Position badges by
-- the existing status signs so they agree with the queue on both sides.
local function badge(host,side,caption)
    local g=Instance.new("SurfaceGui")
    g.Face,g.LightInfluence,g.MaxDistance,g.Active=side,.44,95,false
    g.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
    g.PixelsPerStud=48
    g.Parent=host
    local label=Instance.new("TextLabel")
    label.Size,label.Position=UDim2.fromScale(.9,.82),UDim2.fromScale(.05,.09)
    label.BackgroundTransparency=1
    label.Text,label.TextColor3,label.TextScaled=caption,C(235,222,184),true
    label.Font=Enum.Font.GothamBold
    label.Parent=g
end
plate.Material=Enum.Material.DiamondPlate
for _,p in meshes:GetChildren() do
    if not p:IsA("BasePart") then continue end
    if p.Name=="Amber rails" then p.Color=C(169,104,43) p.Material=metal
    elseif p.Name=="Chairs" then p.Color=C(46,70,76) p.Material=metal
    elseif p.Name=="Guide line" then p.Color=C(181,126,57)
    elseif p.Name=="Ceiling lights" then p.Color=C(96,138,147)
    elseif p.Name=="Cell bars" then p.Color=C(52,76,84) p.Material=metal end
end
for _,p in bunker:GetDescendants() do
    if p.Name=="Cell lamp" then
        for _,light in p:GetChildren() do
            if light:IsA("Light") then light.Brightness*=.45 end
        end
    end
    if p.Name~="Status sign" or not p:IsA("BasePart") then continue end
    local id=p.Parent.Name:match("^Cell(%d+)$")
    if not id then continue end
    local side=math.sign(p.Position.X)
    local z=p.Position.Z
    local number=string.format("%02d",tonumber(id))
    local foot=part("Lane number",V(2.06,.025,2.65),F(deck+V(side*8.58,.027,z-650))*CFrame.Angles(0,math.pi/2,0),sea,metal)
    badge(foot,Enum.NormalId.Top,number)
    local light=Instance.new("PointLight")
    light.Brightness,light.Color,light.Range=.82,C(255,158,74),11
    light.Parent=part("Holding lamp",V(.18,.18,3.7),F(side*13.56,159.69,z),gold,neon,.23)
end
for i=0,4 do
    local z=625.5+i*14
    part("Crossbeam",V(27.85,.85,.78),F(0,162.98,z),sea,metal)
    part("Beam lip",V(27.9,.14,.92),F(0,162.52,z),steel,metal)
    for _,side in {-1,1} do
        local post=F(side*13.62,156.25,z)
        part("Arch",V(.65,12.61,.94),post,sea,metal)
        part("Shoe",V(.86,2.25,1.22),post*F(0,-5,0),steel,Enum.Material.DiamondPlate)
        part("Heel stripe",V(.9,.27,1.24),post*F(0,-3.87,0),C(211,135,56),metal)
        part("Knee",V(.74,4.9,.73),F(side*12,161,z)*CFrame.Angles(0,0,side*math.pi/4),steel,metal)
        part("Rail light",V(.07,2.22,.17),post*F(-side*.34,1.63,0),C(113,191,205),neon,.25)
    end
end
local overhead=part("Intake marker",V(12.5,1.78,.44),F(0,161.78,653.5),sea,metal)
badge(overhead,Enum.NormalId.Back,"SITE  07     /     INTAKE")
part("Ink line",V(12.5,.08,.48),F(0,160.87,653.5),gold,neon,.37)
for _,side in {-1,1} do
    for i=0,7 do
        part("Inset brass tread",V(.77,.022,.10),F(deck+V(side*3.38,.026,18+i*1.48)),steel,metal)
    end
end

set.Parent=bunker
