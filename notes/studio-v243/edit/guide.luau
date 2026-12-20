assert(game.PlaceId==133428803360145 and game.GameId==10777975725 and not game:GetService("RunService"):IsRunning(),"Expected Thalassa Edit")
local root=game.StarterPlayer.StarterPlayerScripts
local UI=assert(loadstring(root.DiveClientStyle.Source))()
local Manual=assert(loadstring(root.DiveFieldManual.Source))()
local localPlayer={UserId=73,GetAttribute=function(self,key) return self[key] end}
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
local ui=boot(screen,function() end)
ui.update({hostId=73,money=0,traits={},party={}})
local function has(str)
	for _,ch in screen.BunkerSheet:GetDescendants() do
		if ch:IsA("TextLabel") and string.find(ch.Text,str,1,true) then return true end
	end
	return false
end
callbacks.BunkerGuide()
assert(has("25 earned credits") and has("Reserve Berth") and has("24 with Pulse relay"),"guide")
callbacks.BunkerGuideTab2()
assert(has("Jellyfish Bloom") and has("Ballast rupture") and has("Thruster stall") and not has("Giant squid"))
callbacks.BunkerGuideTab3()
assert(has("UNIDENTIFIED") and not has("Giant squid") and not has("Jellyfish Bloom"))
localPlayer.DiveContactSquid=true
callbacks.BunkerGuideTab1()
callbacks.BunkerGuideTab3()
assert(has("Giant squid") and not has("Leviathan angler"))
callbacks.BunkerClose()
localPlayer.GetAttributeChangedSignal=function() return noop end
local guide=root.DiveGuideScreen.Source
guide="local UI,Manual,player=...\n"..guide:gsub("local UI=require%(script.Parent.DiveClientStyle%)","")
	:gsub("local Manual=require%(script.Parent.DiveFieldManual%)","")
	:gsub("local player=Players.LocalPlayer","")
	:gsub("local function cue%([^%)]*%).-local api={}","local function click() end local api={}")
local create=assert(loadstring(guide))(UI,Manual,localPlayer)
create(screen,function() end,function() end)
callbacks.GuideTab4()
local entries=screen.FieldGuide:FindFirstChild("Entries",true)
assert(entries:FindFirstChild("Drive overheating") and not entries:FindFirstChild("Giant squid"))
callbacks.GuideTab5()
assert(entries:FindFirstChild("Giant squid") and entries:FindFirstChild("Unidentified contact") and not entries:FindFirstChild("Leviathan angler"))
callbacks.GuideTab2()
assert(entries:FindFirstChild("Bridge instruments") and not entries:FindFirstChild("Thruster stall"))
mate.Character:Destroy()
screen:Destroy()
cells:Destroy()
return "PASS: lobby and bridge categories, event procedures, monster unlocks and concealment"
