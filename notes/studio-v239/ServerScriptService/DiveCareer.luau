-- Server-only progression. Career XP never gets spent. Unlocks use earned dive credits.
local Career={}
local step=200
local kits={
	{id="Air",name="Last Breath",xp=0,cost=0,detail="Outside at 18s of oxygen, your spare cylinder gives you 18 more seconds."},
	{id="Trauma",name="Second Wind",xp=200,cost=100,detail="At 35% health, recover 25 HP. You still need to stop any bleeding."},
	{id="Power",name="Black Start",xp=400,cost=225,ship=true,detail="At 25% battery, feed 10 power back to the ship."},
	{id="Brace",name="Iron Keel",xp=800,cost=350,ship=true,detail="At 40% hull, restore 14 hull. Leaks and lethal strikes still count."},
	{id="Seal",name="Flash Foam",xp=1400,cost=500,ship=true,detail="Seal the first ordinary leak automatically. Major breaches still need planks."},
	{id="Wake",name="False Wake",xp=2200,cost=750,ship=true,detail="At 80% pursuit on ascent, send a decoy to push the Pursuer back by 20 points."},
}
local byId={}
for _,kit in kits do byId[kit.id]=kit end
local orders={
	{"Sounding","Reach 2,500 m.",function(r) return r.depth>=2500 end},
	{"Lock cycle","Return through the airlock after an EVA at 1,000 m or deeper.",function(r) return r.eva end},
	{"Hold fast","Finish a dive at 5,000 m or deeper without losing a life.",function(r) return r.depth>=5000 and not r.down end},
	{"Damage control","Seal a leak, patch a breach or help repair a thruster.",function(r) return r.repaired end},
	{"Recovery","Get the artifact aboard the Kestrel.",function(r) return r.artifact end},
	{"Daylight","Surface alive with the artifact.",function(r) return r.win end},
}
local function whole(n) return math.max(0,math.floor(tonumber(n) or 0)) end
local function rank(xp) return math.floor(xp/step)+1 end
function Career.normalize(d)
	-- One-time credit for existing records. Never infer playtime from a wallet balance.
	if d.xp==nil then d.xp=d.returns*150+math.floor(math.min(d.bestDepth,10000)/100) end
	d.xp=whole(d.xp)
	d.order=whole(d.order)
	d.kits=if type(d.kits)=="table" then d.kits else {}
	d.kits.Air=true
	if not byId[d.kit] or d.kits[d.kit]~=true then d.kit="Air" end
end
local function current(d) return orders[d.order%#orders+1] end
function Career.view(d)
	local list={}
	for _,k in kits do
		local row=table.clone(k)
		row.owned=d.kits[k.id]==true
		row.rank=rank(k.xp)
		table.insert(list,row)
	end
	local order=current(d)
	return {xp=d.xp,rank=rank(d.xp),step=step,order=order[1],goal=order[2],active=d.kit,
		name=byId[d.kit].name,kits=list}
end
function Career.name(id) return byId[id] and byId[id].name end

-- Separate purchase and equip intents. A repeated request can never bill twice.
function Career.allowed(d,id,buy)
	local k=byId[id]
	if not k then return "Unknown ability." end
	if d.kits[id]==true then
		if buy then return "Already unlocked." end
		if d.kit==id then return "Already equipped." end
	elseif not buy or d.xp<k.xp then return "Ability locked."
	elseif d.money<k.cost then return "Not enough dive credits." end
	return nil
end
function Career.select(d,id,buy)
	if Career.allowed(d,id,buy) then return end
	if buy then
		d.money-=byId[id].cost
		d.kits[id]=true
	end
	d.kit=id
end

function Career.score(d,base,r)
	local order=current(d)
	local advance=r.depth>=1000
	local done=advance and order[3](r)==true
	local xp=base+(if done then 50 else 0)
	local total=d.xp+xp
	local nextOrder=orders[(d.order+(if advance then 1 else 0))%#orders+1]
	local goal
	for _,k in kits do
		if k.xp>d.xp and k.xp<=total then goal=k.name.." available in Career" end
	end
	return {xp=xp,total=total,rank=rank(total),before=rank(d.xp),step=step,bonus=if done then 25 else 0,
		order=order[1],done=done,advance=advance,index=d.order,nextGoal=nextOrder[2],unlock=goal}
end
function Career.apply(d,result)
	d.xp+=result.xp
	if result.advance and d.order==result.index then d.order+=1 end
end

-- Tick once per living diver on the existing crew update. Consumptions survive respawn.
function Career.trigger(s,m,human)
	if not m.alive or m.intakeId or m.kitUsed or s.boarding or s.surfaceOpen
		or (s.phase~="Descent" and s.phase~="Bottom" and s.phase~="Ascent") then return end
	local id=m.kit
	local k=byId[id]
	if not k or (k.ship and s.spentKits and s.spentKits[id]) then return end
	local effect
	if id=="Air" and m.outside and m.oxygen>0 and m.oxygen<=18 then
		m.oxygen=math.min(m.maxOxygen,m.oxygen+18)
		effect="+18s O2"
	elseif id=="Trauma" and human and human.Health>0 and human.Health<=human.MaxHealth*.35 and not m.emerging then
		human.Health=math.min(human.MaxHealth,human.Health+25)
		effect="+25 HP"
	elseif id=="Power" and s.battery>0 and s.battery<=25 then
		s.battery+=10
		effect="+10 power"
	elseif id=="Brace" and s.hull>0 and s.hull<=40 then
		s.hull+=14
		effect="+14 hull"
	elseif id=="Seal" then
		for i=1,3 do
			if s.cracks[i] and s.breaches[i]==0 then
				s.cracks[i]=false
				effect="Section 0"..i.." sealed"
				break
			end
		end
	elseif id=="Wake" and s.phase=="Ascent" and s.catchup>=.8 and s.catchup<1 then
		s.catchup-=.2
		s.pursuer=.035+.965*s.catchup
		effect="Decoy deployed"
	end
	if not effect then return end
	m.kitUsed=true
	if k.ship then
		s.spentKits=s.spentKits or {}
		s.spentKits[id]=true
	end
	return k.name.."   /   "..effect,k.ship
end
return Career

