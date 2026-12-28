"""Generate only a QA overlay; never write source or active server data."""
from pathlib import Path
import argparse,hashlib,json,re
ROOT=Path(__file__).resolve().parent
ROUTE=json.loads((ROOT/'beach-route.json').read_text(encoding="utf-8"))
def one(s,before,after):
 if s.count(before)!=1: raise ValueError('baseline mismatch')
 return s.replace(before,after)
def build(base,out):
 if out.exists(): raise ValueError('choose a new output directory')
 if hashlib.sha256((base/'data/world/Angelion-ClientID.otbm').read_bytes()).hexdigest()!=ROUTE['map_sha256']:
  raise ValueError('Unexpected map')
 x,y,z=ROUTE['start']
 cfg=(base/'config.lua.dist').read_text(encoding="utf-8")
 for key,v in {'mapName':'"Angelion-ClientID"','npcSystem':'"crystal"','newPlayerChooseVoc':'false',
  'newPlayerSpawnPosX':x,'newPlayerSpawnPosY':y,'newPlayerSpawnPosZ':z,
  'newPlayerTownId':6,'newPlayerLevel':1,'newPlayerMagicLevel':0,
  'newPlayerHealth':150,'newPlayerMana':0,'newPlayerCap':400,
  'loginProtocolPort':17171,'gameProtocolPort':17172,'statusProtocolPort':17171,
  'ip':'"127.0.0.1"','bindOnlyGlobalAddress':'true',
  'mysqlHost':'"127.0.0.1"','mysqlPort':13316,'mysqlDatabase':'"angelion_beach_disposable_qa"'}.items():
  cfg,count=re.subn(r'(?m)^'+key+r'\s*=.*$',f'{key} = {v}',cfg)
  if count!=1: raise ValueError(key)
 # Upstream declares adminPort twice; the last assignment wins in Lua.
 cfg, count = re.subn(r'(?m)^adminPort\s*=.*$', 'adminPort = 0', cfg)
 if count != 2: raise ValueError('Unexpected number of adminPort entries')
 player=base/'src/player.cpp'
 native=player.read_text(encoding="utf-8")
 outcpp=one(native,
  'managerData.vocationId = 1;\n\t\t\taccountManagerCreateCharacter();',
  f'''const bool rookBeachStart =
				ConfigManager::getInteger(ConfigManager::NEW_PLAYER_TOWN_ID) == 6
				&& ConfigManager::getInteger(ConfigManager::NEW_PLAYER_LEVEL) == 1
				&& ConfigManager::getInteger(ConfigManager::NEW_PLAYER_SPAWN_POS_X) == {x}
				&& ConfigManager::getInteger(ConfigManager::NEW_PLAYER_SPAWN_POS_Y) == {y}
				&& ConfigManager::getInteger(ConfigManager::NEW_PLAYER_SPAWN_POS_Z) == {z};
			managerData.vocationId = rookBeachStart ? VOCATION_NONE : 1;
			accountManagerCreateCharacter();''')
 rel='data/scripts/creaturescripts/others/firstitems.lua'
 lua=one((base/rel).read_text(encoding="utf-8"),
  'if lastLogin > 0 then\n\t\treturn true\n\tend',
  f'''if lastLogin > 0 then
		return true
	end

	local pos = player:getPosition()
	local town = player:getTown()
	if vocationId == VOCATION.ID.NONE and town and town:getId() == 6 and player:getLevel() == 1
		and pos.x == {x} and pos.y == {y} and pos.z == {z} then
		return true
	end''')
 files={'config.beach-qa.lua.dist':cfg,'src/player.cpp':outcpp,rel:lua}
 for k,v in files.items():
  p=out/k;p.parent.mkdir(parents=True,exist_ok=True);p.write_text(v,encoding='utf-8',newline='\n')
 print('Prepared isolated QA overlay (3 files); not installed.')
if __name__=='__main__':
 a=argparse.ArgumentParser()
 a.add_argument('base',type=Path)
 a.add_argument('output',type=Path)
 p=a.parse_args()
 build(p.base,p.output)
