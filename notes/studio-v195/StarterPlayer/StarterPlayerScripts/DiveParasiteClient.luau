local Players = game:GetService("Players")
local Actions = game:GetService("ContextActionService")
local Input = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local UI = require(script.Parent.DiveClientStyle)
local LaserPose = require(script.Parent.DiveLaserPose)

local Client = {}
local alphabet = "XEDFGHBC"
local gamepadKeys = {"DPadUp","DPadRight","DPadDown","DPadLeft","ButtonX","ButtonY","ButtonB","ButtonA"}
local gamepadLabels = {"↑","→","↓","←","X","Y","B","A"}
local binding = "KestrelLatchSequence"
local cameraBinding = "KestrelEmergenceView"
local off = UDim2.fromOffset
local c = UI.c

function Client.start(remote,onActiveChanged)
    local player = Players.LocalPlayer
    local gui = UI.make("ScreenGui", player:WaitForChild("PlayerGui"), {
        Name="DiveVitals", ResetOnSpawn=false, Enabled=false, DisplayOrder=11,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    })
    local message=UI.label(gui,"",15,c.white,UI.bold,UDim2.new(.5,0,.79,0),UDim2.new(.8,0,0,37),Enum.TextXAlignment.Center)
    message.Name,message.AnchorPoint,message.Visible="Dressing notice",Vector2.new(.5,.5),false
    UI.make("UISizeConstraint",message,{MaxSize=Vector2.new(395,37)})
    message.BackgroundColor3,message.BackgroundTransparency=c.sea,.12
    UI.edge(message)
    local messageUntil=0

    local vision = UI.make("ScreenGui",gui.Parent,{
        Name="DiveHealthVision", ResetOnSpawn=false, Enabled=false, DisplayOrder=8,
        ScreenInsets=Enum.ScreenInsets.None, ClipToDeviceSafeArea=false
    })
    local deepShade=Color3.fromRGB(2,6,10)
    local hurtTint=Color3.fromRGB(146,19,31)
    local vignette=UI.frame(vision,deepShade,nil,nil,1)
    vignette.Name="Health vignette"
    UI.make("UIGradient",vignette,{
        Type=Enum.GradientType.Radial,
        Transparency=NumberSequence.new({
            NumberSequenceKeypoint.new(0,1),
            NumberSequenceKeypoint.new(.53,1),
            NumberSequenceKeypoint.new(.72,.82),
            NumberSequenceKeypoint.new(.89,.36),
            NumberSequenceKeypoint.new(1,0),
        }),
    })
    local injuryBlur=UI.make("BlurEffect",nil,{Name="BleedingVisionBlur",Enabled=false,Size=0})
    local opacity,targetOpacity,targetBlur=0,0,0
    local targetTint=deepShade

    local vitals = UI.frame(gui,c.sea,UDim2.new(0,14,1,-94),off(146,38),.15)
    vitals.AnchorPoint=Vector2.new(0,1)
    UI.edge(vitals)
    local reading = UI.label(vitals,"",13,c.white,UI.mono,off(9,0),off(128,25))
    local healthTrack = UI.frame(vitals,c.line,off(9,26),off(128,4))
    local healthBar = UI.frame(healthTrack,c.green)
    local function placeVitals()
        local camera=workspace.CurrentCamera
        local compact=camera and camera.ViewportSize.X<670
        vitals.Position=if compact then UDim2.new(0,7,.59,0) else UDim2.new(0,14,1,-94)
    end
    local viewportConnection
    local function watchViewport()
        if viewportConnection then viewportConnection:Disconnect() end
        local camera=workspace.CurrentCamera
        injuryBlur.Parent=camera
        if camera then viewportConnection=camera:GetPropertyChangedSignal("ViewportSize"):Connect(placeVitals) end
        placeVitals()
    end
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchViewport)
    watchViewport()
    local card = UI.frame(gui,c.sea,UDim2.fromScale(.5,.56),UDim2.new(.88,0,0,182),.03)
    card.AnchorPoint = Vector2.new(.5,.5)
    UI.make("UISizeConstraint",card,{MaxSize=Vector2.new(520,182)})
    UI.edge(card,c.orange)
    card.Visible = false
    UI.label(card,"BREAK THE GRIP",18,c.orange,UI.bold,off(12,6),off(210,27))
    local clock = UI.label(card,"",15,c.white,UI.mono,UDim2.new(1,-89,0,6),off(76,27),Enum.TextXAlignment.Right)
    local timer = UI.frame(card,c.orange,off(0,0),UDim2.new(1,0,0,2))
    local hint = UI.label(card,"",13,c.soft,UI.body,off(12,36),UDim2.new(1,-24,0,20))
    local row = UI.frame(card,c.sea,off(10,63),UDim2.new(1,-20,0,40),1)
    local pad = UI.frame(card,c.sea,off(10,113),UDim2.new(1,-20,0,60),1)
    local sequence, nextIndex, deadline, duration = "",1,0,1
    local rescueUntil,rescueHost=0,nil
    local rescueLabel=UI.label(gui,"",15,c.orange,UI.bold,UDim2.fromScale(.5,.74),UDim2.new(.86,0,0,34),
        Enum.TextXAlignment.Center)
    rescueLabel.AnchorPoint=Vector2.new(.5,.5)
    rescueLabel.TextWrapped=true
    rescueLabel.Visible=false
    local emerging=false
    local emergenceLabel=UI.label(gui,"RIFT SKATER EMERGING",16,c.orange,UI.bold,
        UDim2.fromScale(.5,.20),UDim2.new(.8,0,0,28),Enum.TextXAlignment.Center)
    emergenceLabel.AnchorPoint=Vector2.new(.5,.5)
    emergenceLabel.TextStrokeColor3=c.black
    emergenceLabel.TextStrokeTransparency=.24
    emergenceLabel.Visible=false
    local torsoVisibility={}
    local function clearView()
        Run:UnbindFromRenderStep(cameraBinding)
        for part,opacity in torsoVisibility do
            if part.Parent then part.LocalTransparencyModifier=opacity end
        end
        table.clear(torsoVisibility)
        if emerging then
            emerging=false
            emergenceLabel.Visible=false
            if onActiveChanged then onActiveChanged() end
        end
    end
    local function ease(t)
        t=math.clamp(t,0,1)
        return t*t*(3-2*t)
    end
    local function showEmergence(startedAt,length)
        length=length or 3.35
        local character=player.Character
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local initialView
        clearView()
        emerging=true
        emergenceLabel.Visible=true
        if onActiveChanged then onActiveChanged() end
        Run:BindToRenderStep(cameraBinding,Enum.RenderPriority.Camera.Value+1,function()
            local camera=workspace.CurrentCamera
            local elapsed=workspace:GetServerTimeNow()-startedAt
            if player.Character~=character or not root.Parent or elapsed>=length then
                clearView()
                return
            end
            if not gui.Enabled or not camera or camera.CameraType~=Enum.CameraType.Custom then return end
            initialView=initialView or root.CFrame:ToObjectSpace(camera.CFrame)
            local stable=root.CFrame*initialView
            local target=(root.CFrame*CFrame.new(0,-.13,-2.05)).Position
            local position=stable.Position+root.CFrame.LookVector*.28+root.CFrame.UpVector*.07
            local look=CFrame.lookAt(position,target)
            local blendIn=ease(elapsed/.46)
            local blendOut=ease((elapsed-(length-.82))/.82)
            local framing=blendIn*(1-blendOut)
            camera.CFrame=stable:Lerp(look,framing)
            for _,name in {"UpperTorso","LowerTorso","Torso"} do
                local part=character:FindFirstChild(name)
                if part and part:IsA("BasePart") then
                    if torsoVisibility[part]==nil then torsoVisibility[part]=part.LocalTransparencyModifier end
                    part.LocalTransparencyModifier=torsoVisibility[part]*(1-framing)
                end
            end
        end)
    end
    local boundKeys, letters, symbols = {},{},{}
    local function key(letter)
        if gui.Enabled and card.Visible and workspace:GetServerTimeNow() < deadline then
            remote:FireServer("Key",letter)
        end
    end
    for i=1,#alphabet do
        local letter = alphabet:sub(i,i)
        for _,code in {Enum.KeyCode[letter],Enum.KeyCode[gamepadKeys[i]]} do
            table.insert(boundKeys,code)
            letters[code]=letter
        end
        symbols[letter]=gamepadLabels[i]
        local button = UI.button(pad,letter,"Key"..letter,c.raised,c.white,function() key(letter) end)
        button.Position=UDim2.fromScale((i-1)%4/4,math.floor((i-1)/4)/2)
        button.Size=UDim2.new(.25,-3,.5,-3)
        button.Selectable=false
    end
    local function repaint()
        local isPad=Input:GetLastInputType().Name:match("^Gamepad")~=nil
        pad.Visible=Input.TouchEnabled and not isPad
        card.Size=UDim2.new(.88,0,0,pad.Visible and 182 or 114)
        hint.Text=if isPad then "Press the controller sequence in order" elseif pad.Visible then "Tap the keys in order" else "Type the keys in order"
        for i,cell in row:GetChildren() do
            local index=tonumber(cell.Name)
            local letter=sequence:sub(index,index)
            cell.Text=if isPad then symbols[letter] else letter
            cell.BackgroundColor3=if index==nextIndex then c.orange elseif index<nextIndex then c.raised else c.panel
            cell.TextColor3=if index==nextIndex then c.black elseif index<nextIndex then c.green else c.white
        end
    end
    local function finish()
        local wasVisible=card.Visible
        if wasVisible then Actions:UnbindAction(binding) end
        card.Visible=false
        row:ClearAllChildren()
        if wasVisible and onActiveChanged then onActiveChanged() end
    end
    remote.OnClientEvent:Connect(function(kind,value,expires,host)
        if kind=="HatchRescued" then
            if host==rescueHost then rescueUntil=0;rescueLabel.Visible=false end
            return
        end
        if kind=="HatchWarning" or kind=="HatchRescue" then
            rescueUntil,rescueHost=expires,host
            rescueLabel.Text=if kind=="HatchRescue" then "USE THE RESCUE AXE ON "..value
                elseif value=="" then "Something is moving under your suit. Get near the crew."
                else value.." needs help. Get the rescue axe ready."
            rescueLabel.Visible=gui.Enabled and not card.Visible
            return
        end
        if kind=="Emergence" then showEmergence(value,expires) return end
        if kind=="LatchEnd" then finish() return end
        if kind=="LatchProgress" and card.Visible then nextIndex=value repaint() return end
        if kind~="Latch" then return end
        finish()
        sequence,nextIndex,deadline=value,1,expires
        duration=math.max(.01,deadline-workspace:GetServerTimeNow())
        for i=1,#sequence do
            local cell=UI.label(row,"",19,c.white,UI.mono,UDim2.fromScale((i-1)/#sequence,0),UDim2.new(1/#sequence,-3,1,0),Enum.TextXAlignment.Center)
            cell.Name=tostring(i)
            cell.BackgroundTransparency=0
        end
        card.Visible=true
        if onActiveChanged then onActiveChanged() end
        repaint()
        Actions:BindActionAtPriority(binding,function(_,state,object)
            if state==Enum.UserInputState.Begin then key(letters[object.KeyCode]) end
            return Enum.ContextActionResult.Sink
        end,false,4000,table.unpack(boundKeys))
    end)
    Input.LastInputTypeChanged:Connect(function() if card.Visible then repaint() end end)
    local observed, tool, activation, dressingReply, added, removed, healthChanged, maxChanged
    local function refreshVision()
        if not gui.Enabled or not observed or observed.Health<=0 then
            opacity,targetOpacity,targetBlur=0,0,0
            vision.Enabled=false
            injuryBlur.Enabled,injuryBlur.Size=false,0
            return
        end

        local health=math.clamp(observed.Health/math.max(1,observed.MaxHealth),0,1)
        if player:GetAttribute("DiveBleeding")==true then
            local severity=(1-health)^1.3
            targetOpacity,targetBlur,targetTint=.22+.69*severity,1.5+22*severity,deepShade
        else
            -- A low-health tint is independent of bleeding and never adds blur.
            local severity=math.clamp((.8-health)/.8,0,1)^1.65
            targetOpacity,targetBlur,targetTint=.59*severity,0,hurtTint
            injuryBlur.Enabled,injuryBlur.Size=false,0
        end
        if not vision.Enabled then vignette.BackgroundColor3=targetTint end
    end

    local function refreshHealth()
        refreshVision()
        if not observed then vitals.Visible=false return end
        vitals.Visible=observed.Health>0
        local bleeding=player:GetAttribute("DiveBleeding")
        reading.Text=(if bleeding then "BLEEDING  " else "HEALTH  ")..math.ceil(observed.Health)
        reading.TextColor3=if bleeding then c.red else c.white
        healthBar.Size=UDim2.fromScale(math.clamp(observed.Health/math.max(1,observed.MaxHealth),0,1),1)
        healthBar.BackgroundColor3=if player:GetAttribute("DiveBleeding") or observed.Health<=30 then c.red else c.green
        if observed.Health<=0 then finish() end
    end
    local function watch(character)
        clearView()
        finish()
        for _,connection in {activation,dressingReply,added,removed,healthChanged,maxChanged} do connection:Disconnect() end
        observed,tool,activation,dressingReply,added,removed,healthChanged,maxChanged=nil,nil,nil,nil,nil,nil,nil,nil
        refreshHealth()
        local function childAdded(child)
            if child:IsA("Humanoid") then
                observed=child
                healthChanged=child.HealthChanged:Connect(refreshHealth)
                maxChanged=child:GetPropertyChangedSignal("MaxHealth"):Connect(refreshHealth)
                refreshHealth()
            elseif child:IsA("Tool") and child:GetAttribute("DiveMedicalKind") then
                if activation then activation:Disconnect() end
                tool=child
                if dressingReply then dressingReply:Disconnect();dressingReply=nil end
                if child:GetAttribute("DiveMedicalKind")=="Bandage" then
                    local response=child:FindFirstChild("Aim")
                    if response then
                        dressingReply=response.OnClientEvent:Connect(function(kind,value)
                            if kind=="DressingNotice" then
                                message.Text,message.Visible=value,true
                                messageUntil=os.clock()+2.8
                            end
                        end)
                    end
                end
                activation=child.Activated:Connect(function()
                    local camera=workspace.CurrentCamera
                    local aim=child:FindFirstChild("Aim")
                    if not (gui.Enabled and not card.Visible and not emerging and camera and aim and child.Parent==character) then return end
                    aim:FireServer(LaserPose.aimPoint(character,camera))
                end)
            end
        end
        added=character.ChildAdded:Connect(childAdded)
        removed=character.ChildRemoved:Connect(function(child)
            if child~=tool then return end
            if activation then activation:Disconnect() end
            if dressingReply then dressingReply:Disconnect() end
            activation,dressingReply,tool=nil,nil,nil
        end)
        for _,child in character:GetChildren() do childAdded(child) end
    end
    player.CharacterAdded:Connect(watch)
    if player.Character then watch(player.Character) end
    LaserPose.start(function() return gui.Enabled and not card.Visible and not emerging end)
    player:GetAttributeChangedSignal("DiveBleeding"):Connect(refreshHealth)
    gui:GetPropertyChangedSignal("Enabled"):Connect(refreshVision)
    Run.RenderStepped:Connect(function(dt)
        if message.Visible and (not gui.Enabled or os.clock()>=messageUntil) then message.Visible=false end
        if targetOpacity>0 or opacity>.002 then
            local step=1-math.exp(-dt*10)
            opacity+=(targetOpacity-opacity)*step
            vignette.BackgroundTransparency=1-opacity
            vignette.BackgroundColor3=vignette.BackgroundColor3:Lerp(targetTint,step)
            vision.Enabled=opacity>.002
            if targetBlur>0 then
                injuryBlur.Size+=(targetBlur-injuryBlur.Size)*step
                injuryBlur.Enabled=true
            end
        elseif vision.Enabled then
            vision.Enabled=false
        end
        local now=workspace:GetServerTimeNow()
        rescueLabel.Visible=gui.Enabled and not card.Visible and now<rescueUntil
        if not card.Visible then return end
        local remaining=math.max(0,deadline-now)
        timer.Size=UDim2.new(math.clamp(remaining/duration,0,1),0,0,2)
        clock.Text=string.format("%.1f s",remaining)
    end)
    return {isActive=function() return card.Visible or emerging end,setDiveActive=function(_,active)
        gui.Enabled=active
        if not active then finish(); rescueUntil=0; rescueLabel.Visible=false end
    end}
end

return Client
