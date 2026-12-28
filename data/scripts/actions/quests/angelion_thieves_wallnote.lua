-- The Thieves Guild, mission 8 (Dark Cathedral).
-- Reference: zimbadev/crystalserver bf510561e00eb0fe6a511e67e8c58ea46dd90bdc,
-- data-global/scripts/quests/the_thieves_guild_quest/actions_note.lua and
-- data-global/startup/tables/item.lua, AID 12509. Native wall 1451 is untagged.
local quest = Storage and Storage.Quest and Storage.Quest.U8_2 and Storage.Quest.U8_2.TheThievesGuildQuest
if not quest then return end
local position = Position(32598, 32381, 10)
local tokenKey = "angelionThievesNoteToken"
local generation = 0
local function removeNote(token)
    local tile = Tile(position)
    local pinned = tile and tile:getItemById(7872)
    if pinned and pinned:getCustomAttribute(tokenKey) == token then
        pinned:remove()
    end
end
local note = Action()
function note.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if item:getId() ~= 7873 or item:getTopParent() ~= player or not target or not target:isItem() or target:getId() ~= 1451 then return false end
    local pos = target:getPosition()
    if pos.x ~= position.x or pos.y ~= position.y or pos.z ~= position.z then return false end
    if player:getStorageValue(quest.Questline) ~= 8 or player:getStorageValue(quest.Mission08) ~= 1 then return true end
    local tile = Tile(position)
    if not tile then return true end
    if tile:getItemById(7872) then
        player:sendCancelMessage("There is already a note on this wall.")
        return true
    end
    local pinned = Game.createItem(7872, 1, position)
    if not pinned then return true end
    generation = generation + 1
    local token = tostring(os.mtime()) .. ":" .. tostring(player:getGuid()) .. ":" .. tostring(generation)
    pinned:setCustomAttribute(tokenKey, token)
    if pinned:getCustomAttribute(tokenKey) ~= token or not item:remove(1) then
        pinned:remove()
        return true
    end
    player:setStorageValue(quest.Mission08, 2)
    addEvent(removeNote, 5 * 60 * 1000, token)
    return true
end
note:id(7873)
note:register()
