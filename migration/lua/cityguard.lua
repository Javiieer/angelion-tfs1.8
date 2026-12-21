local home, target, since, lastHit
function onCreatureAppear(creature)
    local npc=Npc()
    if npc and creature:getId()==npc:getId() then home=npc:getPosition() end
end
function onCreatureDisappear(creature)
    if target==creature:getId() then target=nil end
end
function onCreatureSay() end
function onThink()
    local guard=Npc()
    local p=guard:getPosition()
    home=home or p
    local function valid(player)
        return player and player:getSkull()>=SKULL_WHITE and player:isPzLocked()
            and not player:getTile():hasFlag(TILESTATE_PROTECTIONZONE)
    end
    local now=os.time()
    if target then
        local player=Player(target)
        if not valid(player) or p:getDistance(home)>20 or now-since>10 then
            target=nil
            selfFollow(0)
            guard:teleportTo(home)
        elseif p:getDistance(player:getPosition())<=1 and lastHit~=now then
            doTargetCombatHealth(guard:getId(),target,COMBAT_LIFEDRAIN,-200,-300,CONST_ME_BLOCKHIT)
            since,lastHit=now,now
        end
    else
        for _,player in ipairs(Game.getSpectators(p,false,true,9,9,9,9)) do
            if valid(player) and selfFollow(player:getId()) then
                target,since=player:getId(),now
                selfSay("We do not tolerate people like you here!")
                break
            end
        end
    end
end
