-- Each new crew member record is valid for exactly one dive. Never persist
-- pass ownership or accept an entitlement flag from a client or teleport.
local Marketplace=game:GetService("MarketplaceService")
local Reserve={id=2132768447}

function Reserve.check(player,member,difficulty,current)
	if difficulty~="Normal" and difficulty~="Hard" then return end
	if member.reserveChecked then return end
	member.reserveChecked=true
	task.spawn(function()
		for attempt=1,3 do
			if not current() then return end
			local ok,owned=pcall(function()
				return Marketplace:UserOwnsGamePassAsync(player.UserId,Reserve.id)
			end)
			if not current() then return end
			if ok then
				if owned==true and member.alive then
					member.lives+=1
					member.reserveGranted=true
				end
				return
			end
			if attempt<3 then task.wait(attempt*2) end
		end
		warn("Reserve Berth ownership could not be checked for this dive")
	end)
end
return Reserve
