"""Install item callbacks only for IDs absent from the target registry."""
from collections import defaultdict
from pathlib import Path
import re

DIRECT={'egg':'egg','destroy':'destroy','rozjebka':'destroy','stamina':'stamina','weddingoutfitbox':'wedding',
        'koshei':'blade','machine':'machine','snow':'snow','trawa':'grass','azerusdeath':'azerusdeath',
        'walkback':'walkback','dough':'dough','createbread':'bread','teleport':'climb'}
BRIDGE={'hydrawater','piano','nexus','bigboil','druid','makerum','decayto','music'}
EXTEND={'watch':('watch.lua','action'),'spellbook':('spellbook.lua','spellbook'),
        'containers':('fluids.lua','action'),'drown':('drowning.lua',None)}


def items(port):
    from angelion import HEADER,LUA,lua_table
    grouped=defaultdict(list)
    for row in port.events:
        if row['selector']=='id' and row['file'] in port.files:
            grouped[row['file'],row['kind']].append(row)
    DIRECT.update({'enchanting':'enchant','railbymock':'rail','soils':'soil','out':'documents',
                   'doors':'door','closingdoor':'close'})
    BRIDGE.update({'squeezings','marked','yakchal'})
    bindings={}
    snippets=[]
    snacks={}
    cutters={}
    patches={}
    for (path,kind),rows in sorted(grouped.items()):
        label=Path(path).stem.lower()
        targets=[r for r in rows if not r.get('native') and r['client']]
        if not targets:
            continue
        code=port.source(path)
        if path == 'data/actions/scripts/other/lotery.lua':
            # This legacy ID maps to a real stock poem (5952), not the
            # stock unused ticket (5957). Keep the actual native lottery
            # owner and its rules; do not install the erroneous registration.
            assert kind == 'Use' and len(rows) == len(targets) == 1
            row = targets[0]
            assert row['number'] == 5957 and row['client'] == port.ids[5957] == 5952
            native_path = 'scripts/actions/others/lottery_ticket.lua'
            native = (port.target/native_path).read_text('utf8')
            assert 'lotteryTicket:id(5957)' in native and 'lotteryTicket:register()' in native
            assert 'math.random(98) == 1' in native and 'item:transform(5958)' in native
            assert 'item:remove(1)' in native and 'math.random(0, 10)' in code
            row.update(client=5957, legacyMappedClient=5952, native='data/'+native_path,
                       status='Selector nativo', installed=native_path,
                       detail='Stock 5957; legacy 5952 is a poem. Native lottery rules unchanged.')
            continue
        if label in EXTEND:
            target,var=EXTEND[label]
            sources={r['native'][5:] for r in rows if r.get('native') and r['native'].endswith('/'+target)}
            if len(sources)!=1:
                continue
            rel=sources.pop()
            data=patches.get(rel) or (port.target/rel).read_text('utf8')
            var=var or {'StepIn':'stepIn','StepOut':'stepOut'}[kind]
            call=var+':register()'
            assert data.count(call)==1
            ids=','.join(str(t['client']) for t in targets)
            patches[rel]=data.replace(call,var+':id('+ids+')\n'+call)
            for r in targets:
                r['status']='Ampliación nativa'
                r['installed']=rel
            continue
        if label in DIRECT:
            fn='extra.'+DIRECT[label]
            if label=='rozjebka':
                cutters.update({r['client']:True for r in targets})
            if label=='doors':
                # Route original quest keys through the engine's existing key-door handler.
                keys = [r for r in targets if r['number'] in (10032,10091)]
                if {r['client'] for r in keys} != {9113,9172}:
                    raise ValueError('Unexpected key mapping')
                doors = 'scripts/actions/others/doors.lua'
                base = (port.target/doors).read_text('utf8')
                if base.count('keyDoor:register()') != 1:
                    raise ValueError('Unexpected key handler')
                patches[doors] = base.replace('keyDoor:register()', 'keyDoor:id(9113, 9172)\nkeyDoor:register()')
                for row in keys:
                    row.update(status='Ampliación nativa',installed=doors)
                targets=[r for r in targets if r['client'] in (5745,5746,6800,6802)]
            if label=='machine' and {r['client'] for r in targets} != set(range(842,850)):
                raise ValueError('Unexpected machine sequence')
        elif path=='data/actions/scripts/foods/food.lua':
            # Keep 77 native registrations, including the six ice creams from PR 5.
            # Only translate the four donor-only foods and the lit party cake.
            values={int(k):(int(n),text) for k,n,text in re.findall(
                r'\[(\d+)\]\s*=\s*\{(\d+),\s*"([^"]+)"\}',code)}
            extra={r['client']:values[r['number']] for r in targets if r['number'] in values}
            assert set(extra)=={3215,130,5678,904} and port.ids[6280]==6279 and port.ids[6279]==6278
            assert 'getPlayerFood(cid) + size > MAX_FOOD' in code and '}, 1200' in code
            targets=[r for r in targets if r['client'] in extra or r['number']==6280]
            assert len(targets)==5
            snippets.append('local angelionFoods='+lua_table(extra)+'\n'+(LUA/'food_r6.lua').read_text('utf8'))
            fn='angelionEat'
        elif '/foods/' in path and label!='food':
            fn='extra.snack'
            for row in targets:
                value={'rotworm_stew':'health','blessed_steak':'mana','hydra_tongue_salad':'cleanse'}.get(label)
                if value is None:
                    param=re.search(r'CONDITION_PARAM_(?!TICKS)([A-Z_]+),\s*(\d+)',code)
                    value=[param[1],int(param[2])]
                snacks[row['client']]=value
        elif label=='mechanical_fishing':
            # Keep the original ordered loot list and weights. The unregistered
            # fishin2g variant has different rules and must not own this rod.
            assert [r['client'] for r in targets]==[9306]
            assert 'find_anything = 40' in code and 'difficulty = 30' in code
            def ids(pattern):
                return [port.ids[int(sid)] for sid in re.findall(r'\d+',re.search(pattern,code)[1])]
            water=ids(r'waterIds = \{([^}]+)\}')
            loot=ids(r'\[10499\] = \{([^}]+)\}')
            assert len(water)==19 and len(loot)==18
            snippets.append('local mechanical=(function()\nlocal waters='+lua_table({n:True for n in water})+
                            '\nlocal loot='+lua_table(loot)+'\n'+(LUA/'mechanical.lua').read_text('utf8')+'\nend)()')
            fn='mechanical'
        elif label in BRIDGE:
            if label=='marked':
                code=code.replace('isInRange(getCreaturePosition(cid),','Position(getCreaturePosition(cid)):isInRange(')
                code=code.replace('doSetItemOutfit(cid, 12245, -1)','doSetItemOutfit(cid, Angelion18.client(12245), -1)')
                code=re.sub(r'doCreatureChangeOutfit\(cid, outfit[12]\)','Player(cid):removeCondition(CONDITION_OUTFIT)',code)
            if label=='squeezings':
                code=re.sub(r'elseif itemEx.uid == 60001 then.*?(?=elseif groundTile)', 'elseif itemEx.uid == 60001 then return false\n ',code,flags=re.S)
            if label=='yakchal':
                code=code.replace('table.maxn','rawlen')
                code=re.sub(r'function YakchalAttack\(\).*?(?=function onUse)',"""local nextRun=0
local function YakchalAttack(id)
    local boss=Monster(id)
    if boss and boss:getName():lower()=="yakchal" then boss:teleportTo(Position(config.bosspos[2])) end
end
""",code,flags=re.S)
                code=code.replace('if getGlobalStorageValue(4358) == -1 then',"""if os.time()>=nextRun then
    for _,mob in ipairs(Game.getSpectators(Position(config.bosspos[1]),false,false,22,22,22,22)) do
        if mob:getName():lower()=="yakchal" then return true end
    end
    local boss=Game.createMonster(config.boss,Position(config.bosspos[1]),true)
    if not boss then return true end
    nextRun=os.time()+90""")
                code=code.replace('x=32006,y=31001','x=32206,y=31001')
                code=code.replace('doSummonCreature(config.boss, config.bosspos[1])','').replace('setGlobalStorageValue(4358, 1)','')
                code=code.replace('addEvent(doQuest, 90000)','').replace('addEvent(YakchalAttack, 19500)','addEvent(YakchalAttack,19500,boss:getId())')
                assert 'doQuest' not in code and 'GlobalStorage' not in code
            if label=='druid':
                code=code.replace('doPlayerRemoveItem(cid, 4869, 1)\n','').replace('doPlayerAddItem(cid, 5937, 1)',
                    'if not Player(cid):addItemExact(Angelion18.client(5937),1) then return true end\n doRemoveItem(item.uid,1)')
            if label=='bigboil':
                code=code.replace('item.itemid == 3695','item.itemid == 7488')
            code=code.replace('TALKTYPE_MONSTER)', 'TALKTYPE_MONSTER_SAY)')
            code=code.replace('MESSAGE_STATUS_CONSOLE_ORANGE','MESSAGE_INFO_DESCR')
            fn='handler'+str(len(snippets)+1)
            # Plain USE supplies a zero Thing; the inventory verse donor never reads it.
            target_arg = 'nil' if label == 'piano' else 'Angelion18.thing(target)'
            snippets.append('local '+fn+' = (function()\nlocal _ENV=Angelion18.environment()\n'+code+"""
return function(player,item,p,target,dest)
    local result=onUse(player:getId(),Angelion18.thing(item),p,"""+target_arg+""",dest)
    return result~=false and result~=0
end
end)()""")
        elif label=='constructionkits':
            # The converted item 7865 is a quest disguise, not furniture.
            # Its dedicated native action must own the selector exactly once.
            disguise = [row for row in targets if row['client'] == 7865]
            if disguise:
                native_path = 'scripts/actions/quests/angelion_thieves_disguise.lua'
                if not (port.target/native_path).is_file():
                    raise ValueError('Missing native dwarf disguise action')
                for row in disguise:
                    row.update(native='data/'+native_path, status='Selector nativo', installed=native_path)
                targets = [row for row in targets if row['client'] != 7865]
                if not targets:
                    continue
            mapping={int(s):int(v) for s,v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)',code)}
            kits={r['client']:port.ids[mapping[r['number']]] for r in targets}
            snippets.append('local kits='+lua_table(kits)+"""
local function assemble(player,item,p)
    if p.x==CONTAINER_POSITION or not Tile(p) or not Tile(p):getHouse() then
        player:sendCancelMessage("Place the kit inside a house first.")
        return true
    end
    item:transform(kits[item:getId()])
    p:sendMagicEffect(CONST_ME_POFF)
    return true
end""")
            fn='assemble'
        elif label=='swimming':
            snippets.append(code.partition('function onStepIn')[0]+"""
local function swim(player,item,p)
    if not player:isPlayer() then return true end
    local edge=BORDERS[Angelion18.thing(item).itemid]
    if not edge then return true end
    local to=Position(p.x+edge.x,p.y+edge.y,p.z)
    local leaving=player:getOutfit().lookType==267
    if leaving then to=Position(p) to:getNextPosition(edge.back) end
    if not Tile(to) or Tile(to):queryAdd(player)~=RETURNVALUE_NOERROR then return true end
    if not player:teleportTo(to) then return true end
    if leaving then player:removeCondition(CONDITION_OUTFIT)
    else
        local change=Condition(CONDITION_OUTFIT)
        change:setOutfit(outfit)
        change:setTicks(-1)
        player:addCondition(change)
    end
    return true
end""")
            fn='swim'
        elif label=='trap':
            if kind=='StepIn':
                fn="""function(c,item)
    if c:isPlayer() then
        doTargetCombatHealth(0,c:getId(),COMBAT_PHYSICALDAMAGE,-50,-100,CONST_ME_NONE)
        item:transform(Angelion18.client(1513))
    end
    return true
end"""
            else:
                fn='function(_,item) item:transform(Angelion18.client(1512)) return true end'
        elif label=='summonoverlord':
            snippets.append(code.partition('function onAddItem')[0]+"""
local function summon(moved,tile)
    local spec=t[Angelion18.thing(tile).itemid]
    if not spec or moved:getId()~=Angelion18.client(spec.corpse) then return true end
    for _,p in ipairs(spec.pos) do
        local ground=Tile(Position(p))
        if not ground or not ground:getItemById(Angelion18.client(spec.charged)) then return true end
    end
    for _,mob in ipairs(Game.getSpectators(Position(spec.summonPos),false,false,10,10,10,10)) do
        if mob:getName():lower()==spec.boss:lower() then return true end
    end
    if Game.createMonster(spec.boss,Position(spec.summonPos),true) then
        moved:remove(1)
        Position(spec.summonPos):sendMagicEffect(spec.summonEffect or spec.effect)
    end
    return true
end""")
            fn='summon'
        else:
            continue
        for row in targets:
            key=(kind,row['client'])
            if key in bindings and bindings[key]!=fn:
                raise ValueError(key)
            bindings[key]=fn
            row['status']='RevScript por ítem'
            row['installed']='scripts/angelion/objects.lua'
    for rel,code in patches.items():
        port.output(rel,code)
    by_fn=defaultdict(list)
    for (kind,cid),fn in bindings.items():
        by_fn[kind,fn].append(str(cid))
    for (kind,fn),ids in by_fn.items():
        constructor="Action()" if kind=="Use" else "MoveEvent()"
        typ='' if kind=='Use' else 'event:type("'+kind.lower()+'")'
        if kind=='Use' and ids==[str(port.ids[10223])]:
            typ='event:allowFarUse(true)'
        if kind=='AddItem':
            typ+=' event:tileItem(true)'
        snippets.append(f"""do
    local event={constructor}
    {typ}
    event.on{kind}={fn}
    event:id({','.join(ids)})
    assert(event:register())
end""")
    from batch_r4 import machine_pairs
    code='local machines='+lua_table(machine_pairs())+'\n'
    code+='local cutters='+lua_table(cutters)+'\nlocal snacks='+lua_table(snacks)+'\n'
    constants=port.source('data/lib/000-constant.lua')
    for name in ('enchantableGems','enchantingAltars','enchantedGems','enchantedItems'):
        source=re.search('^'+name+r'\s*=\s*(\{.*?^\}|\{[^\n]+\})',constants,re.M|re.S)
        data=source[1] if '\n' in source[1].split('}',1)[0] else source[1].split('\n')[0]
        code+='local '+name+'='+data+'\n'
    code+=port.source('data/actions/scripts/soils.lua').partition('function onUse')[0].replace('local t =','local soils =')
    body=(LUA/'items_extra.lua').read_text('utf8').rstrip().removesuffix('return M')
    port.output('angelion/items_extra.lua',HEADER+code+body+(LUA/'more_items.lua').read_text('utf8')+'\nreturn M')
    port.output('scripts/angelion/spells.lua',HEADER+(LUA/'spells.lua').read_text('utf8'))
    for row in port.native:
        if row['kind'] in ('words','runeId') and row['value'] in ('exana mas mort','3174'):
            row['installed']='scripts/angelion/spells.lua'
            port.files[row['file']]='Hechizo'
        if row['value']=='utito tempo san':
            row['native']='data/scripts/spells/support/sharpshooter.lua'
            row['targetWords']='utori con'
            port.files[row['file']]='Palabras distintas'
    port.output('scripts/angelion/objects.lua',HEADER+"local extra=dofile('data/angelion/items_extra.lua')\n"+'\n'.join(snippets))
    for path,kind in grouped:
        rows=[r for r in port.events if r['file']==path and r['selector']=='id']
        if any(r.get('installed') for r in rows):
            port.files[path]='Registrado por ítem' if all(r.get('native') or r.get('installed') for r in rows) else 'Parcial'
