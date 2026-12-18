-- Profile transactions are committed per operation, including an idempotent run receipt.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local localMode = RunService:IsStudio() or game.GameId == 0
local store = if localMode then nil else DataStoreService:GetDataStore("Thalassophobia_Profile_1")
local depthBoard = if localMode then nil else DataStoreService:GetOrderedDataStore("Thalassophobia_BestDepth_1")
local Profiles = {}
Profiles.spinCost = 25
local rng = Random.new()
local cache, locked, pending, loading = {}, {}, {}, {}
local contactWrites={}
local updateClient, notifyFailure
-- Only dive earnings fund this collection. An owned item never re-enters the draw.
local catalog = {
	{id="Battery", name="Reserve cells", description="Crew  /  20% less steady system drain. Damage still costs power.", weight=10},
	{id="Optics", name="Focusing lens", description="Crew  /  Repel the squid in 1.9 seconds of light instead of 2.8.", weight=14},
	{id="Welder", name="Hull welder", description="Personal  /  Faster crack seals and 25% more timing tolerance for hull and thruster repairs.", weight=14},
	{id="Baffle", name="Engine baffle", description="Crew  /  5 extra seconds to silence the engine. Descent is 5% slower. Ascent stays at full speed.", weight=12},
	{id="Tank", name="Reserve cylinder", description="Personal  /  Carry 5 extinguisher charges instead of 3.", weight=13},
	{id="Diver", name="Rebreather", description="Personal  /  105 seconds of oxygen per swim instead of 80.", weight=15},
	{id="Medic", name="Field medic", description="Crew  /  Two extra pressure dressings in the locker at launch.", weight=12},
	{id="Relay", name="Pulse relay", description="Crew  /  Ascent pulse cooldown drops from 32 to 24 seconds.", weight=10},
}
local byId = {}
for _, item in catalog do byId[item.id] = item end

local function drawPool(data)
	local weight,owned=0,0
	for _,item in catalog do
		if data.owned[item.id]==true then owned+=1 else weight+=item.weight end
	end
	return weight,if owned==0 then 0 else Profiles.spinCost
end

local function normalize(raw)
	local data = if typeof(raw) == "table" then raw else {}
	data.money = math.max(0, math.floor(tonumber(data.money) or 0))
	data.owned = if typeof(data.owned) == "table" then data.owned else {}
	data.equipped = if byId[data.equipped] and data.owned[data.equipped] then data.equipped else ""
	data.receipts = if typeof(data.receipts) == "table" then data.receipts else {}
	data.contacts = if typeof(data.contacts) == "table" then data.contacts else {}
	data.bestDepth = math.max(0, math.floor(tonumber(data.bestDepth) or 0))
	return data
end

local function notify(plr)
	if plr.Parent and updateClient then updateClient(plr) end
end

local function transact(plr, receipt, mutate)
	local id = plr.UserId
	while locked[id] do task.wait(.1) end
	locked[id] = true
	local function write(raw)
		local data = normalize(raw)
		if not table.find(data.receipts,receipt) then
			mutate(data)
			table.insert(data.receipts, receipt)
			if #data.receipts > 128 then table.remove(data.receipts,1) end
		end
		return data
	end
	local ok, data
	if localMode then
		ok, data = true, write(cache[id])
	else
		ok, data = pcall(function()
			return store:UpdateAsync("u"..id, write)
		end)
	end
	if ok then cache[id] = data end
	locked[id] = nil
	return ok
end

function Profiles.init(changed, notice)
	updateClient, notifyFailure = changed, notice
	game:BindToClose(function()
		local deadline = os.clock()+25
		while (next(pending) or next(locked) or next(contactWrites)) and os.clock()<deadline do task.wait(.15) end
	end)
end
function Profiles.load(plr)
	local id=plr.UserId
	if loading[id] or cache[id] then return end
	loading[id]=true
	local retry=0
	repeat
		local ok,raw=true,nil
		if store then ok,raw=pcall(function() return store:GetAsync("u"..id) end) end
		if ok then
			cache[id]=normalize(raw)
		else
			retry+=1
			if notifyFailure and (retry==1 or retry%6==0) then
				notifyFailure(plr,"Your credit ledger is unavailable. Reconnecting before deployment.")
			end
			task.wait(math.min(12,2^math.min(retry,4)))
		end
	until cache[id] or not plr.Parent
	loading[id]=nil
	if cache[id] then
		for contact,seen in cache[id].contacts do
			if seen==true then plr:SetAttribute("DiveContact"..contact,true) end
		end
	end
	if cache[id] then plr:SetAttribute("DiveGuideOff",cache[id].guideOff==true) end
	if cache[id] then plr:SetAttribute("DiveBestDepth",cache[id].bestDepth) end
	notify(plr)
end
-- First-dive checklist: true once the diver surfaced with it or hid it.
function Profiles.setGuide(plr,hidden)
	local data=cache[plr.UserId]
	if not data or (data.guideOff==true)==hidden then return end
	transact(plr,HttpService:GenerateGUID(false),function(saved) saved.guideOff=hidden end)
	plr:SetAttribute("DiveGuideOff",hidden)
end
function Profiles.recordContact(plr,contact)
	local id=plr.UserId
	if not cache[id] or plr:GetAttribute("DiveContact"..contact) then return end
	plr:SetAttribute("DiveContact"..contact,true)
	contactWrites[id]=(contactWrites[id] or 0)+1
	local receipt=HttpService:GenerateGUID(false)
	task.spawn(function()
		local retry=1
		while not transact(plr,receipt,function(data) data.contacts[contact]=true end) do
			task.wait(retry)
			retry=math.min(8,retry*2)
		end
		contactWrites[id]-=1
		if contactWrites[id]==0 then contactWrites[id]=nil end
	end)
end
function Profiles.ready(plr)
	return cache[plr.UserId] ~= nil and not locked[plr.UserId] and not pending[plr.UserId]
end
function Profiles.trait(plr)
	local data=cache[plr.UserId]
	return if data then data.equipped else ""
end
function Profiles.view(plr)
	local data=cache[plr.UserId] or normalize(nil)
	local rows={}
	local total,cost=drawPool(data)
	local cumulative,displayed=0,0
	for _,item in catalog do
		local row=table.clone(item)
		row.owned=data.owned[row.id]==true
		row.equipped=data.equipped==row.id
		if not row.owned then cumulative+=row.weight end
		local through=if total==0 then 0 else math.round(1000*cumulative/total)
		row.odds=(through-displayed)/10
		displayed=through
		table.insert(rows,row)
	end
	return data.money,data.equipped,rows,data.spinResult,cost
end
function Profiles.choose(plr,id)
	local item=byId[id]
	if not item or not Profiles.ready(plr) then return "Loadout is busy." end
	local response=""
	local ok=transact(plr,HttpService:GenerateGUID(false),function(data)
		if not data.owned[id] then
			response="Unlock this trait at the spin station."
			return
		end
		data.equipped=if data.equipped==id then "" else id
		response=if data.equipped=="" then "Trait unequipped." else item.name.." equipped."
	end)
	return if ok then response else "Could not save your loadout. Try again."
end
function Profiles.spin(plr)
	if not Profiles.ready(plr) then return "Loadout is busy." end
	local cached=cache[plr.UserId]
	local total,cost=drawPool(cached)
	if total==0 then return "Collection complete. Equip any trait." end
	if cached.money<cost then return "A spin costs "..cost.." earned credits." end
	-- Pick once. Recheck both the pool and price against the latest saved
	-- profile on every UpdateAsync retry, including a second server's write.
	local roll=rng:NextInteger(1,total)
	local selected
	for _,item in catalog do
		if cached.owned[item.id]~=true then
			roll-=item.weight
			if roll<=0 then selected=item break end
		end
	end
	local receipt=HttpService:GenerateGUID(false)
	local ok=transact(plr,receipt,function(data)
		local remaining,price=drawPool(data)
		if remaining~=total or price~=cost or data.money<price or data.owned[selected.id] then return end
		data.money-=price
		data.owned[selected.id]=true
		if price==0 then data.equipped=selected.id end
		data.spinResult={id=receipt,trait=selected.id,cost=price}
	end)
	if not ok then return "Could not save your spin. Check your collection." end
	local result=cache[plr.UserId].spinResult
	if not result or result.id~=receipt then return "Collection refreshed. No credits spent." end
	return selected.name..(if cost==0 then " unlocked and equipped." else " unlocked.")
end
function Profiles.award(plr,amount)
	if amount<=0 then return end
	local id=plr.UserId
	local receipt=HttpService:GenerateGUID(false)
	pending[id]=(pending[id] or 0)+1
	task.spawn(function()
		local delaySeconds=1
		while not transact(plr,receipt,function(data) data.money+=amount end) do
			if delaySeconds==1 and notifyFailure then notifyFailure(plr,"Award save delayed. Reconnecting to your credit ledger.") end
			task.wait(delaySeconds)
			delaySeconds=math.min(8,delaySeconds*2)
		end
		pending[id]-=1
		if pending[id]==0 then pending[id]=nil end
		notify(plr)
	end)
end
-- Best depth for the lobby board: profile first, then the ranked list (keeps the higher value).
function Profiles.recordDepth(plr,depth)
	depth=math.floor(tonumber(depth) or 0)
	local id=plr.UserId
	if depth<=(plr:GetAttribute("DiveBestDepth") or 0) then return end
	plr:SetAttribute("DiveBestDepth",depth)
	pending[id]=(pending[id] or 0)+1
	local receipt=HttpService:GenerateGUID(false)
	task.spawn(function()
		local delaySeconds=1
		while not transact(plr,receipt,function(data) data.bestDepth=math.max(data.bestDepth,depth) end) do
			task.wait(delaySeconds)
			delaySeconds=math.min(8,delaySeconds*2)
		end
		if depthBoard then
			for _=1,4 do
				local ok=pcall(function()
					depthBoard:UpdateAsync("u"..id,function(old) return math.max(tonumber(old) or 0,depth) end)
				end)
				if ok then break end
				task.wait(4)
			end
		end
		pending[id]-=1
		if pending[id]==0 then pending[id]=nil end
	end)
end
Profiles.depthBoard=depthBoard
function Profiles.forget(plr)
	if localMode then return end
	task.spawn(function()
		while locked[plr.UserId] or pending[plr.UserId] or loading[plr.UserId] or contactWrites[plr.UserId] do task.wait(.5) end
		if not Players:GetPlayerByUserId(plr.UserId) then cache[plr.UserId]=nil end
	end)
end
return Profiles
