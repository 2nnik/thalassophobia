assert(game.PlaceId==133428803360145 and not game:GetService("RunService"):IsRunning(),"Expected Thalassa Edit")
local src=game.StarterPlayer.StarterPlayerScripts
local UI=assert(loadstring(src.DiveClientStyle.Source))()
local s=src.DiveClientInstruments.Source
local a=assert(s:find("    local film=",1,true)) local b=assert(s:find("    edgeGrain(film)",a,true))
local create=assert(loadstring("local gui,frame,UI=...\n"..s:sub(a,b-1).."return film"))
local panel=Instance.new("Folder") local gui=Instance.new("ScreenGui",panel) gui.DisplayOrder=9
local frame=Instance.new("Frame",gui) frame.Visible=false
local film=create(gui,frame,UI)
assert(not film.Enabled and film.ScreenInsets==Enum.ScreenInsets.None and film.DisplayOrder==8)
frame.Visible=true task.wait() assert(film.Enabled)
gui.Enabled=false task.wait() assert(not film.Enabled)
gui.Enabled=true task.wait() assert(film.Enabled)
frame.Visible=false task.wait() assert(not film.Enabled)
gui:Destroy() task.wait() assert(film.Parent==nil)
panel:Destroy()
return "full viewport / visibility / cleanup OK"
