local fs = require("@lune/fs")
local luau = require("@lune/luau")
local receipt = 0
local entropyCalls = 0
local persisted = {}
local store = {}
function store:GetAsync(key) return persisted[key] end
function store:UpdateAsync(key, write)
	-- Simulate an optimistic write retried against the same uncommitted profile.
	local function copy(record)
		if type(record) ~= "table" then return record end
		local result = {}
		for k, v in pairs(record) do result[k] = copy(v) end
		return result
	end
	write(copy(persisted[key]))
	persisted[key] = write(copy(persisted[key]))
	return persisted[key]
end
local services = {
	Players = {},
	RunService = {IsStudio = function() return false end},
	DataStoreService = {GetOrderedDataStore = function() return {UpdateAsync=function() end} end, GetDataStore = function() return store end},
	HttpService = {GenerateGUID = function()
		receipt += 1
		return tostring(receipt)
	end},
}
local function session()
	return luau.load(fs.readFile("src/ServerScriptService/DiveLobbyProfiles.luau"),{
		injectGlobals=true,environment={
			script={Parent={DiveCareer="career"}},
			require=function() return luau.load(fs.readFile("src/ServerScriptService/DiveCareer.luau"))() end,
			game={GameId=1,BindToClose=function() end,GetService=function(_,k) return services[k] end},
			typeof=type,Random={new=function() return {} end},
			task={spawn=function(fn) fn() end,wait=function() end},
		}
	})()
end

local profiles=session()
local actors,views={},{}
local event={Connect=function() end}
local players={PlayerAdded=event,PlayerRemoving=event,GetPlayers=function() return actors end}
for i=1,2 do
	actors[i]={UserId=i,DisplayName="Diver"..i,Parent=players,
		SetAttribute=function(self,k,v) self[k]=v end,GetAttribute=function(self,k) return self[k] end}
end
local a,b=actors[1],actors[2]
persisted.u2={order=1}
local signal={FireClient=function(_,p,kind,value) if kind=="Lobby" then views[p]=value end end}
local net={WaitForChild=function() return signal end}
local clock=1
local lobby=luau.load(fs.readFile("src/ServerScriptService/DiveLobby.luau"),{
	injectGlobals=true,environment={
		game={PrivateServerId="",GetService=function(_,key) return if key=="Players" then players elseif key=="RunService" then {IsStudio=function() return true end} else services[key] end,
		ReplicatedStorage={WaitForChild=function() return net end}},
		script={Parent={DiveLobbyProfiles="profiles",DiveReserve="reserve",DiveSimulation="dive"}},
		require=function(k) return if k=="profiles" then profiles elseif k=="reserve" then {id=1} else {targetDepth=10000} end,
		task={spawn=function(fn,...) fn(...) end,defer=function(fn) fn() end},
		os={clock=function() return clock end},typeof=type
	}
})()
lobby.init({isBusy=function() return false end,start=function() return true end})
lobby.cellSync("cell:1",actors,"Normal",4)
local function action(p,k,id) clock+=1 lobby.input(p,k,id) end
action(a,"Launch")
local crew={[a]={},[b]={}}
local cr,recap=lobby.finish(actors,10000,true,true,"Normal",crew)
assert(cr[1]==240 and cr[2]==215 and recap[1].done and not recap[2].done)
assert(views[a].career.xp==265 and views[b].career.xp==215)
assert(views[a].career.order=="Lock cycle" and views[b].career.order=="Hold fast")
action(a,"UnlockKit","Trauma")
action(a,"UnlockKit","Trauma")
assert(lobby.kit(a)=="Trauma" and views[a].money==140 and views[b].money==215)
assert(views[b].party[1].kit=="Trauma" and views[b].party[2].kit=="Air")
action(a,"Launch")
action(a,"EquipKit","Air")
assert(lobby.kit(a)=="Trauma")
crew[a].evaReturn=true
crew[b].lostLife=true
local second,logs=lobby.finish(actors,6000,false,false,"Normal",crew)
assert(second[1]==70 and logs[1].xp==95 and second[2]==45 and not logs[2].done)
assert(views[a].career.xp==360 and views[b].career.xp==260)
assert(views[a].money==210 and views[b].money==260)
print("PASS: 2 independent orders, different payouts from one dive, equipment preview, lock in dive and failure progress")

