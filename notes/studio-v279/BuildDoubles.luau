local rs=game.ReplicatedStorage
assert(not rs:FindFirstChild("DiveStuntDoubles"))
local library=Instance.new("Folder")
library.Name="DiveStuntDoubles"
for _,name in {"Leviathan","GiantSquid","Kestrel"} do
 local m=Instance.new("Model") m.Name=name
 local src=if name=="Kestrel" then workspace.Thalassa:FindFirstChild("Kestrel Blender finish",true) else workspace.Thalassa.Contacts[name]
 local pivot=if name=="Kestrel" then src:FindFirstChild("Kestrel shell__ivory").Position else src.PrimaryPart.Position
 local cf=if name=="Kestrel" then CFrame.new(pivot) else src.PrimaryPart.CFrame
 for _,p in src:GetDescendants() do
  if not p:IsA("MeshPart") then continue end
  if name=="Kestrel" and not (p.Name:match("^Kestrel shell") or p.Name:match("^Kestrel glass") or p.Name:match("^Kestrel fittings")) then continue end
  if name=="GiantSquid" and (p.Name:match("Arm") or p.Name:match("Tentacle")) then continue end
  local c=p:Clone()
  for _,child in c:GetChildren() do if not child:IsA("SurfaceAppearance") then child:Destroy() end end
  c.Anchored,c.CanCollide,c.CanTouch,c.CanQuery,c.CastShadow=true,false,false,false,false
  c.CFrame=cf:ToObjectSpace(p.CFrame)
  c.LocalTransparencyModifier=0
  c.Parent=m
 end
 local root=Instance.new("Part") root.Name="Pivot" root.Transparency=1 root.CFrame=CFrame.identity
 root.Anchored,root.CanCollide,root.CanTouch,root.CanQuery=true,false,false,false
 root.Parent=m m.PrimaryPart=root
 m.Parent=library
end
library.Parent=rs
game.ChangeHistoryService:SetWaypoint("Cache cinematic surfaces for streaming")
return #library:GetDescendants()
