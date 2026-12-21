local src=game.StarterPlayer.StarterPlayerScripts.DiveExteriorClient.Source
local function block(a,b)
	local i=assert(src:find(a,1,true),a)
	local j=assert(src:find(b,i,true),b)
	return src:sub(i,j-1)
end
local code="return function(workspace,GuiService) local holder=Instance.new('Frame') holder.Parent=workspace local active=true local challenge=nil\n"..
	block("local color={","local function button")..
	block("local signal,bar,readout,field","local function travelStatus")..
	block("signal=frame(holder","travel=label(holder")..
	"return pressureField,renderFront,clearField,signal,readout end"
local test=assert(loadstring(code))()
for _,reduced in {true,false} do
	local folder=Instance.new("Folder")
	local ok,err=pcall(function()
		local update,render,clear,signal,readout=test(folder,{ReducedMotionEnabled=reduced})
		local s={phase="Bottom",seals=0,cradle=Vector3.zero,waveHeight=9,waveRadius=19}
		local function check(word)
			update(table.clone(s))
			render()
			assert(signal.Visible and readout.Text:find(word,1,true),readout.Text)
		end
		check("GOLD")
		s.waveLeft,s.waveDuration,s.seals=3,3,1
		check("SWIM UP")
		s.canVent=true
		check("VENT")
		s.waveSafe=true
		check("CLEAR")
		s.seals,s.ventedAt,s.waveLeft=2,2,nil
		check("VENTED TOGETHER")
		s.seals,s.waveLeft,s.waveSafe=3,1,false
		s.canVent=false
		check("SWIM UP")
		s.waveLeft,s.pulseAt,s.waveHit,s.waveCost=nil,3,3,6
		check("OXYGEN")
		s.crewCarrying,s.escapeDuration,s.escapeLeft=true,19,19
		check("AIRLOCK")
		s.crewCarrying=false
		check("RECLAIM")
		clear()
		assert(not signal.Visible and #folder:GetChildren()==1)
	end)
	folder:Destroy()
	assert(ok,err)
end
return "Normal and Reduce Motion states, vent, hit, escape, dropped relic and cleanup passed"
