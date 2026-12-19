-- Run with Lune in Studio snapshot. Actual lobby plus actual cell launch/status.
-- No networking. Keep occupants in the zone. Replace visuals, clock and platform services only.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local root = "src/ServerScriptService/"
local src = fs.readFile(root.."DiveLobbyCells.server.luau")
local function section(a,b)
    return src:sub(assert(src:find(a,1,true)),src:find(b,1,true)-1)
end
local cellLogic = section("local function status(", "local LAMP")..section("local function recoverDeparture(", "local function invitable").."return launch,status,recoverDeparture"
for _,size in {1,2,4} do
    for _,mode in {"rejected","interrupted","watchdog","hostLeft","control"} do
        if mode=="hostLeft" and size==1 then continue end
        local failed, delayed, removed
        local tasks, roster = {}, {}
        local calls, now = 0, 1
        local signal = {Connect=function() end}
        local players = {PlayerAdded=signal,PlayerRemoving={Connect=function(_,fn) removed=fn end},GetPlayers=function() return roster end}
        for i=1,size do roster[i]={UserId=i,DisplayName="Crew"..i,Parent=players} end
        local services = {Players=players,RunService={IsStudio=function() return false end},
            TeleportService={TeleportInitFailed={Connect=function(_,fn) failed=fn end}}}
        local feed = {FireClient=function() end}
        local env = {
            game={GameId=1,PrivateServerId="",GetService=function(_,k) return services[k] end,
                ReplicatedStorage={WaitForChild=function() return {WaitForChild=function() return feed end} end}},
            task={spawn=function(fn,...) local args={...} table.insert(tasks,function() fn(table.unpack(args)) end) end,
                delay=function(s,fn) assert(s==35) delayed=fn end, wait=function(s) now+=s end},
            script={Parent={DiveLobbyQueue="q",DiveLobbyProfiles="p",DiveReserve="r",DiveSimulation="s"}},
            require=function(k) return ({
                q={private=function() calls+=1 return mode~="rejected","test" end},
                p={init=function() end,load=function() end,forget=function() end,trait=function() return nil end,kit=function() return "Air" end,
                    ready=function() return true end,view=function() return 0,nil,{},nil,0 end},
                r={id=2132768447},s={targetDepth=10000}})[k] end,
            os={clock=function() return now end},warn=function() end,typeof=type,
            Players=players,setDoor=function(c,v) c.closed=v end,publish=function() end
        }
        local lobby=luau.load(fs.readFile(root.."DiveLobby.luau"),{environment=env,injectGlobals=true})()
        env.Lobby=lobby
        local launch,status,recover=luau.load(cellLogic,{environment=env,injectGlobals=true})()
        local function drain() while #tasks>0 do table.remove(tasks,1)() end end
        lobby.init({isBusy=function() return false end})
        drain()
        local cell={key="cell:1", order=roster,closed=false,launching=false}
        local function sync() return lobby.cellSync(cell.key,roster,"Normal",4) end
        sync()
        launch(cell,roster[1])
        drain()
        assert(calls==1 and cell.closed)
        recover(cell)
        local previous=delayed
        if mode=="hostLeft" then removed(table.remove(roster,1)) end
        if mode=="interrupted" then failed(roster[1]) elseif mode=="watchdog" or mode=="hostLeft" then now+=35 delayed() end
        now+=2
        recover(cell)
        local group=sync()
        assert((group.deploying==true)==(mode=="control"))
        local state=status(cell)
        local closed=cell.closed
        launch(cell,roster[1])
        drain()
        if mode=="control" then
            assert(closed and state=="DEPARTING" and calls==1)
        else
            assert(not closed and state==nil and calls==2)
            if mode=="interrupted" then
                previous()
                recover(cell)
                assert(cell.closed and group.deploying, "Old watchdog released the new transfer")
            end
        end
    end
end


print("PASS: 9 retries, 2 host exits, stale timers and 3 pending departure guards")
