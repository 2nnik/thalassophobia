-- A client-side water column attached to the moving hull. No solid skybox between the
-- cabin and the contacts. Ribbons add light to the water without lighting distant rigs.
local C,V=Color3.fromRGB,Vector3.new
local Sea={}
local UI=require(script.Parent:WaitForChild("DiveClientStyle"))
local function falloff(peak)
    return NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),
        NumberSequenceKeypoint.new(.3,1-peak),
        NumberSequenceKeypoint.new(.63,1-peak*.48),
        NumberSequenceKeypoint.new(1,1),
    })
end

function Sea.new()
    local root,folder
    local layers,points,panes={},{},{}
    local fittings={}
    local function face(part,side,w,h)
        local gui=UI.make("SurfaceGui",part,{Name="Survey markings",Face=side,
            CanvasSize=Vector2.new(w,h),SizingMode=Enum.SurfaceGuiSizingMode.FixedSize,
            LightInfluence=.24,Brightness=1.2,AlwaysOnTop=false,MaxDistance=66,Active=false})
        table.insert(fittings,gui)
        return gui
    end
    local function finishBridge(hull)
        local camera=hull:FindFirstChild("Bow camera dome",true)
        if camera then
            local tag=face(camera,Enum.NormalId.Back,228,98)
            UI.frame(tag,C(20,32,39),UDim2.fromOffset(6,6),UDim2.fromOffset(216,86))
            UI.frame(tag,C(255,146,62),UDim2.fromOffset(17,20),UDim2.fromOffset(7,58))
            UI.label(tag,"CAM 01",46,C(174,215,209),UI.mono,UDim2.fromOffset(38,10),UDim2.fromOffset(186,78))
        end
        local ramp=hull:FindFirstChild("Gallery access ramp",true)
        if ramp then
            local deck=face(ramp,Enum.NormalId.Top,1170,422)
            deck.LightInfluence=.85
            for _,x in {24,1136} do
                for z=10,380,64 do
                    UI.frame(deck,C(248,166,67),UDim2.fromOffset(x,z),UDim2.fromOffset(10,44),.18)
                end
            end
            for z=25,401,34 do
                UI.frame(deck,C(8,18,25),UDim2.fromOffset(72,z),UDim2.fromOffset(1026,9),.22)
                UI.frame(deck,C(134,170,175),UDim2.fromOffset(72,z+9),UDim2.fromOffset(1026,2),.41)
            end
        end
    end
    local elapsed,due=0,0
    local target,depth=0,nil
    local visible,outside=false,false
    local function point(pos)
        local a=Instance.new("Attachment")
        a.Name="Survey water"
        a.Position=pos
        a.Parent=root
        table.insert(points,a)
        return a
    end
    local function ribbon(a,b,w0,w1,alpha)
        local beam=Instance.new("Beam")
        beam.Attachment0,beam.Attachment1=point(a),point(b)
        beam.Width0,beam.Width1=w0,w1
        beam.Transparency=alpha
        beam.LightEmission=.55
        beam.LightInfluence=0
        beam.Segments=6
        beam.FaceCamera=true
        beam.Enabled=false
        beam.Parent=folder
        return beam
    end
    local function build(envelope)
        root=envelope
        folder=Instance.new("Folder")
        folder.Name="Kestrel water column"
        folder.Parent=workspace
        -- Glass depth-sorts away beams and translucent marine snow. Keep the imported
        -- pane colour and transparency and change just the cabin glazing material locally.
        local hull=root.Parent:FindFirstChild("Pressure hull • Survey refit")
        if hull then finishBridge(hull) end
        local finish=hull and hull:FindFirstChild("Kestrel Blender finish")
        if finish then
            for _,pane in finish:GetChildren() do
                if (pane.Name=="Kestrel glass__glass" or pane.Name=="Kestrel wet lab__glass")
                    and pane:IsA("MeshPart") and pane.Material==Enum.Material.Glass then
                    table.insert(panes,pane)
                    pane.Material=Enum.Material.SmoothPlastic
                end
            end
        end
        -- Keep the haze behind the glass, with small luminous particles drifting
        -- across the foreground for parallax when the observer walks to the bow.
        local dust=Instance.new("ParticleEmitter")
        dust.Name="Plankton"
        dust.Texture="rbxasset://textures/particles/sparkles_main.dds"
        dust.Size=NumberSequence.new(.13,.036)
        dust.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),
            NumberSequenceKeypoint.new(.23,.3),NumberSequenceKeypoint.new(.7,.44),NumberSequenceKeypoint.new(1,1)})
        dust.LightInfluence=0
        dust.LightEmission=.85
        dust.Rate=4
        dust.Speed=NumberRange.new(1,3)
        dust.Lifetime=NumberRange.new(4,7)
        dust.SpreadAngle=Vector2.new(53,24)
        dust.Acceleration=V(.37,0,.06)
        dust.Parent=point(V(-3,-6,-75))
        table.insert(layers,{dust=dust})
        local rng=Random.new(417)
        for _,face in {CFrame.new(0,0,-65),CFrame.new(15,0,0)*CFrame.Angles(0,-math.pi/2,0),
            CFrame.new(-15,0,0)*CFrame.Angles(0,math.pi/2,0)} do
            local width=face.Position.X==0 and 94 or 135
            local water=ribbon(face*V(0,54,-38),face*V(0,-78,-38),width*1.75,width*1.75,falloff(.86))
            water.Brightness=2.15
            water.Name="Scattered daylight"
            table.insert(layers,{beam=water,water=true})
            for i=1,9 do
                local x=width*(i-5)/10+rng:NextNumber(-2,2)
                local z=rng:NextNumber(-31,-10)
                local start=face*V(x+9,32,z)
                local ray=ribbon(start,face*V(x-12,-29,z),rng:NextNumber(.35,2.6),rng:NextNumber(2,9),falloff(rng:NextNumber(.065,.2)))
                ray.Name="Shaft"
                ray.LightEmission=1
                ray.Brightness=6.8
                ray.Width0*=2.2
                ray.Width1*=2.55
                ray.Texture="rbxasset://textures/particles/smoke_main.dds"
                ray.TextureMode=Enum.TextureMode.Stretch
                ray.TextureSpeed=0
                table.insert(layers,{beam=ray,start=start,axis=face.RightVector,seed=rng:NextNumber(0,6)})
            end
            -- Loose colonies of luminous siphonophores occupy the dark water below the shelf.
            for i=1,4 do
                local x=(i-2.5)*width/5+rng:NextNumber(-4,4)
                local z=rng:NextNumber(-28,-13)
                local a=face*V(x,0,z)
                local b=face*V(x+rng:NextNumber(-5,5),-rng:NextNumber(5,13),z+1)
                local strand=ribbon(a,b,.27,.03,NumberSequence.new({
                    NumberSequenceKeypoint.new(0,.1),NumberSequenceKeypoint.new(.05,.15),
                    NumberSequenceKeypoint.new(.08,.8),NumberSequenceKeypoint.new(.16,.28),
                    NumberSequenceKeypoint.new(.19,.8),NumberSequenceKeypoint.new(.26,.38),
                    NumberSequenceKeypoint.new(.3,.82),NumberSequenceKeypoint.new(1,1)}))
                strand.Name="Drifter"
                strand.CurveSize0=3
                strand.CurveSize1=2
                strand.Segments=16
                strand.Brightness=2.6
                table.insert(layers,{beam=strand,a=a,b=b,seed=rng:NextNumber(0,58)})
            end
        end
    end
    local api={}
    function api.update(s)
        target=s.depth or 0
        outside=s.outside==true
        visible=s.alive~=false and not (s.cameraView or s.searchlightView or s.jellyBloom or s.phase=="Surface")
        if root and not root:IsDescendantOf(workspace) then api.reset() return end
        if not folder and visible then
            local site=workspace:FindFirstChild("Thalassa")
            local envelope=site and site:FindFirstChild("ShipEnvelope")
            if not envelope then return end
            build(envelope)
        end
        if not visible and folder and folder.Parent then
            folder.Parent=nil
            for _,item in layers do
                if item.dust then item.dust.Enabled=false item.dust:Clear() end
            end
        end
        if visible and not folder.Parent then folder.Parent=workspace end
    end
    function api.step(dt)
        if not visible or not root or not root.Parent then return end
        elapsed+=dt
        if elapsed<due then return end
        due=elapsed+.075
        depth=if depth and math.abs(target-depth)<80 then depth+(target-depth)*.35 else target
        local shelf=math.clamp(depth/1000,0,1)
        local midnight=math.clamp((depth-1000)/3000,0,1)
        local trench=math.clamp((depth-4000)/3000,0,1)
        local water=C(9,107,139):Lerp(C(14,54,103),shelf):Lerp(C(11,22,48),midnight):Lerp(C(5,8,18),trench)
        local daylight=C(134,232,233):Lerp(C(48,112,185),shelf):Lerp(C(3,6,16),midnight)
        local glow=C(82,208,226):Lerp(C(156,112,247),midnight):Lerp(C(255,117,63),trench)
        for _,item in layers do
            local beam=item.beam
            if item.dust then
                item.dust.Enabled=true
                if item.tint~=glow then item.tint=glow item.dust.Color=ColorSequence.new(glow) end
            elseif item.water then
                if item.tint~=water then
                    item.tint=water
                    beam.Color=ColorSequence.new(water:Lerp(daylight,.5),water:Lerp(C(0,0,0),.92))
                end
                beam.Enabled=not outside
            elseif item.start then
                beam.Enabled=depth<4000
                if beam.Enabled then
                    if item.tint~=daylight then item.tint=daylight beam.Color=ColorSequence.new(daylight) end
                    beam.Attachment0.Position=item.start+item.axis*math.sin(elapsed*.22+item.seed)*1.9
                end
            else
                local y=(item.seed+depth*.083+elapsed*.51)%58-23
                beam.Enabled=depth>650 and y<33 and y> -22
                if beam.Enabled then
                    local lift=V(0,y,0)
                    beam.Attachment0.Position=item.a+lift
                    beam.Attachment1.Position=item.b+lift+V(math.sin(elapsed*.35+item.seed),0,0)
                    local fade=math.clamp(math.min((depth-650)/550,(y+22)/8,(33-y)/8),0,1)
                    beam.Color=ColorSequence.new(C(1,2,5):Lerp(glow,fade))
                end
            end
        end
    end
    function api.reset()
        if folder then folder:Destroy() end
        for _,a in points do a:Destroy() end
        for _,pane in panes do
            if pane.Parent and pane.Material==Enum.Material.SmoothPlastic then pane.Material=Enum.Material.Glass end
        end
        for _,gui in fittings do gui:Destroy() end
        table.clear(fittings)
        table.clear(panes)
        table.clear(points)
        table.clear(layers)
        root,folder,depth,visible=nil,nil,nil,false
    end
    return api
end

return Sea
