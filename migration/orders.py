"""Giorox's XML-selected Brotherhood and Nightmare NPCs, not the dormant variants."""
import re
import xml.etree.ElementTree as ET
from angelion import HEADER, INDEX, LUA, ROOT, lua_table

MASTERS={'bone':('The Bone Master',15001,15003,15006,6433,19,[32793,32225,14]),
         'dream':('The Dream Master',15002,15004,15005,6391,17,[32844,32228,14])}


def npc(path):
    name=path.split('/')[-1][:-4]
    return HEADER+'local key='+lua_table(name)+'\n'+(LUA/'order_master.lua').read_text('utf8')


def install(port):
    factions={}
    spawns=ET.parse(ROOT/'artifacts/spawn.xml')
    outfits=ET.fromstring(port.source('data/XML/outfits.xml'))
    for key,(name,member,rank,door,shield,outfit,point) in MASTERS.items():
        path='data/npc/scripts/'+key+'.lua'
        assert port.npcs[name]==path and port.files[path]=='NPC XML'
        assert port.files['data/npc/scripts/'+name+'.lua']=='Sin XML activo'
        area,actor=next((a,n) for a in spawns.iter('spawn') for n in a.findall('npc') if n.get('name')==name)
        assert [int(area.get('center'+i))+int(actor.get(i)) for i in 'xy']+[int(area.get('centerz'))]==point
        code=port.source(path)
        fields={k:int(n) for k,n in re.findall(r'(\w+)\s*=\s*(\d+)',code)}
        assert [fields[k] for k in ('storage_join','storage_rank','doors_aid','shield_id','demonic_id','max_rank')]==[member,rank,door,shield,6500,4]
        steps=re.findall(r'\{(\d+),\s*"([^"]+)"\}',code)
        assert [int(n) for n,_ in steps]==[500,1000,1500]
        looks=sorted(int(e.get('lookType')) for e in outfits.find(f"./outfit[@id='{outfit}']").findall('list'))
        assert looks==([278,279] if key=='bone' else [268,269])
        factions[key]=dict(rank=str(rank),door=door,shield=port.ids[shield],looks=looks,
                           base=re.search(r'basic_rank = "([^"]+)"',code)[1],
                           steps=[[int(n),label] for n,label in steps])
    assert INDEX['aid']['15005']==[[[32839,32226,14],5113]]
    assert INDEX['aid']['15006']==[[[32787,32227,14],5113]]
    documents=[port.ids[i] for i in (7844,7845,7846)]
    assert documents==[768,769,770] and port.ids[2145]==3028 and port.ids[6500]==6499
    assert [factions[k]['shield'] for k in ('bone','dream')]==[6432,6390]
    original=port.source('data/actions/scripts/out.lua')
    assert '{{15009, 15010}, 15011, 15012}' in original and '{19,17}' in original
    source=port.source('data/actions/scripts/doc.lua')
    assert 'small_diamond_id = 2145' in source
    for script in (original,source):
        assert re.search(r'documents\s*=\s*\{7844, 7845, 7846\}',script)
    assert 'rank = {15003, 15004}' in original
    levers={int(a):[int(x),int(y),int(z),documents[int(i)-1]]
            for a,x,y,z,i in re.findall(r'\[(\d+)\] = \{pos = \{x=(\d+),y=(\d+),z=(\d+)\}, item = config.documents\[(\d)\]',source)}
    assert len(levers)==6
    assert set(levers)=={r['number'] for r in port.events if r['file']=='data/actions/scripts/doc.lua' and r['status']=='RevScript'}
    assert set(documents)=={r['client'] for r in port.events if r['file']=='data/actions/scripts/out.lua' and r.get('installed')}
    port.output('angelion/orders.lua',HEADER+'local factions='+lua_table(factions)+'\nlocal levers='+lua_table(levers)+'\n'+
                (LUA/'orders.lua').read_text('utf8'))


def check_map(buf,location):
    """Check the original NPC floors, source levers, basins and both doors."""
    import struct
    from convert_otbm_clientid import esc
    def tile(point,content):
        x,y,z=point
        node=b'\xfe\x05'+esc(bytes([x%256,y%256]))+content
        assert sum(location(m.start())==(x,y,z) for m in re.finditer(re.escape(node),buf))==1,point
    for point,ground in [((32793,32225,14),431),((32844,32228,14),408)]:
        tile(point,bytes.fromhex('030100000009')+esc(struct.pack('<H',ground))+b'\xff')
    for aid in (15005,15006):
        (point,door),=INDEX['aid'][str(aid)]
        tile(point,b'\x09'+esc(struct.pack('<H',408 if aid==15005 else 429))+
             b'\xfe\x06'+esc(struct.pack('<HBH',door,4,aid))+b'\xff\xff')
    for aid,x,y in [(15051,32784,32229),(15052,32782,32225),(15053,32785,32223),
                    (15061,32836,32228),(15062,32834,32224),(15063,32837,32222)]:
        (point,lever),=INDEX['aid'][str(aid)]
        assert lever==2772
        floor=b'\x09'+esc(struct.pack('<H',429 if aid<15060 else 408))
        base=2322 if aid%10==2 else 2323
        tile(point,floor+b'\xfe\x06'+esc(struct.pack('<H',base))+b'\xff\xfe\x06'+
             esc(struct.pack('<HBH',lever,4,aid))+b'\xff\xff')
        tile((x,y,14),floor+b'\xfe\x06'+esc(struct.pack('<H',2110))+b'\xff\xff')
    print('OK R8 OTBM: two NPC floors, two order doors, six document levers and six basins')
