assert(game.PlaceId==133428803360145 and game.GameId==10777975725 and not game:GetService("RunService"):IsRunning(),"Expected Thalassa Edit")
local root=game.StarterPlayer.StarterPlayerScripts
local UI=assert(loadstring(root.DiveClientStyle.Source))()
local Manual=assert(loadstring(root.DiveFieldManual.Source))()
local Career=assert(loadstring(game.ServerScriptService.DiveCareer.Source))()
local profileSource=game.ServerScriptService.DiveLobbyProfiles.Source:gsub("require%(script.Parent.DiveCareer%)","...")
local Profiles=assert(loadstring(profileSource))(Career)
local localPlayer={UserId=73,Parent=true,SetAttribute=function(self,k,v) self[k]=v end}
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
local beat
local mate={Character=Instance.new("Model"),GetAttribute=function() return localPlayer.DiveTitle end}
local head=Instance.new("Part",mate.Character) head.Name="Head"
local boot=assert(loadstring(client))(UI,Manual,{LocalPlayer=localPlayer,PlayerAdded=noop,PlayerRemoving=noop,GetPlayers=function() return {mate} end},{RenderStepped=noop,Heartbeat={Connect=function(_,fn) beat=fn end}},market,dummy,remote)
local ui=boot(screen,function(action,arg) table.insert(clicked,action) if action=="Title" then Profiles.title(localPlayer,arg) elseif action=="UnlockKit" or action=="EquipKit" then Profiles.selectKit(localPlayer,arg,action=="UnlockKit") end end)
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
data.career=select(7,Profiles.view(localPlayer))
ui.update(data)
callbacks.BunkerCareer()
assert(has("Last Breath") and has("Reach 2,500 m.") and screen:FindFirstChild("Kit_Trauma",true).Text=="LOCKED")
callbacks.BunkerClose()
local recap=Profiles.award(localPlayer,215,"Normal",{depth=10000,artifact=true,win=true})
assert(recap.rank==2 and recap.bonus==25)
task.wait()
data.serviceRecord=select(6,Profiles.view(localPlayer))
ui.update(data)
callbacks.BunkerTitles()
assert(has("Back Breathing") and has("Witness to the Deep") and has("1 RETURN "))
assert(not screen:FindFirstChild("Title_archive",true))
callbacks.Title_return1()
assert(localPlayer.DiveTitle=="Back Breathing")
data.serviceRecord=select(6,Profiles.view(localPlayer))
ui.update(data)
assert(screen:FindFirstChild("Title_return1",true).Text=="REMOVE")
beat(.5)
assert(head.ServiceTitle.Caption.Text=="Back Breathing" and not head.ServiceTitle.AlwaysOnTop)
ui.show(false)
assert(not head:FindFirstChild("ServiceTitle"))
ui.show(true)
callbacks.BunkerTitles()
callbacks.Title_return1()
assert(not localPlayer.DiveTitle)
callbacks.BunkerClose()
data.career=select(7,Profiles.view(localPlayer))
data.money=Profiles.view(localPlayer)
data.party[2].kit="Power"
ui.update(data)
callbacks.BunkerCareer()
assert(has("CREW HAS THIS") and has("LOCK CYCLE") and screen:FindFirstChild("Kit_Trauma",true).Text=="UNLOCK")
callbacks.Kit_Trauma()
assert(Profiles.kit(localPlayer)=="Trauma" and Profiles.view(localPlayer)==140)
data.career=select(7,Profiles.view(localPlayer))
ui.update(data)
assert(screen:FindFirstChild("Kit_Trauma",true).Text=="ACTIVE")
callbacks.Kit_Air()
assert(Profiles.kit(localPlayer)=="Air" and Profiles.view(localPlayer)==140)
callbacks.BunkerClose()
local source=root.DiveClientTerminal.Source
local section=source:sub(source:find("local function results()",1,true),source:find("local pages={",1,true)-1)
local test=assert(loadstring("local UI,c,off,report,row,para,buttonRow,Passage=...\n"..section.."\nresults()"))
test(UI,UI.c,UDim2.fromOffset,{career=recap,survived=true,depth=10000,money=240,artifact=true},
function(h) return UI.frame(screen.BunkerSheet,UI.c.black,nil,UDim2.fromOffset(400,h)) end,function() end,function() end,{lesson=function() return "ok" end})
assert(has("RANK UP") and has("Second Wind available") and has("+240 CR"))
mate.Character:Destroy()
screen:Destroy()
cells:Destroy()
return "Passed career UI, recap, kit switching, titles, crew, free draw, guide, off-sale, mock regional price, existing owner, reserved dock, no purchase"

