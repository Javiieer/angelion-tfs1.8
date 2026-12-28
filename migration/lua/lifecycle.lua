local advance=CreatureEvent("AngelionAdvance")
function advance.onAdvance(player,skill,oldLevel,newLevel)
    if newLevel>oldLevel then player:saveAsync() end
    return true
end
assert(advance:register())
local slayer=CreatureEvent("AngelionPythius")
function slayer.onKill(player,monster)
    if monster:isMonster() and not monster:getMaster() and monster:getName():lower()=="pythius the rotten" then
        local dest=Position(32577,31402,15)
        if Tile(dest) and player:teleportTo(dest) then
            dest:sendMagicEffect(CONST_ME_TELEPORT)
            player:say("NICE FIGHTING LITTLE WORM, YOUR VICTORY SHALL BE REWARDED!",TALKTYPE_MONSTER_SAY)
        end
    end
    return true
end
assert(slayer:register())
local login=CreatureEvent("AngelionLogin")
function login.onLogin(player)
    player:registerEvent("AngelionAdvance")
    player:registerEvent("AngelionPythius")
    return true
end
assert(login:register())
