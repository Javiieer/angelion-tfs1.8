local STAGE,LOG=908774037,1406724280
RETURNVALUE_NOERROR=0;RETURNVALUE_NOTPOSSIBLE=1
CONST_PROP_BLOCKSOLID=1;TILESTATE_FLOORCHANGE=2;TILESTATE_TELEPORT=3;TILESTATE_MAGICFIELD=4
CONST_ME_MAGIC_GREEN=5;MESSAGE_EVENT_ADVANCE=6
TILESTATE_TRASHHOLDER=7;TILESTATE_MAILBOX=8;TILESTATE_DEPOT=9;TILESTATE_BED=10
local checks=0
local function check(v,why) assert(v,why);checks=checks+1 end
local function same(a,b)return a and b and a.x==b.x and a.y==b.y and a.z==b.z end
local blockedSight=false
function Position(x,y,z)
 return {x=x,y=y,z=z,isSightClear=function()return not blockedSight end,sendMagicEffect=function()end}
end
local tiles={}
local function key(p)return p.x..":"..p.y..":"..p.z end
local function tile(p)
 local t={p=p,items={},solid=false,house=false,flags={},query=0,add=0}
 function t:getGround()return not self.noGround and {} or nil end
 function t:getPosition()return self.p end
 function t:getHouse()return self.house and {} or nil end
 function t:hasProperty()return self.solid end
 function t:hasFlag(k)return self.flags[k] or false end
 function t:getItems()return self.items end
 function t:queryAdd()return self.query end
 function t:addItemEx(i)
  if self.add~=0 then return self.add end
  i.parent=self;self.items[#self.items+1]=i;return 0
 end
 tiles[key(p)]=t;return t
end
function Tile(p)return tiles[key(p)] end
local created=0;local failTag=false;local failCreate=false
local function item(id,aid,t,inst)
 local i={id=id,aid=aid,attrs={},parent=t,inst=inst or 0,removed=false,failRemove=false}
 function i:isItem()return true end
 function i:getId()return self.id end
 function i:getActionId()return self.aid end
 function i:getInstanceId()return self.inst end
 function i:getParent()return self.parent end
 function i:getPosition()return self.parent and self.parent:getPosition() or Position(65535,0,0) end
 function i:setActionId(v)self.aid=v;return not failTag end
 function i:setCustomAttribute(k,v)self.attrs[k]=v;return not failTag end
 function i:getCustomAttribute(k)return self.attrs[k] end
 function i:remove()
  if self.failRemove then return false end
  if self.parent then for n,v in ipairs(self.parent.items)do if v==self then table.remove(self.parent.items,n);break end end end
  self.parent=nil;self.removed=true;return true
 end
 if t then t.items[#t.items+1]=i end
 return i
end
Game={createItem=function(id,count)
 assert(id==7752 and count==1)
 if failCreate then return nil end
 created=created+1;return item(id,0)
end}
local acts,events={},{}
function Action()
 local a={}
 function a:aid(n)self.a=n end
 function a:register()acts[self.a]=self;return true end
 return a
end
function Event()
 local e={}
 function e:register(idx)assert(idx==-100);events[#events+1]=self;return true end
 return e
end
local function player(guid,stage,log,p)
 local a={guid=guid,storage={[STAGE]=stage,[LOG]=log},p=p,inst=0,msg={},tutorial=0,exp=0}
 function a:getGuid()return self.guid end
 function a:getStorageValue(k)return self.storage[k] or -1 end
 function a:setStorageValue(k,v)self.storage[k]=v;return true end
 function a:getPosition()return self.p end
 function a:getInstanceId()return self.inst end
 function a:sendCancelMessage(s)self.msg[#self.msg+1]=s end
 function a:sendTutorial(n)assert(n==24);self.tutorial=self.tutorial+1 end
 function a:sendTextMessage(_,s)self.msg[#self.msg+1]=s end
 return a
end
local a=Position(32067,32281,7);local b=Position(32073,32276,7);local c=Position(32062,32271,7)
local at=Position(32066,32280,7);local next=Position(32065,32280,7);local nearcart=Position(32063,32272,7)
local ta=tile(a);local tb=tile(b);local tc=tile(c);local t1=tile(at);local t2=tile(next);local t3=tile(nearcart)
local tree=item(7753,62437,ta);local tree2=item(7753,62437,tb);local cart=item(7751,62439,tc)
ta.solid=true;tb.solid=true;tc.solid=true
local original=os.time;local now=100;os.time=function()return now end
local function load()acts={};events={};assert(loadfile(arg[1]))();check(acts[62437] and acts[62438] and #events==2,"two AID actions only plus guards")end
load()
local function treeuse(p,i,from)return acts[62437].onUse(p,i,from or i:getPosition())end
local function cartuse(p,i,ct,from,to)return acts[62438].onUse(p,i,from or i:getPosition(),ct or cart,to or c)end
local function move(p,i,from,to,fc,dc,count)return events[1].onMoveItem(p,i,count or 1,from,to,fc,dc)end
local function realMove(i,dst)
 local src=i.parent
 for n,v in ipairs(src.items)do if v==i then table.remove(src.items,n);break end end
 i.parent=dst;dst.items[#dst.items+1]=i
end
local function none(p,n) return p.storage[STAGE]==n and p.storage[LOG]==n and p.exp==0 end
local p=player(10,5,5,at);local q=player(20,6,6,at)
check(treeuse(p,tree) and created==0,"before stage6")
p.storage[STAGE]=6;check(treeuse(p,tree) and created==0,"log mismatch")
p.storage[LOG]=6
check(not treeuse(p,item(7753,62437,t1)),"wrong exact tree position")
check(not treeuse(p,item(7754,62437,ta)),"wrong tree id")
check(not treeuse(p,item(7753,62436,ta)),"wrong tree AID")
check(not treeuse(p,tree,b),"wrong source")
p.inst=5;check(treeuse(p,tree) and created==0,"instance denial");p.inst=0
p.p=nearcart;check(treeuse(p,tree) and created==0,"range denial");p.p=at
blockedSight=true;check(treeuse(p,tree) and created==0,"LOS denial");blockedSight=false
t1.house=true;check(treeuse(p,tree) and created==0,"house denial");t1.house=false
t1.flags[TILESTATE_FLOORCHANGE]=true;check(treeuse(p,tree) and created==0,"floor denial");t1.flags[TILESTATE_FLOORCHANGE]=false
-- remove deliberately injected wrong-selector fixtures from tile before branch checks.
t1.items={};failCreate=true;check(treeuse(p,tree) and #t1.items==0,"creation failure");failCreate=false
failTag=true;check(treeuse(p,tree) and #t1.items==0,"tag failure");failTag=false
t1.query=1;check(treeuse(p,tree) and #t1.items==0,"tile query denial");t1.query=0
t1.add=1;check(treeuse(p,tree) and #t1.items==0,"tile add denial");t1.add=0
check(treeuse(p,tree) and #t1.items==1 and p.tutorial==1 and none(p,6),"physical branch only")
local br=t1.items[1]
check(br.id==7752 and br.aid==62438 and br.attrs["angelion.zirella.owner"]==10,"exact ownership")
check(treeuse(p,tree) and #t1.items==1,"5s denial");now=now+6
check(treeuse(p,tree) and #t1.items==1,"already branch denial")
check(move(q,br,at,next,t1,t2)==1,"non-owner cannot drag")
check(move(p,br,at,Position(65535,3,0),t1,{})==1,"inventory denied")
check(move(p,br,at,next,t1,{getPosition=function()return next end})==1,"container denied")
check(move(p,br,at,next,t1,t2,2)==1,"count denied")
check(move(p,br,at,nearcart,t1,t3)==1,"long throw denied")
t2.house=true;check(move(p,br,at,next,t1,t2)==1,"house target denied");t2.house=false
t2.flags[TILESTATE_TRASHHOLDER]=true;check(move(p,br,at,next,t1,t2)==1,"trash destination denied");t2.flags[TILESTATE_TRASHHOLDER]=false
check(move(p,item(7752,0,t1),at,next,t1,t2)==nil,"unrelated branch unaltered")
check(events[2].onTradeRequest(p,q,br)==false,"trade denied")
check(events[2].onTradeRequest(p,q,item(7752,0))==nil,"other trade unchanged")
check(move(p,br,at,next,t1,t2)==nil,"ordinary adjacent drag allowed")
realMove(br,t2);p.p=next
check(cartuse(p,br) and not br.removed and none(p,6),"far cart denied")
load();now=now+6;p.p=at
check(treeuse(p,tree) and not br.removed and #t2.items==1,"relog/reload branch recovery no duplicate")
-- Fixture only for exact deposit branch unit proof. Native ordinary movement is separate.
realMove(br,t3);p.p=nearcart;q.p=nearcart
check(cartuse(q,br) and not br.removed and none(q,6),"non-owner deposit denied")
check(not cartuse(p,br,item(7751,62439,t1)),"wrong cart location")
check(not cartuse(p,br,item(7752,62439,tc)),"wrong cart id")
check(not cartuse(p,br,nil,nil,next),"wrong target position")
br.failRemove=true;check(cartuse(p,br) and none(p,6),"remove fails no state");br.failRemove=false
check(cartuse(p,br) and br.removed and none(p,7),"actual branch removal and exact stage7 without XP")
check(cartuse(p,br,nil,nearcart,c) and none(p,7),"repeat cannot progress")
p.p=at;check(treeuse(p,tree) and none(p,7),"stage7 cannot create another")
-- Second tree and independent actor.
q.p=Position(32072,32276,7);local t4=tile(q.p)
check(treeuse(q,tree2) and #t4.items==1 and none(q,6),"second tree independent actor")
os.time=original
print("PASS "..checks.." source-only firewood cases")
