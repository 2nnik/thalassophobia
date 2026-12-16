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
local tubes=meshes:FindFirstChild("Ceiling lights")
if tubes then tubes.Color=C(143,183,189) end
local lights=bunker:FindFirstChild("Lights")
if lights then
    for _,source in lights:GetChildren() do
        if source.Name~="Aisle light" and source.Name~="Table lamp" then continue end
        local overTable=source.Name=="Table lamp"
        local warm=not overTable and math.floor(source.Position.Z/10)%2==0
        for _,light in source:GetChildren() do
            if light:IsA("Light") then
                light.Color=if warm then C(255,172,102) else C(127,201,222)
                light.Brightness*=if overTable then .32 elseif warm then .29 else .55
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
set.Parent=bunker
