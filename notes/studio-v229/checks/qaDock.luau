assert(game.PlaceId==133428803360145 and not game:GetService("RunService"):IsRunning(),"Expected Thalassa Edit")
local root=Instance.new("Folder")
local bunker=Instance.new("Folder",root) bunker.Name="Lobby bunker"
local clusters={}
for _,p in workspace["Lobby bunker"]:GetDescendants() do
 if p:IsA("BasePart") and (p.Name=="Cell lamp" or p.Name=="Status sign" or p.Parent.Name=="Lights" or p.Parent.Name=="Meshes") then
  local g=clusters[p.Parent.Name] or Instance.new("Folder",bunker) g.Name=p.Parent.Name clusters[g.Name]=g
  local q=Instance.new("Part",g) q.Name=p.Name q.Size=p.Size q.CFrame=p.CFrame
  for _,l in p:GetChildren() do if l:IsA("Light") then l:Clone().Parent=q end end
 end
end
local fn=assert(loadstring("local workspace=...\n"..game.ServerScriptService.DiveDockFinish.Source))
fn(root) fn(root)
local lane,parts,lights=0,0,0
for _,p in bunker["Site 7 briefing"]:GetDescendants() do
 if p:IsA("BasePart") then parts+=1 assert(not p.CanTouch and not p.CanQuery and not p.CanCollide and p.Anchored) end
 if p.Name=="Lane number" then lane+=1 local sign=clusters["Cell"..tonumber(p.SurfaceGui.TextLabel.Text)]["Status sign"] assert(math.abs(p.Position.Z-sign.Position.Z)<.01 and p.Position.X*sign.Position.X>0) end
 if p.Name=="Holding lamp" then lights+=1 end
end
assert(lane==8 and lights==8)
local value=clusters.Cell1["Cell lamp"]:FindFirstChildWhichIsA("Light").Brightness
root:Destroy() return {lanes=lane,decor=parts,lamps=lights,cellBrightness=value}
