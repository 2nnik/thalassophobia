-- Fish outside the Kestrel, client only. Decorative fish circle the hull and get stranger with depth;
-- the fangtooth shoal masses on its bearing and rams the windows when the server counts a hit.
-- Nothing here changes game state.
local RunService = game:GetService("RunService")

local AMBIENT = 16
local SHOAL = 24
-- Box around the Kestrel in ShipEnvelope space: the hull runs from 70 studs forward (-Z) to 52 aft, 21 to each side.
-- Update both if the hull changes size, or fish swim through the cabin.
local CENTER = Vector3.new(0, 0, -9)
local HALF = Vector3.new(28, 6, 64)
local DIRS = {Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0)}
local SMOOTH = Enum.Material.SmoothPlastic
local NEON = Enum.Material.Neon
local rgb = Color3.fromRGB

return function(site)
	local envelope = site:WaitForChild("ShipEnvelope")
	local folder = Instance.new("Folder")
	folder.Name = "LocalFish"
	folder.Parent = workspace
	local rng = Random.new()
	local ambient, school = {}, {}
	local schoolGlass, schoolCalm = {}, false
	local depth, shown = 0, false
	local shoalLevel, shoalSide, lastHits, leaving = 0, 1, 0, false

	-- Body parts are posed from one CFrame per fish with BulkMoveTo.
	local function piece(fish, class, size, offset, color, material, shape, transparency)
		local p = Instance.new(class or "Part")
		p.Size, p.Color, p.Material = size, color, material or SMOOTH
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = transparency or 0
		if shape == "egg" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		elseif shape == "ball" then
			p.Shape = Enum.PartType.Ball
		end
		p.Parent = fish.model
		table.insert(fish.parts, p)
		table.insert(fish.offsets, offset)
		return p
	end
	local function eye(fish, L, x, y, z, size, color)
		piece(fish, nil, Vector3.one * size * L, CFrame.new(x * L, y * L, z * L), color or rgb(12, 12, 14), if color then NEON else SMOOTH, "ball")
	end
	local function tail(fish, L, color, z)
		-- A forked tail with tapered lobes and a darker upper edge.
		local root = CFrame.new(0, 0, ((z or .62) - .14) * L)
		for _, sign in {-1, 1} do
			local pose = root * CFrame.Angles(-sign * .63, 0, 0) * CFrame.new(0, 0, .138 * L)
			piece(fish, nil, Vector3.new(.047, .116, .42)*L, pose,
				color:Lerp(rgb(34, 63, 79), if sign==1 then .36 else .12), SMOOTH, "egg")
		end
	end

	-- Forms, roughly by depth: silver schoolers, hatchetfish, lanternfish, gulpers, then wrong things.
	local forms = {}
	function forms.silver(f, L)
		local c = rgb(150, 172, 180):Lerp(rgb(96, 140, 150), rng:NextNumber())
		piece(f, nil, Vector3.new(.3 * L, .38 * L, L), CFrame.new(), c, SMOOTH, "egg").Reflectance = .09
		tail(f, L, c)
		piece(f, nil, Vector3.new(.046,.115,.43)*L, CFrame.new(0,.18*L,.06*L)*CFrame.Angles(-.33,0,0),rgb(54,88,107),SMOOTH,"egg")
		for _,sign in {-1,1} do
			piece(f,nil,Vector3.new(.05,.068,.8)*L,CFrame.new(sign*.128*L,.013*L,0),rgb(112,205,211),SMOOTH,"egg")
			piece(f,nil,Vector3.new(.045,.13,.31)*L,CFrame.new(sign*.174*L,-.044*L,.036*L)*CFrame.Angles(.28,sign*.48,0),rgb(64,111,128),SMOOTH,"egg")
		end
		eye(f, L, .13, .05, -.3, .08)
		eye(f, L, -.13, .05, -.3, .08)
	end
	function forms.hatchet(f, L)
		local c = rgb(176, 190, 196)
		piece(f, nil, Vector3.new(.16 * L, .62 * L, .75 * L), CFrame.new(), c, Enum.Material.Foil, "egg")
		tail(f, L, c, .48)
		eye(f, L, .07, .14, -.22, .16)
		eye(f, L, -.07, .14, -.22, .16)
		for i = 1, 4 do eye(f, L, 0, -.27, -.25 + i * .1, .05, rgb(120, 220, 255)) end
	end
	function forms.lantern(f, L)
		local c = rgb(38, 48, 56)
		piece(f, nil, Vector3.new(.26 * L, .3 * L, L), CFrame.new(), c, SMOOTH, "egg")
		tail(f, L, c)
		eye(f, L, .11, .04, -.33, .12)
		eye(f, L, -.11, .04, -.33, .12)
		for i = 1, 6 do eye(f, L, (i % 2 == 0 and .1 or -.1), -.1, -.35 + i * .11, .05, rgb(90, 230, 255)) end
	end
	function forms.gulper(f, L)
		local c = rgb(28, 24, 30)
		piece(f, nil, Vector3.new(.46 * L, .42 * L, .5 * L), CFrame.new(0, 0, -.2 * L), c, SMOOTH, "egg")
		piece(f, nil, Vector3.new(.42 * L, .05 * L, .55 * L), CFrame.new(0, -.2 * L, -.32 * L) * CFrame.Angles(math.rad(14), 0, 0), rgb(60, 30, 34))
		piece(f, nil, Vector3.new(.1 * L, .1 * L, .9 * L), CFrame.new(0, 0, .45 * L), c, SMOOTH, "egg")
		piece(f, nil, Vector3.new(.03 * L, .03 * L, .34 * L), CFrame.new(0, .32 * L, -.32 * L) * CFrame.Angles(math.rad(-50), 0, 0), c)
		eye(f, L, 0, .44, -.46, .09, rgb(120, 255, 210))
		eye(f, L, .16, .08, -.36, .06)
		eye(f, L, -.16, .08, -.36, .06)
	end
	function forms.fangtooth(f, L)
		local c = rgb(58, 40, 36)
		piece(f, nil, Vector3.new(.32 * L, .44 * L, L), CFrame.new(0, 0, .1 * L), c, SMOOTH, "egg")
		piece(f, nil, Vector3.new(.44 * L, .54 * L, .5 * L), CFrame.new(0, .02 * L, -.3 * L), c:Lerp(rgb(20, 14, 14), .4), SMOOTH, "egg")
		tail(f, L, c, .68)
		for _, x in {-.13, -.05, .05, .13} do
			piece(f, nil, Vector3.new(.035 * L, .24 * L, .035 * L), CFrame.new(x * L, -.08 * L, -.52 * L) * CFrame.Angles(math.rad(-12), 0, 0), rgb(236, 228, 210))
		end
		for _, x in {-.09, .09} do
			piece(f, nil, Vector3.new(.035 * L, .2 * L, .035 * L), CFrame.new(x * L, .12 * L, -.5 * L) * CFrame.Angles(math.rad(12), 0, 0), rgb(236, 228, 210))
		end
		eye(f, L, .17, .12, -.36, .07, rgb(255, 60, 40))
		eye(f, L, -.17, .12, -.36, .07, rgb(255, 60, 40))
	end

	-- Past ~4,500 m bodies go pale and translucent, sprout extra eyes, spines and teeth, and swim wrong.
	local function mutate(f, L, m)
		if m <= 0 then return end
		local body = f.parts[1]
		body.Color = body.Color:Lerp(rgb(196, 168, 158), m * .85)
		body.Transparency = .35 * m
		if m > .35 then body.Material = Enum.Material.Glass end
		for _ = 1, math.floor(m * 7 + rng:NextNumber()) do
			local at = Vector3.new(rng:NextNumber(-.16, .16), rng:NextNumber(-.12, .2), rng:NextNumber(-.4, .35))
			eye(f, L, at.X, at.Y, at.Z, rng:NextNumber(.04, .13) * (1 + m), if rng:NextNumber() < .6 then rgb(255, 70, 50) else rgb(255, 214, 90))
		end
		if m > .3 then
			for i = 0, math.floor(3 + m * 5) do
				piece(f, nil, Vector3.new(.05 * L, .1 * L * (1 + m), .05 * L), CFrame.new(0, .2 * L, (-.3 + i * .1) * L) * CFrame.Angles(rng:NextNumber(-.5, .5), 0, 0), rgb(226, 218, 196))
			end
		end
		if m > .55 then
			-- a second, wrong-sized head
			piece(f, nil, Vector3.new(.3, .34, .32) * L * rng:NextNumber(.7, 1.3), CFrame.new(rng:NextNumber(-.18, .18) * L, .16 * L, -.4 * L), body.Color, body.Material, "egg", body.Transparency)
			for _, x in {-.1, 0, .1} do
				piece(f, nil, Vector3.new(.03 * L, .22 * L, .03 * L), CFrame.new(x * L, -.14 * L, -.5 * L) * CFrame.Angles(rng:NextNumber(-.6, .3), 0, rng:NextNumber(-.3, .3)), rgb(236, 228, 210))
			end
		end
	end

	local function build(kind, L, m)
		local f = {model = Instance.new("Model"), parts = {}, offsets = {}, m = m or 0}
		f.model.Name = kind
		forms[kind](f, L)
		mutate(f, L, f.m)
		f.model.Parent = folder
		return f
	end

	local function pickAmbient(d)
		local a = math.clamp(d / 10000, 0, 1)
		local m = math.clamp((a - .42) / .5, 0, 1)
		local roll = rng:NextNumber()
		local kind = if a < .12 then (if roll < .75 then "silver" else "hatchet")
			elseif a < .35 then (if roll < .5 then "hatchet" else "lantern")
			elseif a < .6 then (if roll < .45 then "lantern" elseif roll < .8 then "gulper" else "fangtooth")
			else (if roll < .45 then "gulper" elseif roll < .75 then "fangtooth" else "lantern")
		local size = (if kind == "silver" then rng:NextNumber(1.1, 1.8) else rng:NextNumber(1.4, 2.4)) * (1 + m * rng:NextNumber(.2, 1.2))
		return kind, size, m
	end

	local function place(f, cf)
		local frames = table.create(#f.parts)
		for i, offset in f.offsets do frames[i] = cf * offset end
		workspace:BulkMoveTo(f.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end

	local function respawn(slot)
		local old = ambient[slot]
		if old then old.model:Destroy() end
		local kind, size, m = pickAmbient(depth)
		local f = build(kind, size, m)
		f.angle = rng:NextNumber(0, math.pi * 2)
		f.speed = rng:NextNumber(.06, .16) * (if rng:NextNumber() < .5 then -1 else 1)
		f.gap = rng:NextNumber(2, 13)
		f.height = rng:NextNumber(-7, 6)
		f.seed = rng:NextNumber(0, 100)
		f.dies = os.clock() + rng:NextNumber(22, 40)
		f.built = depth
		ambient[slot] = f
	end

	-- Bow and side panes. The stern has none, so a shoal from aft rams the plating there.
	local function windows(side)
		local out = {}
		local hull = site:FindFirstChild("Pressure hull • Survey refit")
		for _, g in (hull and hull:GetDescendants() or {}) do
			if g:IsA("BasePart") then
				local s = if g.Name == "Bow pressure glazing" then 1
					elseif g.Name == "Laminated observation glass" then (if envelope.CFrame:PointToObjectSpace(g.Position).X > 0 then 2 else 4)
					else nil
				if s == side then table.insert(out, g) end
			end
		end
		return out
	end

	local function clearSchool()
		for _, f in ipairs(school) do f.model:Destroy() end
		table.clear(school)
	end

	local api = {}
	-- Returns the window the shoal is about to hit, when the server counted a new hit.
	function api.update(p)
		depth = p.depth or depth
		if not shown then
			shown = true
			for i = 1, AMBIENT do respawn(i) end
		end
		local level = p.shoal or 0
		local impact
		if level > 0 then
			if #school == 0 or leaving or shoalSide ~= p.shoalSide then
				clearSchool()
				leaving, shoalSide, lastHits = false, p.shoalSide or 1, p.shoalHits or 0
				for i = 1, SHOAL do
					local f = build("fangtooth", rng:NextNumber(1.3, 2.1), math.clamp((depth / 10000 - .42) / .5, 0, 1) * .6)
					f.u, f.v, f.out, f.seed = rng:NextNumber(-1, 1), rng:NextNumber(-4, 5), rng:NextNumber(0, 6), rng:NextNumber(0, 100)
					school[i] = f
				end
				schoolGlass = windows(shoalSide)
			end
			schoolCalm = p.cabinDark == true and not p.light
			if (p.shoalHits or 0) > lastHits then
				lastHits = p.shoalHits
				local glass = schoolGlass[rng:NextInteger(1, math.max(1, #schoolGlass))]
				local side = DIRS[shoalSide]
				-- 1.6 studs off the pane, so the snout touches the glass and does not come through it.
				local target = if glass then glass.Position + envelope.CFrame:VectorToWorldSpace(side) * 1.6
					else envelope.CFrame:PointToWorldSpace(CENTER + side * (math.abs(side:Dot(HALF)) - 1.5))
				local f = school[rng:NextInteger(1, #school)]
				f.ram = {start = os.clock(), target = target}
				impact = target
			end
		elseif #school > 0 and not leaving then
			leaving = os.clock()
		end
		shoalLevel = level
		return impact
	end

	function api.reset()
		shown, leaving, shoalLevel, lastHits = false, false, 0, 0
		clearSchool()
		for i, f in ambient do f.model:Destroy() ambient[i] = nil end
	end

	local approach = 0
	RunService.Heartbeat:Connect(function(dt)
		if not shown then return end
		local t = os.clock()
		local frame = envelope.CFrame
		local half = HALF
		for i, f in ambient do
			-- Old fish are swapped for ones that match the current depth, faster after a big depth change.
			if t > f.dies or (math.abs(depth - f.built) > 1500 and t > f.dies - 18) then respawn(i) f = ambient[i] end
			local twitch = if f.m > 0 then math.noise(t * 2.3, f.seed) * f.m * 2.2 else 0
			-- Squircle orbit: hugs the flat hull sides without cutting through its corners.
			local rx, rz = half.X + 5 + f.gap, half.Z + 5 + f.gap
			local y = f.height + math.sin(t * .7 + f.seed) * 1.2
			local function orbit(angle)
				local c, s = math.cos(angle), math.sin(angle)
				local r = (math.abs(c / rx) ^ 5 + math.abs(s / rz) ^ 5) ^ -.2
				return CENTER + Vector3.new(c * r, y, s * r), r
			end
			local _, reach = orbit(f.angle)
			f.angle += f.speed * dt * (1 + twitch) * rx / reach
			local at = orbit(f.angle)
			local ahead = orbit(f.angle + .05 * math.sign(f.speed))
			local heading = if (ahead - at).Magnitude > .001 then (ahead - at).Unit else Vector3.zAxis
			local look = CFrame.lookAt(at, at + heading)
			if f.m > 0 then look *= CFrame.Angles(math.noise(t * 3, f.seed, 1) * f.m * .6, math.noise(t * 4, f.seed, 2) * f.m * .5, math.noise(t * 2, f.seed, 3) * f.m) end
			look *= CFrame.Angles(0, math.sin(t * 6 + f.seed) * .12, 0)
			place(f, frame * look)
		end
		if #school == 0 then return end
		if leaving and t - leaving > 4 then clearSchool() return end
		local target = if leaving then 0 else shoalLevel
		approach += (target - approach) * math.min(1, dt * 1.5)
		local side = DIRS[shoalSide]
		local across = Vector3.new(side.Z, 0, -side.X)
		local deep = math.abs(side:Dot(half))
		local wide = math.min(math.abs(across:Dot(half)) * .85, 40)
		local sideWorld, acrossWorld = frame:VectorToWorldSpace(side), frame:VectorToWorldSpace(across)
		for _, f in ipairs(school) do
			local out = deep + 3 + f.out + 45 * (1 - approach) + (if schoolCalm then 9 else 0) + (if leaving then (t - leaving) * 18 else 0)
			local swirl = Vector3.new(math.cos(t * 1.9 + f.seed) * 2.2, math.sin(t * 1.4 + f.seed) * 1.3, math.sin(t * 1.7 + f.seed * 2) * 1.6)
			local home = frame:PointToWorldSpace(CENTER) + sideWorld * out + acrossWorld * (f.u * wide) + Vector3.yAxis * f.v + swirl
			local at = home
			if f.ram then
				local k = (t - f.ram.start) / .38
				if k >= 2.2 then f.ram = nil
				else at = home:Lerp(f.ram.target, if k < 1 then k * k else math.max(0, 1 - (k - 1) / 1.2)) end
			end
			local move = at - (f.last or home)
			f.last = at
			local facing = if f.ram and f.ram.target then f.ram.target - at elseif move.Magnitude > .02 then move else (f.facing or -sideWorld)
			if facing.Magnitude > .01 then f.facing = facing.Unit end
			place(f, CFrame.lookAt(at, at + f.facing) * CFrame.Angles(0, math.sin(t * 11 + f.seed) * .2, 0))
		end
	end)

	return api
end
