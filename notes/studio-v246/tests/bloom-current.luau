-- Offline smoke test. No renderer or Studio instances. Uses Lune's actual spatial math.
local fs,luau,r=require("@lune/fs"),require("@lune/luau"),require("@lune/roblox")
local source=fs.readFile("src/StarterPlayerScripts/DiveJellyBloomView.luau")
local gui={ReducedMotionEnabled=false}
local hull={CFrame=r.CFrame.identity}
local world={CurrentCamera={},FindFirstChild=function() return {FindFirstChild=function() return hull end} end}
local parts={}
local function make(class)
	local p={class=class}
	function p:Clone() return make(self.class) end
	function p:Destroy() self.destroyed=true end
	function p:PivotTo(cf) self.pose=cf end
	function p:GetPivot() return self.pose end
	table.insert(parts,p)
	return p
end
local env={workspace=world,game={GetService=function() return gui end},Instance={new=make},
	Random={new=function() return {
		NextNumber=function(_,a,b) return a+(b-a)*.4 end,NextInteger=function(_,a) return a end} end}}
for _,key in {"Vector3","Color3","CFrame","NumberSequence","NumberSequenceKeypoint","NumberRange","ColorSequence","Enum","Vector2"} do env[key]=r[key] end
local bloom=luau.load(source,{injectGlobals=true,environment=env})()
for _,rising in {false,true} do
	gui.ReducedMotionEnabled=rising
	local entry=if rising then 8500 else 4900
	local state={jellyBloom=entry,depth=entry,phase=if rising then "Ascent" else "Descent"}
	bloom.update(state)
	for _=1,42 do bloom.render(if rising then .05 else .02) end
	local models,small={},0
	for _,p in parts do
		if p.class=="Model" then models[p]=p.pose.Position end
		if p.Name=="Moon bell" then small+=1 end
	end
	assert(small==(if rising then 48 else 96))
	for _=1,15 do bloom.render(.5) end
	local count=0
	for p,prior in models do
		count+=1
		assert((p.pose.Position-prior).Magnitude>.05,"stationary at zero thrust "..p.Name)
	end
	assert(count==30)
	for i=1,32 do
		state.depth=entry+(if rising then -23 else 11)*i
		bloom.update(state)
		local power,tide,deep=bloom.render(1)
		assert(power>.95 and tide and deep)
	end
	if rising then
		state.depth,state.ascentPanic=5000,true
	else
		state.jellyBloom=nil
	end
	bloom.update(state)
	assert(bloom.render(5)==0)
	for _,p in parts do
		if p.class=="Folder" or p.class=="ColorCorrectionEffect" or p.class=="BloomEffect" then assert(p.destroyed) end
	end
	table.clear(parts)
end
print("PASS: 18 moving crowns, 96/48 small bells, current at zero thrust, both phases, panic and cleanup")
