assert(game.PlaceId==133428803360145 and not game:GetService("RunService"):IsRunning(),"Expected Thalassa Edit")
local code=game.ServerScriptService.DiveCabinArt.Source
local install=assert(loadstring(code))()
local function add(p,c,n) local o=Instance.new(c) o.Name=n o.Parent=p return o end
local w=Instance.new("Folder")
local h=add(w,"Folder","Pressure hull • Survey refit")
local f=add(w,"Part","ShipEnvelope") f.CFrame=workspace.Thalassa.ShipEnvelope.CFrame
local shell=add(add(w,"Folder","Ocean"),"Folder","Pelagic darkness")
local wall=add(shell,"Part","Ocean backdrop") local g=add(wall,"SurfaceGui","Pelagic scattering")
for i=1,4 do local m=add(h,"Part","Canvas mattress") m.CFrame=f.CFrame*CFrame.new(i,-1,0) end
for i=1,3 do local p=add(h,"Part","Drying locker door") p.CFrame=f.CFrame*CFrame.new(12,-2,-1.5-(i-1)*3.6) end
install(w) install(w)
local count,lights,bounce,signs,covers,lockers,printCount=0,0,0,0,0,0,0
for _,p in h["K04 • Yard finish"]:GetDescendants() do
 if p:IsA("BasePart") then assert(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch and not p.CastShadow,p.Name) count+=1 end
 if p:IsA("Light") then assert(p.Parent.Name=="Work lamp" and p:GetAttribute("OutputScale") and not p.Shadows) lights+=1 if p.Parent.Transparency==1 then bounce+=1 end end
 if p.Name=="Number board" then assert(p.Enamel.TextLabel.Text:match("^0[1-5]$")) signs+=1 end
 if p.Name=="Wool cover" then covers+=1 end
 if p.Name=="Locker ID" then lockers+=1 end
 if p.Name=="Shore leave" then printCount+=1 end
end
assert(signs==8 and lights==12 and bounce==8 and covers==4 and lockers==3 and printCount==1)
wall.Transparency=1 task.wait() assert(not g.Enabled) wall.Transparency=0 task.wait() assert(g.Enabled)
w:Destroy()
return {decor=count,lights=lights,bounce=bounce,signs=signs,covers=covers,lockers=lockers,backdrop="off/on",poster=printCount}
