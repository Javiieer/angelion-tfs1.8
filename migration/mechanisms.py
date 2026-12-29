"""Static positions are x, y, z, donor ServerID. Keep game and QA routes in sync."""
def line(x, y, z, sid, count, dx=1, dy=0):
    return [[x+i*dx, y+i*dy, z, sid] for i in range(count)]


WALLS = {
    41191: [5, line(32761,32288,14,1026,3)+[[32764,32288,14,1028]]],
    41192: [5, line(32760,32289,14,1025,3,0,1)+[[32760,32292,14,1030],[32760,32288,14,1027]]],
    41193: [5, line(32761,32292,14,1026,3)+[[32764,32292,14,1029]]],
    41194: [5, line(32764,32289,14,1025,3,0,1)],
    # Native map load converts transient magic wall client 2129 to persistent 2128 (legacy 1497).
    13309: [1800, line(32259,31890,10,1497,2,0,1)],
    # Native Fanfare v287: raw magic wall 2129 loads as persistent 2128 (legacy 1497).
    56222: [600, line(32186,31626,8,1497,4)],
    8889: [120, [[32604,32216,9,1026]]],
    6413: [600, [[32614,32206,10,1304]]],
    6462: [15, line(32857,32231,11,2722,3,0,1)],
}
PORTALS = {2222:[32836,32288,14], 2223:[32881,32270,14]}
PUZZLES = {
    12942: [2222, [[32840,32268,14,6556],[32840,32269,14,6557],[32841,32269,14,6556],
                   [32842,32267,14,6556],[32843,32268,14,6557],[32843,32266,14,6557],
                   [32844,32267,14,6557],[32845,32264,14,6557],[32845,32268,14,6557]]],
    51061: [2223, [[32878,32270,14,2016],[32881,32273,14,6300,6301],
                   [32884,32270,14,1492],[32881,32267,14,2168]]],
}
HANDLERS = {
    **{'dcq/switch%d.lua'%i:'wall' for i in range(1,5)},
    'quests/banshee.lua':'wall','other/senja.lua':'wall','quests/bsword.lua':'wall',
    'dcq/switch5.lua':'puzzle','dcq/tictac_switch.lua':'puzzle',
    'dcq/go1.lua':'cross','dcq/go2.lua':'cross','other/catedra_switches.lua':'cathedral',
    'other/bazirmirror.lua':'tapestry','other/bazirmirror1.lua':'mirror',
    'paradox_actions/paradox_lvl5.lua':'riddle','paradox_movements/paradox_lvl1.lua':'bush',
    'paradox_movements/paradox_questroom.lua':'paradoxRoom',
    'paradox_actions/paradox_box.lua':'paradoxCrate',
    'pitsofinferno/poi_explosion.lua':'poiExplosion',
    'paradox_movements/paradox_lvl3.lua':'box','merge.lua':'merge','dcq/d-ring.lua':'drop',
    'bsword.lua':'drop','pitsofinferno/poi_glowny.lua':'poi','pitsofinferno/sqmpoi.lua':'stone',
    'other/poi_stone2.lua':'openStone','quests/system.lua':'chest',
    'maninthecavemovement.lua':'cave',
    'quests/thecount.lua':'count','addon.lua':'addon',
}


HANDLERS.update({'paradox_actions/key.lua':'key','quests/parch.lua':'parch',
                 'quests/pirateghost.lua':'pirate','quests/lever.lua':'elements'})


def special(rel,kind,code):
    if rel=='dcq/tictac.lua' and kind=='Use':
        # Native plain USE has no target; the old wrapper called thing(target)
        # and failed before generating tokens. Preserve the exact donor pair.
        assert 'doCreateItem(6556,1,tictacpos)' in code and 'doCreateItem(6557,1,tictacpos)' in code
        assert 'x=32838, y=32264, z=14' in code
        return '''local leverPos=Position(32838,32263,14)
local outputPos=Position(32838,32264,14)
return function(player,item,position)
    if not player or not player:isPlayer() or not item or item:getUniqueId()~=12940
        or item:getPosition()~=leverPos or Position(position)~=leverPos then return false end
    local id=item:getId()
    if id==2773 then
        item:transform(2772)
        return item:getId()==2772 and item:getUniqueId()==12940
    end
    if id~=2772 then return false end
    local tile=Tile(outputPos)
    if not tile or not tile:getGround() then return true end
    -- Tokens are nonstackable; retain the exact created objects for rollback.
    -- Donor deliberately generates one of each on every fresh ON cycle.
    local first=Game.createItem(6556,1,outputPos)
    if not first then return true end
    local second=Game.createItem(6557,1,outputPos)
    if not second then first:remove() return true end
    if not item:transform(2773) or item:getId()~=2773 or item:getUniqueId()~=12940 then
        first:remove()
        second:remove()
        return false
    end
    outputPos:sendMagicEffect(12)
    return true
end'''
    if rel=='dark_shield.lua' and kind in ('StepIn','StepOut'):
        # Physical UID10055 plate: the legacy isPlayer(cid)==TRUE guard compares
        # userdata with a boolean. Keep the repair local; ground transforms
        # replace only the exact original mapped cell and preserve its attributes.
        assert 'item.uid == 10055 and isPlayer(cid) == TRUE' in code
        assert 'doCreateItem(4836,1,stairs_pos)' in code and 'doCreateItem(424,1,stairs_pos)' in code
        return '''local entering=@ENTERING@
local platePos=Position(32225,32268,9)
local stairsPos=Position(32225,32282,9)
return function(player,item,position)
    if not player or not player:isPlayer() or not item or item:getUniqueId()~=10055
        or item:getId()~=431 or item:getPosition()~=platePos or Position(position)~=platePos then return false end
    local plate=Tile(platePos)
    local stairs=Tile(stairsPos)
    if not plate or not stairs or plate:getGround()~=item then return false end
    -- Preserve the shared stairs if another player still occupies the plate.
    if entering then
        if player:getPosition()~=platePos then return false end
    else
        for _,other in ipairs(plate:getCreatures() or {}) do
            if other:isPlayer() and other:getId()~=player:getId() then return true end
        end
    end
    local ground=stairs:getGround()
    if not ground then return true end
    local before=entering and 429 or 4825
    local after=entering and 4825 or 429
    local id=ground:getId()
    -- Only the two known ground states belong to this mechanism. Never
    -- remove a different item, create a duplicate ground, or retag an object.
    if id==after then return true end
    if id~=before or ground:getActionId()~=0 or ground:getUniqueId()<=65535 then return true end
    -- A player or monster physically on the remote ground must not be
    -- surprised by a floor-transition change under its feet.
    if stairs:getCreatureCount()>0 then return true end
    local uid=ground:getUniqueId()
    if not ground:transform(after) then return false end
    local current=stairs:getGround()
    return current and current:getId()==after and current:getActionId()==0 and current:getUniqueId()==uid
end'''.replace('@ENTERING@','true' if kind=='StepIn' else 'false')
    if rel=='zaolever.lua' and kind=='Use':
        # Only the four documented physical platforms. Avoid the legacy wrapper's
        # conversion of the absent use target into a compatibility Thing.
        routes={4830:((32991,31539,1),(32991,31539,4)),4831:((32991,31539,4),(32991,31539,1)),
                4832:((32993,31547,4),(33061,31527,10)),4833:((33061,31527,10),(32993,31547,4))}
        coord=lambda p:'{x='+str(p[0])+',y='+str(p[1])+',z='+str(p[2])+'}'
        for aid,(src,dst) in routes.items():
            assert f'item.actionid == {aid}' in code
            assert 'doTeleportThing(getTopCreature('+coord(src)+').uid, '+coord(dst)+')' in code
        return '''local routes={
    [4830]={2772,{32992,31539,1},{32991,31539,1},{32991,31539,4}},
    [4831]={2773,{32992,31539,4},{32991,31539,4},{32991,31539,1}},
    [4832]={2773,{32994,31547,4},{32993,31547,4},{33061,31527,10}},
    [4833]={2773,{33062,31527,10},{33061,31527,10},{32993,31547,4}},
}
local function pos(p) return Position(table.unpack(p)) end
return function(player,item)
    if not player or not player:isPlayer() or not item or not item:isItem() then return false end
    local aid=item:getActionId()
    local route=routes[aid]
    if not route or item:getId()~=route[1] or item:getPosition()~=pos(route[2]) then return false end
    local leverTile=Tile(pos(route[2]))
    if not leverTile then return false end
    local lever
    for _,obj in ipairs(leverTile:getItems() or {}) do
        if obj:getActionId()==aid then
            if lever or obj:getId()~=route[1] then return false end
            lever=obj
        end
    end
    if lever~=item then return false end
    local from,to=pos(route[3]),pos(route[4])
    local source,destination=Tile(from),Tile(to)
    if not source or not destination then return true end
    local helper=source:getTopCreature()
    if not helper or not helper:isPlayer() or helper==player or helper:getPosition()~=from then return true end
    if destination:getCreatureCount()>0 or destination:hasProperty(CONST_PROP_BLOCKSOLID)
        or destination:queryAdd(helper)~=RETURNVALUE_NOERROR then return true end
    helper:teleportTo(to)
    return true
end'''
    if rel=='other/kosheisunwatch.lua' and kind=='Use':
        assert 'getThing(4000)' in code and 'doTransformItem(4007, 7521)' in code
        return 'return Angelion18.mech.kosheiDial'
    if rel=='kosheis secret reset.lua' and kind=='StepIn':
        assert 'doTransformItem(4000, 3698)' in code and 'doTransformItem(4007, 1743)' in code
        return 'return Angelion18.mech.kosheiReset'
    if rel=='pitsofinferno/poi_ladder.lua':
        assert 'item.uid == 51886' in code and 'doCreateItem(5543,1' in code
        return 'return Angelion18.mech.'+{'StepIn':'poiDown','StepOut':'poiUp'}[kind]
    if rel=='pitsofinferno/poi_teles.lua':
        from angelion import lua_table
        from reserve import position
        routes={aid:position(code,name) for aid,name in [(16772,'go'),(16773,'thrower'),(16774,'back')]}
        return 'local routes='+lua_table(routes)+'''
return function(player,item,_,from)
    local aid=item:getActionId()
    local coords=routes[aid]
    if not coords or item:getId()~=(aid==16772 and 353 or 2576) then return true end
    local to=Position(table.unpack(coords))
    if not Tile(to) or not player:teleportTo(to) then
        if from and Tile(from) then player:teleportTo(from,true) end
    end
    return true
end'''
    if rel in HANDLERS:
        fn=HANDLERS[rel]
        return 'return Angelion18.mech.'+fn
    if rel=='pillow.lua':
        return 'return Angelion18.mech.'+('rotate' if kind=='StepIn' else 'reset')
    if rel=='other/kosheiparchment.lua':
        import re
        pages=re.findall(r'doSetItemText\(parch\d,\s*(".*")\)',code)
        assert len(pages)==3
        return 'local pages={'+','.join(pages)+'}\nreturn function(p) return Angelion18.mech.pages(p,pages) end'
    if rel=='mapmarks.lua':
        return code.partition('function onStepIn')[0]+"""
return function(player)
    if player:getStorageValue(config.storage)~=config.version then
        for _,m in ipairs(config.marks) do player:addMapMark(Position(m.pos),m.mark,m.desc or "") end
        player:setStorageValue(config.storage,config.version)
    end
    return true
end"""
    if rel=='trollsabotage.lua':
        return """return function(player,item,_,from)
    if player:getSpeed()>220+2*(player:getLevel()-1) then
        player:teleportTo(Position(33231,item:getActionId()==189 and 31763 or 31759,2))
    else player:teleportTo(from,true) end
    return true
end"""
    if rel=='unna.lua':
        return code.partition('function onStepIn')[0]+"""
return function(player,_,p)
    if player:getStorageValue(quest_storage)~=9 then return true end
    local id=player:getId()
    local i=dances[id] or 1
    if Position(positions[order[i]])~=Position(p) then
        dances[id]=nil
        player:sendCancelMessage("You failed, start again.")
    elseif i==#order then
        dances[id]=nil
        player:setStorageValue(quest_storage,10)
        player:say("Krunus should be pleased.",TALKTYPE_MONSTER_SAY)
    else
        dances[id]=i+1
        local target=positions[order[i+1]]
        for j=1,10 do addEvent(doSendMagicEffect,j*200,target,CONST_ME_BIGPLANTS) end
    end
    return true
end"""
    if (rel=='script.lua' and kind=='Use') or rel in ('childrenrev2.lua','quests/azerus.lua'):
        return 'return Angelion18.waves.'+{'script.lua':'arena','quests/azerus.lua':'azerus','childrenrev2.lua':'children'}[rel]


def waves(port):
    import re
    groups = {
        'arena': ('actions/scripts/script.lua', ['Wave'+str(i) for i in range(1,8)], [0,30,65,105,145,185,225],13),
        'children': ('movements/scripts/childrenrev2.lua',['First','Second','Third','Fourth'],[0,30,60,90],89),
        'azerus': ('actions/scripts/quests/azerus.lua', ['FirstWave','FifthWave','SecondWave','SixthWave','ThirdWave',
                    'ThirdWave1','FourthWave','SevenWave'],list(range(0,240,30)),39)
    }
    def number(value,axis,base):
        val=value.replace(' ','')
        if val.startswith('glo.'+axis):
            return base+int(val[5:] or 0)
        return int(val)
    result={}
    for group,(file,names,delays,count) in groups.items():
        code=port.source('data/'+file)
        stages=[]
        for name,delay in zip(names,delays):
            block=code.split('function '+name+'()',1)[1].partition('function ')[0]
            mobs=[]
            for mob,x,y,z in re.findall(r"""do(?:CreateMonster|SummonCreature)\(['"]([^'"]+)['"],\s*\{\s*x\s*=\s*([^,]+),\s*y\s*=\s*([^,]+),\s*z\s*=\s*([^}]+)""",block):
                mobs.append([mob,number(x,'x',32783),number(y,'y',31166),number(z,'z',10)])
            stages.append([delay,mobs])
        assert sum(len(m) for _,m in stages)==count,group
        result[group]=stages
    return result


ROOK_TARGETS = {
    **{4501+i:[[32088+2*i,32149,10,1037]] for i in range(4)},
    4505:[[32095,32173,8,1026]], 4507:[[32145,32101,11,1304]],
}

GATES = {
    12941:line(32835,32285,14,1515,4),
    **{30001+i:[[32831+2*i,32333,11,6289]] for i in range(4)},
    12965:line(33226,31721,11,1524,13),
    12966:line(33223,31724,11,1526,9,0,1),
    12967:line(33226,31735,11,1524,13),
    12968:line(33241,31724,11,1526,9,0,1),
    42881:[[32852,32319,9,1304]], 13229:[[32860,32313,11,386]],
    3991:[[32780,32231,8,387]], 5511:[[33171,31897,8,1285]],
    3333:[[32915,32076,6,386],[32915,32080,6,386]],
    33210:[[32864,32556,11,3474],[32865,32556,11,3475]],
    6778:[[32566,32119,7,1025]], 56267:line(33295,31677,15,1304,5),
    13310:[[32266,31860,11,1497]]
}


BRIDGES = {
    13444:[493,5770,line(32627,31699,10,493,3),[[32627,31699,10,4799],[32629,31699,10,4797]]],
    13228:[598,1284,[[32861,32305,11]],[[32861,32305,11,4810],[32861,32305,11,4808]]],
    10286:[598,407,[[x,y,15] for x in (32912,32913) for y in (32209,32210)],[]],
    8933:[493,5770,[[32801,32336,11]],[]],
    4444:[9021,8279,[[32225,32276,8]],[]],
}
SPECIAL = {1912:'voc',11002:'riddle',11004:'riddle',10284:'seals',6665:'portal',45221:'portal',
           **{n:'gate' for n in GATES}, **{n:'bridge' for n in BRIDGES}}


def coordinates(s):
    import re
    return [list(map(int,x)) for x in re.findall(
        r'(?<!\d)(3\d{4})\s*,\s*(?:y\s*=\s*)?(3\d{4})\s*,\s*(?:z\s*=\s*)?(\d{1,2})\b',s,re.I)]
