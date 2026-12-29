local script=...
local cb,pre,greet,release,actors,focus,messages,inrange,shop,handler
CALLBACK_CREATURE_SAY=4;CALLBACK_MESSAGE_DEFAULT=1;CALLBACK_GREET=2;CALLBACK_ONRELEASEFOCUS=3
local map={[2160]=3043,[2152]=3035,[2148]=3031,[2655]=3566,[2663]=3574,[2652]=3563}
Angelion18={environment=function()return setmetatable({}, {__index=_G})end,client=function(i)return map[i] or i end}
KeywordHandler={new=function()return{reset=function(_,id)shop[id]=nil end}end};NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
NpcHandler={new=function()
 local n={talkStart={}};handler=n
 function n:isInRange(id)return inrange[id] end
 function n:isFocused(id)return focus[id] end
 function n:setCallback(k,f)if k==CALLBACK_MESSAGE_DEFAULT then cb=f elseif k==CALLBACK_CREATURE_SAY then pre=f elseif k==CALLBACK_GREET then greet=f elseif k==CALLBACK_ONRELEASEFOCUS then release=f end end
 function n:say(msg,id)assert(type(msg)=='string' and focus[id]);messages[id][#messages[id]+1]=msg end
 function n:addModule()end
 function n:onCreatureAppear()end;function n:onCreatureDisappear()end;function n:onCreatureSay()end;function n:onThink()end
 return n
end}
function Player(id)return actors[id] end
local proto={}
function proto:isPlayer()return true end
function proto:getSex()return self.sex end
function proto:isPremium()return self.premium end
function proto:getStorageValue(k)return self.flags[k] or -1 end
function proto:setStorageValue(k,v)
 assert((k==22009 or k==22010) and v==1 and self:hasOutfit(self.sex==1 and 132 or 140,k==22009 and 1 or 2));self.flags[k]=v
end
function proto:hasOutfit(look,ad)return ((self.outfit[look] or 0)&ad)==ad end
function proto:canWearOutfit(look,ad)return self.base and ad==0 and look==(self.sex==1 and 132 or 140)end
function proto:getItemCount(i)return self.items[i] or 0 end
function proto:removeItem(i,n)
 self.charges=self.charges+1
 assert(self.items[i]>=n and n>0)
 if self.fail==i then if self.partial then self.items[i]=self.items[i]-1 end;return false end
 if self.lie==i then return true end
 self.items[i]=self.items[i]-n;return true
end
function proto:addOutfitAddon(look,ad)assert((ad==1 or ad==2) and look==(self.sex==1 and 132 or 140));if self.grantOK then self.outfit[look]=(self.outfit[look] or 0)|ad end;return self.grantOK end
function proto:addItemExact(i,n)assert(n>0);self.items[i]=(self.items[i] or 0)+n;self.refunds=self.refunds+1;return true end
function proto:getPosition()return {sendMagicEffect=function(_,effect)assert(effect==13);self.effects=self.effects+1 end}end
function proto:exchangeItemsExact(i,n,r,m)
 local expected={[3566]={1,5911},[3574]={1,5912},[3563]={150,5910}}
 assert(expected[i][1]==n and expected[i][2]==r and m==1)
 self.exchanges=self.exchanges+1
 if self.exchangeFail or self:getItemCount(i)<n then return false end
 self.items[i]=self.items[i]-n;self.items[r]=(self.items[r] or 0)+m;return true
end
local function reset()actors,focus,messages,inrange,shop={},{},{},{},{};assert(load(script))()end
local function fixture(id,sex,coins,mark,own,cross,premium,key)
 local p=setmetatable({sex=sex,items={[3043]=coins[1],[3035]=coins[2],[3031]=coins[3]},flags={[key]=mark},outfit={[sex==1 and 132 or 140]=own or 0,[sex==1 and 140 or 132]=cross or 0},base=true,premium=premium~=false,grantOK=true,charges=0,refunds=0,effects=0,sales=0,exchanges=0},{__index=proto})
 actors[id]=p;focus[id]=true;inrange[id]=true;messages[id]={};assert(greet(id));return p
end
local function text(id,msg)
 if not pre(id,4,msg) then return end
 if not focus[id] or not inrange[id] then return end
 if shop[id] and (msg=='yes' or msg=='no') then
  shop[id]=nil;if msg=='yes' then actors[id].sales=actors[id].sales+1 end;return
 end
 if msg:find('i',1,true) then shop[id]=true;return end
 cb(id,4,msg)
end
local function coins(p,expected)
 assert(p:getItemCount(3043)==expected[1] and p:getItemCount(3035)==expected[2] and p:getItemCount(3031)==expected[3])
end
local n=0
for _,key in ipairs({22009,22010})do
 local bit=key==22009 and 1 or 2;local word=bit==1 and 'coat' or 'hat'
 local function offer(id)text(id,word);text(id,'yes')end
 for sex=0,1 do
  reset();local p=fixture(1,sex,{30,0,0},-1,0,0,true,key);offer(1);coins(p,{15,0,0});assert(p.flags[key]==1 and p.outfit[sex==1 and 132 or 140]==bit);offer(1);coins(p,{15,0,0});n=n+1
  reset();p=fixture(1,sex,{14,99,100},-1,0,0,true,key);offer(1);coins(p,{0,0,0});assert(p.flags[key]==1);n=n+1
  reset();p=fixture(1,sex,{16,11,23},-1,0,0,true,key);offer(1);coins(p,{1,11,23});assert(p.flags[key]==1);n=n+1
  reset();p=fixture(1,sex,{14,99,99},-1,0,0,true,key);offer(1);coins(p,{14,99,99});assert(p.charges==0 and p.flags[key]==-1);n=n+1
  reset();p=fixture(1,sex,{15,0,0},-1,0,0,false,key);offer(1);coins(p,{15,0,0});assert(p.charges==0);n=n+1
  reset();p=fixture(1,sex,{15,0,0},1,0,0,true,key);offer(1);coins(p,{15,0,0});assert(p.charges==0);n=n+1
  reset();p=fixture(1,sex,{15,0,0},-1,bit,0,true,key);offer(1);coins(p,{15,0,0});assert(p.charges==0 and p.flags[key]==-1);n=n+1
  reset();p=fixture(1,sex,{15,0,0},-1,0,bit,true,key);offer(1);coins(p,{15,0,0});assert(p.charges==0);n=n+1
  reset();p=fixture(1,sex,{15,0,0},-1,3-bit,0,true,key);p.flags[44019-key]=1;offer(1);coins(p,{0,0,0});assert(p.flags[44019-key]==1 and p.flags[key]==1 and p.outfit[sex==1 and 132 or 140]==3);n=n+1
  for idx,i in ipairs({3043,3035,3031})do
   for _,mode in ipairs({'fail','partial','lie'})do
    reset();p=fixture(1,sex,{14,99,100},-1,0,0,true,key);if mode=='partial' then p.fail=i;p.partial=true else p[mode]=i end
    offer(1);coins(p,{14,99,100});assert(p.flags[key]==-1 and p.refunds==idx-(mode=='partial' and 0 or 1));n=n+1
   end
  end
  reset();p=fixture(1,sex,{14,99,100},-1,0,0,true,key);p.grantOK=false;offer(1);coins(p,{14,99,100});assert(p.flags[key]==-1 and p.refunds==3);n=n+1
 end
 for _,msg in ipairs({'no','weather','yes please','not yes'})do
  reset();local p=fixture(1,1,{15,0,0},-1,0,0,true,key);text(1,word);text(1,msg);text(1,'yes');coins(p,{15,0,0});assert(p.charges==0);n=n+1
 end
 reset();local p=fixture(1,1,{15,0,0},-1,0,0,true,key);text(1,word);text(1,' YES ');coins(p,{0,0,0});assert(p.flags[key]==1);n=n+1
 reset();p=fixture(1,1,{15,0,0},-1,0,0,true,key);text(1,word);local other=fixture(2,0,{15,0,0},-1,0,0,true,key);text(2,'yes');coins(other,{15,0,0});text(1,'yes');coins(p,{0,0,0});n=n+1
 reset();p=fixture(1,1,{15,0,0},-1,0,0,true,key);text(1,word);assert(release(1));focus[1]=false;text(1,'yes');focus[1]=true;assert(greet(1));text(1,'yes');coins(p,{15,0,0});n=n+1
 reset();p=fixture(1,1,{15,0,0},-1,0,0,true,key);text(1,bit==1 and 'hat' or 'coat');offer(1);coins(p,{0,0,0});assert(p.flags[key]==1 and p.flags[44019-key]==nil);n=n+1
end
for _,r in ipairs({{'red robe',3566,1,5911},{'mystic turban',3574,1,5912},{'green tunic',3563,150,5910}})do
 local word,i,count,reward=r[1],r[2],r[3],r[4]
 reset();local p=fixture(1,1,{0,0,0},-1,0,0,false,22009);p.items[i]=2*count;text(1,word);text(1,'yes');text(1,'yes');assert(p.items[i]==count and p.items[reward]==1 and p.exchanges==1);text(1,word);text(1,'yes');assert(p.items[i]==0 and p.items[reward]==2 and p.exchanges==2 and p.sales==0 and p.flags[22009]==-1);n=n+1
 reset();p=fixture(1,1,{0,0,0},-1,0,0,true,22009);p.items[i]=count-1;text(1,word);text(1,'yes');assert(p.items[i]==count-1 and p.exchanges==0);n=n+1
 reset();p=fixture(1,1,{0,0,0},-1,0,0,true,22009);p.items[i]=count;p.exchangeFail=true;text(1,word);text(1,'yes');assert(p.items[i]==count and p:getItemCount(reward)==0);n=n+1
 for _,msg in ipairs({'no','yes please','weather'})do
  reset();p=fixture(1,1,{0,0,0},-1,0,0,true,22009);p.items[i]=count;text(1,word);text(1,msg);text(1,'yes');assert(p.items[i]==count and p.exchanges==0);n=n+1
 end
end
reset();local p=fixture(1,1,{0,0,0},-1,0,0,true,22009);text(1,'sell crocodile leather');text(1,'yes');assert(p.sales==1 and p.exchanges==0);n=n+1
return n
