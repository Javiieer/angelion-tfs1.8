"""Regression checks for mapped generic AID2000 roots shadowed by broad native UID ranges."""
import argparse
import ast
import collections
import csv
import hashlib
import json
import re
from pathlib import Path
from lupa.lua55 import LuaRuntime

HERE = Path(__file__).resolve().parent
SYSTEMS = (
    ('quest_reward_common', 'questReward', ((5000, 9000), (10000, 12000)), 'chest.lua', 'ChestUnique',
     {5141, 5142, 5529, 6732, 6733, 7770, 7771, 8118, 8886, 8887, 11995},
     {7163, 7442, 7644, 7777, 8441, 11190, 11191, 11192, 11193, 11194}),
    ('teleport_item', 'teleportItem', ((15001, 20000),), 'teleport_item.lua', 'TeleportItemUnique',
     {15513, 15713, 15912, 15913, 15914, 16091, 16451, 16452, 18720, 18721, 19182},
     {16331, 16440, 17132}),
)

def load_source(path):
    tree = ast.parse(path.read_text('utf8'))
    names = {'native_uid_table_keys', 'mapped_aid2000_root_uids', 'lua_table'}
    funcs = [n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name in names]
    assert {n.name for n in funcs} == names
    ns = {'collections': collections, 'json': json}
    exec(compile(ast.Module(body=funcs, type_ignores=[]), str(path), 'exec'), ns)
    return ns

def in_ranges(n, ranges):
    return any(lo <= n <= hi for lo, hi in ranges)

def generate_native(source, fn, skip, lua_table, ranges):
    line = fn+':uid(uniqueRange)'
    assert source.count(line) == len(ranges)
    return ('local angelionUID = '+lua_table({n: True for n in sorted(skip)})+'\n'+
            source.replace(line, 'if not angelionUID[uniqueRange] then '+line+' end')).rstrip()+'\n'

def mock_registry(lua, code, bind, anchors, table_name):
    lua.execute('''
      uidHandlers={};aidHandlers={};ChestUnique={};TeleportItemUnique={};rewardCalls=0
      function Action()
        local e={ids={},aids={}}
        function e:uid(k) self.ids[#self.ids+1]=k end
        function e:aid(k) self.aids[#self.aids+1]=k end
        function e:register()
          for _,k in ipairs(self.ids) do assert(not uidHandlers[k]);uidHandlers[k]=self end
          for _,k in ipairs(self.aids) do assert(not aidHandlers[k]);aidHandlers[k]=self end
          return true
        end
        return e
      end
      function fakeItem(uid,aid,cid)
        return {uid=uid,getUniqueId=function(self)return self.uid end,
            getActionId=function()return aid end,getId=function()return cid end}
      end
      function call(uid,aid,cid,x,y,z)
        local e=uidHandlers[uid] or aidHandlers[aid]
        assert(e);local before=rewardCalls
        local result=e.onUse({isPlayer=function()return true end},fakeItem(uid,aid,cid),{x=x,y=y,z=z})
        return result,rewardCalls-before
      end
    ''')
    lua.execute(code)
    lua.execute('local bind=assert(load(...))(); bind("Use","aid",2000,'+anchors+
                ',function() rewardCalls=rewardCalls+1;return true end)', bind)
    return {int(k) for k in lua.globals().uidHandlers.keys()}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--repo',type=Path,required=True)
    p.add_argument('--generated',type=Path,required=True)
    p.add_argument('--source',type=Path,default=HERE/'angelion.py')
    p.add_argument('--raw-map-scan',type=Path)
    a=p.parse_args()
    ns=load_source(a.source);lua_table=ns['lua_table'];mapped_roots=ns['mapped_aid2000_root_uids'];stock_keys=ns['native_uid_table_keys']
    index=json.loads((a.repo/'docs/angelion-map.json').read_text('utf8'))
    report=json.loads((a.generated/'report.json').read_text('utf8'))
    active={(r['kind'],r['selector'],r['number']) for r in report['events'] if r['status']=='RevScript'}
    assert len(active)==493 and ('Use','aid',2000) in active
    rows=[r for r in report['events'] if (r['kind'],r['selector'],r['number'])==('Use','aid',2000)]
    assert len(rows)==1 and rows[0]['anchors']==index['aid']['2000'] and len(rows[0]['anchors'])==169
    mapped=mapped_roots(index,active);explicit={n for kind,selector,n in active if kind=='Use' and selector=='uid'}
    assert not mapped_roots(index,active-{('Use','aid',2000)})
    # Identical CID and tile shared by multiple UIDs is not sufficiently
    # specific to invent ownership. Duplicate UID anchors are also excluded.
    synthetic={'aid':{'2000':[[[1,2,3],4],[[2,2,3],4]]},'uid':{'6733':[[[1,2,3],4]],'5141':[[[1,2,3],4]],'5142':[[[2,2,3],4],[[3,2,3],4]]}}
    assert not mapped_roots(synthetic,active)
    assert not mapped_roots({'aid':{'2000':[[[1,2,3],4],[[1,2,3],4]]},'uid':{'6733':[[[1,2,3],4]]}},active)
    bind=(a.generated/'data/angelion/bind.lua').read_text('utf8')
    assert 'local actual = selector == \'uid\' and item:getUniqueId() or item:getActionId()' in bind
    verified=set();count=0
    for filename,fn,ranges,table_file,table_name,expected_new,expected_explicit in SYSTEMS:
        lua=LuaRuntime(unpack_returned_tuples=True)
        stock=(a.repo/'data/startup/tables'/table_file).read_text('utf8')
        configured=stock_keys(lua,stock,table_name)
        assert configured==set(),('This fixed migration baseline has no active stock rows; review any change explicitly',table_name,configured)
        # Configured native rows must survive broad reservation unless already owned by an explicit migrated UID.
        synthetic_native=stock_keys(lua,table_name+' = {[6733] = {}, [15513] = {}, [11190] = {}}',table_name)
        assert synthetic_native=={6733,15513,11190}
        mapped_range={n for n in mapped if in_ranges(n,ranges)}
        assert mapped_range & explicit==expected_explicit
        assert mapped_range-explicit==expected_new
        verified |= mapped_range
        old_skip={n for n in explicit if in_ranges(n,ranges)}
        new_skip={n for n in explicit|(mapped-configured) if in_ranges(n,ranges)}
        assert new_skip-old_skip==expected_new
        source=(a.repo/'data/scripts/actions/systems'/(filename+'.lua')).read_text('utf8')
        generated=(a.generated/'data/scripts/actions/systems'/(filename+'.lua')).read_text('utf8')
        assert generated==generate_native(source,fn,new_skip,lua_table,ranges)
        old=generate_native(source,fn,old_skip,lua_table,ranges)
        old_registry=mock_registry(lua,old,bind,lua_table(rows[0]['anchors']),table_name)
        full={n for lo,hi in ranges for n in range(lo,hi+1)}
        assert old_registry==full-old_skip
        for n in sorted(expected_new):
            pos,cid=index['uid'][str(n)][0]
            assert lua.globals().call(n,2000,cid,*pos)==(True,0) # native silent no-op baseline
        new_registry=mock_registry(lua,generated,bind,lua_table(rows[0]['anchors']),table_name)
        assert new_registry==full-new_skip and old_registry-new_registry==expected_new
        for n in sorted(expected_new):
            pos,cid=index['uid'][str(n)][0]
            assert lua.globals().call(n,2000,cid,*pos)==(True,1)
            assert lua.globals().call(n,2000,cid,pos[0]+1,pos[1]+1,pos[2])==(False,0)
            assert lua.globals().call(n,2000,cid+100,*pos)==(False,0)
        # Existing native-table entry (synthetic only) is deliberately retained.
        synthetic_skip={n for n in explicit|(mapped-synthetic_native) if in_ranges(n,ranges)}
        synthetic_code=generate_native(source,fn,synthetic_skip,lua_table,ranges)
        keep=mock_registry(lua,synthetic_code,bind,lua_table(rows[0]['anchors']),table_name)
        assert keep==full-synthetic_skip
        assert (expected_new & synthetic_native)<=keep and not ((expected_explicit & synthetic_native)&keep)
        # Outside the broad range, the high known AID2000 coffer remains available.
        pos,cid=index['uid']['61061'][0]
        assert lua.globals().call(61061,2000,cid,*pos)==(True,1)
        count+=len(expected_new)*4+len(full)*2
        print('PASS',filename,'new',sorted(expected_new),'existing',sorted(expected_explicit),'all-range membership',len(full),'configured synthetic preserved')
    assert len(verified)==35
    if a.raw_map_scan:
        roots=collections.defaultdict(list)
        for row in csv.DictReader(a.raw_map_scan.open()):
            if row['depth']=='5':
                roots[tuple(int(row[k]) for k in 'xyz')].append(bytes.fromhex(row['payload_hex']))
        for uid in verified:
            pos,cid=index['uid'][str(uid)][0]
            exact=cid.to_bytes(2,'little')+b'\x04\xd0\x07\x05'+uid.to_bytes(2,'little')
            assert sum(node.startswith(exact) for node in roots[tuple(pos)])==1
        print('PASS raw map 35 same depth5 root nodes',hashlib.sha256(a.raw_map_scan.read_bytes()).hexdigest())
    print('PASS',len(verified),'exact overlaps; 22 added exclusions, 13 explicit preserved;',count,'deterministic membership and dispatch checks; native actual test separate.')
if __name__=='__main__':
    main()
