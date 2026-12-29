"""Donor exact independent hunt families, cap and active Grizzly alias arbitration."""
import argparse,re,zipfile,hashlib
from pathlib import Path
from lupa.lua55 import LuaRuntime
HERE=Path(__file__).resolve().parent
def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--repo',type=Path,required=True);p.add_argument('--generated',type=Path,required=True);a=p.parse_args()
 donor=a.repo/'artifacts/datapack-original.zip'
 with zipfile.ZipFile(donor) as z:
  constants=z.read('data/lib/000-constant.lua').decode('utf-8-sig');records=re.findall(r"\['([^']+)'\]\s*=\s*\{storage\s*=\s*(\d+),\s*amount\s*=\s*(\d+)\}",constants.split('tasks = {',1)[1])
  selected={n:(int(k),int(cap)) for n,k,cap in records if int(k) in (14003,14004)}
  assert selected=={'necromancer':(14003,4000),'priestess':(14003,4000),'minotaur':(14004,5000),'minotaur archer':(14004,5000),'minotaur guard':(14004,5000),'minotaur mage':(14004,5000)}
  assert len([(n,k,c) for n,k,c in records if int(k)==14005])==6
  quests=z.read('data/XML/quests.xml').decode('utf-8-sig',errors='replace')
  assert '<mission name="Turmoil of War" storageid="14004" startvalue="0" endvalue="5000">' in quests
  assert '<mission name="Lugri: Necromancers and Priestesses" storageid="14003" startvalue="0" endvalue="4000">' in quests
  table=z.read('data/creaturescripts/scripts/killinginthenameof.lua').decode('utf-8-sig')
  assert '["minotaur"] = {questStarted = 1536, questStorage = 65026' in table and '["necromancer"] = {questStarted = 1537, questStorage = 65027' in table
 base=(a.repo/'migration/lua/hunting.lua').read_text();candidate=(HERE/'lua/hunting.lua').read_text()
 # Repo may have candidate installed for generation: derive exact historical base by removing only this adapter.
 start=candidate.index('-- Original donor data/lib/000-constant.lua');end=candidate.index("local kills = CreatureEvent",start)
 prior=candidate[:start]+candidate[end:];start=prior.index('    local family = independent[');end=prior.index('    if not task or',start);prior=prior[:start]+prior[end:]
 assert hashlib.sha256(prior.encode()).hexdigest()=='0aae4b4f894e3f68c94ad660d08fbff2aa121d3e43f188f550cce8b55bc5ab66'
 assert base in (prior,candidate)
 actual=(a.generated/'data/scripts/angelion/hunting.lua').read_text()
 assert actual.split('\n',1)[1]==candidate
 tasks=(a.generated/'data/angelion/tasks.lua').read_text()
 lua=LuaRuntime();lua.compile(candidate);n=lua.execute((HERE/'check_independent_hunt.lua').read_text(),prior,candidate,tasks)
 assert n==67,n
 print('PASS',n,'donor family, inactive/caps, nonmatching, summon/player, shared active Grizzly legacy behavior, Raymond and independent+unrelated Grizzly controls')
if __name__=='__main__':main()
