local Incidents=assert(loadstring(game.ServerScriptService.DiveIncidents.Source))()
local Dive=assert(loadstring(game.ServerScriptService.DiveSimulation.Source))()
local o={}
for _,diff in {"Easy","Normal","Hard","Nightmare"} do
 local counts={0,0,0,0,0}
 local bell=0
 for seed=1,40 do
 local rng=Random.new(seed)
 local d=Incidents.new(rng)
 local s=Dive.new(diff,2,{},rng)
 local clears={}
 local aboard={a=Vector3.new(0,0,30),b=Vector3.new(0,0,-40)}
 local count=0
 for i=1,2000 do
  if s.phase~="Descent" then break end
  local old=s.incident
  local cab={bunk=(s.depth>=2300 and s.depth<2700),stalker=(s.depth>5100 and s.depth<5650)}
  if s.depth>6800 and s.depth<7260 and not s.incident then s.jellyBloom=6800 else s.jellyBloom=nil end
  d:update(s,aboard,cab,nil,function()end)
  if not old and s.incident then count+=1 if s.incident.kind=="Bell" then bell+=1 end end
  if s.incident and not old then assert(not cab.bunk and not cab.stalker and not s.jellyBloom) end
  for name,t in {shark=7,squid=7,shoal=11,fault=21,crawler=8,swarm=27} do
   if s[name]>0 then
     clears[name]=clears[name] or s.elapsed+t
     if s.elapsed>=clears[name] then s[name]=0 clears[name]=nil s.boarded=false end
   end
  end
  s.engine=s.fault==0
  s.hull,s.battery=100,100
  s.cracks={false,false,false}
  Dive.step(s,.6)
 end
 counts[count+1]+=1
 end
 o[diff]={byEventCount=counts,bells=bell}
end
return o
