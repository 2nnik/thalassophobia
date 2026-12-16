-- One live crew order. The full procedures stay in the Trench Profile guide.
local Stillwater=require(script.Parent:WaitForChild("DiveStillwater"))
local Passage=require(script.Parent:WaitForChild("DivePassage"))
local InputService=game:GetService("UserInputService")
local player=game:GetService("Players").LocalPlayer
local UI=require(script.Parent:WaitForChild("DiveClientStyle"))
local c,off=UI.c,UDim2.fromOffset

return function(gui,input,notify)
    local api={action=nil}
    local last,started,restored=nil,false,false
    local sent=0
    local frame=UI.frame(gui,c.sea,nil,off(252,75),.18)
    frame.Name="DiveGuide"
    frame.Visible=false
    UI.edge(frame,c.grid)
    local edge=UI.frame(frame,c.green,nil,UDim2.new(0,2,1,0))
    local header=UI.label(frame,"",12,c.green,UI.mono,off(12,3),off(140,20))
    local title=UI.label(frame,"",15,c.white,UI.bold,off(12,22),off(232,23))
    local detail=UI.label(frame,"",12,c.soft,UI.body,off(12,45),off(232,23))
    local hide=UI.button(frame,"","HideGuide",c.sea,c.soft,function() api.toggle() end)
    hide.BackgroundTransparency,hide.Font,hide.TextSize=1,UI.mono,11
    hide.AnchorPoint,hide.Position,hide.Size=Vector2.new(1,0),UDim2.new(1,-10,0,0),off(98,28)
    hide.TextXAlignment=Enum.TextXAlignment.Right
    hide.Selectable=false

    local markings={}
    local function clearRoute()
        for _,symbol in markings do symbol:Destroy() end
        table.clear(markings)
    end
    local function markRoute()
        local site=workspace:FindFirstChild("Thalassa")
        local hull=site and site:FindFirstChild("Pressure hull • Survey refit")
        local doors=hull and hull:FindFirstChild("Kestrel pressure doors")
        if not doors then return end
        for _,door in doors:GetChildren() do
            local panel=door:FindFirstChild("Pressure header")
            if not panel then continue end
            for _,face in panel:GetChildren() do
                if face:IsA("SurfaceGui") and face.Face==Enum.NormalId.Front and not markings[face] then
                    local sign=UI.label(face,"▲    AFT   /   DRIVE    ▲",16,c.orange,UI.mono,
                        UDim2.fromScale(0,.76),UDim2.fromScale(1,.21),Enum.TextXAlignment.Center)
                    sign.Name="DriveRoute"
                    sign.TextScaled=true
                    markings[face]=sign
                end
            end
        end
    end

    local function render()
        local s=last
        local size=gui.AbsoluteSize
        local narrow=size.X<670
        local short=size.Y<420
        frame.Visible=s~=nil and player:GetAttribute("DiveGuideOff")==false and s.alive~=false
            and not (s.cameraView or s.searchlightView or s.breachRepair or s.cleaning)
        api.action=nil
        if not frame.Visible then clearRoute() return end
        local tag,taskName,hint,action=Passage.order(s,started,restored)
        if s.incidentOrder then
            local order=s.incidentOrder
            tag,taskName,hint,action=order.tag,order.title,order.hint,nil
        end
        local assisted=s.difficulty=="Normal" or s.difficulty=="Easy"
        api.action=if assisted or (s.fault or 0)<=0 then action else nil
        if action=="Engine" then markRoute() else clearRoute() end
        local color=if s.incidentOrder or (s.fault or 0)>0 or s.carryingArtifact then c.orange else c.green
        edge.BackgroundColor3,header.TextColor3=color,color
        header.Text,title.Text,detail.Text=tag,taskName,hint
        frame.Position=if narrow then off(7,if short then 135 else 188) else off(14,70)
        if narrow and short and (s.outside or s.systemsOffline or (s.planks or 0)>0 or s.extinguisherEquipped) then
            frame.Position=off(7,188)
        end
        frame.Size=off(252,short and 47 or 75)
        detail.Visible=not short
        local device=InputService:GetLastInputType()
        hide.Text=if device==Enum.UserInputType.Touch then "TAP TO HIDE"
            elseif device.Name:match("^Gamepad") then "D-PAD UP  HIDE" else "H  HIDE"
    end

    -- Saved on the server, so it stays hidden on later dives. Debounced: one save per burst of toggles.
    local function save(value)
        player:SetAttribute("DiveGuideOff",value)
        sent+=1
        local id=sent
        task.delay(2,function() if id==sent then input:FireServer("Guide",value) end end)
    end
    function api.toggle()
        if not last or player:GetAttribute("DiveGuideOff")==nil then return end
        local hidden=player:GetAttribute("DiveGuideOff")==false
        save(hidden)
        if hidden then
            local device=InputService:GetLastInputType()
            notify(if device==Enum.UserInputType.Touch then "Objective hidden."
                elseif device.Name:match("^Gamepad") then "Objective hidden. Press D-pad up to show it again."
                else "Objective hidden. Press H to show it again.")
        end
        render()
    end
    function api.update(s)
        Stillwater.update(s.eyeSide,s.eyeStart)
        if last and (last.fault or 0)>0 and (s.fault or 0)<=0 then restored=true end
        if s.engine then restored=false end
        started=started or s.engine==true or (s.depth or 0)>0
        local surfaced=s.phase=="Surface" and (not last or last.phase~="Surface")
        last=s
        render()
        if surfaced and player:GetAttribute("DiveGuideOff")==false then
            local id=sent
            task.delay(6,function()
                if sent==id and last and last.phase=="Surface" then save(true) render() end
            end)
        end
    end
    function api.reset()
        Stillwater.update(nil)
        last,started,restored=nil,false,false
        render()
    end
    InputService.InputBegan:Connect(function(key,processed)
        if not processed and (key.KeyCode==Enum.KeyCode.H or key.KeyCode==Enum.KeyCode.DPadUp) then api.toggle() end
    end)
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(render)
    player:GetAttributeChangedSignal("DiveGuideOff"):Connect(render)
    return api
end

