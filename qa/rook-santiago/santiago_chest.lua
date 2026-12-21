-- Opt-in QA script. Copy with the companion reward module only after reviewing map preflight.
local CHEST_AID = 62436
local CHEST_ID = 7757
local rewards = dofile("data/lib/angelion/qa/santiago_rewards.lua")
local function keys()
	local root = Storage and Storage.Quest and Storage.Quest.U8_2
	local q = root and root.TheBeginningQuest
	if q and q.SantiagoNpcGreetStorage and q.SantiagoQuestLog then
		return {stage = q.SantiagoNpcGreetStorage, log = q.SantiagoQuestLog}
	end
end

local messages = {
	talk_to_santiago = "Talk to Santiago first.",
	already_claimed = "You have already taken Santiago's supplies.",
	no_space = "Make room for the bag and try again.",
	unavailable = "The supplies are not available right now.",
}
local chestAction = Action()
function chestAction.onUse(player, item)
	local k = keys()
	if not k then
		player:sendCancelMessage(messages.unavailable)
		return true
	end
	local outcome = rewards.claimChest(player, item, k)
	if outcome == "not_tutorial_chest" then
		return false
	end
	if outcome == "received" then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You found a bag containing a coat.")
	else
		player:sendCancelMessage(messages[outcome] or messages.unavailable)
	end
	return true
end
chestAction:aid(CHEST_AID)
if not chestAction:register() then
	error("Santiago QA: chest action registration failed")
end

local startup = GlobalEvent("AngelionQaSantiagoChest")
function startup.onStartup()
	local tile = Tile(Position(32034, 32276, 5))
	local chest = tile and tile:getItemById(CHEST_ID)
	if not chest or not keys() then
		logWarning("Santiago QA: chest or tutorial storages missing; reward not enabled")
		return true
	end
	local aid = chest:getActionId()
	if (aid ~= 0 and aid ~= CHEST_AID) or chest:hasAttribute(ITEM_ATTRIBUTE_UNIQUEID) then
		logWarning("Santiago QA: existing chest selector preserved")
		return true
	end
	if aid == 0 and not chest:setActionId(CHEST_AID) then
		logWarning("Santiago QA: chest binding failed")
	end
	return true
end
startup:type("startup")
startup:register()
