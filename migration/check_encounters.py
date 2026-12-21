"""Offline registration through the bundled Lua parser, with no server or database."""
import re
from lupa.lua55 import LuaRuntime
from encounters import TYPES


def check_encounters(data, target):
    vm = LuaRuntime()
    parser = (target/'scripts/lib/register_monster_type.lua').read_text('utf-8-sig')
    vm.execute("""
        local function stub()
            return setmetatable({}, {__close=function() end, __index=function(_,key)
                return function() return 1 end
            end})
        end
        MonsterSpell, Loot, ItemType = stub, stub, stub
        MonsterType, registered = {}, {}
        Game = {createMonsterType=function(name)
            assert(not registered[name])
            local mt = stub()
            function mt:register(mask)
                assert(mask.name == name and mask.maxHealth > 0 and mask.corpse > 0)
                assert(#mask.attacks > 0)
                registerMonsterType(self,mask)
                registered[name] = mask
            end
            return mt
        end}
    """)
    for i,key in enumerate(sorted(set(re.findall(r'\b[A-Z]+_[A-Z_0-9]+',parser))),1):
        vm.globals()[key] = i
    vm.execute(parser)
    for name in TYPES:
        code = (data/'monsters/angelion'/(name.lower().replace(' ','_')+'.lua')).read_text('utf8')
        for key in re.findall(r'\b(?:COMBAT|CONST|CONDITION)_[A-Z_]+',code):
            if vm.globals()[key] is None:
                vm.globals()[key] = key
        vm.execute(code)
    types = vm.globals().registered
    assert set(types.keys()) == set(TYPES)
    assert types['Azerus3'].corpse == 8823 and types['Azerus3'].maxHealth == 7500
    assert len(types['Azerus1'].immunities) == 13 and len(types['Azerus3'].summon.summons) == 3
    assert len(types['Hatebreeder'].loot[12].child) == 12
    assert len(types['Hatebreeder'].attacks) == 7 and types['Lizard Gate Guardian'].speed == 210
    assert types['The Old Whopper'].loot[1].chance == 40000
    assert types['Flamecaller Zazrak'].summon.maxSummons == 5
    print('OK 6 Angelion monster types (offline Lua parser)')
