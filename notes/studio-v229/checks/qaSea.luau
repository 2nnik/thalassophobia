assert(game.PlaceId==133428803360145 and not game:GetService("RunService"):IsRunning(),"Expected Thalassa Edit")
local src=game.StarterPlayer.StarterPlayerScripts
local root=Instance.new("Folder")
local world=Instance.new("Folder",root) world.Name="Thalassa"
local ship=Instance.new("Part",world) ship.Name="ShipEnvelope"
local s=src.DiveSeascape.Source:gsub('local UI=require[^\n]+','local workspace,UI=...')
local sea=assert(loadstring(s))(root,assert(loadstring(src.DiveClientStyle.Source))()).new()
local function update(p)
 sea.update(p) sea.step(.1)
 local group=root:FindFirstChild("Kestrel water column")
 local skin,sun,drift=0,0,0
 if group then for _,b in group:GetChildren() do
  if b.Enabled then
   if b.Name=="Scattered daylight" then skin+=1 elseif b.Name=="Shaft" then sun+=1 elseif b.Name=="Drifter" then drift+=1 end
  end
 end end
 local particles=ship:FindFirstChild("Plankton",true)
 return skin,sun,drift,particles and particles.Enabled
end
local skin,sun,_,dust=update({depth=0}) assert(skin==3 and sun==27 and dust)
skin,sun=update({depth=800,outside=true}) assert(skin==0 and sun==27)
local _,deepSun,deepDrift=update({depth=7000,outside=true}) assert(deepSun==0 and deepDrift>0)
for _,k in {"cameraView","searchlightView","jellyBloom"} do
 local _,_,_,on=update({[k]=true}) assert(not on and not root:FindFirstChild("Kestrel water column"),k)
 assert(update({depth=100})==3)
end
update({phase="Surface"}) assert(not root:FindFirstChild("Kestrel water column"))
sea.reset() assert(#ship:GetChildren()==0) root:Destroy()
return "dive, EVA, depth, CCTV, searchlight, bloom, surface and cleanup OK"
