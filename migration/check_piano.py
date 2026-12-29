"""Portable regression of physical piano and inventory-verse generated callbacks."""
from pathlib import Path
from zipfile import ZipFile
import re,sys
from lupa.lua55 import LuaRuntime

def main(build):
    root=Path(__file__).resolve().parents[1]
    data=build/'data'
    piano=(data/'angelion/Use/piano.lua').read_text()
    objects=(data/'scripts/angelion/objects.lua').read_text()
    verse=re.search(r'local handler\d+ = \(function\(\)\n(local _ENV=Angelion18.environment\(\)\nlocal VERSES = .*?)\nend\)\(\)',objects,re.S)[1]
    with ZipFile(root/'artifacts/datapack-original.zip') as donor:
        original=donor.read('data/actions/scripts/piano.lua').decode().strip()
    assert original in verse and 'Angelion18.thing(item),p,nil,dest' in verse
    pos='doTeleportThing(cid, {x=toPosition.x-3, y=toPosition.y, z=toPosition.z}, FALSE)'
    endfx='doSendMagicEffect(fromPosition, CONST_ME_SOUND_GREEN)'
    assert original.replace(pos,'local moved = '+pos).replace(endfx,endfx+'\n            return moved') in piano
    assert 'Angelion18.thing(item), pos, nil, dest' in piano
    lua=LuaRuntime()
    lua.execute(re.search(r'(?ms)^function pushThing\(thing\).*?^end$',(root/'data/lib/compat/compat.lua').read_text())[0])
    lua.execute("""
    TRUE=true;FALSE=false;S={};messages={};removed={};fx={};ok=true
    Angelion18={environment=function()return setmetatable({}, {__index=_G}) end,thing=pushThing}
    ItemType=function()return {hasSubType=function()return false end}end
    function isInArray(t,val) for _,a in ipairs(t) do if a==val then return true end end return false end
    function getPlayerStorageValue(p,k) assert(p==17);return S[k] or -1 end
    function setPlayerStorageValue(p,k,v) assert(p==17);S[k]=v end
    function getCreaturePosition()return (moved or {x=1,y=2,z=3}) end
    function doSendMagicEffect(pos,ef)fx[#fx+1]=pos end
    function doRemoveItem(uid)assert(uid==1729);removed[#removed+1]=uid;return true end
    function doCreatureSay(_,t)messages[#messages+1]=t end
    function doTeleportThing(_,pos,push)assert(not push);if ok then moved=pos end;return ok end
    function run(cb,id,aid)
      local item={getId=function()return id end,getActionId=function()return aid end,
        getUniqueId=function()return 1729 end,isItem=function()return true end}
      return cb({getId=function()return 17 end},item,{x=17,y=12,z=2},
        {uid=0,itemid=0,actionid=0,type=0},{x=99,y=10,z=9})
    end""")
    lua.globals().piano=lua.execute(piano)
    lua.globals().verse=lua.execute(verse)
    lua.execute("""
    assert(not run(verse,3031,0) and #removed==0)
    assert(run(piano,6123,33216) and not moved)
    for _,id in ipairs({6090,6087,6089}) do
      local n=#removed;assert(run(verse,id,0) and S[id]==1 and #removed==n+1)
      assert(run(verse,id,0) and #removed==n+1 and messages[#messages]:find('already learned'))
    end
    assert(run(piano,6123,33216) and not moved and #removed==3)
    assert(run(verse,6088,0) and S[6088]==1 and #removed==4)
    ok=false;assert(not run(piano,6123,33216) and not moved)
    local n=#fx;ok=true;assert(run(piano,6123,33216) and moved.x==96 and moved.y==10 and moved.z==9)
    assert(#fx==n+4 and fx[n+1].x==99 and fx[n+4].x==17)
    for k=6087,6090 do assert(S[k]==1) end
    """)
    print('PASS piano: donor parity, zero target, wrong item, incomplete, four individual storage keys, one-use consumption, duplicates, toPosition offset, rejected/successful teleport.')
if __name__=='__main__':main(Path(sys.argv[1]).resolve())
