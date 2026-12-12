local Motion={}
local function frame(x,y,z,pitch,yaw,roll)
	return CFrame.new(x,y,z)*CFrame.Angles(math.rad(pitch),math.rad(yaw),math.rad(roll))
end

-- Tool handle frames in shoulder space. The grip and supporting hand are solved
-- against the current avatar each frame, so the hands stay with the prop.
local axeHold=frame(.67,-.52,-.93,-19,7,-4)
local axe={
	{0,axeHold},
	{.11,frame(1.04,.13,-.63,17,-33,-29)},
	{.20,frame(.48,-.25,-1.19,49,8,16)},
	{.34,frame(-.23,-.69,-.87,76,27,35)},
	{.69,axeHold},
}
local dressingHold=frame(.60,-.45,-.78,12,-14,-12)
local dressing={
	{0,dressingHold},
	{.21,frame(.20,-.23,-.95,17,-16,29)},
	{.41,frame(-.26,-.22,-.99,-36,-32,71)},
	{.59,frame(-.02,-.44,-1.15,15,29,-14)},
	{.76,frame(-.26,-.21,-.97,-38,-28,68)},
	{.94,frame(-.12,-.33,-.95,12,12,17)},
	{1.19,dressingHold},
}
local function sample(keys,elapsed)
	if elapsed<=0 then return keys[1][2] end
	for i=2,#keys do
		local a,b=keys[i-1],keys[i]
		if elapsed<b[1] then
			local t=(elapsed-a[1])/(b[1]-a[1])
			return a[2]:Lerp(b[2],t*t*(3-2*t))
		end
	end
	return keys[#keys][2]
end

function Motion.pose(kind,elapsed,treatingMate)
	if kind=="Axe" then
		local handle=sample(axe,elapsed)
		return handle,handle*frame(-.06,-.46,.055,-10,-18,55)
	end
	local handle=sample(dressing,elapsed)
	if elapsed<=0 or elapsed>=1.19 then return handle,frame(-.69,-.67,-.14,8,0,0) end
	local lift=math.clamp(elapsed/.19,0,1)*math.clamp((1.19-elapsed)/.22,0,1)
	local palm=frame(-.34,-.33,-.94,16,33,75)
	if treatingMate then
		handle=CFrame.new(0,0,-.19*lift)*handle
		palm=handle*frame(-.32,-.07,-.06,10,12,60)
	end
	return handle,frame(-.69,-.67,-.14,8,0,0):Lerp(palm,lift)
end

return Motion
