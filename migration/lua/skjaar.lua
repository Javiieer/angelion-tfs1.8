local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)	npcHandler:onCreatureSay(cid, type, msg)	end
function onThink()						npcHandler:onThink()						end




local function key(cid, message, keywords, parameters, node)
    if not npcHandler:isFocused(cid) then return false end
    local player = Player(cid)
    if not player then return false end

    if player:getMoney() < 1000 then
        npcHandler:say('You do not have enough gold.', cid)
        return true
    end

    -- Reserve the exact key in inventory *before* charging. Never use the
    -- legacy default map-drop insertion, or refund into a full inventory.
    local item = Game.createItem(Angelion18.client(2089), 1)
    if not item then
        npcHandler:say('You do not have enough room or capacity.', cid)
        return true
    end
    item:setActionId(3142)
    if player:addItemEx(item, false) ~= RETURNVALUE_NOERROR then
        item:remove()
        npcHandler:say('You do not have enough room or capacity.', cid)
        return true
    end
    -- NPC callbacks are synchronous. If payment cannot be completed, revoke
    -- only the newly reserved item, never another key already owned.
    if not player:removeMoney(1000) then
        item:remove()
        npcHandler:say('You do not have enough gold.', cid)
        return true
    end
    npcHandler:say('Here it is.', cid)
    return true
end

node1 = keywordHandler:addKeyword({'key'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = 'I would sell you a key for 1000 gold, ok?'})
node1:addChildKeyword({'yes'}, key, {})
node1:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = 'Ok, then not.', reset = true})

node2 = keywordHandler:addKeyword({'mission'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = 'I would sell you a key for 1000 gold, ok?'})
node2:addChildKeyword({'yes'}, key, {})
node2:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = 'Ok, then not.', reset = true})

npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink
