"""Generate only the missing types used by the Angelion waves and random raids."""
import re
import xml.etree.ElementTree as ET

TYPES = ('Lizard Gate Guardian', 'Hatebreeder', 'Flamecaller Zazrak', 'The Old Whopper',
         'Azerus1', 'Azerus3')
DAMAGE = {kind: 'COMBAT_' + kind.upper() + 'DAMAGE'
          for kind in ('physical', 'energy', 'fire', 'earth', 'drown', 'ice', 'holy', 'death')}
DAMAGE.update(lifedrain='COMBAT_LIFEDRAIN', manadrain='COMBAT_MANADRAIN', healing='COMBAT_HEALING')
EFFECTS = dict(poison='HITBYPOISON', redshimmer='MAGIC_RED', blueshimmer='MAGIC_BLUE',
               greenshimmer='MAGIC_GREEN', firearea='FIREAREA', poff='POFF', bigclouds='BIGCLOUDS',
               mortarea='MORTAREA', sleep='SLEEP')
FLAGS = dict(canpushitems='canPushItems', canpushcreatures='canPushCreatures',
             targetdistance='targetDistance', staticattack='staticAttackChance', runonhealth='runHealth')


def ability(node):
    kind = node.attrib['name']
    data = dict(name=kind, chance=int(node.get('chance', 100)), interval=int(node.attrib['interval']))
    if kind in DAMAGE:
        data.update(name='combat', type=DAMAGE[kind])
    elif kind in ('poisoncondition', 'cursecondition'):
        data.update(name='condition', type='CONDITION_POISON' if kind == 'poisoncondition' else 'CONDITION_CURSED')
    elif kind not in ('speed', 'invisible', 'melee', 'drunk'):
        raise ValueError(kind)
    for key in ('range', 'length', 'spread', 'radius', 'duration', 'skill', 'attack', 'speedchange'):
        if key in node.attrib:
            data['speedChange' if key == 'speedchange' else key] = int(node.get(key))
    if 'min' in node.attrib:
        low, high = int(node.get('min')), int(node.get('max'))
        if data['name'] == 'condition':
            low, high = abs(low), abs(high)
        data.update(minDamage=low, maxDamage=high)
    if 'poison' in node.attrib:
        data['condition'] = dict(type='CONDITION_POISON', totalDamage=int(node.get('poison')))
    if kind != 'melee':
        data['target'] = node.get('target', '0') == '1'
    for attr in node.findall('attribute'):
        value = attr.attrib['value']
        if attr.get('key') == 'shootEffect':
            data['shootEffect'] = 'CONST_ANI_' + value.upper()
        else:
            data['effect'] = 'CONST_ME_' + EFFECTS[value]
    return data


def drops(port, nodes):
    result = []
    for item in nodes:
        chance = int(item.get('chance', item.get('chance1')))
        entry = dict(id=int(port.convert(item.get('id'))), chance=min(100000, chance),
                     maxCount=int(item.get('countmax', 1)))
        if item.find('inside') is not None:
            entry['child'] = drops(port, item.findall('inside/item'))
        result.append(entry)
    return result


def install(port):
    from angelion import HEADER, lua_table
    for name in TYPES:
        folder = 'bosses quests' if name.startswith('Azerus') else 'bosses'
        source = port.source(f'data/monster/{folder}/{name.lower()}.xml')
        if name == 'Hatebreeder':
            source = source.replace('<defenses armor="45" defense="35"/>', '<defenses armor="45" defense="35">')
        xml = ET.fromstring(source)
        look = xml.find('look')
        hp = xml.find('health')
        # luaMonsterTypeBaseSpeed multiplies Lua input by two in this engine.
        data = dict(name=name, description=xml.get('nameDescription'), race=xml.get('race'),
                    health=int(hp.get('now')), maxHealth=int(hp.get('max')), speed=int(xml.get('speed')) // 2,
                    experience=int(xml.get('experience')), manaCost=int(xml.get('manacost')),
                    outfit={'look'+k.title(): int(v) for k,v in look.attrib.items() if k != 'corpse'},
                    corpse=int(port.convert(look.get('corpse'))),
                    changeTarget={k:int(v) for k,v in xml.find('targetchange').attrib.items()})
        flags = {}
        for flag in xml.findall('flags/flag'):
            for k,v in flag.attrib.items():
                if not k.startswith('light'):
                    flags[FLAGS.get(k,k)] = int(v) if k in ('targetdistance','staticattack','runonhealth') else v == '1'
        data['flags'] = flags
        data['attacks'] = [ability(a) for a in xml.findall('attacks/attack')]
        defs = xml.find('defenses')
        data['defenses'] = {k:int(v) for k,v in defs.attrib.items()}
        data['defenses'].update({i:ability(a) for i,a in enumerate(defs,1)})
        data['elements'] = [dict(type=DAMAGE[k.removesuffix('Percent')], percent=int(v))
                            for element in xml.findall('elements/element') for k,v in element.attrib.items()]
        data['immunities'] = []
        for node in xml.findall('immunities/immunity'):
            for k,v in node.attrib.items():
                if v == '0':
                    continue
                kind = v if k == 'name' else k
                data['immunities'].append({'type':kind, 'combat' if kind in DAMAGE else 'condition':True})
        data['loot'] = drops(port, xml.findall('loot/item'))
        voices = xml.find('voices')
        if voices is not None:
            data['voices'] = {k:int(v) for k,v in voices.attrib.items()}
            data['voices'].update({i:dict(text=a.get('sentence'), yell=a.get('yell')=='1')
                                   for i,a in enumerate(voices,1)})
        summons = xml.find('summons')
        if summons is not None:
            maximum = int(summons.get('maxSummons'))
            data['summon'] = dict(maxSummons=maximum, summons=[
                dict(name=s.get('name'), interval=int(s.get('interval',s.get('speed'))),
                     chance=int(s.get('chance')), count=int(s.get('max',maximum))) for s in summons])
        lua = HEADER + 'local mType = Game.createMonsterType(' + lua_table(name) + ')\nlocal monster = {}\n'
        for key, value in data.items():
            rendered = re.sub(r'"((?:CONST_ME|CONST_ANI|CONDITION|COMBAT)_[A-Z_]+)"', r'\1', lua_table(value))
            lua += f'monster.{key} = {rendered}\n'
        port.output('monsters/angelion/'+name.lower().replace(' ','_')+'.lua', lua+'mType:register(monster)\n')
