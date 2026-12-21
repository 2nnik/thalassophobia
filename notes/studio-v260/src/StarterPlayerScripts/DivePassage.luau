-- The guide never infers a threat from a hidden contact or predicts the next encounter.
local Passage={}

function Passage.zone(depth)
    if depth<250 then return "SUNLIT SHELF" end
    if depth<1000 then return "TWILIGHT" end
    if depth<4000 then return "MIDNIGHT" end
    if depth<6000 then return "ABYSSAL PLAIN" end
    return "HADAL TRENCH"
end

function Passage.order(s,started,restored)
    if s.phase=="Surface" then
        return "RECOVERY","Board the rescue ship","Exit through the dive lock","Airlock"
    end
    local assisted=s.difficulty~="Hard" and s.difficulty~="Nightmare"
    if (s.fault or 0)>0 and (assisted or s.outside) then
        local port=s.faultSide==1
        local side=port and "port" or "starboard"
        local other=port and "starboard" or "port"
        local target="Thruster"..(port and "1" or "2")
        if not s.outside then
            return "DRIVE FAULT","Go to the dive lock",s.pairedRepair and "Two divers needed at the stern" or "Repair the "..side.." thruster","Airlock"
        elseif s.bracing then
            return "STABILIZER","Hold the brace","Wait for "..side.." calibration"
        elseif s.pairedRepair and not s.braceHeld then
            return "STERN  /  PAIR","Brace "..other.." first","Partner calibrates "..side, "Thruster"..(port and "2" or "1")
        end
        return "STERN  /  REPAIR","Calibrate "..side,s.pairedRepair and "Your partner has the brace" or "Match the closing rings",target
    end
    if s.phase=="Bottom" then
        if s.carryingArtifact then return "RECOVERY","Bring the artifact inside","Return through the outer latch","Return" end
        if s.crewCarrying then
            if s.outside then return "RECOVERY","Return to the ship","Your crewmate has the artifact","Return" end
            return "RECOVERY","Stand by for ascent","Your crewmate has the artifact"
        end
        if s.outside and s.waveLeft then
            if s.waveSafe then return "PRESSURE","Stay above the wave","Wait for the pulse to clear" end
            return "PRESSURE","Swim up now!",s.canVent and "Or release another seal" or "Get above the red field"
        end
        if s.outside and s.seals and s.seals<3 then
            return "SEABED","Release seals  "..s.seals.."/3","Follow the gold lines"
        end
        if s.outside then return "SEABED","Collect the artifact","Follow the salvage beacon","Artifact" end
        return "SEABED","Leave through the airlock","Find the starboard dive lock","Airlock"
    end
    if s.outside then return "EVA","Return through the latch","Watch oxygen and tether range","Return" end
    if not started then return "DEPARTURE","Start propulsion","Follow AFT signs to the Drive Hall","Engine" end
    if assisted and restored and not s.engine then return "DRIVE HALL","Restart propulsion","Aft of the pipe room","Engine" end
    if s.phase=="Ascent" then return "ASCENT","Reach the surface","Keep the drive running" end
    local zone=Passage.zone(s.depth or 0)
    if assisted and s.systemsOffline then
        if (s.planks or 0)==0 then return "BREACH","Pick up a repair plank","Use the repair rack","Planks" end
        for section,level in s.breaches or {} do
            if level>0 then return "BREACH","Patch section 0"..section,"Tap as each ring closes","Patch"..section end
        end
    end
    local hint=if zone=="SUNLIT SHELF" then "Read the guide at Trench Profile"
        elseif zone=="TWILIGHT" then "Check hull and power in the lab"
        elseif zone=="MIDNIGHT" then "Use short sonar sweeps"
        elseif zone=="ABYSSAL PLAIN" then "Check supplies before diving"
        else "Locate the starboard airlock"
    return zone,"Reach 10,000 m",hint
end

-- Only use the reason already disclosed to the player. Never unlock a dossier here.
local lessons={
    {"fouled","Check the hull monitor for growth. Take the airlock and clear every marked patch, including the keel."},
    {"angler","When you hear the low groan, cut propulsion in the Drive Hall. Wait for it to pass before restarting."},
    {"squid","Follow the rising gurgle. Hold the searchlight on that bearing until the squid releases the ship."},
    {"before the artifact","Open all three seals. Rise when the cradle pulses. Find the return latch before taking the artifact."},
    {"pursuer","Before recovery, patch leaks and save power. Keep propulsion running on the climb."},
    {"oxygen","Turn back with enough air for the return swim. Look for the amber light at the latch."},
    {"predator","Let the danger pass before going outside. Use the exterior cameras to check the route."},
    {"worm","Seal the scraping window early. If someone gets grabbed, spray the creature with foam."},
    {"power","Switch off the searchlight between uses. Check the battery at the hull monitor in the wet lab."},
    {"repeated impacts","After two knocks, silence sonar. If the head starts whining, pull the sonar breaker."},
    {"hull","Check the wet lab monitor. Seal leaks quickly and bring a repair plank to each breached panel."},
}
function Passage.lesson(report)
    if report.survived then return "The artifact is aboard. Your crew brought the Kestrel back from the trench." end
    local reason=string.lower(report.reason or "")
    for _,item in lessons do
        if string.find(reason,item[1],1,true) then return item[2] end
    end
    return "Carry a dressing from the emergency locker. If you are bleeding, treat it or rest in a bunk for five seconds."
end

return Passage
