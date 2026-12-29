"""Exact stock wedding outfit box source, generator body and duplicate-warning regression."""
import argparse
import hashlib
import re
import zipfile
from pathlib import Path
from lupa.lua55 import LuaRuntime

HERE = Path(__file__).resolve().parent


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--repo', type=Path, required=True)
    p.add_argument('--generated', type=Path, required=True)
    p.add_argument('--source', type=Path, default=HERE / 'lua/items_extra.lua')
    a = p.parse_args()

    with zipfile.ZipFile(a.repo / 'artifacts/datapack-original.zip') as z:
        donor = z.read('data/actions/scripts/weddingOutfitBox.lua').decode('utf-8-sig')
    assert all(s in donor for s in (
        'getPlayerStorageValue(cid, 8800) == EMPTY_STORAGE',
        'doPlayerAddOutfit(cid, 328, 0)',
        'doPlayerAddOutfit(cid, 329, 0)',
        'setPlayerStorageValue(cid, 8800, 1)',
        'doPlayerRemoveItem(cid, 10503, 1)',
        'doPlayerSendCancel(cid,"You already have this outfit.")',
    ))
    generator = (a.repo / 'migration/extra.py').read_text('utf8')
    assert "body=(LUA/'items_extra.lua').read_text('utf8').rstrip().removesuffix('return M')" in generator
    assert "port.output('angelion/items_extra.lua',HEADER+code+body+(LUA/'more_items.lua').read_text('utf8')+'\\nreturn M')" in generator
    template = a.source.read_text('utf8')
    generated = (a.generated / 'data/angelion/items_extra.lua').read_text('utf8')
    body = template.rstrip().removesuffix('return M')
    assert generated.count(body) == 1
    objects = (a.generated / 'data/scripts/angelion/objects.lua').read_text('utf8')
    assert 'event.onUse=extra.wedding\n    event:id(9586)' in objects

    pattern = r'function M\.wedding\(player,item\).*?\nend\n(?=function M\.snack)'
    expected = '''function M.wedding(player,item)
    if player:getStorageValue(8800)~=-1 then
        player:sendCancelMessage("You already have this outfit.")
    elseif item:remove(1) then
        player:addOutfit(328)
        player:addOutfit(329)
        player:setStorageValue(8800,1)
    end
    return true
end
'''
    assert re.findall(pattern, template, re.S) == [expected]
    assert re.findall(pattern, generated, re.S) == [expected]
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.compile(generated)
    wedding = lua.execute('local M={}\n' + re.search(pattern, generated, re.S)[0] + '\nreturn M.wedding')
    # Isolated doubles exercise only the extracted, exact generated function.
    probe = lua.eval('''function(f,storage,count,canRemove)
        local calls={}; local p={storage=storage}; local item={count=count}
        function p:getStorageValue(k) assert(k==8800);return self.storage end
        function p:addOutfit(i) calls[#calls+1]='outfit:'..i end
        function p:setStorageValue(k,v) assert(k==8800);self.storage=v;calls[#calls+1]='storage:'..v end
        function p:sendCancelMessage(v) calls[#calls+1]='message:'..v end
        function item:remove(n)
            assert(n==1);calls[#calls+1]='remove'
            if canRemove and self.count>=1 then self.count=self.count-1;return true end
            return false
        end
        assert(f(p,item)==true);return p.storage,item.count,table.concat(calls,';')
    end''')
    checks = 0
    for state in (-1, 0, 1, 2, 99):
        for count in (0, 1, 2):
            for can_remove in (False, True):
                if state != -1:
                    expected_state = (state, count, 'message:You already have this outfit.')
                elif count and can_remove:
                    expected_state = (1, count - 1, 'remove;outfit:328;outfit:329;storage:1')
                else:
                    expected_state = (-1, count, 'remove')
                assert probe(wedding, state, count, can_remove) == expected_state
                checks += 1
    assert probe(wedding, -1, 2, True) == (1, 1, 'remove;outfit:328;outfit:329;storage:1')
    assert probe(wedding, 1, 1, True) == (1, 1, 'message:You already have this outfit.')
    assert probe(wedding, -1, 2, False) == (-1, 2, 'remove')
    checks += 3
    assert checks == 33
    print('PASS', checks, 'wedding exact donor duplicate warning, consume-before-grant, no mutation on repeat/remove failure', hashlib.sha256(generated.encode()).hexdigest())


if __name__ == '__main__':
    main()
