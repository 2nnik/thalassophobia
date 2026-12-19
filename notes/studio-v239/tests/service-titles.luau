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
	DataStoreService = {GetOrderedDataStore = function() return {} end, GetDataStore = function() return store end},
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
			game={GameId=1,GetService=function(_,k) return services[k] end},
			typeof=type,Random={new=function() return {} end},
			task={spawn=function(fn) fn() end},
		}
	})()
end
local p={UserId=71,Parent=true,SetAttribute=function(self,k,v) self[k]=v end,
	GetAttribute=function(self,k) return self[k] end}
local profiles=session()
local function record() return select(6,profiles.view(p)) end

local contacts={}
local manual=fs.readFile("src/StarterPlayerScripts/DiveFieldManual.luau"):split("Manual.contacts={")[2]
for key in manual:gmatch('{"(%w+)"') do contacts[key]=true end
contacts.Ribbon=nil
persisted.u71={money=19,bestDepth=10000,contacts=contacts,title="archive",owned={Relay=true},equipped="Relay"}
profiles.load(p)
assert(not p.DiveTitle and record().returns==0 and #record().rows==15)
assert(profiles.title(p,"archive")=="Title not yet earned.")
assert(profiles.title(p,"madeup")=="Title not yet earned.")
profiles.title(p,"deep")
assert(p.DiveTitle=="Hadal Diver")
profiles.recordContact(p,"Ribbon")
profiles.title(p,"archive")
assert(p.DiveTitle=="Witness to the Deep")
profiles.award(p,30)
assert(record().returns==0 and profiles.view(p)==49)
assert(profiles.title(p,"return1")=="Title not yet earned.")
for i=1,100 do
	local clear=({"Easy","Normal","Hard","Nightmare"})[i] or "Normal"
	profiles.award(p,215,clear,{depth=10000,artifact=true,win=true})
	assert(record().returns==i)
	if i<4 then assert(profiles.title(p,"all")=="Title not yet earned.") end
	if i==4 then profiles.title(p,"all") assert(p.DiveTitle=="Master of the Abyss") end
	if i<100 then assert(profiles.title(p,"return100")=="Title not yet earned.") end
end
for _,row in record().rows do
	assert(row.count>=row.target)
	profiles.title(p,row.id)
	assert(p.DiveTitle==row.name)
end
profiles=session()
p.DiveTitle=nil
profiles.load(p)
assert(record().returns==100 and p.DiveTitle=="Master of the Abyss" and profiles.trait(p)=="Relay")
profiles.title(p,"")
-- Sounding, Hold fast, Recovery and Daylight pay bonuses. 66 completions in 100 trips.
assert(p.DiveTitle==nil and persisted.u71.title=="" and persisted.u71.money==21549+66*25)
print("PASS: legacy data, saved contacts, failure, all milestones, retries, reconnect, clear and title validation")

