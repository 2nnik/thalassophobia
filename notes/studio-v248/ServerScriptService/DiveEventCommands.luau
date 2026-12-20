-- Server only. A button can request one named encounter, never arbitrary
-- instance paths, damage amounts, player targets or console commands.
local Commands={}
local incidents={Wave=true,Ballast=true,Watch=true,Bell=true}
local cabin={
	Blackout={"startBlackout","blackout","blackoutAt"},
	Bunk={"startBunk","bunk","bunkAt"},
	Overheat={"startOverheat","overheat","overheatAt"},
	Hollow={"startStalker","stalker"},
}
local contacts={Angler="shark",Squid="squid",Crawler="crawler",Barnacles="swarm",Shoal="shoal",Thruster="fault"}

function Commands.known(key)
	return type(key)=="string" and #key<=16 and (incidents[key] or cabin[key]~=nil or contacts[key]~=nil
		or key=="Bloom" or key=="Knockback" or key=="Crack" or key=="Breach")
end

function Commands.groupAdmin(service,userId,groupId,rank)
	if not groupId or groupId<=0 then return false end
	local ok,info=pcall(service.GetRolesInGroupAsync,service,userId,groupId)
	if not ok or type(info)~="table" or not info.IsMember or type(info.Roles)~="table" then return false end
	for _,role in info.Roles do
		if type(role.Rank)=="number" and role.Rank>=rank then return true end
	end
	return false
end

-- Permission checks may yield. Revalidate the round and crew after the
-- lookup, then start the event synchronously through the real director.
function Commands.start(ctx,player,key,round)
	local s,crew=ctx.state,ctx.members
	if not Commands.known(key) then return false,"Unknown event." end
	if not s or ctx.settling or s.boarding or s.pendingIntakes or ctx.round~=round
		or (s.phase~="Descent" and s.phase~="Ascent") then
		return false,"Wait for the crew to finish waking up in an active dive."
	end
	local member=crew[player]
	if not member or not ctx.rig:position(player,member) then return false,"You must be alive and aboard." end
	if s.phase=="Ascent" and (key~="Bloom" or s.ascentPanic or s.depth<=5000) then
		return false,"Only the early return Bloom is available on ascent."
	end
	if s.phase=="Descent" and s.depth>=9450 then return false,"Too close to the seabed." end
	if s.elapsed<(s.adminEventAfter or 0) then return false,"Wait a few seconds before another command." end
	if s.jellyBloom or s.knockbackActive or s.incident or s.systemsOffline or s.boarded or s.crawlerRetreat
		or s.followUp or s.victim or ctx.parasite:isBusy() then
		return false,"Wait for the current encounter or repair to finish."
	end
	for _,name in contacts do
		if s[name]>0 then return false,"Resolve the current contact first." end
	end
	local c=ctx.cabin
	if c.blackout or c.overheat or c.stalker or c.bunk then return false,"A cabin event is active." end
	local count=0
	for p,m in crew do
		if m.alive then
			if m.outside or not ctx.rig:position(p,m) then return false,"Bring all active divers aboard and finish repairs." end
			count+=1
		end
	end
	if not s.engine then return false,"Start propulsion in the Drive Hall first." end
	local message="Event started."
	if incidents[key] then
		local director=ctx.rig.director
		if key=="Bell" and s.bellStarted then return false,"Salvage already started this dive." end
		director:begin(s,key,count)
		if key=="Bell" then s.bellStarted=true end
		director.quietSince=nil
		for i,slot in director.schedule do
			if slot.kind==key then table.remove(director.schedule,i) break end
		end
	elseif cabin[key] then
		local spec=cabin[key]
		c.s,c.last=s,s.elapsed
		c[spec[1]](c,s)
		if not c[spec[2]] then return false,"The required ship fixture is missing." end
		if spec[3] then c[spec[3]]=nil elseif #c.stalkerAts>0 then table.remove(c.stalkerAts,1) end
	elseif key=="Bloom" then
		if ctx.bloom.used then return false,"The Bloom already happened this dive." end
		if not ctx.bloom:begin(s,ctx.parasite) then return false,"The chase is too close or there is too little water before panic." end
	elseif key=="Knockback" then
		if s.knockbackSonar or not s.sonarOn then return false,"Reset and activate sonar first." end
		ctx.knockback:stalk(s)
		message="Stalking started. Listen after the next sweep."
	elseif key=="Crack" or key=="Breach" then
		if not ctx.dive.startLeak(s,key=="Breach") then return false,"All window seals are already cracked." end
	elseif not ctx.dive.spawn(s,contacts[key],true) then
		return false,"This contact is still recovering."
	end
	s.adminEventAfter=s.elapsed+6
	s.hadThreat=true
	return true,message
end

return Commands
