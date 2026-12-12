-- First-dive checklist: the dive's objectives in order, ticked from the same snapshot the HUD uses.
-- Objectives only. How to beat a threat stays Easy-only, as in the GDD.
local InputService=game:GetService("UserInputService")
local player=game:GetService("Players").LocalPlayer
local UI=require(script.Parent:WaitForChild("DiveClientStyle"))
local c,off=UI.c,UDim2.fromOffset
local WIDTH,ROW=252,20

-- action: the station prompt DiveClient outlines in amber while the step is current.
local steps={
    {text="Start the engine",detail="Propulsion console, Drive / Wet Lab",action="Engine",done=function(s) return s.engine end},
    {text="Turn on the sonar",detail="Echo sounder, on the bridge",action="Sonar",done=function(s) return s.sonarOn end},
    {text="Reach the seabed",detail="Keep the hull sealed and the power up",milestone=true,
        done=function(s) return s.phase~="Descent" end},
    {text="Go out the airlock",detail="Starboard side, Suit Up / Airlock",action="Airlock",milestone=true,
        done=function(s) return s.phase=="Bottom" and s.outside end},
    -- The Pursuer wakes on pickup, so this ticks for the whole crew, not only the carrier.
    {text="Grab the artifact",detail="Follow the beacon on the seabed",action="Artifact",milestone=true,
        done=function(s) return s.phase=="Bottom" and (s.pursuer or 0)>0 end},
    {text="Bring it back aboard",detail="Hurry. Something woke up",action="Return",milestone=true,
        done=function(s) return s.phase=="Ascent" or s.phase=="Surface" end},
    {text="Return to the surface",detail="Keep the engine running",milestone=true,done=function(s) return s.phase=="Surface" end},
}

return function(gui,input,notify)
    local api={action=nil}
    local ticked,last={},nil
    local sent=0
    local frame=UI.frame(gui,c.sea,nil,nil,.13)
    frame.Name="DiveGuide"
    frame.Visible=false
    UI.edge(frame)
    UI.label(frame,"FIRST DIVE",11,c.green,UI.mono,off(12,5),off(110,18))
    local hide=UI.button(frame,"","HideGuide",c.sea,c.soft,function() api.toggle() end)
    hide.BackgroundTransparency,hide.Font,hide.TextSize=1,UI.mono,11
    hide.AnchorPoint,hide.Position,hide.Size=Vector2.new(1,0),UDim2.new(1,-12,0,0),off(112,28)
    hide.TextXAlignment=Enum.TextXAlignment.Right
    hide.Selectable=false
    local rows={}
    for i in steps do rows[i]=UI.label(frame,"",14,c.white,UI.body) end
    local detail=UI.label(frame,"",12,c.orange,UI.body)
    detail.TextWrapped,detail.TextTruncate=true,Enum.TextTruncate.None

    local function render()
        local current
        for i in steps do if not ticked[i] then current=i break end end
        local shown=last~=nil and player:GetAttribute("DiveGuideOff")==false
            and last.alive~=false and not last.cameraView and not last.searchlightView
        frame.Visible=shown
        api.action=if shown and current then steps[current].action else nil
        if not shown then return end
        local size=gui.AbsoluteSize
        -- Phones: only the current step, below the depth panel (and the message panel on narrow screens).
        local compact=size.X<670 or size.Y<420
        frame.Position=if size.X<670 then off(7,190) else off(14,70)
        local y=27
        for i,step in steps do
            local row=rows[i]
            row.Visible=not compact or i==(current or #steps)
            if row.Visible then
                row.Position,row.Size=off(12,y),off(WIDTH-24,ROW)
                row.Text=(if ticked[i] then "✓  " elseif i==current then "›  " else "    ")..step.text
                row.Font=if i==current then UI.bold else UI.body
                row.TextColor3=if ticked[i] then c.green elseif i==current then c.white else c.soft
                y+=ROW
                if i==current then
                    detail.Position,detail.Size=off(30,y-2),off(WIDTH-40,ROW)
                    y+=ROW
                end
            end
        end
        detail.Visible=current~=nil
        detail.Text=if current then steps[current].detail else ""
        frame.Size=off(WIDTH,y+8)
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
            notify(if device==Enum.UserInputType.Touch then "Checklist hidden."
                elseif device.Name:match("^Gamepad") then "Checklist hidden. Press D-pad up to show it again."
                else "Checklist hidden. Press H to show it again.")
        end
        render()
    end
    function api.update(s)
        last=s
        local finished=ticked[#steps]
        for i,step in steps do
            if not ticked[i] and step.done(s) then
                ticked[i]=true
                -- A later milestone means the crew already did everything before it.
                if step.milestone then for before=1,i do ticked[before]=true end end
            end
        end
        render()
        if ticked[#steps] and not finished and player:GetAttribute("DiveGuideOff")==false then
            -- Keep the full list on screen for a moment before it is put away for good.
            task.delay(6,function() save(true) render() end)
        end
    end
    function api.reset()
        last=nil
        table.clear(ticked)
        render()
    end
    InputService.InputBegan:Connect(function(key,processed)
        if not processed and (key.KeyCode==Enum.KeyCode.H or key.KeyCode==Enum.KeyCode.DPadUp) then api.toggle() end
    end)
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(render)
    player:GetAttributeChangedSignal("DiveGuideOff"):Connect(render)
    return api
end
