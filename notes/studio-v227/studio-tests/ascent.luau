local Dive=assert(loadstring(game.ServerScriptService.DiveSimulation.Source))()
local results={}
for _,diff in {"Easy","Normal","Hard","Nightmare"} do
 local runs,counts,sharks=0,0,0
 for crew=1,4 do
  for seed=1,10 do
   local s=Dive.new(diff,crew,{},Random.new(seed*41+crew))
   s.phase,s.depth,s.deepest="Bottom",10000,10000
   assert(Dive.pickup(s))
   s.elapsed=s.recoveryDeadline-.7
   s.pursuer=.94
   assert(Dive.reboard(s))
   local t=s.elapsed
   local last=nil
   local held=0
   for i=1,2600 do
    local active=0
    local kind
    for _,key in {"shark","squid","shoal","fault","crawler","swarm"} do
     if s[key]>0 then active+=1 kind=key end
    end
    assert(active<=1 and s.fault==0)
    if kind and not last then
     counts+=1
     assert(s.elapsed-t>=42)
     held=0
     if kind=="shark" then sharks+=1 end
    end
    held+=.25
    last=kind
    s.engine=s.shark<=0
    s.cabinDark=s.shoal>0
    s.light=s.squid>0
    s.aim=s.squidSide
    if s.swarm>0 and held>=22 then s.swarm=0 end
    s.cracks={false,false,false}
    Dive.step(s,.25)
    if s.phase=="Results" then break end
   end
   assert(s.survived,diff.." "..crew.." "..tostring(s.reason))
   runs+=1
  end
 end
 results[diff]={runs=runs,mean=counts/runs,anglers=sharks}
end
return results
