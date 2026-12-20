-- Cmdr admin console (imported from the user's Libraries/Cmdr.rbxm). Opens with F2 for admins only.
-- Admins: anyone in Studio, and rank 254+ in the group that owns the game.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local ADMIN_RANK = 254
local ADMIN_USER_IDS = {} -- extra admins by user id, e.g. [12345] = true

local Events=require(ServerScriptService:WaitForChild("DiveEventCommands"))
local groups=game:GetService("GroupService")
local function groupAdmin(player)
	return game.CreatorType==Enum.CreatorType.Group and Events.groupAdmin(groups,player.UserId,game.CreatorId,ADMIN_RANK)
end

local function isAdmin(player: Player): boolean
	if RunService:IsStudio() or ADMIN_USER_IDS[player.UserId] then return true end
	if game.CreatorType == Enum.CreatorType.Group then
		return groupAdmin(player)
	end
	return player.UserId == game.CreatorId
end

-- The client only shows the console to admins; BeforeRun is the real check.
local function mark(player: Player)
	local allowed=groupAdmin(player)
	if player.Parent~=Players then return end
	player:SetAttribute("DiveEventAdmin",allowed)
	player:SetAttribute("CmdrAdmin",allowed or RunService:IsStudio() or ADMIN_USER_IDS[player.UserId]==true
		or (game.CreatorType==Enum.CreatorType.User and player.UserId==game.CreatorId))
end

-- The event panel never inherits F2's Studio bypass. A local attribute
-- controls visibility only. Recheck group access on the server per request.
local remote=Instance.new("RemoteFunction")
remote.Name="StartDiveEvent"
local last,inFlight={},{}
Players.PlayerRemoving:Connect(function(player)
	last[player],inFlight[player]=nil,nil
end)
remote.OnServerInvoke=function(player,key,round)
	if not Events.known(key) or type(round)~="number" or player:GetAttribute("DiveEventAdmin")~=true then
		return false,"Event access denied."
	end
	local now=os.clock()
	if inFlight[player] or now-(last[player] or -2)<1 then return false,"Wait a moment before retrying." end
	last[player],inFlight[player]=now,true
	local ok,started,message=pcall(function()
		if not groupAdmin(player) or player.Parent~=Players then return false,"Group admin access could not be verified." end
		local hook=game:GetService("ServerStorage"):FindFirstChild("DiveAdmin")
		if not hook then return false,"Dive systems are still loading." end
		return hook:Invoke("StartEvent",key,player,round)
	end)
	inFlight[player]=nil
	if not ok then
		warn("Dive event failed",key,started)
		return false,"The event could not start."
	end
	if started then print(("[Dive admin] %d started %s in run %d"):format(player.UserId,key,round)) end
	return started,message
end
remote.Parent=game:GetService("ReplicatedStorage"):WaitForChild("DiveNet")
Players.PlayerAdded:Connect(mark)
for _, player in Players:GetPlayers() do task.spawn(mark, player) end

-- The GUI stays independent of the optional console and its child commands.
local Cmdr = require(ServerScriptService:WaitForChild("Cmdr"))
Cmdr:RegisterDefaultCommands()
Cmdr:RegisterCommandsIn(script:WaitForChild("Commands"))
Cmdr.Registry:RegisterHook("BeforeRun", function(context)
	if not isAdmin(context.Executor) then return "You don't have permission to run admin commands." end
	return nil
end)
