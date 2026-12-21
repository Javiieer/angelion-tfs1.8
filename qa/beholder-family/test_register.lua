-- Desde la raíz de un servidor candidato: lua /ruta/test_register.lua /ruta/qa/monsters... .
local dir, base = assert(arg[1]), assert(arg[2])
local function read(path)
    local file=assert(io.open(path,'rb'));local s=file:read('a');file:close();return s
end
local names, codes, created = {}, {}, {}
for _, rel in ipairs({"src/const.h","src/enums.h","src/luascript.cpp"}) do
    for token in read(base.."/"..rel):gmatch("[A-Z][A-Z_0-9]+") do names[token]=true end
end
local env = setmetatable({ MonsterType = {} }, {
    __index = function(_,k)
        if names[k] and k:match('^[A-Z_]+') then
            if not codes[k] then codes[k]=#codes+1; codes[#codes+1]=k end
            return codes[k]
        end
        return _G[k]
    end
})
env._G=env
local function recorder(data)
    return setmetatable(data,{
        __close=function() end,
        __index=function(self, method)
            return function(_,...)
                if method=="health" or method=="maxHealth" or method=="targetDistance" then
                    if select("#",...)==0 then return self.values[method] or 0 end
                    self.values[method]=select(1,...)
                end
                self.calls[#self.calls+1]={method,...};return true
            end
        end,
    })
end
env.Game = {createMonsterType=function(name)
    local lower=name:lower()
    assert(not created[lower], 'duplicate: '..lower)
    local data=recorder({calls={},values={}})
    data.register=function(self,mask)
        self.mask=mask
        return env.MonsterType.register(self,mask)
    end
    created[lower]=data
    return data
end}
env.MonsterSpell=function() return recorder({calls={}}) end
env.Loot=function() return recorder({calls={}}) end
env.ItemType=function() return {getCharges=function() return 1 end} end
assert(loadfile(base.."/data/scripts/lib/register_monster_type.lua","t",env))()
assert(loadfile(dir.."/beholder.lua","t",env))()
assert(loadfile(dir.."/elder_beholder.lua","t",env))()
local function call(obj,key)
    for _,v in ipairs(obj.calls) do if v[1]==key then return v end end
    error(key .. " not registered")
end
local function calls(obj,key)
    local out={}
    for _,v in ipairs(obj.calls) do if v[1]==key then out[#out+1]=v end end
    return out
end
local function check(m, health, xp, look, corpse, attack, defense, count)
    assert(m:health()==health and m:maxHealth()==health)
    assert(call(m,"experience")[2]==xp and call(m,"corpseId")[2]==corpse)
    assert(call(m,"outfit")[2].lookType==look and call(m,"targetDistance")[2]==4)
    assert(call(m,"defense")[2]==defense)
    local attacks=calls(m,"addAttack");assert(#attacks==count)
    assert(call(attacks[1][2],"setAttackValue")[2]==attack)
    assert(call(attacks[1][2],"setAttackValue")[3]==10)
    assert(call(m,"maxSummons")[2]==6)
    local hasLife,hasMana,hasPhysical = false,false,false
    for i=2,#attacks do
        local spell=attacks[i][2]
        local category=call(spell,"setType")[2]
        if category=="combat" then
            local v=assert(call(spell,"setCombatType")[2])
            hasLife=hasLife or v==codes.COMBAT_LIFEDRAIN
            hasMana=hasMana or v==codes.COMBAT_MANADRAIN
            hasPhysical=hasPhysical or v==codes.COMBAT_PHYSICALDAMAGE
        else
            assert(category=="speed" and call(spell,"setConditionSpeedChange")[2]==-600)
        end
    end
    assert(hasLife and hasMana and hasPhysical)
    local bag,book
    for _,row in ipairs(calls(m,"addLoot")) do
        local l=row[2]
        local id=call(l,"setId")[2]
        if id==2853 then bag=l elseif id==3059 then book=l end
    end
    assert(book and bag and #calls(bag,"addChildLoot")==5)
end
local b,e=created.beholder,created["elder beholder"]
check(b,260,170,17,5992,5,10,7)
check(e,500,280,108,6037,55,26,8)
assert(#calls(b,"addSummon")==1 and #calls(e,"addSummon")==2)
assert(not created.bonelord and not created["elder bonelord"])
print("OK: dos nombres sin alias destructivo, registro nativo, ataques, summons y loot anidado")
