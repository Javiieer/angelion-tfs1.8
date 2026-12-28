"""Resolve legacy move functions against Mateuz's item registrations."""
from collections import Counter
import xml.etree.ElementTree as ET


def catalog_events(port, catalog):
    from angelion import selectors
    requested = {}
    for node in ET.fromstring(port.source('data/movements/movements.xml')):
        if node.get('event') == 'function':
            for selector, sid in selectors(node):
                if selector == 'id':
                    requested[node.get('type'), sid] = node
    items = {}
    for node in catalog.findall('item'):
        start = int(node.get('id', node.get('fromid', '0')))
        for cid in range(start, int(node.get('toid', start)) + 1):
            items.setdefault(cid, node)
    registrations = []
    for row in port.events:
        if not row['status'].startswith('Revisar '):
            continue
        kind, sid, cid = row['kind'], row['number'], row['client']
        source = requested[kind, sid]
        node = items[cid]
        row['itemName'] = node.get('name', '')
        attrs = {a.get('key','').lower():a.get('value') for a in node.findall('attribute')}
        events = []
        for script in node.findall('attribute'):
            if script.get('key','').lower() != 'script' or 'moveevent' not in script.get('value','').split(';'):
                continue
            opts = {x.get('key','').lower():x.get('value') for x in script.findall('attribute')}
            mode = opts.get('eventtype','').lower()
            if mode == kind.lower() or (not mode and kind in ('Equip','DeEquip')):
                events.append(opts)
        if len(events)>1:
            raise ValueError(f'Multiple native bindings for {kind} {cid}')
        opts = events[0] if events else None
        if kind in ('Equip','DeEquip'):
            slot = source.get('slot')
            row['expectedSlot'] = slot
            if opts is None:
                if cid == 9393 and kind=='DeEquip' and attrs.get('transformequipto')=='9392':
                    row.update(status='Tras transformación', native='data/items/items.xml',
                               detail='Se desequipa la forma 9392. La forma 9393 tiene onEquip propio.')
                else:
                    row.update(status='Conflicto nativo', detail='Sin evento nativo para esta ranura')
            elif opts.get('slot') != slot:
                row.update(status='Conflicto nativo', detail='Ranura del motor '+str(opts.get('slot')))
            elif source.get('level') and source.get('level') != opts.get('level'):
                row.update(status='Conflicto nativo', detail='Nivel distinto al original')
            else:
                # Keep the target's restrictions even where the older XML had none.
                row.update(status='Equipo nativo', native='data/items/items.xml',
                           detail='Ranura '+slot+', nivel '+opts.get('level','0'))
        elif attrs.get('type') != 'magicfield':
            row.update(status='Conflicto nativo', detail='El catálogo no declara un campo mágico')
        elif kind == 'AddItem':
            # Combat::combatTileEffects applies the field to current occupants directly.
            # A second callback here would apply the same attack twice.
            row.update(status='Creación por combate', native='src/combat.cpp',
                       detail='Solo al crearlo por combate. Falta cotejar creaciones por otras vías.')
        elif kind == 'StepIn' and opts:
            row.update(status='Campo nativo', native='data/items/items.xml',detail='StepInField')
        elif kind == 'StepIn' and cid in (2140,10181,10182):
            # MoveEvent:type("stepin") without a Lua callback selects MoveEvent::StepInField.
            registrations.append(cid)
            row.update(status='Campo enlazado', installed='scripts/angelion/fields.lua',
                       detail='StepInField. Los muros sin daño conservan sus atributos nativos.')
        else:
            raise ValueError(f'Unexpected legacy movement {row}')
    if Counter(registrations) != Counter([2140,10181,10182]):
        raise ValueError('Unexpected set of missing field events')
    ids = ', '.join(map(str,sorted(registrations)))
    port.output('scripts/angelion/fields.lua', f'''-- Let the C++ handler process the field type, instance and damage.
local field = MoveEvent()
assert(field:type("stepin"))
field:id({ids})
assert(field:register())
''')
