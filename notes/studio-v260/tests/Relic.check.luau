-- Isolated Studio Edit check. Do not start the actual server or move Workspace.
local function block(s,a,b)
	local i=assert(s:find(a,1,true),a)
	local j=assert(s:find(b,i,true),b)
	return s:sub(i,j-1)
end
local Dive=assert(loadstring(game.ServerScriptService.DiveSimulation.Source))()
local w=game.ServerScriptService.DiveWorld.Source
local init=assert(loadstring("return function(Dive,salvageSite,cacheBase,pickup) local World={}\n"..
	block(w,"-- Triangular layout","local returnLight=").."\nreturn World,sealRigs,updateSeals end"))()
local folder=Instance.new("Folder")
local ok,why=pcall(function()
	local v=Vector3.new
	local base=v(28.15,-350.65,22)
	local anchor=v(2.71,-309,16)
	local pickup=Instance.new("ProximityPrompt")
	local artifact=Instance.new("Part")
	artifact.Position=base+v(0,2.1,0)
	artifact.Parent=folder
	pickup.Parent=artifact
	pickup.MaxActivationDistance=6
	local World,rigs,update=init(Dive,folder,base,pickup)
	local function actor(id)
		local r=Instance.new("Part")
		r.Name="HumanoidRootPart"
		r.Parent=Instance.new("Folder")
		r.Parent.Parent=folder
		return {UserId=id,Character=r.Parent},{alive=true,outside=true,oxygen=70,swim={root=r}}
	end
	local p,m=actor(21)
	local q,n=actor(22)
	local function at(member,i)
		member.swim.root.Position=rigs[i].prompt.Parent.Position
		assert((member.swim.root.Position-anchor).Magnitude<53)
	end
	for _,difficulty in {"Easy","Normal","Hard","Nightmare"} do
		local s=Dive.new(difficulty,2,{})
		update(s)
		assert(not rigs[1].prompt.Enabled and not Dive.releaseSeal(s,1,21))
		s.phase,s.depth,s.deepest="Bottom",10000,10000
		update(s)
		assert(not Dive.pickup(s) and not Dive.releaseSeal(s,4,21))
		at(m,2)
		at(n,1)
		assert(not World.releaseSeal(s,m,p,rigs[1].prompt,1))
		assert(not World.releaseSeal(s,m,p,rigs[2].prompt,3))
		m.outside=false
		assert(not World.releaseSeal(s,m,p,rigs[2].prompt,2))
		m.outside=true
		assert(World.releaseSeal(s,m,p,rigs[2].prompt,2))
		update(s)
		assert(not rigs[2].prompt.Enabled and not Dive.releaseSeal(s,2,22))
		assert(not Dive.releaseSeal(s,3,21))
		local out={}
		World.sealSnapshot(s,n,q,out)
		assert(out.canVent and out.waveLeft>2 and not out.waveSafe)
		assert(World.releaseSeal(s,n,q,rigs[1].prompt,1))
		assert(not s.sealWave and s.ventedAt==2 and not Dive.resolveSeal(s))
		at(m,3)
		assert(World.releaseSeal(s,m,p,rigs[3].prompt,3))
		assert(not Dive.pickup(s))
		s.elapsed=s.sealWave.ends
		assert(Dive.resolveSeal(s) and not Dive.resolveSeal(s))
		n.swim.root.Position+=v(0,8,0)
		m.oxygen,n.oxygen=70,50
		World.discharge(s,{m,n})
		assert(m.oxygen==64 and n.oxygen==50)
		m.oxygen=11
		World.discharge(s,{m})
		assert(m.oxygen==10)
		update(s)
		assert(Dive.canRecover(s) and not World.atRelic(m,p,pickup))
		m.swim.root.Position=artifact.Position
		assert(World.atRelic(m,p,pickup) and Dive.pickup(s))
		local deadline=s.recoveryDeadline
		s.salvageTaken=false
		assert(Dive.pickup(s) and s.recoveryDeadline==deadline)
		assert(Dive.reboard(s))
		update(s)
		for _,rig in rigs do assert(not rig.prompt.Enabled and rig.claw.Transparency==1) end
		-- The releasing diver can leave without a partner remaining trapped.
		local solo=Dive.new(difficulty,2,{})
		solo.phase="Bottom"
		assert(Dive.releaseSeal(solo,1,21))
		solo.elapsed=solo.sealWave.ends
		assert(not Dive.releaseSeal(solo,2,22))
		assert(Dive.resolveSeal(solo))
		for _,i in {3,2} do
			assert(Dive.releaseSeal(solo,i,22))
			solo.elapsed=solo.sealWave.ends
			assert(Dive.resolveSeal(solo))
		end
		assert(Dive.pickup(solo))
	end
end)
folder:Destroy()
assert(ok,why)
return "Passed four difficulties, shared vent, oxygen, range, drops, departure and resets"
