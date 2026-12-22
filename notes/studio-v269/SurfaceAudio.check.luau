-- Edit-only verification of the actual client probe and surface cue. No scene or playback.
local src=game.StarterPlayer.StarterPlayerScripts.DiveFinale.Source
local probe=src:sub(src:find("local reviewPath=",1,true),src:find("local V=Vector3.new",1,true)-1)
local cueStart=src:find("local cues={",1,true)
local cueList=src:sub(cueStart,src:find("for _,cue in cues do",cueStart,true)-1)
local create=assert(loadstring([[
local studio,online=...
local RunService={IsStudio=function()return studio end,IsClient=function()return true end}
local task={spawn=function(fn)fn()end}
local sent
local ReplicatedStorage={GetAttribute=function(_,k) if online and k=="KestrelSurfaceVoice" then return "rbxassetid://70608670771546" end end,GetAttributeChangedSignal=function()return {Connect=function()end}end,WaitForChild=function(self) return self end,FireServer=function(_,v)sent=v end}
local breakAt=14
]]..probe..cueList.."return cues,sent"))
local original,sent=create(false)
assert(not sent and #original==13)
local cues,signal=create(false,true)
assert(signal==nil and #cues==14)
local cue=cues[#cues]
local clip=Instance.new("Sound")
clip.Volume=0
clip.SoundId=cue[3]
clip.Parent=game.SoundService
game:GetService("ContentProvider"):PreloadAsync({clip})
local start=os.clock()
repeat task.wait() until clip.IsLoaded or os.clock()-start>2
local duration=clip.TimeLength
clip:Destroy()
assert(duration>3 and duration<cue[6])
assert(cue[1]+duration<cues[5][1] and cues[5][2]=="Cable snap")
return {cue[2],cue[1],cue[1]+duration,cues[5][1],cue[3]}
