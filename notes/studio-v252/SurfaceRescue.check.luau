-- Run from Studio's Edit DataModel. The test keeps the rig unparented, with no
-- playback, lighting changes, camera takeover, or Play Solo session.
local source=game.StarterPlayer.StarterPlayerScripts.DiveFinale.Source
local function swap(a,b)
	local i,j=source:find(a,1,true)
	assert(i,a)
	source=source:sub(1,i-1)..b..source:sub(j+1)
end
swap("local cleanup=settings(true)","local cleanup=function() end")
swap("grade.Parent=Lighting","grade.Parent=folder")
swap("name,id,gain,loop==true",'name,"",gain,loop==true')
source=source:gsub(":Play%(%)",":Stop()")
local results={}
for _,fallback in {false,true} do
	if fallback then swap("local useImported=aft and","local useImported=false and") end
	local Finale=assert(loadstring(source))()
	local root=Instance.new("Folder")
	local ok,err=pcall(function()
		local scene=Finale.rescue(root)
		local aft=root["Rescue ship aft"]
		local bow=root["Rescue ship bow"]
		assert((aft:FindFirstChildOfClass("MeshPart")==nil)==fallback)
		local collar=root["Recovery collar"]
		local frames=0
		local maxWidth=0
		local maxHook=0
		local gap=0
		local t=0
		local function check(aspect,reduce)
			local c,opacity,f,focus=scene.draw(t,aspect,reduce)
			local a=aft:GetPivot()*CFrame.new(125,0,0)
			local b=bow:GetPivot()*CFrame.new(-125,0,0)
			local V=Vector3.new
			local function screenPosition(pos)
				local v=c:PointToObjectSpace(pos)
				assert(v.Z<0,"behind camera")
				local k=-v.Z*math.tan(math.rad(f*.5))
				return math.max(math.abs(v.X/k/aspect),math.abs(v.Y/k))
			end
			local seam=((a*V(0,40,0))-(b*V(0,40,0))).Magnitude
			if t<14.85 then assert(seam<.025,"open seam") elseif t>=18 then assert(seam>90) end
			if t>=12.5 and t<19.35 then
				maxWidth=math.max(maxWidth,screenPosition(a*V(-305,40,0)),screenPosition(a*V(-128,193,0)),screenPosition(b*V(305,45,0)))
				assert(maxWidth<.97,"wide frame at "..t.." ratio "..aspect.." reached "..maxWidth)
				gap=math.max(gap,seam)
			elseif (t>=5.7 and t<9.65) or t>=19.35 then
				maxHook=math.max(maxHook,screenPosition(collar:GetPivot().Position))
				assert(maxHook<.94,"lost collar at "..t.." ratio "..aspect.." reached "..maxHook)
			end
			assert(focus>0 and f<90 and opacity>=0 and opacity<=1)
			if t>22.9 then assert(opacity==1) end
			frames+=1
		end
		for step=0,138 do
			t=step/6
			check(16/9,false)
			if t>=5.7 then
				check(9/16,true)
				check(4/3,false)
				check(2.18,true)
			end
			if step%8==0 then task.wait() end
		end
		assert(gap>145 and #root:GetDescendants()<800)
		scene.cleanup()
		assert(not root:FindFirstChild("Surface light"))
		table.insert(results,string.format("%s, %d draws, widest %.3f, collar %.3f, gap %.1f",if fallback then "fallback" else "imported",frames,maxWidth,maxHook,gap))
	end)
	root:Destroy()
	assert(ok,err)
end
return table.concat(results," | ")
