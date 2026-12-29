"""Native bridge userdata callback owner normalization and offer isolation."""
import argparse,hashlib
from pathlib import Path
from lupa.lua55 import LuaRuntime
HERE=Path(__file__).resolve().parent
class PlayerMock:
 def __init__(self,runtime_id,player=True):self.runtime_id=runtime_id;self.player=player
 def getId(self):return self.runtime_id
 def getGuid(self):return 92
 def isPlayer(self):return self.player
def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--generated',type=Path,required=True);a=p.parse_args()
 source=(HERE/'lua/bridge.lua').read_text();rendered=(a.generated/'data/angelion/bridge.lua').read_text();assert rendered.split('\n',1)[1]==source
 body=source[source.index('local function openOffers('):source.index('\nlocal api = {')]
 rt=LuaRuntime();rt.compile(source);rt.globals().owner=PlayerMock(268435548);rt.globals().other=PlayerMock(268435549);rt.globals().nonplayer=PlayerMock(268435548,False);rt.globals().badUserdata=object()
 rt.globals().openOffers=rt.execute(body+'\nreturn openOffers')
 n=rt.execute((HERE/'check_shop_owner.lua').read_text());assert n==26,n
 print('PASS',n,'native userdata/numeric owner, runtime ID not GUID, focus, amount, independent offers/subtypes and both buy/sell',hashlib.sha256(source.encode()).hexdigest())
if __name__=='__main__':main()
