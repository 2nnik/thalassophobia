assert(game.PlaceId==133428803360145 and game.GameId==10777975725 and not game:GetService("RunService"):IsRunning(),"Expected Thalassa Edit")
local root=game.StarterPlayer.StarterPlayerScripts
local UI=assert(loadstring(root.DiveClientStyle.Source))()
local Manual=assert(loadstring(root.DiveFieldManual.Source))()
local Profiles=assert(loadstring(game.ServerScriptService.DiveLobbyProfiles.Source))()
local localPlayer={UserId=73,Parent=true,SetAttribute=function() end}
Profiles.load(localPlayer)
local callbacks={}
local button=UI.button
UI.button=function(parent,caption,id,bg,fg,fn)
	callbacks[id]=fn
	return button(parent,caption,id,bg,fg,fn)
end
local noop={Connect=function() end}
local owned,sale,asked=false,false,0
local market={PromptGamePassPurchaseFinished=noop,
	UserOwnsGamePassAsync=function() return owned end,
	GetProductInfoAsync=function() return {IsForSale=sale,PriceInRobux=17} end,
	PromptGamePassPurchase=function() asked+=1 end}
local cells=Instance.new("Folder")
local dummy={WaitForChild=function() return cells end}
local remote={OnClientEvent=noop}
local client=root.DiveLobbyClient.Source
local function sub(a,b)
	local i,j=string.find(client,a,1,true)
	assert(i,a)
	client=client:sub(1,i-1)..b..client:sub(j+1)
end
sub('local Players=game:GetService("Players")','local UI,Manual,Players,RunService,market,bunker,remote=...')
sub('local RunService=game:GetService("RunService")','')
sub('local UI=require(script.Parent.DiveClientStyle)','')
sub('local Manual=require(script.Parent.DiveFieldManual)','')
sub('local market=game:GetService("MarketplaceService")','')
sub('local bunker=workspace:WaitForChild("Lobby bunker",30)','')
sub('local remote=game.ReplicatedStorage:WaitForChild("DiveNet"):WaitForChild("CellPanel",30)','')
sub('school.Parent=workspace.CurrentCamera','school.Parent=cells')
local screen=Instance.new('ScreenGui')
local clicked={}
local boot=assert(loadstring(client))(UI,Manual,{LocalPlayer=localPlayer,PlayerAdded=noop},{RenderStepped=noop},market,dummy,remote)
local ui=boot(screen,function(action) table.insert(clicked,action) end)
local money,equipped,traits,_,cost=Profiles.view(localPlayer)
local data={hostId=73,money=money,traits=traits,spinCost=cost,reserveId=2132768447,party={{id=73,trait=""},{id=74,name="Crew",trait="Medic"}}}
ui.update(data)
local function has(str)
	for _,ch in screen.BunkerSheet:GetDescendants() do
		if ch:IsA("TextLabel") and string.find(ch.Text,str,1,true) then return true end
	end
	return false
end
callbacks.BunkerTraits()
assert(has("First draw is free") and has("Field medic") and has("HOLDING CELL") and screen.BunkerSheet.Visible and not screen.BunkerCard.Visible,"traits")
local spin=screen:FindFirstChild("SpinTrait",true)
assert(spin.Active and spin.Text=="FREE")
callbacks.SpinTrait()
assert(clicked[1]=="SpinTrait")
callbacks.BunkerClose()
callbacks.BunkerGuide()
assert(has("25 earned credits") and has("Reserve Berth") and has("24 with Pulse relay"),"guide")
callbacks.BunkerClose()
callbacks.BunkerReserve()
task.wait()
assert(has("OFF SALE") and not screen:FindFirstChild("ReservePurchase",true),"off sale")
callbacks.BunkerClose()
sale=true
callbacks.BunkerReserve()
task.wait()
assert(has("17 Robux") and screen:FindFirstChild("ReservePurchase",true),"regional price")
callbacks.BunkerClose()
owned=true
callbacks.BunkerReserve()
task.wait()
assert(has("ACTIVE") and not screen:FindFirstChild("ReservePurchase",true),"owner")
callbacks.BunkerClose()
data.reserved=true ui.update(data)
assert(screen.BunkerCard.BunkerDock.Visible and not screen.BunkerCard.BunkerReserve.Visible,"dock")
assert(asked==0)
screen:Destroy()
cells:Destroy()
return "Passed: crew, free draw, guide, off-sale, mock regional price, existing owner, reserved dock, no purchase"
