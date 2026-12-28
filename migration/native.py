"""Capture actual registrations from the isolated probe. Matching a selector does not prove parity."""
from collections import defaultdict
import json
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET

REGISTRY = Path(__file__).resolve().parents[1]/'docs/registry-1.8.json'


def capture(log, engine):
    registry=defaultdict(dict)
    for line in log.read_text('utf8',errors='replace').splitlines():
        if not line.startswith('ANGREG|'):
            continue
        _,kind,file,args,_=line.split('|',4)
        if file=='?' or 'angelion' in file.lower() or not file.startswith('data/scripts/'):
            continue
        values=defaultdict(list)
        for k,v in re.findall(r'(\w+)=([^,]+)',args):
            values[k].append(v.lower().strip())
        if kind=='TalkAction':
            path=engine/file[5:]
            if path.is_file():
                for group in re.findall(r'(?<!\w)TalkAction\(([^)]+)\)',path.read_text('utf8',errors='ignore')):
                    for word in re.findall(r"""['"]([^'"]+)['"]""",group):
                        registry['talk'][word.lower()]=file
        elif kind=='Spell':
            for field in ('words','runeId'):
                for value in values[field]:
                    if not value.startswith('###'):
                        registry[field][value]=file
        else:
            key={'Action':'use','Weapon':'weapon'}.get(kind) or (values['type'] or ['unknown'])[-1]
            for value in values['id']:
                if value.isnumeric():
                    registry[key][value]=file
    assert len(registry['use'])>100 and len(registry['words'])>50
    REGISTRY.write_text(json.dumps(registry,ensure_ascii=False,indent=1,sort_keys=True)+'\n',encoding='utf8')
    print({k:len(v) for k,v in registry.items()})


def compare(port):
    from angelion import source_name
    registry=json.loads(REGISTRY.read_text('utf8'))
    matches=defaultdict(list)
    for row in port.events:
        if row['selector']!='id':
            continue
        row['client']=port.ids.get(row['number'])
        file=registry.get(row['kind'].lower(),{}).get(str(row['client']))
        if file:
            row.update(native=file,status='Selector nativo')
        if row['file'] in port.files:
            matches[row['file']].append(row)
    port.native=[]
    for group in ('spells','weapons','talkactions'):
        for node in ET.fromstring(port.source(f'data/{group}/{group}.xml')):
            name=source_name(node)
            if not name:
                continue
            path=port.names.get(f'data/{group}/scripts/{name}'.lower())
            if not path:
                continue
            if group=='talkactions':
                kind,keys='talk',node.get('words','').lower().split(';')
            elif node.get('words'):
                kind,keys='words',[node.get('words').lower().strip()]
            else:
                kind='weapon' if group=='weapons' else 'runeId'
                keys=[str(port.ids.get(int(node.get('id','0'))))]
            for key in keys:
                row=dict(file=path,kind=kind,value=key,native=registry[kind].get(key))
                matches[path].append(row)
                port.native.append(row)
    for path,rows in matches.items():
        if path.startswith('data/talkactions/') and port.files[path]=='QA previo':
            continue
        if all(row.get('native') for row in rows):
            port.files[path]='Selector nativo'
        elif any(row.get('native') for row in rows) or port.files[path]=='RevScript':
            port.files[path]='Parcial'


if __name__=='__main__':
    capture(Path(sys.argv[1]),Path(sys.argv[2]))
