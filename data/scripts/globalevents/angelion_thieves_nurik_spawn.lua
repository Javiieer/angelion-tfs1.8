-- Missing Venore NPC on the active Angelion ClientID map.
-- Source spawn: opentibiabr/canary 42a9b1adf2202c8a25fa303106edea2004b7f452,
-- data-otservbr-global/world/otservbr-npc.xml (Nurik, 32931/32071/8, radius 1).
-- The original Angelion map bundle is not stored in the repository; add only
-- the verified missing NPC at runtime, never replace the map or duplicate it.
local event = GlobalEvent("AngelionThievesNurikSpawn")
function event.onStartup()
    if _G.NpcSystemBackendLoaded ~= "crystal" or configManager.getString(configKeys.MAP_NAME) ~= "Angelion-ClientID" then
        return true
    end
    if Npc("Nurik") then
        return true
    end
    local position = Position(32931, 32071, 8)
    local tile = Tile(position)
    local ground = tile and tile:getGround()
    if not ground or ground:getId() ~= 408 or tile:hasProperty(CONST_PROP_BLOCKSOLID) or tile:hasFlag(TILESTATE_FLOORCHANGE) then
        return true
    end
    local npc = Game.createNpc("Nurik", position, false, false, CONST_ME_NONE)
    if npc then
        npc:setMasterPos(position, 1)
    end
    return true
end
event:register()
