-- Positions from Giorox creaturescripts/scripts/Inquisition.lua.
local bosses = {
    ushuriel = {1001, 33157,31725,11},
    zugurosh = {1002, 33123,31689,11},
    madareth = {1003, 33194,31768,11},
    golgordan = {1004, 33235,31734,11, 'latrivan'},
    latrivan = {1004, 33235,31734,11, 'golgordan'},
    annihilon = {1005, 33200,31704,11},
    hellgorak = {1006, 33107,31735,11}
}
local portalId = Angelion18.client(9773)
local marker="angelion-inquisition"
local generation=0
local function removePortal(x, y, z, aid, token)
    local tile = Tile(Position(x,y,z))
    local portal = tile and tile:getItemById(portalId)
    if portal and portal:getActionId() == aid and portal:getCustomAttribute(marker)==token then portal:remove() end
end
local kill = CreatureEvent('AngelionInquisition')
function kill.onKill(player, monster)
    if not monster:isMonster() or monster:getMaster() then return true end
    local room = bosses[monster:getName():lower()]
    if not room then return true end
    local aid, x, y, z, twin = table.unpack(room)
    local p = Position(x,y,z)
    local death = monster:getPosition()
    if death.z ~= z or death:getDistance(p) > 24 then return true end
    if twin then
        for _, other in ipairs(Game.getSpectators(Position(33232,31728,11), false, false, 8,8,6,6)) do
            if other:isMonster() and other:getName():lower() == twin and other:getHealth() > 0 then
                return true
            end
        end
    end
    local tile = Tile(p)
    if not tile or tile:getItemById(portalId) then return true end
    local item = Game.createItem(portalId, 1, p)
    if item then
        generation=generation+1
        -- 8859 is named "ghost charm" in the target XML. Keep the donor
        -- label on these instances only, without changing the item catalogue.
        if not item:setAttribute(ITEM_ATTRIBUTE_NAME,"magic forcefield")
            or not item:setActionId(aid) or item:getActionId()~=aid or not item:setCustomAttribute(marker,generation)
            or not addEvent(removePortal,120000,x,y,z,aid,generation) then
            item:remove()
            return true
        end
        player:say('You have two minutes to reach the next room through the portal.', TALKTYPE_MONSTER_SAY)
    end
    return true
end
kill:register()
local login = CreatureEvent('AngelionInquisitionLogin')
function login.onLogin(player)
    player:registerEvent('AngelionInquisition')
    return true
end
login:register()
