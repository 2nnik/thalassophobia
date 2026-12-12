-- Cabin darkness on this client during a dive: the ambient fill fades toward black as the ship goes deeper,
-- and a personal flashlight (F, D-pad down, or the LIGHT touch button) aims where the player looks.
-- Light levels of the ship's lamps stay on the server (DiveWorld). The lobby is untouched.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ContextActionService = game:GetService("ContextActionService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")

local DEEP = Color3.fromRGB(4, 7, 9)
local FULL_DARK_DEPTH = 3000
local ACTION = "DiveFlashlight"

return function()
	local api = {}
	local base = nil -- Lighting.Ambient before the dive, restored on reset
	local level = -1
	local bound, on = false, false
	local holder, beam = nil, nil
	local site = workspace:WaitForChild("Thalassa")
	local net = ReplicatedStorage:WaitForChild("DiveNet")
	local nextReport = 0
	local fPrompts = {}
	ProximityPromptService.PromptShown:Connect(function(prompt)
		if prompt.KeyboardKeyCode == Enum.KeyCode.F then fPrompts[prompt] = true end
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt) fPrompts[prompt] = nil end)

	local function click()
		local s = Instance.new("Sound")
		s.SoundId, s.Volume, s.PlaybackSpeed = "rbxassetid://9120090466", .35, if on then 1.2 else .9
		s.Parent = SoundService
		s:Play()
		task.delay(1, s.Destroy, s)
	end

	local function setLight(value)
		if on == value then return end
		on = value
		if on and not holder then
			holder = Instance.new("Part")
			holder.Name = "DiveFlashlight"
			holder.Size = Vector3.one * .2
			holder.Transparency = 1
			holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.CastShadow = true, false, false, false, false
			beam = Instance.new("SpotLight")
			beam.Face, beam.Range, beam.Angle, beam.Brightness, beam.Shadows = Enum.NormalId.Front, 34, 36, 2.45, true
			beam.Color = Color3.fromRGB(255, 240, 214)
			beam.Parent = holder
			holder.Parent = workspace.CurrentCamera
		end
		if beam then beam.Enabled = on end
	end

	-- The beam sits just below the eyes so it does not wash out what is right in front of the camera.
	RunService:BindToRenderStep(ACTION, Enum.RenderPriority.Camera.Value + 2, function()
		if on and holder then holder.CFrame = workspace.CurrentCamera.CFrame * CFrame.new(.25, -.35, 0) end
		-- While the Hollow hunts, tell the server where the beam points; holding it on the creature drives it off.
		if on and site:GetAttribute("StalkerHunting") and os.clock() >= nextReport then
			nextReport = os.clock() + .15
			local remote = net:FindFirstChild("StalkerLight")
			if remote then remote:FireServer(workspace.CurrentCamera.CFrame.LookVector) end
		end
	end)

	local function toggle(_, state, input)
		if state ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
		if input and input.KeyCode == Enum.KeyCode.F and next(fPrompts) then return Enum.ContextActionResult.Pass end
		setLight(not on)
		click()
		return Enum.ContextActionResult.Sink
	end

	local function bind(value)
		if bound == value then return end
		bound = value
		if value then
			ContextActionService:BindAction(ACTION, toggle, true, Enum.KeyCode.F, Enum.KeyCode.DPadDown)
			ContextActionService:SetTitle(ACTION, "LIGHT")
			ContextActionService:SetPosition(ACTION, UDim2.new(1, -170, 1, -120))
		else
			ContextActionService:UnbindAction(ACTION)
			setLight(false)
		end
	end

	-- p: the dive snapshot. Aboard and alive, the flashlight is available; outside, the suit headlamp takes over.
	function api.update(p)
		if not base then base = Lighting.Ambient end
		local aboard = p.outside ~= true and p.alive ~= false and p.phase ~= "Results"
		bind(aboard)
		-- Even at the dock the cabin is dim; by FULL_DARK_DEPTH only lamps and the flashlight light it.
		local target = math.floor((.45 + .55 * math.clamp((p.depth or 0) / FULL_DARK_DEPTH, 0, 1)) * 20 + .5) / 20
		if target ~= level then
			level = target
			TweenService:Create(Lighting, TweenInfo.new(2), {Ambient = base:Lerp(DEEP, level)}):Play()
		end
	end

	function api.reset()
		bind(false)
		if base then
			TweenService:Create(Lighting, TweenInfo.new(1), {Ambient = base}):Play()
		end
		level = -1
	end

	function api.isOn() return on end
	return api
end
