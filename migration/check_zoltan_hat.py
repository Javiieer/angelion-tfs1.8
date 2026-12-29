"""Zoltan classic Mage addon and original native keyword dispatcher."""
import argparse,hashlib
from pathlib import Path
from lupa.lua55 import LuaRuntime
HERE=Path(__file__).resolve().parent
p=argparse.ArgumentParser();p.add_argument('--repo',type=Path,required=True);p.add_argument('--generated',type=Path,required=True);p.add_argument('--native-keywords',type=Path,required=True);a=p.parse_args()
script=(a.generated/'data/npc/scripts/angelion/Zoltan.lua').read_text()
assert script=='-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'+(HERE/'lua/zoltan_paradox.lua').read_text()
for start,end,digest in [('function creatureSayCallback','node1 =','fcdfb45e99a8b5a2fc6d0c5f761eb6341ec55ce3e199f1300bc1b4f42fb05f24'),('local function resetParadoxTopic','npcHandler:addModule','49b2001029b16d06814fa850fd2e50cca84577e697d627de3eac7c3326cfe956')]:
 assert hashlib.sha256(script[script.index(start):script.index(end)].encode()).hexdigest()==digest
lua=LuaRuntime();lua.compile(script);n=lua.execute((HERE/'check_zoltan_hat.lua').read_text(),script,a.native_keywords.read_text());assert n==27,n
print('PASS',n,'Zoltan exact native keyword ordering, Mage addon debit/rollback/legacy, protected Paradox progression and cancellation',hashlib.sha256(script.encode()).hexdigest())
