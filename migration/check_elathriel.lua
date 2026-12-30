local script=...
local actors,focus,messages,lastActor,created,keywords
RETURNVALUE_NOERROR=0
Angelion18={environment=function()return setmetatable({}, {__index=_G})end,client=function(i)return ({[2148]=3031,[2152]=3035,[2160]=3043,[2089]=2970})[i] end}
KeywordHandler={new=function()
 local h={}
 function h:addKeyword(k,f,p)
  local node={children={},f=f,p=p};keywords[k[1]]=node
  function node:addChildKeyword(k,f,p)self.children[k[1]]={f=f,p=p}end
  return node
 end
 return h
end}
StdModule={say=function()return true end};NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
NpcHandler={new=function()
 local h={}
 function h:isFocused(id)return focus[id] end
 function h:say(msg,id)assert(id and focus[id]);messages[id][#messages[id]+1]=msg end
 function h:addModule()end
 function h:onCreatureAppear()end;function h:onCreatureDisappear()end;function h:onCreatureSay()end;function h:onThink()end
 return h
end}
function Player(id)return actors[id]end
local IDs={3031,3035,3043}
local worth={[3031]=1,[3035]=100,[3043]=10000}
local function stack(id,n)
 local s={id=id,n=n}
 function s:isContainer()return false end
 function s:getId()return self.id end
 function s:getCount()return self.n end
 function s:getWeight()return self.n*10 end
 return s
end
local proto={}
function proto:isPlayer()return self.valid end
function proto:getItemCount(i)
 if i==2970 then return #self.keys end
 local n=0;for _,s in ipairs(self.stacks)do if s.id==i then n=n+s.n end end
 return n+(self.badCount==i and 1 or 0)
end
function proto:weight()return 1800+self.filler+10*(self:getItemCount(3031)+self:getItemCount(3035)+self:getItemCount(3043))+100*#self.keys end
function proto:getFreeCapacity()return math.max(0,self.cap-self:weight())end
function proto:getCapacity()return self.cap end
function proto:getSlotItem(slot)
 if slot==3 then local p=self;return {getWeight=function()return p:weight()end,isContainer=function()return true end,getSize=function()return #p.stacks end,getItem=function(_,i)return p.stacks[i+1]end} end
end
function proto:removeItem(id,n)
 assert(n>0 and self:getItemCount(id)>=n);self.removes=self.removes+1
 if self.failRemove==self.removes and self.failBefore then return false end
 for i=#self.stacks,1,-1 do local s=self.stacks[i]
  if s.id==id then local take=math.min(n,s.n);s.n=s.n-take;n=n-take;if s.n==0 then table.remove(self.stacks,i)end;if n==0 then break end end
 end
 assert(n==0)
 return self.failRemove~=self.removes
end
function proto:addItemExact(id,n)
 assert(worth[id] and n>0);self.adds=self.adds+1
 if self.failChange==self.adds or self:weight()+10*n>self.cap then return false end
 while n>0 do local count=math.min(100,n);self.stacks[#self.stacks+1]=stack(id,count);n=n-count end
 return true
end
function proto:addItemEx(key,drop)
 assert(drop==false and key.aid==3012 and not key.owner);self.keyAdds=self.keyAdds+1
 if self.failKey or self:weight()+100>self.cap then return 12 end
 self.keys[#self.keys+1]=key;key.owner=self
 if self.corruptAid then key.aid=0 end
 return RETURNVALUE_NOERROR
end
Game={createItem=function(id,n)
 assert(id==2970 and n==1)
 if lastActor and lastActor.failCreate then return nil end
 local key={aid=0}
 function key:setActionId(v)if lastActor and lastActor.failTag then return false end;self.aid=v;return true end
 function key:getActionId()return self.aid end
 function key:remove()
  assert(self.owner,'VirtualCylinder removal forbidden')
  for i,v in ipairs(self.owner.keys)do if v==self then table.remove(self.owner.keys,i);self.owner=nil;self.removed=true;return true end end
  return false
 end
 created[#created+1]=key;return key
end}
local function reset()
 actors,focus,messages,created,keywords={},{},{},{},{};lastActor=nil;assert(load(script))()
 assert(keywords.key.p.text=="If you are that curious, do you want to buy a key for 5000 gold? Don't blame me if you get sucked in.")
 assert(keywords.key.children.no.p.reset==true and keywords.key.children.no.p.text=="Believe me, it's better for you that way.")
 assert(next(keywords.key.children.yes.p)==nil)
end
local function fixture(id,g,p,c,cap,keys,bank,order,filler)
 local stacks={}
 if order then for _,x in ipairs(order)do stacks[#stacks+1]=stack(x[1],x[2])end
 else for i,n in ipairs({g,p,c})do while n>0 do local qty=math.min(n,100);stacks[#stacks+1]=stack(IDs[i],qty);n=n-qty end end end
 local x=setmetatable({stacks=stacks,cap=cap or 999999,keys=keys or {},bank=bank or 0,filler=filler or 0,valid=true,removes=0,adds=0,keyAdds=0},{__index=proto})
 actors[id]=x;focus[id]=true;messages[id]={};return x
end
local function buy(id)
 lastActor=actors[id]
 return keywords.key.children.yes.f(id,'yes',{'yes'},keywords.key.children.yes.p)
end
local function state(p,g,pl,c,k)
 assert(p:getItemCount(3031)==g and p:getItemCount(3035)==pl and p:getItemCount(3043)==c and #p.keys==k)
end
local deny='Make room for your key and any change first.'
local n=0
reset();local p=fixture(1,0,50,0);assert(buy(1)==nil);state(p,0,0,0,1);assert(p.keys[1].aid==3012 and messages[1][1]=='Here it is.');n=n+1
reset();p=fixture(1,0,100,0);assert(buy(1)==nil);assert(buy(1)==nil);state(p,0,0,0,2);assert(p.keys[1]~=p.keys[2]);n=n+1
reset();p=fixture(1,0,49,0);buy(1);state(p,0,49,0,0);assert(messages[1][1]=='Come back when you have enough money.');n=n+1
reset();p=fixture(1,0,0,0,nil,nil,10000);buy(1);state(p,0,0,0,0);assert(p.bank==10000);n=n+1
reset();p=fixture(1,0,0,1);buy(1);state(p,0,50,0,1);n=n+1
reset();p=fixture(1,5000,0,0);buy(1);state(p,0,0,0,1);n=n+1
reset();p=fixture(1,100,49,1);buy(1);state(p,0,0,1,1);n=n+1
reset();p=fixture(1,90,50,0);buy(1);state(p,90,0,0,1);n=n+1
-- Exact stable stack-worth tie behavior. 50 platinum singletons and 100
-- gold have identical individual worth; the original traversal order decides.
reset();local order={{3031,100}};for i=1,50 do order[#order+1]={3035,1}end
p=fixture(1,0,0,0,nil,nil,nil,order);buy(1);state(p,0,1,0,1);n=n+1
reset();order={};for i=1,50 do order[#order+1]={3035,1}end;order[#order+1]={3031,100}
p=fixture(1,0,0,0,nil,nil,nil,order);buy(1);state(p,100,0,0,1);n=n+1
reset();p=fixture(1,0,0,1,227000,nil,nil,nil,225180);assert(p:getFreeCapacity()==10);buy(1);state(p,0,0,1,0);assert(p.removes==0 and #created==0 and messages[1][1]==deny);n=n+1
reset();p=fixture(1,0,50,0,2300);assert(p:getFreeCapacity()==0);buy(1);state(p,0,0,0,1);n=n+1
reset();p=fixture(1,0,50,0,1800);buy(1);state(p,0,50,0,0);assert(p.removes==0 and #created==0);n=n+1
reset();p=fixture(1,0,0,1);p.failChange=1;buy(1);state(p,0,0,1,0);assert(messages[1][1]==deny and not created[1].removed);n=n+1
reset();p=fixture(1,0,0,1);p.failKey=true;buy(1);state(p,0,0,1,0);assert(messages[1][1]==deny and not created[1].removed);n=n+1
reset();local old={aid=9999};p=fixture(1,0,50,0,nil,{old});buy(1);state(p,0,0,0,2);assert(p.keys[1]==old and old.aid==9999 and p.keys[2].aid==3012);n=n+1
reset();old={aid=3012};p=fixture(1,0,50,0,nil,{old});p.corruptAid=true;buy(1);state(p,0,50,0,1);assert(p.keys[1]==old and created[1].removed);n=n+1
reset();p=fixture(1,100,49,0);p.failRemove=2;p.failBefore=true;buy(1);state(p,100,49,0,0);n=n+1
reset();p=fixture(1,100,49,0);p.failRemove=2;buy(1);state(p,100,49,0,0);n=n+1
reset();p=fixture(1,0,50,0);p.failRemove=1;buy(1);state(p,0,50,0,0);n=n+1
reset();p=fixture(1,0,50,0);p.failTag=true;buy(1);state(p,0,50,0,0);assert(p.removes==0);n=n+1
reset();p=fixture(1,0,50,0);p.failCreate=true;buy(1);state(p,0,50,0,0);assert(p.removes==0);n=n+1
reset();p=fixture(1,0,50,0);p.badCount=3035;buy(1);assert(p.removes==0 and messages[1][1]==deny);p.badCount=nil;state(p,0,50,0,0);n=n+1
reset();p=fixture(1,0,50,0);focus[1]=false;assert(buy(1)==false);state(p,0,50,0,0);n=n+1
reset();p=fixture(1,0,50,0);p.valid=false;assert(buy(1)==false);state(p,0,50,0,0);n=n+1
reset();p=fixture(1,0,50,0);local q=fixture(2,0,50,0);buy(1);state(p,0,0,0,1);state(q,0,50,0,0);n=n+1
return n
