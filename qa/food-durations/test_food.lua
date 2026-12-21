-- Ejecutar: lua test_food.lua /ruta/food-original.lua /ruta/food-adaptado.lua
local cases = {
    [3250] = {60, 48}, [3601] = {36, 72}, [3732] = {60, 300},
    [7158] = {180, 300}, [7159] = {156, 180}, [8177] = {84, 88},
}
local function loadAction(path)
    local registered, action = {}, {}
    function action:id(...)
        for _, id in ipairs({...}) do
            assert(not registered[id], "registro repetido: " .. id)
            registered[id] = true
        end
    end
    function action:register() assert(not self.registered); self.registered = true end
    local env = {math = math, Action = function() return action end,
        CONDITION_REGENERATION = 1, CONDITIONID_DEFAULT = 2,
        MESSAGE_STATUS_SMALL = 3, SOUND_EFFECT_TYPE_ACTION_EAT = 4, TALKTYPE_MONSTER_SAY = 5}
    assert(loadfile(path, "t", env))()
    assert(action.registered)
    return action, registered
end
local function eat(action, id, existingMillis)
    local state = {fed = 0, removed = 0, sound = 0, stacks = 2}
    local position = {sendSingleSoundEffect = function() state.sound = state.sound + 1 end}
    local player = {
        getCondition = function(_, c, d)
            assert(c == 1 and d == 2)
            return existingMillis and {getTicks = function() return existingMillis end}
        end,
        feed = function(_, seconds) state.fed = state.fed + seconds end,
        sendTextMessage = function(_, class, message) assert(class == 3); state.message = message end,
        getPosition = function() return position end,
        say = function(_, sound, kind) assert(kind == 5); state.voice = sound end,
    }
    local item = {itemid = id, remove = function(_, count)
        assert(count == 1 and state.stacks > 0)
        state.removed, state.stacks = state.removed + count, state.stacks - count
    end}
    state.result = action.onUse(player, item)
    return state
end
local stock, stockIDs = loadAction(assert(arg[1]))
local patch, patchIDs = loadAction(assert(arg[2]))
local checked = 0
for id in pairs(stockIDs) do
    assert(patchIDs[id], "registro original borrado")
    local a, b = eat(stock,id), eat(patch,id)
    assert(a.result and b.result and a.stacks == 1 and b.stacks == 1)
    assert(a.voice == b.voice and a.sound == 1 and b.sound == 1)
    local v = cases[id]
    assert(a.fed == (v and v[1] or b.fed))
    if v then
        assert(b.fed == v[2], "duración esperada distinta")
        local exact = eat(patch,id,(1200-v[2])*1000)
        assert(exact.result and exact.fed == 0 and exact.stacks == 2 and exact.sound == 0 and not exact.voice)
        assert(exact.message == "You are full.")
        local below = eat(patch,id,(1200-v[2])*1000-1)
        assert(below.fed == v[2] and below.stacks == 1 and not below.message)
        local above = eat(patch,id,(1200-v[2])*1000+1)
        assert(above.fed == 0 and above.stacks == 2 and above.message == "You are full.")
    end
    checked = checked + 1
end
for id in pairs(patchIDs) do assert(stockIDs[id], "se registró un ID nuevo") end
for id in pairs(cases) do assert(stockIDs[id]) end
assert(not eat(stock,999999).result and not eat(patch,999999).result)
print(("OK: %d IDs; seis ajustes, saciedad exacta/sobre/debajo, consumo y sin colisiones"):format(checked))
