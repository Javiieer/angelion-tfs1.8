-- Use TFS transactions, including its offline transfer path. No direct SQL writes.
local handler = NpcHandler:new(KeywordHandler:new())
NpcSystem.parseParameters(handler)
local pending = {}
function onCreatureAppear(c) handler:onCreatureAppear(c) end
function onCreatureDisappear(c) pending[c:getId()] = nil handler:onCreatureDisappear(c) end
function onCreatureSay(c, kind, text) handler:onCreatureSay(c, kind, text) end
function onThink() handler:onThink() end
local function clear(cid) pending[cid] = nil return true end
local exchange = {
    ['change gold'] = {3031, 100, 3035, 1},
    ['change platinum to gold'] = {3035, 1, 3031, 100},
    ['change platinum to crystal'] = {3035, 100, 3043, 1},
    ['change crystal'] = {3043, 1, 3035, 100}
}
local function talk(cid, _, text)
    if not handler:isFocused(cid) then return false end
    local p = Player(cid)
    local function say(str) handler:say(str, cid) return true end
    local msg = text:lower():match('^%s*(.-)%s*$')
    local state = pending[cid]
    if msg == 'no' or msg == 'cancel' then clear(cid) return say('Cancelled.') end
    if msg == 'balance' then clear(cid) return say('Your account balance is '..p:getBankBalance()..' gold.') end
    if msg == 'yes' and state and state.ready then
        clear(cid)
        local n, op = state.n, state.op
        local ok
        if op == 'deposit' then
            ok = p:getBankBalance() <= math.maxinteger - n and p:depositMoney(n)
        elseif op == 'withdraw' then
            ok = p:withdrawMoney(n)
        elseif op == 'transfer' then
            ok = p:transferMoneyTo({guid=state.guid}, n)
        else
            local swap = exchange[op]
            ok = p:exchangeItemsExact(swap[1], swap[2]*n, swap[3], swap[4]*n)
        end
        return say(ok and 'Done.' or 'Transaction failed. Check your funds and capacity.')
    end
    local command, inlineAmount = msg:match('^(.-)%s+(%d+)$')
    command = command or msg
    if msg == 'deposit all' then command = 'deposit' end
    if command == 'change platinum' then
        pending[cid] = {op=command}
        return say('Change platinum to {gold} or {crystal}?')
    end
    if state and state.op == 'change platinum' and (msg == 'gold' or msg == 'crystal') then
        command = 'change platinum to '..msg
    end
    if command == 'withdraw' or command == 'deposit' or command == 'transfer' or exchange[command] then
        state = {op=command}
        pending[cid] = state
    elseif not state or state.ready then
        clear(cid)
        return say('Ask for {balance}, {deposit}, {withdraw}, {transfer} or {change gold}, {change platinum}, {change crystal}.')
    end
    if state.op == 'change platinum' then return say('Please choose gold or crystal.') end
    if not state.n then
        -- Accept a complete decimal amount only, either on its own or
        -- following the recognised operation. Never reinterpret a suffix.
        local amount = msg:match('^%d+$') or (command == state.op and inlineAmount)
        local n = msg == 'deposit all' and p:getMoney() or tonumber(amount)
        if not n then
            if msg == state.op or (msg == 'gold' and state.op == 'change platinum to gold') or
                (msg == 'crystal' and state.op == 'change platinum to crystal') then
                return say('How many?')
            end
            clear(cid)
            return say('Invalid amount.')
        end
        if math.type(n) ~= 'integer' or n <= 0 or n > 4294967295 or
            (exchange[state.op] and n > 10000) then clear(cid) return say('Invalid amount.') end
        state.n = n
        if state.op == 'transfer' then return say('Who should receive the gold?') end
    elseif state.op == 'transfer' then
        local guid = getPlayerGUIDByName(msg)
        if not guid or guid <= 0 or guid == p:getGuid() then clear(cid) return say('Invalid recipient.') end
        state.guid, state.receiver = guid, msg
    end
    state.ready = true
    local swap = exchange[state.op]
    if swap then
        return say('Exchange '..state.n*swap[2]..' '..ItemType(swap[1]):getName()..
            ' for '..state.n*swap[4]..' '..ItemType(swap[3]):getName()..'?')
    end
    return say('Confirm '..state.op..' of '..state.n..' gold'..(state.receiver and ' to '..state.receiver or '')..'?')
end
handler:setCallback(CALLBACK_GREET, clear)
handler:setCallback(CALLBACK_FAREWELL, clear)
handler:setCallback(CALLBACK_MESSAGE_DEFAULT, talk)
handler:addModule(FocusModule:new())
