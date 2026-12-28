-- Keep the target's highest staff account requirement and the group access check.
local function command(words,run)
    local action=TalkAction(words)
    function action.onSay(player,_,arg)
        if player:getAccountType()<6 or not player:getGroup():getAccess() then return false end
        if run(player,arg:match("^%s*(.-)%s*$"))==false then
            player:sendCancelMessage("Invalid parameters or destination.")
        end
        return false
    end
    action:separator(" ")
    action:accountType(6)
    action:access(true)
    assert(action:register())
end
local function info(p,msg) p:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE,msg) end
local function visible(staff,who)
    return who and (not who:isPlayer() or who:getAccountType()<=staff:getAccountType())
end
command("/gethouse",function(p,arg)
    local guid=getPlayerGUIDByName(arg)
    local id=guid and guid>0 and getHouseByPlayerGUID(guid)
    info(p,id and House(id):getName() or "House not found.")
end)
command("/save",function(p)
    local ok=saveServer("manual")
    info(p,ok and "Save requested." or "Save unavailable.")
end)
command("/mode",function(p,arg)
    local v=arg:lower():gsub("-","")
    local worlds={["1"]=WORLD_TYPE_NO_PVP,nopvp=WORLD_TYPE_NO_PVP,nonpvp=WORLD_TYPE_NO_PVP,safe=WORLD_TYPE_NO_PVP,
        ["2"]=WORLD_TYPE_PVP,pvp=WORLD_TYPE_PVP,normal=WORLD_TYPE_PVP,
        ["3"]=WORLD_TYPE_PVP_ENFORCED,pvpe=WORLD_TYPE_PVP_ENFORCED,pvpenforced=WORLD_TYPE_PVP_ENFORCED,war=WORLD_TYPE_PVP_ENFORCED}
    if not worlds[v] then return false end
    Game.setWorldType(worlds[v])
    Game.broadcastMessage("Gameworld type set to "..v..".",MESSAGE_EVENT_ADVANCE)
end)
command("/bc",function(p,arg)
    local kind,msg=arg:match("^(%w+)%s*;%s*(.+)$")
    local types={red=MESSAGE_STATUS_WARNING,blue=MESSAGE_STATUS_CONSOLE_BLUE,white=MESSAGE_EVENT_ADVANCE,green=MESSAGE_INFO_DESCR}
    if arg=="" or (kind and not types[kind:lower()]) then return false end
    Game.broadcastMessage(msg or arg,kind and types[kind:lower()] or MESSAGE_EVENT_ADVANCE)
end)
command("/send",function(p,arg)
    local name,dest=arg:match("^([^;]-)%s*;%s*(.+)$")
    if not name then return false end
    local target=Player(name)
    if not visible(p,target) then return false end
    local x,y,z=dest:match("^(%d+)%s*,%s*(%d+)%s*,%s*(%d+)$")
    local to
    if x and tonumber(x)<65535 and tonumber(y)<65535 and tonumber(z)<=15 then
        to=Position(tonumber(x),tonumber(y),tonumber(z))
    else
        local other=Creature(dest)
        if visible(p,other) then to=other:getPosition()
        elseif Game.getWaypointPositionByName then to=Game.getWaypointPositionByName(dest) end
    end
    if not to or not Tile(to) then return false end
    return target:teleportTo(to)
end)
command("/newtype",function(p,arg)
    local id,name=arg:match("^(%d+)%s*,?%s*(.*)$")
    local who=p
    if name and name~="" then who=Player(name) end
    if not visible(p,who) or not id or not allowed[tonumber(id)] then return false end
    local look=who:getOutfit()
    look.lookType,look.lookTypeEx=tonumber(id),0
    return who:setOutfit(look)
end)
command("!z",function(p,arg)
    local id=math.tointeger(tonumber(arg) or -1)
    if not id or id<0 or id>255 then return false end
    p:getPosition():sendMagicEffect(id)
end)
command("!x",function(p,arg)
    local id=math.tointeger(tonumber(arg) or -1)
    if not id or id<1 or id>255 then return false end
    local pos=p:getPosition()
    pos:sendDistanceEffect(Position(pos.x+math.random(-7,7),pos.y+math.random(-5,5),pos.z),id)
end)
command("!y",function(p,arg)
    local color,text=arg:match("^(%d+)%s*,?%s*(.*)$")
    if not color or tonumber(color)<1 or tonumber(color)>255 then return false end
    Game.sendAnimatedText(text~="" and text or color,p:getPosition(),tonumber(color))
end)
command("/mc",function(p)
    local groups={}
    for _,who in ipairs(Game.getPlayers()) do
        local id=who:getIp()
        if id and id~=0 and visible(p,who) then
            groups[id]=groups[id] or {}
            table.insert(groups[id],who:getName())
        end
    end
    local found=false
    for _,names in pairs(groups) do
        if #names>1 then info(p,table.concat(names,", ")) found=true end
    end
    if not found then info(p,"No shared addresses.") end
end)
command("/mkick",function(p,arg)
    local dx,dy,floors=arg:match("^(%d+)%s*,%s*(%d+)%s*,?%s*(%w*)$")
    dx,dy=tonumber(dx),tonumber(dy)
    if not dx or not dy or dx<1 or dy<1 or dx>255 or dy>255 then return false end
    local count=0
    for _,target in ipairs(Game.getSpectators(p:getPosition(),floors=="true" or floors=="1",true,dx,dx,dy,dy)) do
        if target~=p and not target:getGroup():getAccess() and target:getAccountType()<p:getAccountType() then
            target:remove()
            count=count+1
        end
    end
    info(p,"Disconnected "..count.." players.")
end)

command("/reports",function(p,arg)
    local latest=tonumber(kv.get("angelion.reports.latest")) or 0
    local id=math.tointeger(tonumber(arg) or -1)
    if arg=="" then
        info(p,"Stored bug reports: "..latest..". Use /reports followed by a number.")
    elseif id and id>=1 and id<=latest then
        local key="angelion.reports."..id
        local report=kv.get(key)
        if not report then info(p,"Report unavailable.") return end
        kv.set(key..".reads",(tonumber(kv.get(key..".reads")) or 0)+1)
        info(p,tostring(report))
    else return false end
end)
command("/notations",function(p,arg)
    if arg=="" then return false end
    local name=db.escapeString(arg)
    local row=db.storeQuery("SELECT account_id FROM players WHERE name="..name..MultiWorld.sqlFilter().." LIMIT 1")
    if not row then
        row=db.storeQuery("SELECT p.account_id FROM players p JOIN accounts a ON a.id=p.account_id WHERE a.name="
            ..name..MultiWorld.sqlFilter("p").." LIMIT 1")
    end
    if not row then info(p,"Player or account not found in this world.") return end
    local account=result.getNumber(row,"account_id")
    result.free(row)
    -- Use world-scoped staff notes when available. Never reinterpret an account ban as a note.
    local notes=kv.scoped("angelion-notes"):scoped(tostring(MultiWorld.currentId())):scoped(tostring(account))
    local last=math.tointeger(tonumber(notes:get("latest")) or 0) or 0
    if last>0 then
        local shown=0
        for id=last,math.max(1,last-19),-1 do
            local note=notes:scoped(tostring(id))
            local comment=note:get("comment")
            if type(comment)=="string" and note:get("active")==true then
                local stamp=tonumber(note:get("added")) or 0
                local date=stamp>0 and stamp<32503680000 and os.date("%Y-%m-%d",math.floor(stamp)) or "?"
                info(p,("%s %s [%s] %s"):format(date,tostring(note:get("author") or "unknown"),
                    tostring(note:get("reason") or "-"),comment):sub(1,1024))
                shown=shown+1
            end
        end
        if shown==0 then info(p,"No active notes in the latest entries.") end
        return
    end
    if MultiWorld.isEnabled() then info(p,"No notes for this world.") return end
    -- Single-world installations may still have the original 0.4 table.
    local check=db.storeQuery("SELECT COUNT(*) AS n FROM information_schema.columns WHERE table_schema=DATABASE() AND table_name='bans' AND column_name IN ('type','value','comment','active','added')")
    if not check then info(p,"Cannot check the legacy notes.") return end
    local present=result.getNumber(check,"n")==5
    result.free(check)
    if not present then info(p,"No notations on file.") return end
    local old=db.storeQuery("SELECT comment, added FROM bans WHERE type=4 AND active=1 AND value="..account.." ORDER BY added DESC LIMIT 20")
    if not old then info(p,"No active notations.") return end
    repeat
        info(p,os.date("%Y-%m-%d",result.getNumber(old,"added")).." "..result.getString(old,"comment"))
    until not result.next(old)
    result.free(old)
end)
