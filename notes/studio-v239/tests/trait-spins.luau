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
local Profiles = luau.load(fs.readFile("src/ServerScriptService/DiveLobbyProfiles.luau"), {
	environment = {
		script={Parent={DiveCareer="career"}},
		require=function() return luau.load(fs.readFile("src/ServerScriptService/DiveCareer.luau"))() end,
		game = {GameId = 1, GetService = function(_, name) return services[name] end},
		typeof = type,
		Random = {new = function() return {NextInteger = function(_, low, high)
			assert(low == 1 and high > 0 and high <= 100)
			entropyCalls += 1
			return 1
		end} end},
	},
	injectGlobals = true,
})()

local player = {UserId = 71, Parent = true, SetAttribute = function() end}
persisted.u71 = {money = 130, owned = {Optics = true}, equipped = "Optics"}
Profiles.load(player)
assert(Profiles.choose(player, "Battery") == "Unlock this trait at the spin station.")
assert(Profiles.view(player) == 130 and Profiles.trait(player) == "Optics")
assert(Profiles.spin(player) == "Reserve cells unlocked.")
local credits, equipped, traits, spin = Profiles.view(player)
assert(credits == 105 and equipped == "Optics" and spin.trait == "Battery" and spin.cost == 25)
assert(traits[1].owned and traits[1].odds == 0 and #traits == 8)
assert(Profiles.choose(player, "Battery") == "Reserve cells equipped.")
for i=1,4 do
	local _,_,rows,prev = Profiles.view(player)
	local sum = 0
	for _,row in rows do
		assert((row.odds == 0) == row.owned)
		sum += row.odds
	end
	assert(math.abs(100-sum)<.001)
	Profiles.spin(player)
	local balance,chosen,_,last=Profiles.view(player)
	assert(last.id ~= prev.id and balance == 105-25*i and chosen == "Battery")
end
assert(Profiles.spin(player) == "A spin costs 25 earned credits.")
assert(Profiles.view(player) == 5 and entropyCalls == 5)

local new={UserId=72,Parent=true,SetAttribute=function() end}
Profiles.load(new)
assert(select(5,Profiles.view(new))==0)
assert(Profiles.spin(new)=="Reserve cells unlocked and equipped.")
assert(Profiles.trait(new)=="Battery" and Profiles.view(new)==0)
assert(Profiles.spin(new)=="A spin costs 25 earned credits.")
local rich={UserId=73,Parent=true,SetAttribute=function() end}
persisted.u73={money=200}
Profiles.load(rich)
for i=1,8 do
	local _,_,rows=Profiles.view(rich)
	if i==8 then assert(rows[8].odds==100) end
	Profiles.spin(rich)
	local money,_,after=Profiles.view(rich)
	assert(after[i].owned and money==200-25*(i-1))
end
local count=receipt
assert(Profiles.spin(rich)=="Collection complete. Equip any trait.")
assert(receipt==count and entropyCalls==14 and Profiles.view(rich)==25)
local stale={UserId=74,Parent=true,SetAttribute=function() end}
Profiles.load(stale)
persisted.u74={money=25,owned={Relay=true}}
assert(Profiles.spin(stale)=="Collection refreshed. No credits spent.")
assert(Profiles.view(stale)==25 and not persisted.u74.owned.Battery)
print("PASS: legacy profile, free equip, retries, changing odds, no duplicates, full collection, stale draws")
