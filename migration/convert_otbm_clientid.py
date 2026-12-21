#!/usr/bin/env python3
"""Legacy server ID → client ID for OTBM v2. Never rewrites AID/UID."""
import argparse, collections, hashlib, json, os, re, struct, sys
from pathlib import Path

TOKEN = re.compile(rb'\xfe(.{1})((?:\xfd.|[^\xfd\xfe\xff])*)|\xff', re.DOTALL)
ESC = re.compile(rb'\xfd(.)', re.DOTALL)
META = re.compile(rb'[\xfd\xfe\xff]')
U16 = struct.Struct('<H')
U32 = struct.Struct('<I')
VALID_SIG = (b'\0'*4, b'OTBM', b'OTBI')

def unesc(x): return ESC.sub(rb'\1', x) if b'\xfd' in x else x
def esc(x): return META.sub(lambda m: bytes((253,))+m[0],x)
def read16(x,k=0): return U16.unpack_from(x,k)[0]
def nodes(buf):
    if buf[:4] not in VALID_SIG: raise ValueError('unsupported signature')
    cursor = 4; depth = 0; found_root = False
    for m in TOKEN.finditer(buf,4):
        if m.start()!=cursor: raise ValueError(f'invalid token at {cursor}')
        cursor=m.end()
        typ=m[1]
        if typ is not None:
            if depth == 0:
                if found_root: raise ValueError('multiple roots')
                found_root=True
            depth+=1
            yield m,depth,typ[0],unesc(m[2])
        else:
            if depth==0: raise ValueError(f'unbalanced end at {m.start()}')
            depth-=1
    if not found_root or depth!=0 or cursor!=len(buf): raise ValueError('incomplete tree')

def catalog(buf, by_client):
    out = {}
    for m,d,t,p in nodes(buf):
        if d!=2: continue
        off=4; legacy=None; client=None
        while off<len(p):
            tag=p[off]; n=read16(p,off+1); off+=3
            if off+n>len(p): raise ValueError(f'truncated OTB attribute {tag}')
            if tag in (16,17):
                if n!=2: raise ValueError(f'invalid OTB ID attribute size {n}')
                if tag==16: legacy=read16(p,off)
                else: client=read16(p,off)
            off+=n
        if client in (None,0) or (legacy in (None,0) and not by_client): continue
        key=client if by_client else legacy
        if key in out and out[key][0]!=client and not by_client:
            raise ValueError(f'ambiguous legacy ID {key}')
        out[key]=(client,t,U32.unpack_from(p)[0])
    return out

def tileslots(typ,props):
    n=2 if typ==5 else 6
    if len(props)<n: raise ValueError('truncated tile position/house ID')
    while n<len(props):
        tag=props[n]; n+=1
        if tag==3:
            if n+4>len(props): raise ValueError('truncated tile flags')
            n+=4
        elif tag==9:
            if n+2>len(props): raise ValueError('truncated inline item ID')
            yield n
            n+=2
        else: raise ValueError(f'unhandled legacy tile attr {tag}')

def walk(buf,source,target,strict=False):
    digest=hashlib.sha256(); changed=bytearray(); last=0
    counts=collections.Counter(); ids=collections.Counter(); bypair=collections.Counter()
    missing=collections.Counter(); groups=collections.Counter(); flags=collections.Counter(); example={}; alias={}
    area=None; tile=None
    for m,d,t,p in nodes(buf):
        counts[str(t)]+=1
        if t==4:
            area=struct.unpack('<HHB',p)
        if t in (5,14):
            if area is None or d!=4: raise ValueError('tile outside area')
            tile=(area[0]+p[0],area[1]+p[1],area[2])
        if t==6 and d>=5:
            slots=(0,)
        elif t in (5,14):
            if len(p)==(2 if t==5 else 6): continue
            slots=tuple(tileslots(t,p))
        else: continue
        if not slots: continue
        dest=bytearray(p); normalized=bytearray(p); diff=False
        for k in slots:
            legacy=read16(p,k)
            ids[legacy]+=1
            normalized[k:k+2]=b'\0\0'
            entry=source.get(legacy)
            if entry is None or entry[0] not in target:
                key=f'{legacy}->{entry[0] if entry else "?"}'
                missing[key]+=1
                if key not in example: example[key]=tile
                continue
            client,group,oldflags=entry
            _,newgroup,newflags=target[client]
            bypair[(legacy, client)]+=1
            alias.setdefault(client,set()).add(legacy)
            if group!=newgroup:
                groups[(legacy,client,group,newgroup)]+=1
            mask=0x3ff  # Only low gameplay flags; see both OTB catalogs.
            if (oldflags^newflags)&mask:
                flags[(legacy,client,hex((oldflags^newflags)&mask))]+=1
            if legacy!=client:
                U16.pack_into(dest,k,client);diff=True
        if strict and diff:
            changed.extend(buf[last:m.start(2)])
            changed.extend(esc(dest));last=m.end(2)
        digest.update(buf[m.start():m.start(2)])
        digest.update(esc(normalized))
        counts['item-nodes' if t==6 else 'inline-item-tiles']+=1
    if strict: changed.extend(buf[last:])
    report={'node_counts':dict(counts),'unique_input_ids':len(ids),'item_references':sum(ids.values()),
        'converted_references':sum(n for (a,b),n in bypair.items() if a!=b),
        'identity_references':sum(n for (a,b),n in bypair.items() if a==b),
        'unmapped':[{ 'legacy_to_client':k,'count':v,'first_tile':example[k]} for k,v in missing.most_common()],
        'groups_changed':[[*k,v] for k,v in groups.most_common()],
        'low_flags_changed':[[*k,v] for k,v in flags.most_common()],
        'many_to_one':{str(k):sorted(v) for k,v in alias.items() if len(v)>1},
        'proof_item_non_id_fields':digest.hexdigest(),
        'input_id_counts':{str(k):v for k,v in sorted(ids.items())},
        'pairs':[[a,b,n] for (a,b),n in sorted(bypair.items())]}
    return report,changed

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--map',type=Path,required=True)
    parser.add_argument('--source-otb',type=Path,required=True)
    parser.add_argument('--target-otb',type=Path,required=True)
    parser.add_argument('--report',type=Path,required=True)
    parser.add_argument('--output',type=Path)
    args=parser.parse_args()
    if args.output and args.output.resolve()==args.map.resolve():
        parser.error('output cannot overwrite input')
    m=args.map.read_bytes(); src=args.source_otb.read_bytes(); dst=args.target_otb.read_bytes()
    s=catalog(src,False);t=catalog(dst,True)
    report,result=walk(m,s,t,bool(args.output))
    report['sha256_input']={k:hashlib.sha256(v).hexdigest() for k,v in [('map',m),('source_otb',src),('target_otb',dst)]}
    if args.output and not report['unmapped']:
        identity={k:(k,tv[1],tv[2]) for k,tv in t.items()}
        after,_=walk(result,identity,t)
        if (report['node_counts']!=after['node_counts'] or after['unmapped'] or
            report['proof_item_non_id_fields']!=after['proof_item_non_id_fields']):
            raise ValueError('round-trip check failed: item structure/attributes or destination catalog mismatch')
        expected=collections.Counter()
        for _,cid,n in report['pairs']: expected[str(cid)]+=n
        if dict(expected)!=after['input_id_counts']: raise ValueError('destination ID counts differ')
        report['sha256_output']=hashlib.sha256(result).hexdigest()
        report['output_node_structure_verified']=True
        tmp=args.output.with_name(args.output.name+'.tmp')
        with tmp.open('xb') as f: f.write(result)
        os.replace(tmp,args.output)
    args.report.write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
    print({k:report[k] for k in ['unique_input_ids','item_references','converted_references','identity_references']})
    print('unmapped IDs:',len(report['unmapped']),'group conflicts:',len(report['groups_changed']),'low flag differences:',len(report['low_flags_changed']))
    return int(bool(report['unmapped']))
if __name__=='__main__': sys.exit(main())
