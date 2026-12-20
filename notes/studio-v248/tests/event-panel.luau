local fs,luau,rb=require("@lune/fs"),require("@lune/luau"),require("@lune/roblox")
local source=fs.readFile("src/StarterPlayerScripts/DiveEventPanel.luau")
source=source:gsub("local UI=require%(script.Parent.DiveClientStyle%)","local UI,game,UDim2,Vector2,Enum=...")
local function signal()
	return {Connect=function(self,fn) self.send=fn end}
end
local input={InputBegan=signal(),InputEnded=signal(),WindowFocusReleased=signal(),KeyboardEnabled=true,
	GetFocusedTextBox=function() return nil end}
local gui={}
local game={GetService=function(_,key) return if key=="GuiService" then gui else input end}
local screen={AbsoluteSize=rb.Vector2.new(1000,700),GetPropertyChangedSignal=signal}
local buttons={}
local function node() return {} end
local UI={frame=node,label=node,edge=node,make=node,c={}}
function UI.button(_,_,id,_,_,fn)
	buttons[id]={press=fn}
	return buttons[id]
end
local make=luau.load(source)(UI,game,rb.UDim2,rb.Vector2,rb.Enum)
local calls={}
local allow=false
local net={StartDiveEvent={InvokeServer=function(_,name,round)
	table.insert(calls,{name,round})
	return allow,"Busy"
end}}
local panel=make(screen,net,function() end)
assert(not panel:update(7,false))
local function key(k) input.InputBegan.send({KeyCode=rb.Enum.KeyCode[k]},false) end
key("LeftAlt")
assert(buttons.EventButton.Modal)
buttons.EventButton.press()
assert(not buttons.EventButton.Modal and panel:update(7,false))
buttons.StartEvent.press()
assert(#calls==0)
buttons.Category3.press()
buttons.Event2.press()
buttons.StartEvent.press()
assert(calls[1][1]=="Squid" and calls[1][2]==7 and panel:update(7,false))
allow=true
buttons.StartEvent.press()
assert(#calls==2 and not panel:update(7,false))
key("P")
buttons.Event4.press()
assert(not panel:update(nil,false))
buttons.StartEvent.press()
assert(#calls==2)
panel:update(8,true)
key("P")
buttons.Event2.press()
buttons.StartEvent.press()
assert(#calls==2)
buttons.Event1.press()
buttons.StartEvent.press()
assert(#calls==3 and calls[3][1]=="Bloom" and calls[3][2]==8)
print("Command panel input, confirmation, decline, role loss, new round and ascent passed")
