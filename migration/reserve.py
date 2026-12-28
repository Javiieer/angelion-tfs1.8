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
        if 9901<=n<=9904:
            sid,count=[(2151,32),(2152,100),(2184,1),(2091,1)][n-9901]
            reward=dict(key=9000,item=port.ids[sid],count=count,allowZero=True)
            if n==9904: reward['aid']=6969
            row['reason']='El Lua usa 5045–5048 y el XML usa 9901–9904. Conservar el orden, sin activar.'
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
            module="""return function(player,_,p)
    if player:getItemCount(Angelion18.client(8266))==0 then return true end
    if #Game.getSpectators(Position(33271,32409,12),false,false,7,7,7,8)==0 then
        Game.createMonster("Koshei The Deathless",Position(p.x,p.y-10,p.z))
    end
    return true
end"""
        elif rel=='trainingmonk.lua':
            module="""return function(player,_,_,from)
    for id=17000,17122 do
        local slot=Item(id)
        local tile=slot and Tile(slot:getPosition())
        if tile and tile:getCreatureCount()==0 and player:teleportTo(slot:getPosition()) then return true end
    end
    player:teleportTo(from,true)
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
        elif rel=='paradox_movements/paradox_box.lua':
            module='return Angelion18.mech.box'
        elif rel=='other/grave.lua':
            module='return Angelion18.mech.mirror'
        elif rel=='pythius1.lua':
            module="""return function(moved,tile,p)
    if tile:getId()==Angelion18.client(7655) and moved:remove(1) then
        tile:transform(Angelion18.client(7665))
        p:sendMagicEffect(CONST_ME_MAGIC_BLUE)
    end
    return true
end"""
        elif rel in ('quests/lastdoor.lua','poilast.lua'):
            module=module_with('door',poi=True,uid=rel=='quests/lastdoor.lua',finish=rel=='poilast.lua')
        elif rel=='default.lua':
            module="""return function(player,item,_,target,p)
    local kind=item:getType():getWeaponType()
    if kind==WEAPON_SWORD or kind==WEAPON_CLUB or kind==WEAPON_AXE then return destroyItem(player,target,p) end
    return false
end"""
        elif rel=='tools/sickle.lua':
            module="""return function(player,_,_,target,p)
    if not target or not target:isItem() then return false end
    local sid=Angelion18.thing(target).itemid
    if sid~=5471 and sid~=5467 then return destroyItem(player,target,p) end
    target:transform(Angelion18.client(sid-4))
    target:decay()
    return true
end"""
        elif rel=='foods/copy of veggie_casserole.lua':
            module="""return function(player,item)
    local condition=Condition(CONDITION_ATTRIBUTES)
    condition:setParameter(CONDITION_PARAM_TICKS,3600000)
    condition:setParameter(CONDITION_PARAM_SKILL_MELEEPERCENT,150)
    if player:addCondition(condition) then item:remove(1) end
    return true
end"""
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
    from angelion import LUA
    stem=path.split('/')[-1].lower()
    if stem in ('spell.lua','spellsinfo.lua'):
        text=(LUA/'commands.lua').read_text('utf8')
        return 'return function(player, words, param)'+text.split('function spellList.onSay(player, words, param)')[1].partition('spellList:register()')[0]
    if stem=='spellwand.lua':
        return """return function(_,item,_,target,to)
    if not target or not target:isPlayer() then return false end
    if math.random(100)==1 then
        if Game.createMonster("Mad Sheep",to,true) then item:remove(1) end
    else
        local forms={"rat","green frog","chicken"}
        doSetMonsterOutfit(target:getId(),forms[math.random(#forms)],45000)
        to:sendMagicEffect(CONST_ME_MAGIC_BLUE)
    end
    return true
end"""
    if stem=='stuffeddragon.lua':
        return code.partition('function onUse')[0]+"""return function(player,_,p)
    local index=math.random(#SOUNDS)
    player:say(SOUNDS[index],TALKTYPE_MONSTER_SAY,false,nil,p.x==CONTAINER_POSITION and player:getPosition() or p)
    if index==5 then doTargetCombatHealth(0,player:getId(),COMBAT_PHYSICALDAMAGE,-1,-1,CONST_ME_EXPLOSIONHIT) end
    return true
end"""
    if stem=='honeyflowerrook.lua':
        return """local grant=dofile("data/angelion/rewards.lua")
return function(player)
    return grant(player,{key=1800,item=Angelion18.client(2103),count=1,message="You found a honeyflower.",empty="There are no more honeyflowers."})
end"""
    if stem=='skinning.lua':
        return code.partition('function onUse')[0]+"""return function(player,tool,_,corpse,p)
    if not corpse or not corpse:isItem() then return false end
    local types=SKINS[Angelion18.thing(tool).itemid]
    local id=Angelion18.thing(corpse).itemid
    local entry=types and types[id]
    if not entry then return false end
    local roll=math.random(100000)
    local prize
    if roll<=entry[1] then prize=entry[2]
    elseif entry[3] and roll<=entry[3] then prize=entry[4] end
    if prize and not player:addItemExact(Angelion18.client(prize),1) then return false end
    corpse:transform(Angelion18.client(id+1))
    p:sendMagicEffect(prize and CONST_ME_MAGIC_GREEN or CONST_ME_POFF)
    return true
end"""
    if stem in ('highscores.lua','ranks.lua'):
        return """local columns={exp="experience",level="level",magic="maglevel",ml="maglevel",fist="skill_fist",
    sword="skill_sword",club="skill_club",axe="skill_axe",dist="skill_dist",shield="skill_shielding",fish="skill_fishing"}
return function(player,_,param)
    local field=columns[param=="" and "exp" or param:lower()]
    if not field then return false end
    local query="SELECT name, "..field.." AS points FROM players WHERE group_id=1"..MultiWorld.sqlFilter()
        .." ORDER BY "..field.." DESC, name LIMIT 20"
    local r=db.storeQuery(query)
    if not r then return false end
    local lines={}
    repeat
        lines[#lines+1]=string.format("%d. %s  %d",#lines+1,result.getString(r,"name"),result.getNumber(r,"points"))
    until not result.next(r)
    result.free(r)
    player:popupFYI(table.concat(lines,"\\n"))
    return false
end"""
    if stem=='pvpinfo.lua':
        return """return function(player)
    local lines={}
    for _,name in ipairs({"PZ_LOCKED","PROTECTION_LEVEL","WHITE_SKULL_TIME","KILLS_TO_RED"}) do
        lines[#lines+1]=name.."  "..configManager.getNumber(configKeys[name])
    end
    player:popupFYI(table.concat(lines,"\\n"))
    return false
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
    if stem=='uptime.lua':
        return """return function()
    local uptime=getWorldUpTime()
    Game.broadcastMessage(string.format("%dh %dm online, %d players.",uptime//3600,uptime//60%60,#Game.getPlayers()),MESSAGE_EVENT_ADVANCE)
    return true
end"""
    if stem=='record.lua':
        return """return function(current,previous)
    if current>previous then
        kv.set("angelion.online.record",current)
        kv.set("angelion.online.date",os.time())
        Game.broadcastMessage("New record: "..current.." players online.",MESSAGE_STATUS_DEFAULT)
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
    if stem=='vipinfo.lua':
        return """return function(player)
    local text="Spawn rate: "..configManager.getNumber(configKeys.RATE_SPAWN)
    player:popupFYI(text)
    return false
end"""
    if stem=='firstitems.lua':
        return code.partition('function onLogin')[0]+"""return function(player)
    if player:getStorageValue(30001)~=-1 then return true end
    local vocation=player:getVocation():getId()
    local gear=firstItems[vocation] or firstItems[vocation-4]
    if not gear then return true end
    local bag=Game.createItem(2854,1)
    if not bag then return true end
    for _,id in ipairs(gear) do
        if not bag:addItem(id,1) then bag:remove() return true end
    end
    if not bag:addItem(Angelion18.client(2463),1) then bag:remove() return true end
    for _=1,4 do if not bag:addItem(2854,1) then bag:remove() return true end end
    if player:addItemEx(bag,false)==RETURNVALUE_NOERROR then player:setStorageValue(30001,1)
    else bag:remove() end
    return true
end"""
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
    local chance=player:getSkillLevel(SKILL_FISHING)/20
    local result
    if mechanical and chance>0.7 then result=10224
    elseif not mechanical and id==7236 then
        result=chance>0.83 and 7158 or chance>0.7 and 2669 or chance>0.5 and 7159 or 2667
    elseif not mechanical and chance>0.7 then result=2667 end
    if result and player:removeItem(bait,1) then
        if not player:addItemExact(c(result),1) then player:addItem(bait,1) return true end
        if id~=7236 then target:transform(c(id+6)) target:decay() end
    elseif math.random(100)<=10 then player:removeItem(bait,1) end
    player:addSkillTries(SKILL_FISHING,id==7236 and 2 or 1)
    p:sendMagicEffect(CONST_ME_LOSEENERGY)
    return true
end"""
