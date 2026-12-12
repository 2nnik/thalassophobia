local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local Movement=require(ReplicatedStorage:WaitForChild("DiveLocomotion"))

local intent=Instance.new("RemoteEvent")
intent.Name="DiveSprintIntent"
local players={}
local function register(player)
	players[player]={held=false}
end
Players.PlayerAdded:Connect(register)
Players.PlayerRemoving:Connect(function(player) players[player]=nil end)
for _,player in Players:GetPlayers() do register(player) end

intent.OnServerEvent:Connect(function(player,held)
	local state=players[player]
	if not state or type(held)~="boolean" then return end
	state.held=held
end)
intent.Parent=ReplicatedStorage

RunService.Heartbeat:Connect(function(dt)
	for player,state in players do
		local character=player.Character
		if character~=state.character then
			state.character,state.held=character,false
			state.stamina,state.rest,state.exhausted=1,Movement.RecoveryDelay,false
			state.lastPercent,state.publish,state.running=nil,0,false
			player:SetAttribute("DiveStamina",1)
			player:SetAttribute("DiveExhausted",false)
		end
		local h=character and character:FindFirstChildOfClass("Humanoid")
		local root=character and character:FindFirstChild("HumanoidRootPart")
		if not h or not root then continue end
		local available=Movement.available(h,root)
		local v=root.AssemblyLinearVelocity
		local moving=h.FloorMaterial~=Enum.Material.Air and v.X*v.X+v.Z*v.Z>2.25
		local running=Movement.advance(state,dt,state.held and available,available and moving)
		if h.WalkSpeed==Movement.WalkSpeed or h.WalkSpeed==Movement.RunSpeed then
			local wanted=if running then Movement.RunSpeed else Movement.WalkSpeed
			if h.WalkSpeed~=wanted then h.WalkSpeed=wanted end
		end
		local runningOnFoot=running and moving
		if state.running~=runningOnFoot then
			state.running=runningOnFoot
			character:SetAttribute("DiveRunning",runningOnFoot)
		end
		state.publish-=dt
		if state.publish<=0 then
			local percent=math.round(state.stamina*100)
			if percent~=state.lastPercent then
				state.lastPercent=percent
				player:SetAttribute("DiveStamina",percent/100)
			end
			player:SetAttribute("DiveExhausted",state.exhausted)
			state.publish=.12
		end
	end
end)
