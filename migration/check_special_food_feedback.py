"""Check exact donor feedback for five native-proven stock foods; other snack behavior unchanged."""
import argparse
import hashlib
import json
import re
import zipfile
from pathlib import Path
from lupa.lua55 import LuaRuntime

HERE = Path(__file__).resolve().parent

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--repo',type=Path,required=True)
    p.add_argument('--generated',type=Path,required=True)
    p.add_argument('--source',type=Path,default=HERE/'lua/items_extra.lua')
    a=p.parse_args()
    with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
        rot=z.read('data/actions/scripts/foods/rotworm_stew.lua')
        hydra=z.read('data/actions/scripts/foods/hydra_tongue_salad.lua')
        wings=z.read('data/actions/scripts/foods/roasted_dragon_wings.lua')
        peppers=z.read('data/actions/scripts/foods/filled_jalapeno_peppers.lua')
        fishburger=z.read('data/actions/scripts/foods/northern_fishburger.lua')
        constants=z.read('data/actions/lib/actions.lua')
    assert all(x in rot for x in (b'doCreatureAddHealth(cid, getCreatureMaxHealth(cid) - getCreatureHealth(cid))',b'doRemoveItem(item.uid, 1)',b'doCreatureSay(cid, food, TALKTYPE_MONSTER)'))
    assert all(x in hydra for x in (b'CONDITION_POISON, CONDITION_FIRE, CONDITION_ENERGY',b'CONDITION_PARALYZE, CONDITION_DRUNK, CONDITION_DROWN',b'CONDITION_FREEZING, CONDITION_DAZZLED, CONDITION_CURSED',b'doRemoveCondition(cid, condition)',b'doRemoveItem(item.uid, 1)',b'doCreatureSay(cid, food, TALKTYPE_MONSTER)'))
    assert all(x in wings for x in (b'CONDITION_PARAM_TICKS, 60 * 60 * 1000',b'CONDITION_PARAM_SKILL_SHIELD, 10',b'doRemoveItem(item.uid, 1)',b'doCreatureSay(cid, food, TALKTYPE_MONSTER)'))
    assert all(x in peppers for x in (b'CONDITION_HASTE',b'CONDITION_PARAM_TICKS, 60 * 60 * 1000',b'CONDITION_PARAM_SPEED, 40',b'doRemoveItem(item.uid, 1)',b'doCreatureSay(cid, food, TALKTYPE_MONSTER)'))
    assert all(x in fishburger for x in (b'CONDITION_PARAM_TICKS, 60 * 60 * 1000',b'CONDITION_PARAM_SKILL_FISHING, 50',b'doRemoveItem(item.uid, 1)',b'doCreatureSay(cid, food, TALKTYPE_MONSTER)'))
    assert b'[10001] = "Smack."' in constants
    assert b'[9992] = "Gulp."' in constants and b'[9993] = "Chomp."' in constants and b'[9994] = "Chomp."' in constants and b'[9998] = "Munch."' in constants
    source=a.source.read_text('utf8')
    gen=(a.generated/'data/angelion/items_extra.lua').read_text('utf8')
    generator=(a.repo/'migration/extra.py').read_text('utf8')
    assert "body=(LUA/'items_extra.lua').read_text('utf8').rstrip().removesuffix('return M')" in generator
    assert "port.output('angelion/items_extra.lua',HEADER+code+body+(LUA/'more_items.lua').read_text('utf8')+'\\nreturn M')" in generator
    assert gen.count(source.rstrip().removesuffix('return M'))==1
    objects=(a.generated/'data/scripts/angelion/objects.lua').read_text('utf8')
    assert 'event.onUse=extra.snack\n    event:id(9086,9087,9085,9082,9080,9088,9081,9079,9084)' in objects
    rows=json.loads((a.generated/'report.json').read_text())['events']
    for old,new,path in ((9992,9079,'rotworm_stew'),(9993,9080,'hydra_tongue_salad'),(9994,9081,'roasted_dragon_wings'),(9998,9085,'filled_jalapeno_peppers'),(10001,9088,'northern_fishburger')):
        r=[x for x in rows if x['kind']=='Use' and x['selector']=='id' and x['number']==old]
        assert len(r)==1 and r[0]['client']==new and r[0]['file']==f'data/actions/scripts/foods/{path}.lua'
    snacks=re.search(r'^local snacks=.*$',gen,re.M)[0]
    assert snacks=='local snacks={[9086] = "mana", [9087] = {"SKILL_DISTANCE", 10}, [9085] = {"SPEED", 40}, [9082] = {"STAT_MAGICPOINTS", 5}, [9080] = "cleanse", [9088] = {"SKILL_FISHING", 50}, [9081] = {"SKILL_SHIELD", 10}, [9079] = "health", [9084] = {"SKILL_MELEEPERCENT", 150}}'
    pattern=r'function M\.snack\(player,item\).*?\nend\n'
    expected='''function M.snack(player,item)
    local def=snacks[item:getId()]
    if def=="mana" then player:addMana(player:getMaxMana()-player:getMana())
    elseif def=="health" then player:addHealth(player:getMaxHealth()-player:getHealth())
    elseif def=="cleanse" then
        for _,kind in ipairs({CONDITION_POISON,CONDITION_FIRE,CONDITION_ENERGY,CONDITION_PARALYZE,
            CONDITION_DRUNK,CONDITION_DROWN,CONDITION_FREEZING,CONDITION_DAZZLED,CONDITION_CURSED}) do
            player:removeCondition(kind)
        end
    else
        local buff=Condition(def[1]=="SPEED" and CONDITION_HASTE or CONDITION_ATTRIBUTES)
        buff:setParameter(CONDITION_PARAM_TICKS,3600000)
        buff:setParameter(assert(_G["CONDITION_PARAM_"..def[1]]),def[2])
        if not player:addCondition(buff) then return true end
    end
    item:remove(1)
    player:say(def=="health" and "Gulp." or (def=="cleanse" or def==snacks[9081]) and "Chomp." or def==snacks[9085] and "Munch." or def==snacks[9088] and "Smack." or "Mmmm.",TALKTYPE_MONSTER_SAY)
    return true
end
'''
    assert re.findall(pattern,source,re.S)==[expected] and re.findall(pattern,gen,re.S)==[expected]
    lua=LuaRuntime(unpack_returned_tuples=True)
    lua.compile(gen)
    lua.execute('''
        CONDITION_POISON=1; CONDITION_FIRE=2; CONDITION_ENERGY=3; CONDITION_PARALYZE=4;
        CONDITION_DRUNK=5; CONDITION_DROWN=6; CONDITION_FREEZING=7; CONDITION_DAZZLED=8; CONDITION_CURSED=9
        CONDITION_HASTE=10; CONDITION_ATTRIBUTES=11; CONDITION_PARAM_TICKS=20
        CONDITION_PARAM_SKILL_DISTANCE=21; CONDITION_PARAM_SPEED=22; CONDITION_PARAM_STAT_MAGICPOINTS=23;
        CONDITION_PARAM_SKILL_FISHING=24; CONDITION_PARAM_SKILL_SHIELD=25; CONDITION_PARAM_SKILL_MELEEPERCENT=26
        TALKTYPE_MONSTER_SAY=19
        function Condition(kind)
          local c={kind=kind,params={}};function c:setParameter(k,v) self.params[#self.params+1]=k..":"..v end
          return c
        end''')
    before=expected.replace('def=="health" and "Gulp." or (def=="cleanse" or def==snacks[9081]) and "Chomp." or def==snacks[9085] and "Munch." or def==snacks[9088] and "Smack." or "Mmmm."','"Mmmm."')
    prior=expected.replace('def=="health" and "Gulp." or (def=="cleanse" or def==snacks[9081]) and "Chomp." or def==snacks[9085] and "Munch." or def==snacks[9088] and "Smack." or "Mmmm."','def=="health" and "Gulp." or def=="cleanse" and "Chomp." or "Mmmm."')
    prior603=expected.replace('def=="health" and "Gulp." or (def=="cleanse" or def==snacks[9081]) and "Chomp." or def==snacks[9085] and "Munch." or def==snacks[9088] and "Smack." or "Mmmm."','def=="health" and "Gulp." or (def=="cleanse" or def==snacks[9081]) and "Chomp." or "Mmmm."')
    prior620=expected.replace('def==snacks[9085] and "Munch." or def==snacks[9088] and "Smack." or "Mmmm."','def==snacks[9085] and "Munch." or "Mmmm."')
    baseline620=lua.execute(snacks+'\nlocal M={}\n'+prior620+'\nreturn M.snack')
    baseline603=lua.execute(snacks+'\nlocal M={}\n'+prior603+'\nreturn M.snack')
    current=lua.execute(snacks+'\nlocal M={}\n'+prior+'\nreturn M.snack')
    f=lua.execute(snacks+'\nlocal M={}\n'+expected+'\nreturn M.snack')
    old=lua.execute(snacks+'\nlocal M={}\n'+before+'\nreturn M.snack')
    probe=lua.eval('''function(f,id,hp,mana,canBuff,canRemove,drunk)
      local calls={};local p={hp=hp,mana=mana,drunk=drunk};local item={count=2}
      function item:getId() assert(self.count==2);return id end
      function item:remove(n) assert(n==1);calls[#calls+1]='consume:'..n;if canRemove then self.count=self.count-1 end;return canRemove end
      function p:getMaxHealth() return 100 end
      function p:getHealth() return self.hp end
      function p:addHealth(n) self.hp=self.hp+n;calls[#calls+1]='health:'..n end
      function p:getMaxMana() return 100 end
      function p:getMana() return self.mana end
      function p:addMana(n) self.mana=self.mana+n;calls[#calls+1]='mana:'..n end
      function p:removeCondition(k) calls[#calls+1]='condition:'..k;if k==5 then self.drunk=false end end
      function p:addCondition(c) calls[#calls+1]='buff:'..c.kind..':'..table.concat(c.params,',');return canBuff end
      function p:say(text,kind) assert(kind==19);calls[#calls+1]='say:'..text end
      assert(f(p,item)==true);return p.hp,p.mana,p.drunk,item.count,table.concat(calls,';')
    end''')
    cases=0
    for id in (9079,9080,9081,9082,9084,9085,9086,9087,9088):
      for hp,mana in ((25,40),(100,100)):
       for canBuff in (True,False):
        for canRemove in (True,False):
         for drunk in (True,False):
          previous=probe(old,id,hp,mana,canBuff,canRemove,drunk)
          result=probe(f,id,hp,mana,canBuff,canRemove,drunk)
          speech={9079:'Gulp.',9080:'Chomp.',9081:'Chomp.',9085:'Munch.',9088:'Smack.'}.get(id,'Mmmm.')
          assert result==(*previous[:4],previous[4].replace('say:Mmmm.','say:'+speech))
          v599=probe(current,id,hp,mana,canBuff,canRemove,drunk)
          assert result==(*v599[:4],v599[4].replace('say:Mmmm.','say:'+speech) if id in (9081,9085,9088) else v599[4])
          v603=probe(baseline603,id,hp,mana,canBuff,canRemove,drunk)
          assert result==(*v603[:4],v603[4].replace('say:Mmmm.','say:'+speech) if id in (9085,9088) else v603[4])
          v620=probe(baseline620,id,hp,mana,canBuff,canRemove,drunk)
          assert result==(*v620[:4],v620[4].replace('say:Mmmm.','say:Smack.') if id==9088 else v620[4])
          if id==9088 and canBuff:
            assert result==(hp,mana,drunk,1 if canRemove else 2,'buff:11:20:3600000,24:50;consume:1;say:Smack.')
          if id==9085 and canBuff:
            assert result==(hp,mana,drunk,1 if canRemove else 2,'buff:10:20:3600000,22:40;consume:1;say:Munch.')
          if id==9081 and canBuff:
            assert result==(hp,mana,drunk,1 if canRemove else 2,'buff:11:20:3600000,25:10;consume:1;say:Chomp.')
          if id==9079:
            assert result==(100,mana,drunk,1 if canRemove else 2,f'health:{100-hp};consume:1;say:Gulp.')
          elif id==9080:
            assert result==(hp,mana,False,1 if canRemove else 2,';'.join(f'condition:{n}' for n in range(1,10))+';consume:1;say:Chomp.')
          cases+=1
    assert cases==144
    print('PASS',cases,'five exact donor feedback strings; V620 differential only fishburger (144 cases); V603 differential jalapeno+fishburger (144 cases); V599 differential wings+jalapeno+fishburger (144 cases); all state/calls unchanged for nine snack ids',hashlib.sha256(gen.encode()).hexdigest())

if __name__=='__main__':main()
