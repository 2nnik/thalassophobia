-- Holding room: standing in a cell forms a crew (first in = owner). The owner sets difficulty, crew size,
-- lock, invites and launch from the on-screen cell panel (DiveNet.CellPanel). Everything else is UI.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lobby = require(script.Parent.DiveLobby)
local net = game.ReplicatedStorage:WaitForChild("DiveNet")
local feed = net:WaitForChild("Feed")
local panel = net:FindFirstChild("CellPanel") or Instance.new("RemoteEvent")
panel.Name = "CellPanel"
panel.Parent = net
local bunker = workspace:WaitForChild("Lobby bunker")
local order = {"Easy","Normal","Hard","Nightmare"}
local INVITE_TIME = 30
local cells = {}
local invites = {} -- [target] = {cell=, from=, expires=}
local lastInvite = {} -- [owner] = os.clock(), rate limit

local function notice(plr,message) feed:FireClient(plr,"Notice",message) end
local function inside(zone,position)
	local offset=zone.CFrame:PointToObjectSpace(position)
	local half=zone.Size*.5
	return math.abs(offset.X)<=half.X and math.abs(offset.Y)<=half.Y+3 and math.abs(offset.Z)<=half.Z
end
local function cellOf(plr)
	for _,cell in cells do if table.find(cell.order,plr) then return cell end end
end
local function sign(part)
	local g=Instance.new("SurfaceGui")
	g.Face,g.SizingMode,g.PixelsPerStud,g.LightInfluence=Enum.NormalId.Front,Enum.SurfaceGuiSizingMode.PixelsPerStud,60,0
	local t=Instance.new("TextLabel")
	t.Name="Legend"
	t.BackgroundTransparency,t.Size=1,UDim2.fromScale(1,1)
	t.Font,t.TextScaled,t.TextWrapped=Enum.Font.Code,true,true
	t.Parent=g
	g.Parent=part
	return t
end
local function setDoor(cell,closed)
	if cell.closed==closed then return end
	cell.closed=closed
	local target=if closed then cell.doorHome+cell.shift else cell.doorHome
	for _,p in cell.door:GetDescendants() do if p:IsA("BasePart") then p.CanCollide=closed end end
	local value=Instance.new("CFrameValue")
	value.Value=cell.door:GetPivot()
	value.Changed:Connect(function(v) cell.door:PivotTo(v) end)
	local tween=TweenService:Create(value,TweenInfo.new(.7,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Value=target})
	tween.Completed:Once(function() value:Destroy() end)
	tween:Play()
end
local function eject(cell,plr,message)
	local root=plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if root then
		plr.Character:PivotTo(cell.exit.CFrame)
		root.AssemblyLinearVelocity=Vector3.zero
	end
	if message and (cell.warned[plr] or 0)<os.clock() then
		cell.warned[plr]=os.clock()+3
		notice(plr,message)
	end
end
local function status(cell)
	local owner=cell.order[1]
	if cell.launching then return "DEPARTING" end
	if owner and Lobby.busy(owner) then
		local g=Lobby.lobby(cell.key)
		return if g and g.deploying then "DEPARTING" else "CAGE IN USE"
	end
	return nil
end
local LAMP = {open=Color3.fromRGB(110,255,140), forming=Color3.fromRGB(220,235,255), departing=Color3.fromRGB(255,45,35)}
local function publish(cell)
	local owner=cell.order[1]
	local ids={}
	for _,p in cell.order do table.insert(ids,tostring(p.UserId)) end
	local state=status(cell)
	local model=cell.model
	model:SetAttribute("Owner",owner and owner.UserId or 0)
	model:SetAttribute("OwnerName",owner and owner.DisplayName or "")
	model:SetAttribute("Members",table.concat(ids,","))
	model:SetAttribute("Difficulty",cell.difficulty)
	model:SetAttribute("Capacity",cell.capacity)
	model:SetAttribute("Locked",cell.locked)
	model:SetAttribute("Status",state or "")
	cell.sign.Text=if owner then "CELL "..cell.n.."\n"..string.upper(cell.difficulty).." · "..#cell.order.."/"..cell.capacity..
		(if cell.locked then " · LOCKED" else "") else "CELL "..cell.n.."\nOPEN"
	cell.sign.TextColor3=if state then Color3.fromRGB(240,90,70) elseif owner then Color3.fromRGB(242,182,80) else Color3.fromRGB(150,220,215)
	local color=if state or cell.locked then LAMP.departing elseif owner then LAMP.forming else LAMP.open
	cell.lamp.Color=color
	cell.lamp.PointLight.Color=color
	for _,beam in cell.laser:GetChildren() do
		if beam:IsA("BasePart") then beam.Transparency=if cell.locked and not cell.closed then .35 else 1 end
	end
end
-- A remote departure is provisional until the crew leaves. Reservation errors,
-- interrupted transfers and the lobby watchdog all clear the same group's flag.
local function recoverDeparture(cell)
	if cell.departure and not cell.departure.deploying then
		cell.departure=nil
		cell.launching=false
		setDoor(cell,false)
		publish(cell)
	end
end
local function launch(cell,plr)
	if cell.launching then return end
	if Lobby.busy(plr) then notice(plr,"The cage is in use. Stand by.") return end
	cell.launching=true
	setDoor(cell,true)
	publish(cell)
	task.wait(1.6)
	local started=false
	if cell.order[1]==plr and plr.Parent==Players then
		Lobby.input(plr,"Launch")
		local g=Lobby.lobby(cell.key)
		started=Lobby.busy(plr) or (g~=nil and g.deploying==true)
		if g and g.deploying then cell.departure=g end
	end
	if not started then
		cell.launching=false
		setDoor(cell,false)
		publish(cell)
	end
	-- On success the door stays shut until the crew has left the cell.
end
local function invitable(cell,target)
	return typeof(target)=="Instance" and target:IsA("Player") and target.Parent==Players
		and not table.find(cell.order,target) and not Lobby.busy(target)
end

panel.OnServerEvent:Connect(function(plr,action,arg)
	if type(action)~="string" then return end
	if action=="Accept" or action=="Decline" then
		local inv=invites[plr]
		invites[plr]=nil
		if action=="Decline" or not inv or inv.expires<os.clock() then return end
		local cell=inv.cell
		if cell.order[1]~=inv.from or cell.launching or #cell.order>=cell.capacity or Lobby.busy(plr) then
			notice(plr,"That invite is no longer open.")
			return
		end
		local current=cellOf(plr)
		if current then eject(current,plr) end
		cell.allowed[plr]=os.clock()+5 -- passes the lock while the scan picks them up
		local character=plr.Character
		if character then character:PivotTo(cell.zone.CFrame*CFrame.new(0,-cell.zone.Size.Y/2+3,0)) end
		return
	end
	local cell=cellOf(plr)
	if not cell or cell.order[1]~=plr or cell.launching then return end
	if action=="Difficulty" and table.find(order,arg) then
		cell.difficulty=arg
	elseif action=="Size" and type(arg)=="number" and arg>=2 and arg<=4 and arg%1==0 then
		if arg<#cell.order then notice(plr,"Your crew already has "..#cell.order.." divers.") return end
		cell.capacity=arg
	elseif action=="Lock" then
		cell.locked=arg==true
	elseif action=="Launch" then
		task.spawn(launch,cell,plr)
		return
	elseif action=="Invite" then
		local target=Players:GetPlayerByUserId(tonumber(arg) or 0)
		if not target or not invitable(cell,target) then return end
		if (lastInvite[plr] or 0)>os.clock() then return end
		lastInvite[plr]=os.clock()+1
		invites[target]={cell=cell,from=plr,expires=os.clock()+INVITE_TIME}
		panel:FireClient(target,"Invite",{cell=cell.n,from=plr.DisplayName,expires=INVITE_TIME})
		notice(plr,"Invite sent to "..target.DisplayName..".")
		return
	else
		return
	end
	publish(cell)
end)
Players.PlayerRemoving:Connect(function(plr) invites[plr]=nil lastInvite[plr]=nil end)

for _,model in bunker:WaitForChild("Cells"):GetChildren() do
	local n=model:GetAttribute("Cell")
	if not n then continue end
	local cell={n=n,key="cell:"..n,model=model,zone=model.Zone,exit=model.Exit,door=model.Door,laser=model.Laser,lamp=model["Cell lamp"],
		order={},warned={},allowed={},difficulty="Normal",capacity=4,locked=false,closed=false,launching=false}
	cell.doorHome=cell.door:GetPivot()
	cell.shift=cell.door:GetAttribute("CloseShift") or Vector3.zero
	cell.sign=sign(model["Status sign"])
	cells[n]=cell
	publish(cell)
end

while not Lobby.ready() do task.wait(.2) end
while true do
	task.wait(.25)
	local where={}
	for _,plr in Players:GetPlayers() do
		local character=plr.Character
		local root=character and character:FindFirstChild("HumanoidRootPart")
		local humanoid=character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health>0 then
			for n,cell in cells do
				if inside(cell.zone,root.Position) then where[plr]=n break end
			end
		end
	end
	local changed=false
	for n,cell in cells do
		local before={} for _,p in cell.order do table.insert(before,p.UserId) end
		for i=#cell.order,1,-1 do
			if where[cell.order[i]]~=n then table.remove(cell.order,i) end
		end
		for plr,at in where do
			if at==n and not table.find(cell.order,plr) then
				local invited=(cell.allowed[plr] or 0)>os.clock()
				if cell.launching then eject(cell,plr,"That crew is departing.")
				elseif cell.locked and #cell.order>0 and not invited then eject(cell,plr,"Cell "..n.." is locked by "..cell.order[1].DisplayName..".")
				elseif #cell.order>=cell.capacity then eject(cell,plr,"Cell "..n.." is full.")
				else table.insert(cell.order,plr) cell.allowed[plr]=nil end
			end
		end
		recoverDeparture(cell)
		if #cell.order==0 then
			cell.departure=nil
			cell.capacity,cell.locked=4,false
			if cell.launching then cell.launching=false end
			setDoor(cell,false)
		end
		-- invites die with their owner's ownership
		for target,inv in invites do
			if inv.cell==cell and (cell.order[1]~=inv.from or inv.expires<os.clock()) then invites[target]=nil end
		end
		Lobby.cellSync(cell.key,cell.order,cell.difficulty,cell.capacity)
		local after={} for _,p in cell.order do table.insert(after,p.UserId) end
		local signature=table.concat(after,",")..cell.difficulty..cell.capacity..tostring(cell.locked)..(status(cell) or "")
		if signature~=cell.signature then
			cell.signature=signature
			changed=changed or table.concat(before,",")~=table.concat(after,",")
			publish(cell)
		end
		for plr in cell.warned do if plr.Parent~=Players then cell.warned[plr]=nil end end
		for plr,t in cell.allowed do if t<os.clock() then cell.allowed[plr]=nil end end
	end
	if changed then Lobby.refresh() end
end
