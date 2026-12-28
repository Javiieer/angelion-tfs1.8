-- The Thieves Guild, final shared choice. Native untagged drawers 2434.
-- Reference: zimbadev/crystalserver bf510561e00eb0fe6a511e67e8c58ea46dd90bdc,
-- data-global/startup/tables/chest.lua (RewardEnd).
local quest = Storage and Storage.Quest and Storage.Quest.U8_2 and Storage.Quest.U8_2.TheThievesGuildQuest
if not quest then return end
local rewards = { [32209] = 8021, [32211] = 7404, [32213] = 8073 }
local reward = Action()
function reward.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local pos = item:getPosition()
    if item:getId() ~= 2434 or pos.x ~= 32309 or pos.z ~= 8 or not rewards[pos.y] then return false end
    if player:getStorageValue(quest.Questline) ~= 9 or player:getStorageValue(quest.Mission08) ~= 3 or player:getStorageValue(quest.Door) ~= 1 or player:getStorageValue(quest.RewardEnd) >= 1 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The drawer is empty.")
        return true
    end
    if player:addItem(rewards[pos.y], 1, false) then
        player:setStorageValue(quest.RewardEnd, 1)
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found your reward.")
    else
        player:sendCancelMessage("You do not have enough room for your reward.")
    end
    return true
end
for y in pairs(rewards) do reward:position(Position(32309, y, 8)) end
reward:register()
