local Intercom={}
Intercom.__index=Intercom

local calls={
	{depth=0,id="91294398637751",label="OPENING"},
	{depth=500,id="97627395015655",label="500 M"},
	{depth=3000,id="95418885953543",label="3,000 M"},
}
-- Noncommercial private tester cast. Disable PrivateAudioReview before enabling sales or public access.
local cloudReview=game.GameId==10777975725 and script:GetAttribute("PrivateAudioReview")==true
local tracks={
	MERCER_WAKE="97739419882910",
	MERCER_D0500="101835939843891",
	MERCER_D1250="72760624201286",
	MERCER_D3000="95086699414869",
	MERCER_D3800="92503461916179",
	MERCER_D5600="115601140181930",
	MERCER_D6800="107591225935481",
	GENERAL_D7000="121322770542094",
	GENERAL_D9200="100710478573943",
	GENERAL_BOTTOM="97226117920690",
	GENERAL_PICKUP="98447515817670",
	GENERAL_A8000="94561772789824",
	GENERAL_A5000="70386766378344",
	MERCER_A0750="82273035757196",
	MERCER_SURFACE="70608670771546",
}
if cloudReview then
	local rs=game:GetService("ReplicatedStorage")
	rs:SetAttribute("KestrelSurfaceVoice","rbxassetid://"..tracks.MERCER_SURFACE)
	rs:SetAttribute("KestrelOpeningVoice","rbxassetid://"..tracks.MERCER_WAKE)
end
-- Keep the local Studio preview available when the group test is disabled.
local studio=game:GetService("RunService"):IsStudio()
local ready=setmetatable({},{__mode="k"})
local path="rbxasset://sounds/KestrelReview133428803360145/"
local function clip(key,label,duration,depth)
	local uri=if cloudReview then "rbxassetid://"..tracks[key] else path..key..".ogg"
	return {sound=uri,label=label,duration=duration,depth=depth,
		speaker=if key:sub(1,7)=="GENERAL" then "GENERAL" else "MERCER"}
end
local opening=clip("MERCER_WAKE","OPEN",6.21)
local down={
	clip("MERCER_D0500","500 M",7.89,500),
	clip("MERCER_D1250","1250 M",7.60,1250),
	clip("MERCER_D3000","3000 M",7.28,3000),
	clip("MERCER_D3800","3800 M",6.44,3800),
	clip("MERCER_D5600","5600 M",7.94,5600),
	clip("MERCER_D6800","6800 M",9.85,6800),
	clip("GENERAL_D7000","7000 M",11.49,7000),
	clip("GENERAL_D9200","9200 M",8.80,9200),
}
local bottom=clip("GENERAL_BOTTOM","FLOOR",5.05)
local pickup=clip("GENERAL_PICKUP","RETURN",3.29)
local up={
	clip("GENERAL_A8000","8000 M",8.04,8000),
	clip("GENERAL_A5000","5000 M",5.58,5000),
	clip("MERCER_A0750","750 M",5.41,750),
}
function Intercom.previewReady(player)
	if studio then ready[player]=true end
end

local metal=Color3.fromRGB(27,51,55)
local amber=Color3.fromRGB(242,164,76)
local green=Color3.fromRGB(103,233,181)

function Intercom.start(site,crew)
	local holder=Instance.new("Model")
	holder.Name="Surface Security intercom"
	local hull=site.HullMotion
	local origin=hull.CFrame*(site.ShipEnvelope:GetAttribute("IntercomMount") or CFrame.new(-7.5,-.23,-20.64))
	local function part(name,size,offset,color,material)
		local p=Instance.new("Part")
		p.Name,p.Size,p.CFrame,p.Color=name,size,origin*CFrame.new(offset),color
		p.Material=material or Enum.Material.Metal
		p.CanCollide,p.CanTouch,p.Massless=false,false,true
		p.Parent=holder
		local weld=Instance.new("WeldConstraint")
		weld.Part0,weld.Part1,weld.Parent=hull,p,p
		return p
	end
	local cabinet=part("Cabinet",Vector3.new(3.2,2,.37),Vector3.zero,metal)
	part("Speaker grille",Vector3.new(1.05,1.4,.10),Vector3.new(-.91,0,.24),Color3.fromRGB(10,21,26))
	for i=-3,3 do
		part("Grille slot",Vector3.new(.86,.045,.035),Vector3.new(-.91,i*.16,.30),metal)
	end
	local panel=part("Status screen",Vector3.new(1.58,.88,.12),Vector3.new(.61,.24,.24),Color3.fromRGB(7,22,25))
	local lamp=part("Call lamp",Vector3.new(.14,.14,.12),Vector3.new(1.25,-.53,.26),metal)
	part("Answer switch",Vector3.new(.65,.32,.19),Vector3.new(.48,-.54,.26),Color3.fromRGB(146,91,42))
	local gui=Instance.new("SurfaceGui")
	gui.Face,gui.CanvasSize,gui.LightInfluence=Enum.NormalId.Back,Vector2.new(250,132),0
	gui.Parent=panel
	local display=Instance.new("TextLabel")
	display.Size,display.BackgroundTransparency=UDim2.fromScale(1,1),1
	display.Font,display.TextSize,display.TextColor3=Enum.Font.Code,29,green
	display.Text,display.Parent="SURFACE SECURITY\nSTANDBY",gui
	if cloudReview then
		local credit=Instance.new("TextLabel")
		credit.Name="Voice credit"
		credit.BackgroundTransparency=1
		credit.Size=UDim2.fromScale(1,.18)
		credit.Position=UDim2.fromScale(0,.81)
		credit.Font,credit.TextSize,credit.TextColor3=Enum.Font.Code,16,green
		credit.Text="VOICES / ELEVENLABS"
		credit.Parent=gui
	end
	local prompt=Instance.new("ProximityPrompt")
	prompt.Style=Enum.ProximityPromptStyle.Custom
	prompt.ActionText,prompt.ObjectText="Answer call","Surface Security"
	prompt.KeyboardKeyCode=Enum.KeyCode.E
	prompt.RequiresLineOfSight,prompt.MaxActivationDistance=false,9
	prompt:SetAttribute("Action","SecurityIntercom")
	prompt.Enabled,prompt.Parent=false,cabinet

	local voice=Instance.new("Sound")
	voice.Name,voice.Volume="Mercer",1.15
	voice.RollOffMode,voice.RollOffMinDistance,voice.RollOffMaxDistance=Enum.RollOffMode.Linear,16,60
	voice.Parent=cabinet
	for _,call in calls do
		local clip=Instance.new("Sound")
		clip.Name,clip.SoundId,clip.Parent=call.label,"rbxassetid://"..call.id,voice
	end
	local ring=Instance.new("Sound")
	ring.Name,ring.SoundId,ring.Volume="Call chime","rbxasset://sounds/electronicpingshort.wav",.5
	ring.RollOffMode,ring.RollOffMinDistance,ring.RollOffMaxDistance=Enum.RollOffMode.Linear,12,37
	ring.Parent=cabinet
	holder.Parent=site.Stations
	local self=setmetatable({holder=holder,voice=voice,ring=ring,display=display,lamp=lamp,
		prompt=prompt,crew=crew,nextCall=2,queue={}},Intercom)
	voice.Ended:Connect(function() self:complete() end)
	task.spawn(function()
		pcall(game:GetService("ContentProvider").PreloadAsync,game:GetService("ContentProvider"),voice:GetChildren())
	end)
	return self
end

function Intercom:refresh()
	local pending=if not self.playing then self.queue[1] else nil
	local state=if self.playing then (self.playing.speaker or "MERCER").." • "..self.playing.label elseif pending then "CALL • "..pending.label else "STANDBY"
	self.display.Text=(if self.playing and self.playing.speaker=="GENERAL" then "COMMAND" else "SURFACE SECURITY").."\n"..state
	self.display.TextColor3=if pending then amber else green
	self.lamp.Color=if pending then amber elseif self.playing then green else metal
	self.lamp.Material=if pending or self.playing then Enum.Material.Neon else Enum.Material.Metal
	self.prompt.Enabled=pending~=nil
end

function Intercom:play(call)
	self.playing=call
	self.ring:Stop()
	self:refresh()
	self.voice.SoundId=call.sound or "rbxassetid://"..call.id
	if call.sound then
		-- The suit receiver carries the pickup warning out to the seabed.
		self.voice.RollOffMinDistance=if call==pickup then 150 else 50
		self.voice.RollOffMaxDistance=if call==pickup then 210 else 125
		self.voice.Volume=.92
	end
	self.voice:Play()
	-- Recover the answer button if a recording is unavailable on this server.
	task.delay(if call.duration then call.duration+(if cloudReview then 3 else .45) else 65,function()
		if self.holder.Parent and self.playing==call then
			self.voice:Stop()
			self:complete()
		end
	end)
end

function Intercom:complete()
	self.playing=nil
	self:refresh()
	if self.queue[1] then self.ring:Play() end
end

function Intercom:wake()
	if self.awake then return end
	self.awake=true
	self.review=cloudReview or (studio and self.crew~=nil and next(self.crew)~=nil)
	if self.review and not cloudReview then
		for player in self.crew do
			if not ready[player] then self.review=false break end
		end
	end
	self.crew=nil
	if self.review then
		self.downIndex,self.upIndex=1,1
		self:play(opening)
	else
		self:play(calls[1])
	end
end

function Intercom:broadcast(call)
	table.clear(self.queue)
	if self.playing then self.voice:Stop() end
	self:play(call)
end

function Intercom:pickup()
	if not self.review or self.picked then return end
	self.picked=true
	self:broadcast(pickup)
end

function Intercom:reviewStep(s)
	local call
	if s.phase=="Descent" then
		while down[self.downIndex] and s.deepest>=down[self.downIndex].depth do
			call=down[self.downIndex]
			self.downIndex+=1
		end
	elseif s.phase=="Bottom" and not self.landed then
		self.landed=true
		if not self.picked then call=bottom end
	elseif s.phase=="Ascent" then
		while up[self.upIndex] and s.depth<=up[self.upIndex].depth do
			call=up[self.upIndex]
			self.upIndex+=1
		end
	end
	if call then
		if s.phase=="Descent" and call.depth<6800 then
			-- Keep the answer switch, then open the channel for a busy crew.
			self.queue[1]=call
			self.ring:Play()
			self:refresh()
			task.delay(5,function()
				if self.holder.Parent and self.queue[1]==call then self:broadcast(call) end
			end)
		else
			self:broadcast(call)
		end
	end
end

function Intercom:update(s)
	if self.review then self:reviewStep(s) return end
	local depth=s.deepest
	local queued=false
	while calls[self.nextCall] and depth>=calls[self.nextCall].depth do
		local idle=not self.playing and #self.queue==0
		table.insert(self.queue,calls[self.nextCall])
		self.nextCall+=1
		queued=true
		if idle then self.ring:Play() end
	end
	if queued then self:refresh() end
end

function Intercom:answer()
	if self.playing or not self.queue[1] then return end
	self:play(table.remove(self.queue,1))
end

function Intercom:destroy()
	self.holder:Destroy()
end

return Intercom
