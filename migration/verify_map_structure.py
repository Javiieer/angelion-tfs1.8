#!/usr/bin/env python3
"""Compare all decoded node properties except explicitly mapped item-ID words."""
import argparse, collections, itertools, json, struct
from pathlib import Path
from convert_otbm_clientid import nodes, tileslots, catalog, read16, U16

FIXED = {4:2,5:2,8:5,10:2,12:1,14:1,15:1,16:4,17:1,18:4,20:4,21:4,22:2}
STRINGS={6,7,19}

def inspect_item_attrs(props, tile, input_id, dest_id, report):
    pos=2
    while pos < len(props):
        tag=props[pos];pos+=1
        if tag==0 and pos==len(props): break
        if tag in (4,5):
            number=read16(props,pos)
            if number: report['aid' if tag==4 else 'uid'][number].append((tile,input_id,dest_id))
        if tag in FIXED: pos+=FIXED[tag]
        elif tag in STRINGS: pos+=2+read16(props,pos)
        else:
            report['unknown_item_attr'][tag]+=1
            break
        if pos>len(props):
            raise ValueError(f'truncated actual attribute {tag} at {tile}')

def verify(old,new,mapping):
    counters={'aid':collections.defaultdict(list),'uid':collections.defaultdict(list),'unknown_item_attr':collections.Counter()}
    area=tile=None
    towns=[]
    tel=0
    n=0
    olditer=nodes(old); newiter=nodes(new)
    if old[:4]!=new[:4]: raise ValueError('map signature changed')
    for a,b in itertools.zip_longest(olditer,newiter):
        if a is None or b is None or a[1:3]!=b[1:3]: raise ValueError(f'node order/tree depth differs at {n}')
        _,depth,typ,props=a
        _,_,_,newprops=b
        n+=1
        if typ==4: area=struct.unpack('<HHB',props)
        if typ in (5,14): tile=(area[0]+props[0],area[1]+props[1],area[2])
        if typ==13:
            ln=read16(props,4)
            towns.append([struct.unpack_from('<I',props,0)[0],props[6:6+ln].decode('utf-8','replace'),list(struct.unpack_from('<HHB',props,6+ln))])
        slots=(0,) if typ==6 and depth>=5 else tuple(tileslots(typ,props)) if typ in (5,14) else ()
        if slots:
            expected=bytearray(props)
            for i in slots: U16.pack_into(expected,i,mapping[read16(props,i)][0])
            if expected!=newprops: raise ValueError(f'item or attributes differ at {tile}, node {n}')
            if typ==6 and len(props)>2:
                inspect_item_attrs(props,tile,read16(props),read16(newprops),counters)
        elif props!=newprops: raise ValueError(f'non-item properties differ at node {n}')
    return {'total_nodes_verified': n, 'towns':towns,
      'aids_distinct':len(counters['aid']),'aids_total':sum(map(len,counters['aid'].values())),
      'uids_distinct':len(counters['uid']),'uids_total':sum(map(len,counters['uid'].values())),
      'duplicate_uids':{k:v for k,v in counters['uid'].items() if len(v)>1},
      'unknown_item_attr':dict(counters['unknown_item_attr'])}

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--source-map',type=Path,required=True)
    p.add_argument('--converted-map',type=Path,required=True)
    p.add_argument('--source-otb',type=Path,required=True)
    p.add_argument('--report',type=Path,required=True)
    a=p.parse_args()
    r=verify(a.source_map.read_bytes(),a.converted_map.read_bytes(),catalog(a.source_otb.read_bytes(),False))
    a.report.write_text(json.dumps(r,indent=2)+'\n')
    print({k:v for k,v in r.items() if k not in ('towns','duplicate_uids')})
    print('distinct duplicate UIDs:',len(r['duplicate_uids']))

if __name__=='__main__': main()
