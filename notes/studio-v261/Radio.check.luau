-- Studio Edit only. Simulate the intercom and clock without running a game or making sound.
local function scenario(studio,ready)
	local timers={}
	local source=game.ServerScriptService.DiveIntercom.Source
	local prefix=[[
local task={delay=function(seconds,fn) table.insert(timers,{seconds,fn}) end,spawn=function() end}
local game={GetService=function() return {IsStudio=function() return isStudio end} end}
]]
	local loader=assert(loadstring("local timers,isStudio=...\n"..prefix..source))
	local I=loader(timers,studio)
	local player,other={},{}
	local crew={[player]={},[other]={}}
	if ready>=1 then I.previewReady(player) end
	if ready>=2 then I.previewReady(other) end
	local clips={}
	local speaker={Play=function(obj)table.insert(clips,obj.SoundId:match("([^/]+)$"))end,Stop=function()end}
	local function new()
		return setmetatable({voice=speaker,ring={Play=function()end,Stop=function()end},display={},lamp={},prompt={},
			holder={Parent=true},crew=crew,nextCall=2,queue={}},I)
	end
	local device=new()
	local function step(phase,depth)
		for i=1,3 do device:update({depth=depth,deepest=depth,phase=phase}) end
	end
	device:wake()
	device:wake()
	assert(#clips==1)
	device:complete()
	step("Descent",500)
	assert(device.prompt.Enabled)
	device:answer()
	device:complete()
	if not studio or ready<2 then
		step("Descent",10000)
		device:answer()
		device:complete()
		step("Bottom",10000)
		device:pickup()
		step("Ascent",20)
		assert(table.concat(clips,",")=="91294398637751,97627395015655,95418885953543")
		return "original three"
	end
	for _,depth in {1250,3000,3800,5600,6800,7000,9200} do
		step("Descent",depth)
		if depth<6800 then
			assert(device.prompt.Enabled)
			timers[#timers][2]()
			assert(not device.prompt.Enabled)
		end
		if depth==7000 then assert(string.find(device.display.Text,"GENERAL")) end
		device:complete()
	end
	step("Bottom",10000)
	device:pickup()
	device:pickup()
	assert(device.playing.label=="RETURN")
	for _,t in timers do t[2]() end
	for _,depth in {9990,8000,5000,750} do step("Ascent",depth) end
	assert(table.concat(clips,",")=="MERCER_WAKE.ogg,MERCER_D0500.ogg,MERCER_D1250.ogg,MERCER_D3000.ogg,MERCER_D3800.ogg,MERCER_D5600.ogg,MERCER_D6800.ogg,GENERAL_D7000.ogg,GENERAL_D9200.ogg,GENERAL_BOTTOM.ogg,GENERAL_PICKUP.ogg,GENERAL_A8000.ogg,GENERAL_A5000.ogg,MERCER_A0750.ogg")
	device=new()
	device:wake()
	step("Descent",5600)
	step("Bottom",10000)
	device:pickup()
	for _,t in timers do if t[1]==5 then t[2]() end end
	assert(device.playing.label=="RETURN" and not device.prompt.Enabled)
	return "14 cues and priority OK"
end
return {scenario(false,2),scenario(true,0),scenario(true,1),scenario(true,2)}
