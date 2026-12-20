-- Run the actual transition logic offline without opening a sound device.
local fs,luau=require("@lune/fs"),require("@lune/luau")
local src=fs.readFile("src/StarterPlayerScripts/DiveClientFeedback.luau")
local block=src:sub(assert(src:find("local bloomAge",1,true)),src:find("local function nearbyAudio",1,true)-1)
local score={IsReady=false,IsPlaying=false,Asset="",Volume=0}
function score:Play() self.IsPlaying=true end
function score:Stop() self.IsPlaying=false end
local mix=luau.load("local score=... local prev={depth=4800} local musicLevel,musicMode=1,'Dive'\n"..block..[[
return function(dt,active,panic,duck,m)
	musicLevel=m
	return mixBloom(dt,active,panic,duck)
end]])(score)
assert(mix(.1,false,false,false,1)==0 and score.Asset=="rbxassetid://1839251926")
assert(mix(.1,true,false,false,1)==0)
score.IsReady=true
for i=1,100 do mix(.1,true,false,false,1) end
assert(score.IsPlaying and score.Volume>.20)
for i=1,12 do mix(.1,true,false,true,1) end
assert(score.Volume<.05)
mix(.1,true,false,false,0)
assert(score.Volume==0)
for i=1,10 do mix(.1,true,false,false,.5) end
assert(score.Volume>.08 and score.Volume<.17)
for i=1,50 do mix(.1,false,false,false,1) end
assert(not score.IsPlaying and score.Volume==0)
mix(.2,true,false,false,1)
assert(score.IsPlaying)
mix(.1,false,true,false,1)
assert(not score.IsPlaying and score.Volume==0)
print("PASS: load fallback, score fade, duck, mute, half volume, exit and panic silence")
