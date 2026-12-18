-- The incident clock uses simulation seconds. All room checks and costs run on the server.
local Incidents = {}
Incidents.__index = Incidents

local rooms = {
	Pipe = {7, 17.45}, Bridge = {-54, -33}, Mess = {-23, -12}, Lock = {-12, 7}, Drive = {17.45, 54},
}
local threats = {"shark", "squid", "crawler", "swarm", "shoal", "fault", "pursuer"}
local extraTime = {Easy=5, Normal=2, Hard=1, Nightmare=0}
local function ready(s, cabin, parasite)
	if s.crewExposed or (s.pendingContacts and s.pendingContacts[1]) then return false end
	if not s.engine or s.boarded or s.systemsOffline or s.crawlerRetreat or s.knockbackActive or s.jellyBloom then return false end
	if cabin and (cabin.overheat or cabin.stalker or cabin.blackout or cabin.bunk) then return false end
	if parasite and parasite:isBusy() then return false end
	for _,name in threats do if (s[name] or 0)>0 then return false end end
	-- Leave space for first-contact introductions, even at full descent speed.
	for _,depth in s.firstDepth or {} do
		if depth>s.deepest and depth<=s.deepest+430 then return false end
	end
	return true
end

function Incidents.new(rng)
	rng=rng or Random.new()
	local waveFirst=rng:NextInteger(1,2)==1
	local schedule={
		{at=rng:NextNumber(1750,2220), stop=3720, kind=if waveFirst then "Wave" else "Ballast"},
		{at=rng:NextNumber(3800,4150),stop=5650,kind="Bell"},
		{at=rng:NextNumber(5700,6550), stop=9330, kind=if waveFirst then "Ballast" else "Wave"},
	}
	if rng:NextNumber(0,1)<.65 then
		table.insert(schedule,{at=rng:NextNumber(7750,8350),stop=9460,kind="Watch"})
	end
	return setmetatable({rng=rng,schedule=schedule},Incidents)
end

function Incidents.safe(room,position)
	local bounds=rooms[room]
	return bounds~=nil and position.Z>=bounds[1] and position.Z<=bounds[2]
		and math.abs(position.X)<=14.5 and math.abs(position.Y)<=6.5
end

function Incidents:begin(s,kind,crew)
	local rng=self.rng
	local bonus=extraTime[s.difficulty] or 2
	local event={kind=kind,stage=1,started=s.elapsed,bonus=bonus}
	if kind=="Bell" then
		event.ends=s.elapsed+72+bonus
		event.cores=0
	elseif kind=="Watch" then
		event.ends=s.elapsed+6+bonus
		event.side=if rng:NextInteger(1,2)==1 then -1 else 1
		event.origins={}
	elseif kind=="Wave" then
		-- Cross the central bulkheads in either direction. Never repeat the same bay.
		local fore=if rng:NextInteger(1,2)==1 then "Bridge" else "Mess"
		local aft=if fore=="Mess" or rng:NextInteger(1,2)==1 then "Drive" else "Lock"
		if rng:NextInteger(1,2)==1 then fore,aft=aft,fore end
		event.room,event.nextRoom=fore,aft
		event.ends=s.elapsed+15+bonus
	else
		local names={"Bridge","Lock","Drive"}
		if crew==1 then table.remove(names,rng:NextInteger(1,3)) end
		event.open,event.total={},#names
		for _,name in names do event.open[name]=true end
		event.ends=s.elapsed+23+bonus
		event.crew=crew
	end
	s.incident=event
end

-- The second core starts a short optional race inside the longer rescue.
-- No time is taken away from the base objective, even on a last-second pickup.
function Incidents.recoverCore(s)
	local e=s.incident
	if not e or e.kind~="Bell" or e.done or e.cores>=2 or s.elapsed>=e.ends then return false end
	e.cores+=1
	if e.cores==2 then
		e.stage,e.rising,e.snapAt=2,s.elapsed,s.elapsed+9+e.bonus
		e.ends=math.max(e.ends,e.snapAt+6)
	end
	return true
end

function Incidents.cover(s)
	local e=s.incident
	if not e or e.kind~="Bell" or e.done or not e.rising or e.covered or e.taken or s.elapsed>=e.snapAt then return false end
	e.covered=true
	e.snapAt+=4
	e.ends=math.max(e.ends,e.snapAt+6)
	return true
end

local function finish(s,event,loss)
	event.done=true
	event.loss=loss
	event.ends=s.elapsed+4
	-- A few seconds to reorient before the next enemy roll.
	s.nextThreat=math.max(s.nextThreat,s.elapsed+4)
	s.nextInfestation=math.max(s.nextInfestation,s.elapsed+4)
end

function Incidents.vent(s,room)
	local e=s.incident
	if not e or e.kind~="Ballast" or e.done or s.elapsed>=e.ends or not e.open[room] then return false end
	e.open[room]=nil
	if not next(e.open) then finish(s,e,0) end
	return true
end

function Incidents:update(s,aboard,cabin,parasite,hit)
	local e=s.incident
	if s.phase~="Descent" or s.jellyBloom then s.incident=nil return end
	local count=0
	for _ in aboard do count+=1 end
	if not e then
		while self.schedule[1] and s.depth>self.schedule[1].stop do table.remove(self.schedule,1) end
		local slot=self.schedule[1]
		if not slot or s.elapsed<(self.restUntil or 0) or s.depth<slot.at or count==0 or not ready(s,cabin,parasite) then
			self.quietSince=nil
			return
		end
		-- A Hollow retreat can leave someone bleeding. Allow time to dress the wound.
		if not self.quietSince then
			self.quietSince=s.elapsed
			-- Nightmare rolls infestations faster than this rest. Reserve the first
			-- clean gap once per window so cycling propulsion cannot stall enemies.
			if not slot.reserved then
				slot.reserved=true
				s.nextThreat=math.max(s.nextThreat,s.elapsed+11)
				s.nextInfestation=math.max(s.nextInfestation,s.elapsed+11)
			end
		end
		if s.elapsed-self.quietSince>=10 and s.elapsed>=(s.restAfterThreat or 0) then
			self.quietSince=nil
			self:begin(s,slot.kind,count)
			table.remove(self.schedule,1)
		end
		return
	end
	if e.done then
		if s.elapsed>=e.ends then s.incident=nil self.restUntil=s.elapsed+52 end
		return
	end
	if e.kind=="Bell" then
		if e.rising and not e.taken and (s.elapsed>=e.snapAt or e.returned) then
			e.taken=s.elapsed
			e.fast=e.returned and not e.diverLost and s.elapsed<e.snapAt or false
		end
		if e.returned or s.elapsed>=e.ends then
			if e.returned then
				e.reward=math.min(100-s.battery,if e.fast then 12 else 8)
				s.battery+=e.reward
			else
				s.hull-=math.min(5,math.max(0,s.hull-1))
			end
			finish(s,e,0)
			s.restAfterThreat=math.max(s.restAfterThreat or 0,s.elapsed+18)
		end
		return
	end
	if e.kind=="Ballast" and e.crew>1 and count==1 and s.elapsed<e.ends then
		e.crew=1
		e.ends=math.max(e.ends,s.elapsed+18)
	end
	if e.kind=="Watch" then
		-- Use hull-local positions. Deck motion, camera turns and slight drift are harmless.
		if e.scanning and s.elapsed-e.started>=.65 then
			for p,pos in aboard do
				local start=e.origins[p]
				if not start then
					e.origins[p]=pos
				elseif start~=true and (pos.X-start.X)^2+(pos.Z-start.Z)^2>2.25 then
					e.origins[p]=true
					hit(p,14)
				end
			end
		end
		if s.elapsed<e.ends then return end
		if e.stage==5 then
			for p,pos in aboard do
				if not Incidents.safe("Pipe",pos) then hit(p,20) end
			end
			finish(s,e,0)
		else
			e.stage+=1
			e.scanning=e.stage%2==0
			if e.stage==4 then e.side=-e.side end
			e.started=s.elapsed
			e.ends=s.elapsed+(if e.scanning then 5 else 5+e.bonus)
			table.clear(e.origins)
		end
		return
	end
	if s.elapsed<e.ends then return end
	if e.kind=="Wave" then
		for player,position in aboard do
			if not Incidents.safe(e.room,position) then hit(player,22) end
		end
		if e.stage==1 then
			e.room,e.stage=e.nextRoom,2
			e.started,e.ends=s.elapsed,s.elapsed+11+e.bonus
		else
			finish(s,e,0)
		end
	else
		local loss=0
		for _ in e.open do loss+=6 end
		loss=math.min(loss,math.max(0,s.hull-1))
		s.hull-=loss
		finish(s,e,loss)
	end
end

return Incidents
