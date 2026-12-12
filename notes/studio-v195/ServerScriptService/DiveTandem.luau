local Tandem={}

function Tandem.update(state, eligible, holding)
	local repair=state.thrusterRepair
	if (state.fault or 0)<=0 or state.phase=="Results" then
		state.thrusterRepair=nil
		return repair and repair.holder
	end
	if not repair then
		repair={paired=eligible>=2}
		state.thrusterRepair=repair
	end
	-- A fault that falls back to one diver stays in that mode until repaired.
	if eligible<2 then repair.paired=false end
	if repair.holder and (not repair.paired or not holding) then
		local holder=repair.holder
		repair.holder=nil
		return holder
	end
end

function Tandem.role(state, side)
	local repair=state.thrusterRepair
	if not repair then return end
	if side==state.faultSide then return "Calibrate" end
	if repair.paired then return "Brace" end
end

function Tandem.canCalibrate(state, diver)
	local repair=state.thrusterRepair
	return repair and (not repair.paired or (repair.holder~=nil and repair.holder~=diver))
end

return Tandem
