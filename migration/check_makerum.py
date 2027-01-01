"""Source-backed exact rum-flask collection after sugar processing; preserve native fluids."""
import argparse
import hashlib
import re
import zipfile
from pathlib import Path
from lupa.lua55 import LuaRuntime

HERE=Path(__file__).resolve().parent

INSERT='''\t\t-- A processed bunch is collected once with the original empty rum flask.
\t\t-- Keep the stock fluid-source and inactive-machine branches for all other uses.
\t\tif item:getId() == 5552 and item.type == FLUID_NONE
\t\t\t\tand (distillery[target.itemid] or table.contains(distillery, target.itemid))
\t\t\t\tand target:getActionId() == 100 then
\t\t\tif item:transform(5552, FLUID_RUM) and item:getId() == 5552 and item:getSubType() == FLUID_RUM then
\t\t\t\ttarget:removeAttribute(ITEM_ATTRIBUTE_ACTIONID)
\t\t\t\tif target:getActionId() == 0 then
\t\t\t\t\ttarget:removeAttribute(ITEM_ATTRIBUTE_DESCRIPTION)
\t\t\t\telse
\t\t\t\t\t-- Do not retain a filled flask if the pending processing state was not consumed.
\t\t\t\t\titem:transform(5552, FLUID_NONE)
\t\t\t\tend
\t\t\tend
\t\t\treturn true
\t\tend
'''

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--repo',type=Path,required=True)
    p.add_argument('--generated',type=Path,required=True)
    p.add_argument('--source',type=Path,default=HERE.parent/'data/scripts/actions/others/fluids.lua')
    a=p.parse_args()
    with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
        sugar=z.read('data/actions/scripts/other/makerum.lua')
        fluids=z.read('data/actions/scripts/liquids/containers.lua')
    assert hashlib.sha256(sugar).hexdigest()=='0005efd937cf8433b8d42923bfadcba0eab20bb3720486241daa19708beb1b51'
    assert hashlib.sha256(fluids).hexdigest()=='8f273c2ea91545cbc8e05ae9b624c61c9559c1232f32f675d9b44b701cff79f2'
    assert all(x in sugar for x in (b'local DISTILLERY = {5513, 5514, 5469, 5470}',b'doPlayerRemoveItem(cid, 5467, 1)',b'doSetItemActionId(itemEx.uid, 100)',b'The distillery is already processing something.'))
    assert all(x in fluids for x in (b'local ITEM_RUM_FLASK = 5553',b'local TYPE_RUM = 27',b'item.itemid == ITEM_RUM_FLASK and isInArray(DISTILLERY, itemEx.itemid)',b'itemEx.actionid == 100',b'doItemEraseAttribute(itemEx.uid, "description")',b'doItemEraseAttribute(itemEx.uid, "aid")',b'doChangeTypeItem(item.uid, TYPE_RUM)',b'You have to process the bunch into the distillery to get rum.'))
    source=a.source.read_text('utf8')
    gen=(a.generated/'data/scripts/actions/others/fluids.lua').read_text('utf8')
    assert source.count(INSERT)==gen.count(INSERT)==1
    assert gen.replace('action:id(3465,2883,2884,9232)\n','')==source
    assert 'local distillery = {[5512] = 5468, [5513] = 5469}' in source
    assert 'elseif table.contains(distillery, target.itemid) then' in source # preserved prior branches
    obj=(a.generated/'data/scripts/angelion/objects.lua').read_text('utf8')
    # Handler indices are generated from unrelated snippet ordering.
    # Verify the exact sugar registration and its owned donor dispatcher.
    matches=re.findall(r'event\.onUse=(handler\d+)\n    event:id\(5466\)',obj)
    assert len(matches)==1
    handler=re.search(r'local '+matches[0]+r' = \(function\(\)\n(.*?)\nend\)\(\)',obj,re.S)
    assert handler is not None
    expected='local _ENV=Angelion18.environment()\n'+sugar.decode('utf-8-sig').replace('\r','')+'''
return function(player,item,p,target,dest)
    local result=onUse(player:getId(),Angelion18.thing(item),p,Angelion18.thing(target),dest)
    return result~=false and result~=0
end'''
    assert handler.group(1)==expected, 'wrong sugar handler or donor dispatcher'
    lua=LuaRuntime(unpack_returned_tuples=True)
    lua.compile(gen)
    lua.execute('''
      FLUID_NONE=0;FLUID_BEER=3;FLUID_SLIME=4;FLUID_LEMONADE=5;FLUID_MANA=7;FLUID_LIFE=10;FLUID_OIL=11;FLUID_URINE=13;FLUID_WINE=15;FLUID_MUD=19;FLUID_RUM=27;FLUID_MEAD=43
      CONDITION_DRUNK=1;CONDITION_POISON=2;CONDITION_PARAM_TICKS=3;CONDITION_PARAM_DELAYED=4;CONDITION_PARAM_MINVALUE=5;CONDITION_PARAM_MAXVALUE=6;CONDITION_PARAM_STARTVALUE=7;CONDITION_PARAM_TICKINTERVAL=8;CONDITION_PARAM_FORCEUPDATE=9
      MESSAGE_STATUS_SMALL=12;TALKTYPE_MONSTER_SAY=19;CONST_ME_MAGIC_BLUE=13;CONTAINER_POSITION=65535
      ITEM_ATTRIBUTE_ACTIONID=1001;ITEM_ATTRIBUTE_DESCRIPTION=1002
      function Condition(k) return {setParameter=function() end,kind=k} end
      function Action() local a={};function a:id(...) end;function a:register() end;return a end
      function table.contains(t,x) for _,v in pairs(t) do if v==x then return true end end return false end
      function ItemType(id) return {isFluidContainer=function()return id==2874 end,getFluidSource=function() return (id==5512 or id==5513) and FLUID_RUM or id==2000 and FLUID_BEER or FLUID_NONE end} end
    ''')
    old=lua.execute(gen.replace(INSERT,'')+'\nreturn action.onUse')
    new=lua.execute(gen+'\nreturn action.onUse')
    probe=lua.eval('''function(f,id,sub,tid,aid,canTransform,canClear,sticky)
      local log={};local p={uid=1};local item={id=id,type=sub};local target={itemid=tid,type=FLUID_NONE,uid=1,aid=aid,desc=true}
      local function record(s) log[#log+1]=s end
      function item:getId() return self.id end
      function item:getSubType() return self.type end
      function item:transform(i,v) record('item:'..i..':'..v);if not canTransform then return false end
        if not sticky then self.id=i;self.type=v end;return true end
      function target:getId() return self.itemid end
      function target:getActionId() return self.aid end
      function target:transform(i,v) record('target:'..i..':'..v);self.itemid=i;self.type=v;return true end
      function target:removeAttribute(k) record('clear:'..k)
        if k==ITEM_ATTRIBUTE_ACTIONID and canClear then self.aid=0 elseif k==ITEM_ATTRIBUTE_DESCRIPTION then self.desc=false end
        return true end
      function p:sendCancelMessage(m) record('cancel:'..m) end
      function p:sendTextMessage(k,m) record('status:'..m) end
      function p:addCondition(c) record('condition:'..c.kind);return true end
      function p:addHealth(n) record('health:'..n) end
      function p:addMana(n) record('mana') end
      function p:getInstanceId() return 0 end
      function p:say(s,k) record('say:'..s) end
      function p:getPosition() return {} end
      Game={createItem=function(i,v,pos) record('pool:'..i..':'..v);return {decay=function() record('decay') end} end}
      local pos={x=1,sendMagicEffect=function() record('effect') end}
      assert(f(p,item,pos,target,pos,false)==true)
      return item.id,item.type,target.aid,target.desc,target.type,table.concat(log,';')
    end''')
    cases=0; changed=0
    for id in (5552,2874):
      for fluid in (0,3,27):
       for target in (5468,5469,5512,5513,2000,2874,1,2323):
        for aid in (0,100,101):
         for transform in (True,False):
          for clear in (True,False):
           for sticky in (True,False):
            state=(id,fluid,target,aid,transform,clear,sticky)
            b=probe(old,*state);r=probe(new,*state)
            scoped=id==5552 and fluid==0 and target in (5468,5469,5512,5513) and aid==100
            if not scoped:
                assert b==r,(state,b,r)
            elif not transform or sticky:
                assert r==(5552,0,100,True,0,'item:5552:27'),(state,r)
            elif clear:
                assert r==(5552,27,0,False,0,'item:5552:27;clear:1001;clear:1002'),(state,r)
            else:
                assert r==(5552,0,100,True,0,'item:5552:27;clear:1001;item:5552:0'),(state,r)
            changed+=scoped;cases+=1
    assert cases==1152 and changed==32
    print('PASS',cases,'fluid actions incl',changed,'exact processed flask cases, all other stock behavior unchanged',hashlib.sha256(gen.encode()).hexdigest())

if __name__=='__main__':main()
