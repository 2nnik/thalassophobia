local Bloom={}
Bloom.__index=Bloom

local CHANCE=.34
-- At full thrust both passages last about 41 seconds. Leave over ten
-- seconds for the score and lights to clear ahead of the panic siren.
local RETURN_CHANCE=.22
local DISTANCE,RETURN_DISTANCE=460,960
local RETURN_END=5250
local MAX_SECONDS=85
local QUIET_APPROACH=1050
local threats={"shark","squid","crawler","swarm","shoal","fault"}

function Bloom.new(rng)
	rng=rng or Random.new()
	local start=if rng:NextNumber()<CHANCE then rng:NextNumber(3400,8200) else nil
	return setmetatable({start=start,rng=rng},Bloom)
end

function Bloom:update(s,parasite)
	local rising=s.phase=="Ascent"
	local cutoff=rising and (s.ascentPanic or s.depth<=RETURN_END)
	if s.jellyBloom then
		local crossed=if rising then s.depth<=self.finish else s.depth>=self.finish
		if crossed or cutoff or s.elapsed>=self.timeout or s.phase~=self.phase then s.jellyBloom=nil end
		return
	end
	if self.used or cutoff or (not rising and s.phase~="Descent") then return end
	if rising and not self.rolledReturn then
		self.rolledReturn=true
		self.start=if self.rng:NextNumber()<RETURN_CHANCE then self.rng:NextNumber(7350,9300) else nil
	end
	if not self.start then return end
	local progress=if rising then self.start-s.depth else s.depth-self.start
	if progress<0 then return end
	if progress>QUIET_APPROACH or (rising and s.depth<RETURN_END+RETURN_DISTANCE) then
		self.start=nil
		return
	end
	self:begin(s,parasite)
end

function Bloom:begin(s,parasite)
	local rising=s.phase=="Ascent"
	if self.used or s.jellyBloom or s.ascentPanic then return false end
	if rising then
		if s.depth<RETURN_END+RETURN_DISTANCE then return false end
	elseif s.phase~="Descent" or s.depth+DISTANCE>=10000 then return false end
	if not s.engine or s.boarded or s.knockbackActive or s.incident or s.systemsOffline then return false end
	if rising and (s.catchup or 0)>.1 then return end
	for _,name in threats do
		if (s[name] or 0)>0 then return end
	end
	if parasite and parasite:isBusy() then return end
	self.start=nil
	s.jellyBloom=s.depth
	self.used,self.phase=true,s.phase
	self.finish=if rising then s.depth-RETURN_DISTANCE else s.depth+DISTANCE
	self.timeout=s.elapsed+MAX_SECONDS
	return true
end

return Bloom
