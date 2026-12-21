-- Evaluate the installed camera callback against an isolated camera table.
local src=game.StarterPlayer.StarterPlayerScripts.DiveClientFeedback.Source
local function block(a,b)
	local i=assert(src:find(a,1,true),a)
	local j=assert(src:find(b,i,true),b)
	return src:sub(i,j-1)
end
local prep=block("local function kick(amount)","-- Leak spray:"):gsub('local guiService=game:GetService%("GuiService"%)','')
local cue=block('if p.phase=="Bottom" and was.phase=="Bottom"','musicMode = "Dive"')
local code="return function(RunService,workspace,guiService,play,blocked,p,was) local shake,rumble=0,0\n"..prep..cue.."\nend"
local rig=assert(loadstring(code))()
for _,restricted in {true,false} do
	local cb,sounds={},{}
	local dummy={BindToRenderStep=function(_,id,_,fn) cb[id]=fn end}
	local initial=CFrame.Angles(.25,.15,-.08)
	local camera={CFrame=initial}
	local function hear(name) table.insert(sounds,name) end
	local function free() return false end
	rig(dummy,{CurrentCamera=camera},{ReducedMotionEnabled=restricted},hear,free,
		{phase="Bottom",crewCarrying=true,carryingArtifact=true,outside=true},{phase="Bottom",crewCarrying=false})
	assert(#sounds==2 and sounds[2]=="awakening")
	local moved=false
	for i=1,130 do
		cb.RestoreDiveImpact()
		assert(camera.CFrame==initial,"residual offset")
		cb.DiveImpactShake(1/60)
		if camera.CFrame~=initial then moved=true end
	end
	assert(moved~=restricted and camera.CFrame==initial)
end
return "Pickup cue fired, shake decayed, initial camera restored, reduced motion suppressed displacement"
