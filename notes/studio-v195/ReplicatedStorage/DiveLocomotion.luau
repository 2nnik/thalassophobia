local Movement={}
Movement.WalkSpeed=8
Movement.RunSpeed=17
Movement.SprintSeconds=28
Movement.RefillSeconds=6
Movement.RecoveryDelay=.65

function Movement.advance(state,dt,held,moving)
	if not held and state.stamina>=.22 then state.exhausted=false end
	local running=held and not state.exhausted
	if running and moving then
		state.rest=0
		state.stamina=math.max(0,state.stamina-dt/Movement.SprintSeconds)
		if state.stamina<=.00001 then
			state.stamina,state.exhausted,running=0,true,false
		end
	else
		local before=state.rest
		state.rest+=dt
		local recovering=math.max(0,state.rest-math.max(before,Movement.RecoveryDelay))
		state.stamina=math.min(1,state.stamina+recovering/Movement.RefillSeconds)
	end
	return running
end

function Movement.available(humanoid,root)
	local speed=humanoid.WalkSpeed
	return humanoid.Health>0 and humanoid.EvaluateStateMachine and not humanoid.Sit
		and humanoid.AutoRotate and not root.Anchored
		and (speed==Movement.WalkSpeed or speed==Movement.RunSpeed)
		and not root:FindFirstChild("DiveWakeHold") and not root:FindFirstChild("DiveOpticsHold")
		and not root:FindFirstChild("DiveBunkHold") and not root:FindFirstChild("DiveEmergenceHold")
end

-- Phase, hip, knee, ankle, opposite shoulder, opposite elbow. Angles are in degrees.
-- Walking holds support through toe-off; running loads the stance leg and recovers higher.
local walk={
	{0, 25,-6,-16, 16,20},
	{.12, 16,-18,0, 13,17},
	{.31, -4,-7,11, 1,14},
	{.47, -17,-10,25, -14,13},
	{.60, -13,-37,22, -16,14},
	{.73, 11,-54,36, -7,16},
	{.88, 26,-24,3, 10,19},
	{1, 25,-6,-16, 16,20},
}
local run={
	{0, 40,-20,-15, 44,85},
	{.09, 25,-38,20, 38,89},
	{.22, -4,-35,32, 5,68},
	{.40, -33,-18,11, -46,24},
	{.51, -32,-70,33, -57,18},
	{.65, 21,-101,37, -30,28},
	{.79, 53,-69,13, 11,59},
	{.91, 48,-35,-14, 36,78},
	{1, 40,-20,-15, 44,85},
}

local function stride(keys,phase)
	for i=2,#keys do
		local right=keys[i]
		if phase>right[1] then continue end
		local left=keys[i-1]
		local alpha=(phase-left[1])/(right[1]-left[1])
		local function blend(channel)
			return math.rad(left[channel]+(right[channel]-left[channel])*alpha)
		end
		return blend(2),blend(3),blend(4),blend(5),blend(6)
	end
end

function Movement.sample(phase,running)
	local profile=if running then run else walk
	local cycle=(phase/(math.pi*2))%1
	local lh,lk,la,rs,re=stride(profile,cycle)
	local rh,rk,ra,ls,le=stride(profile,(cycle+.5)%1)
	return {
		leftHip=lh,leftKnee=lk,leftAnkle=la,rightHip=rh,rightKnee=rk,rightAnkle=ra,
		leftArm=ls,rightArm=rs,leftElbow=le,rightElbow=re,
		lean=running and -.69 or -.025,
		pelvis=math.cos(phase)*(running and .053 or .047),
		chest=-math.cos(phase)*(running and .145 or .08),
		lift=-math.cos((phase-.34)*2)*(running and .064 or .025)-(running and .067 or 0),
	}
end

return Movement
