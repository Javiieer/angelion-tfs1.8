-- crystalcompat/bank.lua
-- Restores the bank parsers that the crystalserver-structured NPCs expect.
-- The "migrate Crystal NPCs to crystalserver structure" step imported NPCs
-- (Suzy, Jessica, Tesha, Elgar, Lokur, Hireling...) that call Npc:parseBank /
-- :parseBankMessages / :parseGuildBank and a global NpcBankGreetCallback, but
-- those helpers were never ported -> every bank interaction crashed with
-- "attempt to call a nil value (method 'parseBank')".
-- This reimplements them on top of the classic npcsystem NpcHandler (say + focus).

if _G.CrystalBankCompatLoaded then return end
_G.CrystalBankCompatLoaded = true

local state = {} -- [cid] = { action, amount, name, awaiting }

local function tell(npcHandler, creature, text)
	npcHandler:say(text, creature)
end

local function clear(cid)
	state[cid] = nil
end

-- Accept whole positive coin amounts, within the legacy transaction limit.
local function validAmount(amount)
    return math.type(amount) == "integer" and amount > 0 and amount <= 4294967295
end

local function parseAmount(text, all)
    if text == "all" then return validAmount(all) and all or nil end
    if not text or not text:match("^%d+$") then return nil end
    local amount = tonumber(text)
    return validAmount(amount) and amount or nil
end

function Npc.parseBank(self, message, npc, creature, npcHandler)
	if not creature then
		return false
	end
	local player = Player(creature)
	if not player then
		return false
	end
	local cid = creature:getId()
	local raw = tostring(message):match("^%s*(.-)%s*$")
    local msg = raw:lower()
    local st = state[cid]
    local npcId = npc:getId()
    if st and st.npcId ~= npcId then clear(cid); st = nil end
    if msg == "no" or msg == "cancel" then
        clear(cid)
        tell(npcHandler, creature, "As you wish.")
        return true
    end
    if msg == "balance" then
        clear(cid)
        tell(npcHandler, creature, "Your account balance is " .. player:getBankBalance() .. " gold.")
        return true
    end

	-- Multi-step dialog in progress
	if st then
		if st.awaiting == "amount" then
			local amount = parseAmount(msg, st.action == "withdraw" and player:getBankBalance() or player:getMoney())
            if not validAmount(amount) then
				clear(cid)
				tell(npcHandler, creature, "That is not a valid amount.")
				return true
			end
			st.amount = amount
			st.awaiting = "confirm"
			tell(npcHandler, creature, "Do you want to " .. st.action .. " " .. amount .. " gold coins? Say {yes} or {no}.")
			return true
		elseif st.awaiting == "confirm" then
			if msg == "yes" then
				local action, amount, name = st.action, st.amount, st.name
				clear(cid)
				if not validAmount(amount) then
                    tell(npcHandler, creature, "That is not a valid amount.")
                    return true
                end
                if action == "deposit" then
                    if player:getMoney() < amount then
						tell(npcHandler, creature, "You don't have enough money.")
					elseif player:getBankBalance() > math.maxinteger - amount or not player:depositMoney(amount) then
                        tell(npcHandler, creature, "The transaction failed.")
                    else
                        tell(npcHandler, creature, "You have deposited " .. amount .. " gold coins into your bank account.")
                    end
				elseif action == "withdraw" then
					if player:getBankBalance() < amount then
						tell(npcHandler, creature, "You don't have that much money in your bank.")
					elseif not player:canCarryMoney(amount) then
						tell(npcHandler, creature, "You can't carry that much money.")
					elseif not player:withdrawMoney(amount) then
                        tell(npcHandler, creature, "The transaction failed.")
                    else
                        tell(npcHandler, creature, "You have withdrawn " .. amount .. " gold coins.")
                    end
				elseif action == "transfer" then
					local receiver = Player.getPlayerDatabaseInfo(name)
					if receiver and receiver.guid ~= player:getGuid() and player:transferMoneyTo(receiver, amount) then
						tell(npcHandler, creature, "You have transferred " .. amount .. " gold coins to " .. name .. ".")
					else
						tell(npcHandler, creature, "The transfer failed. Check the amount and the name.")
					end
				end
				return true
			end
			-- not yes/no: fall through so a fresh keyword can start over
		end
	end

    local action, value = msg:match("^(deposit)%s+(.+)$")
    if not action then action, value = msg:match("^(withdraw)%s+(.+)$") end
    if msg == "deposit" or msg == "withdraw" then action = msg end
    if action then
        clear(cid)
        if not value then
            state[cid] = { action = action, awaiting = "amount", npcId = npcId }
            tell(npcHandler, creature, "How much money would you like to " .. action .. "?")
        else
            local amount = parseAmount(value, action == "withdraw" and player:getBankBalance() or player:getMoney())
            if not amount then
                tell(npcHandler, creature, "That is not a valid amount.")
                return true
            end
            state[cid] = { action = action, amount = amount, awaiting = "confirm", npcId = npcId }
            tell(npcHandler, creature, "Do you want to " .. action .. " " .. amount .. " gold coins? Say {yes} or {no}.")
        end
        return true
    end

    if msg == "transfer" or msg:match("^transfer%s") then
        clear(cid)
        local digits, name = raw:match("^[Tt][Rr][Aa][Nn][Ss][Ff][Ee][Rr]%s+(%d+)%s+[Tt][Oo]%s+(.+)$")
        local amount = parseAmount(digits, nil)
        if amount and name and name ~= "" then
            state[cid] = { action = "transfer", amount = amount, name = name, awaiting = "confirm", npcId = npcId }
            tell(npcHandler, creature, "Do you want to transfer " .. amount .. " gold coins to " .. name .. "? Say {yes} or {no}.")
        else
            tell(npcHandler, creature, "Please phrase it as: transfer <amount> to <name>.")
        end
        return true
    end

	return false
end

-- Guild bank is not supported by this compat; no-op avoids the nil-method crash.
function Npc.parseGuildBank(self, message, npc, creature, playerId, npcHandler)
	return false
end

-- Extra bank small talk (help/keywords) is left to each NPC's keyword tree.
function Npc.parseBankMessages(self, message, npc, creature, npcHandler)
	return false
end

-- Greet callback referenced by the bank NPCs. Called as callback(cid) by the
-- npcsystem NpcHandler. Clears any stale pending transaction so a player can't
-- leave a confirmation half-open, walk off, re-greet and say "yes" to fire the
-- old transaction. Returns true so the greeting proceeds normally.
function NpcBankGreetCallback(cid)
	if cid then
		state[cid] = nil
	end
	return true
end
