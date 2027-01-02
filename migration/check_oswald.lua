local source=assert(arg[1], "usage: lua migration/check_oswald.lua migration/lua/oswald.lua")
Angelion18={environment=function()return _G end}
KeywordHandler={new=function()return {} end}
local h={cb={},focus={},range={},speech={}}
NpcHandler={new=function()return h end}
NpcSystem={parseParameters=function()end}
FocusModule={new=function()return{}end}
for _,name in ipairs({"onCreatureAppear","onCreatureDisappear","onCreatureSay","onThink","onPlayerCloseChannel","addModule"})do h[name]=function()end end
h.setCallback=function(s,k,f)s.cb[k]=f end
h.isFocused=function(s,id)return s.focus[id]end
h.isInRange=function(s,id)return s.range[id]end
h.say=function(s,m,id)table.insert(s.speech,{m,id})end
for i,k in ipairs({"CALLBACK_MESSAGE_DEFAULT","CALLBACK_GREET","CALLBACK_FAREWELL","CALLBACK_CREATURE_DISAPPEAR","CALLBACK_ONRELEASEFOCUS","CALLBACK_PLAYER_CLOSECHANNEL"})do _G[k]=i end
local q,m=1279985507,1492493520
local worth={[3031]=1,[3035]=100,[3043]=10000,[32724]=1000000}
local ps={}
Player=function(id)return ps[id]end
dofile(source)
local checks=0
local function ck(v,label)assert(v,label);checks=checks+1 end
local function init(id,coins,bank,quest,stage)
 local p={c=coins,b=bank,s={[q]=quest or 3,[m]=stage or 1},i=0,quarantined=false}
 p.getStorageValue=function(s,k)return s.s[k]end
 p.setStorageValue=function(s,k,v)if s.failStage and v==2 then return false end;s.s[k]=v;return true end
 p.getBankBalance=function(s)return s.b end
 p.setBankBalance=function(s,n)if s.failBank and n~=bank then return false end;s.b=n;return true end
 p.getMoney=function(s)local v=0 for id,w in pairs(worth)do v=v+(s.c[id] or 0)*w end return v+(s.extraMoney or 0)end
 p.getItemCount=function(s,id)if id==7933 then return s.i end;assert(worth[id]);return s.c[id] or 0 end
 p.addItem=function(s,id,n,drop)assert(id==7933 and n==1 and drop==false);if s.full then return nil end;s.i=s.i+1;return {remove=function()s.i=s.i-1;return true end}end
 p.removeItem=function(s,id,n)assert(worth[id] and n>0);local count=s.c[id] or 0;assert(count>=n);if s.failRemove==id then s.c[id]=count-1;return false end;s.c[id]=count-n;return true end
 p.addItemExact=function(s,id,n)assert(worth[id] and n>0);if s.failAdd==id then return false end;s.c[id]=(s.c[id]or 0)+n;return true end
 p.isPersistenceQuarantined=function(s)return s.quarantined end
 p.quarantinePersistence=function(s,why)assert(why=="oswald-invitation-rollback");s.quarantined=true end
 ps[id]=p;h.focus[id]=true;h.range[id]=true;h.cb[CALLBACK_GREET](id)
 return p
end
local function say(id,msg)return h.cb[CALLBACK_MESSAGE_DEFAULT](id,1,msg)end
local function offer(id) say(id,"invitation");say(id,"yes")end
local function buy(id)offer(id);say(id,"yes")end
local function state(p,stage,cash,bank,count,label)
 ck(p.s[m]==stage and p:getMoney()==cash and p.b==bank and p.i==count and not p.quarantined,label)
end
local p=init(1,{[3035]=10},432);buy(1);state(p,2,0,432,1,"cash only")
say(1,"invitation");say(1,"yes");say(1,"yes");state(p,2,0,432,1,"duplicate")
p=init(1,{[3031]=50,[3035]=3},700);buy(1);state(p,2,0,50,1,"cash + bank")
p=init(1,{},1000);buy(1);state(p,2,0,0,1,"bank only")
p=init(1,{[3043]=1},50);buy(1);state(p,2,9000,50,1,"crystal change");ck(p.c[3043]==0 and p.c[3035]==90,"exact change denomination")
p=init(1,{[32724]=1},0);buy(1);state(p,2,999000,0,1,"nugget change");ck(p.c[32724]==0 and p.c[3043]==99 and p.c[3035]==90,"nugget exact change")
p=init(1,{[3031]=1,[3035]=10},0);buy(1);state(p,2,1,0,1,"stock exact change")
p=init(1,{[3031]=50},949);buy(1);state(p,1,50,949,0,"short GP")
p=init(1,{[3043]=1},100);p.full=true;buy(1);state(p,1,10000,100,0,"inventory full")
p=init(1,{[3043]=1},100);p.failAdd=3035;buy(1);state(p,1,10000,100,0,"change capacity rollback");ck(p.c[3043]==1 and (p.c[3035]or 0)==0,"stock rollback")
p=init(1,{[3035]=10},100);p.failRemove=3035;buy(1);state(p,1,1000,100,0,"partial debit rollback")
p=init(1,{[3035]=5},500);p.failBank=true;buy(1);state(p,1,500,500,0,"bank write rollback")
p=init(1,{[3043]=1},0);p.failStage=true;buy(1);state(p,1,10000,0,0,"stage write rollback");ck(p.c[3043]==1 and p.c[3035]==0,"exact original denominations")
p=init(1,{[3035]=5},700);p.failStage=true;buy(1);state(p,1,500,700,0,"mixed stage rollback")
p=init(1,{[3035]=10},0);say(1,"yes");state(p,1,1000,0,0,"bare")
say(1,"invitation");say(1,"gold");say(1,"yes");state(p,1,1000,0,0,"gold alternative pending");say(1,"yes");state(p,2,0,0,1,"gold alternative success")
p=init(1,{[3035]=10},0);offer(1);say(1,"yes please");say(1,"yes");state(p,1,1000,0,0,"malformed")
offer(1);say(1,"no");say(1,"yes");state(p,1,1000,0,0,"cancel")
offer(1);say(1,"gods");say(1,"yes");state(p,1,1000,0,0,"unrelated")
offer(1);p.s[m]=2;say(1,"yes");state(p,2,1000,0,0,"stale stage")
p=init(1,{[3035]=10},0,2);buy(1);state(p,1,1000,0,0,"wrong quest")
for _,cb in ipairs({CALLBACK_GREET,CALLBACK_FAREWELL,CALLBACK_CREATURE_DISAPPEAR,CALLBACK_ONRELEASEFOCUS,CALLBACK_PLAYER_CLOSECHANNEL})do p=init(1,{[3035]=10},0);offer(1);h.cb[cb](1);say(1,"yes");state(p,1,1000,0,0,"clear "..cb)end
for _,k in ipairs({"focus","range"})do p=init(1,{[3035]=10},0);offer(1);h[k][1]=false;say(1,"yes");h[k][1]=true;say(1,"yes");state(p,1,1000,0,0,"clear "..k)end
p=init(1,{[3035]=10},0);local p2=init(2,{[3035]=10},0);offer(1);say(2,"yes");state(p2,1,1000,0,0,"other player");say(1,"yes");state(p,2,0,0,1,"owner")
p=init(1,{[3035]=10},0);p.extraMoney=1;buy(1);state(p,1,1001,0,0,"unexpected currency mismatch fail closed")
p=init(1,{[3035]=10},0);p.failRemove=3035;p.failAdd=3035;buy(1);ck(p.quarantined and p.s[m]==1 and p.i==0,"failed rollback quarantine")
p=init(1,{[3043]=1},0);p.quarantined=true;buy(1);ck(p.i==0 and p:getMoney()==10000 and p.s[m]==1,"quarantined refuses")
print("PASS",checks,"Oswald source-only checks")
