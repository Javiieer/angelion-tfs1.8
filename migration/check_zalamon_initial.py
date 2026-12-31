"""Native NPC-dispatch source controls for unique initial Wrath consent."""
import argparse, hashlib, zipfile, re, xml.etree.ElementTree as ET
from pathlib import Path
from lupa.lua55 import LuaRuntime
HERE=Path(__file__).resolve().parent
sha=lambda b:hashlib.sha256(b).hexdigest()
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--repo',type=Path,default=HERE.parent)
    p.add_argument('--generated',type=Path,required=True)
    p.add_argument('--baseline',type=Path,required=True)
    p.add_argument('--source',type=Path,default=HERE/'lua/zalamon.lua')
    a=p.parse_args()
    rel='npc/scripts/angelion/Zalamon.lua'
    old=(a.baseline/'data'/rel).read_bytes();new=(a.generated/'data'/rel).read_bytes()
    assert sha(old)=='a53411b478d2e3613d0e4802d4bc53c59682d42da5542202259b1da37a778b16'
    assert sha(new)=='8a03bfd7332aef05275d5212ccd26f7eb8fcda7a3c6f88caa2f57e7a1b248202'
    assert new==('-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'+a.source.read_text().rstrip()+'\n').encode()
    with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
        donor=z.read('data/npc/scripts/Zalamon.lua').decode('utf8','replace')
    for needle in ('storageChildren = 8823','storageWrath = 42324','setPlayerStorageValue(cid,storageWrath,1)','willing to continue zze fight','ready to conquer zze norzz'):
        assert needle in donor and needle in new.decode()
    # Earlier Children, reward, later crate branch are identical.
    start='\t\tif (getPlayerStorageValue(cid,storageWrath) == 0) then'
    end='\t\telseif (getPlayerStorageValue(cid,storageWrath) == 1) then'
    hook='npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)'
    old_text=old.decode();new_text=new.decode()
    before=old_text[:old_text.index(start)]
    changed=new_text[:new_text.index(start)].replace('local wrathPending = {}\n','').replace(';wrathPending[cid] = nil','')
    assert before==changed
    old_end=old_text[old_text.index(end):old_text.index(hook)]
    new_end=new_text[new_text.index(end):new_text.index('local function clearWrathInitial')]
    assert old_end==new_end
    t=a.repo/'data';h=(t/'npc/lib/npc.lua').read_text()
    contains=h[h.index('function msgcontains('):h.index('local npcShopExhaust =')]
    i=h.index('\t\tfunction NpcHandler:onCreatureSay(creature, messageType, message)')
    dispatch=h[i:h.index('\n\tend\n\n\tfunction NpcHandler:onCloseChannel',i)]
    delayed=h[h.index('local func = function(cid, text, type, e, pcid)'):h.index('function doPlayerSellItem(')]
    sources={f'data/npc/lib/npcsystem/{n}.lua':(t/'npc/lib/npcsystem'/f'{n}.lua').read_text() for n in ('npcsystem','keywordhandler','npchandler','modules')}
    xml=ET.parse(a.generated/'data/npc/Zalamon.xml').getroot();assert xml.get('script')=='angelion/Zalamon.lua'
    v=LuaRuntime();v.compile(new.decode())
    result=v.execute((HERE/'check_zalamon_initial.lua').read_text(),old.decode(),new.decode(),contains,v.table_from(sources),dispatch,v.table_from({}),delayed,'',0)
    assert tuple(result)==(2,6),result
    def manifest(path):return {str(f.relative_to(path)):sha(f.read_bytes()) for f in path.rglob('*') if f.is_file()}
    b,c=manifest(a.baseline/'data'),manifest(a.generated/'data')
    assert len(b)==len(c)==1397 and b.keys()==c.keys() and [k for k in sorted(b) if b[k]!=c[k]]==[rel]
    assert (a.baseline/'report.json').read_bytes()==(a.generated/'report.json').read_bytes()
    print('PASS initial Wrath: 2 baseline faults, 6 candidate controls; earlier and later branches unchanged; no mapped coverage credit.')
if __name__=='__main__':main()
