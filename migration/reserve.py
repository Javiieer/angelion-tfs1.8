"""Compile dormant handlers outside data. The XML alone is insufficient to activate a missing map UID."""
import re
from angelion import HEADER,write,lua_table,LUA


def module_with(template, **spec):
    return 'local spec='+lua_table(spec)+'\n'+(LUA/('reserve_'+template+'.lua')).read_text('utf8')


def position(code, variable):
    match = re.search(r'local\s+'+variable+r'\s*=\s*\{\s*x\s*=\s*(\d+),\s*y\s*=\s*(\d+),\s*z\s*=\s*(\d+)',code)
    if not match:
        raise ValueError(variable)
    return list(map(int,match.groups()))


def pending(port, rel, code, n):
    if rel=='other/lavalever.lua':
        return module_with('lava',id=n,levers=[position(code,'lever1pos'),position(code,'lever2pos')],
                           floors=[position(code,'tile'+str(i)+'pos') for i in range(1,5)])
    if rel.startswith('dcq/teleport_tower'):
        assert f'item.actionid == {n}' in code and 'pearlId = 5022' in code
        return module_with('travel',id=n,cost=port.ids[5022],destination=position(code,'pos'))
    if rel.startswith('task/'):
        corrected = {'the nexious spawn':'The Noxious Spawn','tiquandas revenge':'Tiquandas Revenge'}
        name = re.search(r'boss\s*=\s*"([^"]+)"',code)[1]
        boss = corrected.get(name,name.title())
        definition = list((port.target/'monsters').rglob(boss.lower().replace(' ','_')+'.lua'))
        if len(definition)!=1 or '"'+boss+'"' not in definition[0].read_text('utf8'):
            raise ValueError('Boss definition not found: '+boss)
        required,used = re.findall(r'getPlayerStorageValue\s*\(cid,\s*(\d+)\)',code)[:2]
        spawn = re.search(r'bosspos\s*=\s*\{\s*(\{[^}]+\})',code)[1]
        return module_with('boss',id=n,name=boss,required=int(required),used=int(used),
                           spawn=position('local p='+spawn,'p'),destination=position(code,'thais'),
                           exit=position(code,'thaiss'))
    if rel=='holyicon.lua':
        return module_with('travel',id=n,uid=True,cost=port.ids[10305],storage=35735,
                           destination=position(code,'newPosition'))
    if rel=='rokbridge.lua':
        from angelion import ROOT
        import json
        towns=json.loads((ROOT/'docs/map-structure.json').read_text('utf8'))['towns']
        town,=[i for i,name,_ in towns if name=='Rookgaard']
        return module_with('travel',id=n,uid=True,town=town)
    if rel in ('banuta.lua','pythius.lua'):
        banuta=rel=='banuta.lua'
        return module_with('travel',id=n,effect=20 if banuta else 17,
                           destination=position(code,'hss' if banuta else 'tam'))
    if rel in ('other/skrot_poidrzwi.lua','other/czerwone drzwi.lua','other/yalahar drzwi.lua'):
        return module_with('door',id=n,poi=n==61133)



def reserve(port):
    available={}
    for row in port.events:
        if row['status']!='Sin anclaje':
            continue
        path=row['file']
        rel=path.split('/scripts/')[1].lower()
        code=port.source(path)
        n,kind=row['number'],row['kind']
        reward=port.reward(rel,n,code) if kind=='Use' else None
        module=pending(port,rel,code,n)
        if rel=='quests/poirewards.lua' and n==10560:
            row['reason']='El Lua de POI no tiene rama para 10560'
            continue
        if rel.endswith('pythiustherotten_exit.lua'):
            row['reason']='El destino 922,1258,15 pertenece a otro mapa. Requiere un destino validado.'
            module="""return function(destination)
    assert(destination and destination.x and destination.y and destination.z and Tile(Position(destination)))
    return function(thing)
        local to=Position(destination)
        if thing:isItem() then
            if thing:getType():isMovable() then thing:moveTo(to) end
        elseif thing:isPlayer() then
            if thing:teleportTo(to) then to:sendMagicEffect(CONST_ME_TELEPORT) end
        end
        return true
    end
end"""
        if rel=='pitsofinferno/teleports.lua':
            assert n in (28821,28822,28826)
            module='-- No matching source tile in Angelion.\nreturn function() return false end'
            row['reason']='El Lua define el destino, pero falta la casilla de origen con este AID.'
        if rel=='paradox_actions/paradox_reward.lua':
            # XML AIDs are not an ordering for Lua UIDs. Never infer a prize from the AID.
            assert 9901<=n<=9904
            module='-- No verified UID on any of the four chests.\nreturn function() return false end'
            row['reason']='AID 9901–9904 sin UID 5045–5048 verificable. Sin asignación de premios.'
        if rel=='quests/fanfare_quest.lua':
            reward=dict(key=50984,item=port.ids[2092],count=1,aid=3520)
        if module:
            pass
        elif reward:
            reward.setdefault('message','You have found a reward.')
            reward.setdefault('empty','It is empty.')
            module="""local grant=dofile("data/angelion/rewards.lua")
return function(player) return grant(player,"""+lua_table(reward)+""") end"""
        elif rel=='koshei the deathless.lua':
            module=module_with('koshei',id=n)
        elif rel=='trainingmonk.lua':
            module="""return function(player,_,_,from)
    if not player:isPlayer() then return true end
    for id=17000,17122 do
        local slot=Item(id)
        local tile=slot and Tile(slot:getPosition())
        if tile and tile:getCreatureCount()==0 and player:teleportTo(slot:getPosition()) then return true end
    end
    if from and Tile(from) then player:teleportTo(from,true) end
    return true
end"""
        else:
            try:
                module=port.adapted(rel,kind,code)
            except ValueError as exc:
                row['reason']=str(exc)
                continue
        name=f"reserve/{kind}/{row['selector']}-{n}.lua"
        port.lua.compile(module,name=name)
        write(port.destination/name,HEADER+module)
        row['reserve']=name
        available[path]=True
    for path in available:
        if port.files[path]=='Pendiente' and all(v.get('reserve') for v in port.events if v['file']==path):
            port.files[path]='Compilado sin anclaje'

    # Unregistered variants are never auto-loaded. Compile the usable snippets for future bindings.
    for path,status in port.files.items():
        if status!='Sin registro XML':
            continue
        code=port.source(path)
        rel=path.split('/scripts/')[-1].lower()
        module=orphan(port,path,code)
        if module:
            pass
        elif path.startswith('data/spells/'):
            module=spell_module(code)
        elif rel=='pythius1.lua':
            module="""return function(moved,tile,p)
    local empty,filled=Angelion18.client(7655),Angelion18.client(7665)
    if not tile or tile:getId()~=empty or not moved or moved==tile or moved:isContainer()
            or moved:getActionId()~=0 or moved:getUniqueId()<=65535 then return true end
    if tile:transform(filled) and tile:getId()==filled then
        if not moved:remove(1) then tile:transform(empty) return true end
        p:sendMagicEffect(CONST_ME_MAGIC_BLUE)
    end
    return true
end"""
        elif rel in ('quests/lastdoor.lua','poilast.lua'):
            # No evidence connects the eighth donor flag to any of the seven
            # registered thrones. Never grant 83422 or open UID 5999 by analogy.
            module="""-- Unbound POI ending. Missing source for storage 10006.
return function() return false end"""
        elif path.startswith(('data/actions/','data/movements/')):
            try:
                prize=port.reward(rel,0,code) if path.startswith('data/actions/') else None
                if prize:
                    module='local grant=dofile("data/angelion/rewards.lua")\nreturn function(player) return grant(player,'+lua_table(prize)+') end'
                else:
                    code=code.replace('getPlayerStandageValue','getPlayerStorageValue')
                    module=port.adapted(rel,'Use' if path.startswith('data/actions/') else 'StepIn',code)
            except ValueError:
                continue
        if module:
            port.lua.compile(module,name=path)
            write(port.destination/'reserve'/path,HEADER+module)
            port.files[path]='Compilado sin XML'


def spell_module(code):
    import re
    code=code.partition('function onCastSpell')[0].replace('createCombatObject()','Combat()')
    code=code.replace('createConditionObject(','Condition(').replace('COMBAT_PARAM_CREATEITEM, 1498','COMBAT_PARAM_CREATEITEM, Angelion18.client(1498)')
    for name,method in [('setCombatParam','setParameter'),('setCombatFormula','setFormula'),
                        ('setConditionParam','setParameter'),('addDamageCondition','addDamage'),
                        ('setCombatCondition','addCondition'),('setCombatArea','setArea')]:
        code=re.sub(name+r'\((\w+),\s*',r'\1:'+method+'(',code)
    code=re.sub(r'(:setFormula\(COMBAT_FORMULA_LEVELMAGIC,\s*[-.\d]+,\s*[-.\d]+,\s*[-.\d]+,\s*[-.\d]+),[^)]*\)',r'\1)',code)
    if 'getDmg_Manadrain' in code:
        code=code.partition('function getDmg_Manadrain')[0].replace('combat0_Manadrain','combat')+"""
combat:setCallback(CallBackParam.LEVELMAGICVALUE,function(_,level,magic)
    return -math.floor(2*magic+500+level/3),-math.floor(3*magic+500+level/5)
end)"""
    if 'spellCallback' in code:
        code=code.partition('function spellCallback')[0].replace('arr =','local arr =')+"""
local function fire(id,x,y,z,count)
    if not Creature(id) then return end
    local p=Position(x,y,z)
    if count>0 or math.random(0,1)==1 then
        p:sendMagicEffect(CONST_ME_HITBYFIRE)
        doAreaCombatHealth(id,COMBAT_FIREDAMAGE,p,0,-100,-100,CONST_ME_EXPLOSIONHIT)
    end
    if count<5 then addEvent(fire,math.random(1000,4000),id,x,y,z,count+1) end
end
combat:setCallback(CallBackParam.TARGETTILE,function(caster,p) fire(caster:getId(),p.x,p.y,p.z,0) end)
"""
    return code+'\nreturn function(caster,variant) return combat:execute(caster,variant) end'


def orphan(port,path,code):
    stem=path.split('/')[-1].lower()
    if stem=='present.lua':
        return """return function(player,item,pos)
    if not item:remove(1) then return false end
    if pos.x==CONTAINER_POSITION then pos=player:getPosition() end
    pos:sendMagicEffect(CONST_ME_EXPLOSIONAREA)
    player:say("KABOOOOOOOOOOM!",TALKTYPE_MONSTER_SAY)
    return true
end"""
    if stem=='raidevent.lua':
        return 'return function() Game.broadcastMessage("Broadcast from a raid script!",MESSAGE_EVENT_ADVANCE) return true end'
    if stem=='enter.lua':
        return """return function(player)
    if not player:isInGhostMode() and player:getGroup():getId()>1 then
        Game.broadcastMessage(player:getName().." has just logged in. "..player:getGroup():getName(),MESSAGE_STATUS_CONSOLE_RED)
    end
    return true
end"""
    if stem=='bantime.lua':
        # Extract a dormant callback from the target's own staff-only command.
        src=(port.target/'scripts/talkactions/god/moderation/ban.lua').read_text('utf8')
        body=src.split('function talkaction.onSay(player, words, param)',1)[1].split('talkaction:separator',1)[0]
        body=body.replace('db.query(', 'local saved=db.query(').replace('local target = Player(name)',
            'if not saved then return false end\n    local target = Player(name)')
        return """return function(player,words,param)
    if player:getAccountType()~=ACCOUNT_TYPE_GOD or not player:getGroup():getAccess() then return false end
    local requested,duration=param:match("^%s*([^,]-)%s*,%s*(%d+)%s*$")
    local banDays=tonumber(duration)
    if not banDays or banDays<1 or banDays>math.floor((2147483647-os.time())/86400) then return false end
    param=requested..",Banido temporariamente."
"""+body
    if stem=='key.lua':
        return """-- Unbound in the donor. The four stacks and the "key" label disagree.
return function(player)
    if player:getStorageValue(46109)<1 and player:addItemExact(Angelion18.client(2160),400) then
        player:setStorageValue(46109,1)
    end
    return true
end"""
    if stem=='fishin2g.lua':
        return """-- Only the defined drops. The donor's creature and corpse loot lists are empty.
return function(player,rod,_,target,p)
    if not target or not target:isItem() or player:getTile():hasFlag(TILESTATE_PROTECTIONZONE) then return false end
    local id=Angelion18.thing(target).itemid
    if id~=7236 and (id<4608 or id>4613) then return false end
    local c=Angelion18.client
    local mechanical=rod:getId()==c(10223)
    local bait=c(mechanical and 8309 or 3976)
    if player:getItemCount(bait)<1 then return false end
    local chance=player:getSkillLevel(SKILL_FISHING)/200+0.85*math.random()
    local result
    if mechanical and chance>0.7 then result=10224
    elseif not mechanical and id==7236 then
        result=chance>0.83 and 7158 or chance>0.7 and 2669 or chance>0.5 and 7159 or 2667
    elseif not mechanical and chance>0.7 then result=2667 end
    if result then
        if not player:exchangeItemsExact(bait,1,c(result),1) then return true end
        if target:transform(c(id+(id==7236 and 1 or 6))) then target:decay() end
    elseif math.random(100)<=10 then player:removeItem(bait,1) end
    player:addSkillTries(SKILL_FISHING,result and 2 or 1)
    p:sendMagicEffect(CONST_ME_LOSEENERGY)
    return true
end"""
