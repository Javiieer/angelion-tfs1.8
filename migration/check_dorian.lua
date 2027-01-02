local source=assert(arg[1], "usage: lua migration/check_dorian.lua migration/lua/dorian.lua")
local handlers={}
_G.Angelion18={environment=function() return _G end}
KeywordHandler={new=function() return {} end}
NpcHandler={new=function()
    local h={callbacks={},focused={},range={},says={}}
    for _,n in ipairs({"onCreatureAppear","onCreatureDisappear","onCreatureSay","onThink","addModule","setMessage"}) do h[n]=function() end end
    h.isFocused=function(s,id) return s.focused[id] end
    h.isInRange=function(s,id) return s.range[id] end
    h.say=function(s,m,id) table.insert(s.says,{m,id}) end
    h.setCallback=function(s,n,f) s.callbacks[n]=f end
    table.insert(handlers,h)
    return h
end}
NpcSystem={parseParameters=function() end}
FocusModule={new=function() return {} end}
for i,n in ipairs({"CALLBACK_MESSAGE_DEFAULT","CALLBACK_GREET","CALLBACK_FAREWELL","CALLBACK_CREATURE_DISAPPEAR","CALLBACK_ONRELEASEFOCUS","MESSAGE_GREET","MESSAGE_FAREWELL","MESSAGE_WALKAWAY"}) do _G[n]=i end
for i,n in ipairs({"CALLBACK_CREATURE_SAY","CALLBACK_ONTRADEREQUEST","CALLBACK_ONBUY","CALLBACK_PLAYER_CLOSECHANNEL"}) do _G[n]=100+i end
local offer
ShopModule={new=function() return {addBuyableItem=function(self,names,id,price,sub,name) offer={names=names,id=id,price=price,sub=sub,name=name} end} end}
local q,m=1279985507,1492493518
local players={}
Player=function(cid) return players[cid] end
dofile(source)
local h=handlers[1]
local checks=0
local function ck(v,label) assert(v,label) checks=checks+1 end
local function init(id,a,b,n)
    local p={s={[q]=a,[m]=b,[1492493519]=77},n=n,name="Test"}
    p.getStorageValue=function(s,k) return s.s[k] or -1 end
    p.setStorageValue=function(s,k,v) if s.failKey==k and v==2 then return false end s.s[k]=v return true end
    p.getItemCount=function(s,id) assert(id==3044); return s.n end
    p.getName=function(s) return s.name end
    p.removeItem=function(s,id,n) assert(id==3044); if s.failRemove then s.n=s.n-3 return false end s.n=s.n-n return true end
    p.addItemExact=function(s,id,n) assert(id==3044); s.n=s.n+n return true end
    players[id]=p h.focused[id]=true h.range[id]=true h.callbacks[CALLBACK_GREET](id)
    return p
end
local function say(id,msg)
    h.callbacks[CALLBACK_CREATURE_SAY](id,1,msg)
    return h.callbacks[CALLBACK_MESSAGE_DEFAULT](id,1,msg)
end
local function state(p,a,b,n,label) ck(p.s[q]==a and p.s[m]==b and p.n==n and p.s[1492493519]==77,label) end
local p=init(1,-1,-1,12)
say(1,"yes");state(p,-1,-1,12,"bare yes")
say(1,"mission");state(p,-1,-1,12,"mission without joining")
say(1,"join");say(1,"yes please");say(1,"yes");state(p,-1,-1,12,"malformed yes clears")
say(1,"join");say(1,"no");say(1,"yes");state(p,-1,-1,12,"cancel")
say(1,"join");say(1,"YEs");state(p,1,-1,12,"join")
say(1,"yes");state(p,1,-1,12,"join repeat")
say(1,"mission");state(p,1,1,12,"assign")
say(1,"yes");state(p,1,1,12,"not prompt")
say(1,"mission");say(1,"yes");state(p,2,2,2,"delivery")
say(1,"mission");say(1,"yes");state(p,2,2,2,"duplicate")
p=init(1,1,1,9);say(1,"mission");say(1,"yes");state(p,1,1,9,"short")
p=init(1,1,1,12);p.failRemove=true;say(1,"mission");say(1,"yes");state(p,1,1,12,"partial debit rollback")
for _,key in ipairs({q,m}) do p=init(1,1,1,12);p.failKey=key;say(1,"mission");say(1,"yes");state(p,1,1,12,"storage rollback") end
p=init(1,-1,-1,12);say(1,"join");p.s[q]=0;say(1,"yes");state(p,0,-1,12,"stale join")
p=init(1,1,1,12);say(1,"mission");p.s[m]=2;say(1,"yes");state(p,1,2,12,"stale turnin")
for _,cb in ipairs({CALLBACK_GREET,CALLBACK_FAREWELL,CALLBACK_CREATURE_DISAPPEAR,CALLBACK_ONRELEASEFOCUS}) do p=init(1,1,1,12);say(1,"mission");h.callbacks[cb](1);say(1,"yes");state(p,1,1,12,"callback clear") end
for _,attr in ipairs({"focused","range"}) do p=init(1,1,1,12);say(1,"mission");h[attr][1]=false;say(1,"yes");h[attr][1]=true;say(1,"yes");state(p,1,1,12,"focus/range clear") end
p=init(1,1,1,12);local p2=init(2,1,1,10);say(1,"mission");say(2,"yes");state(p2,1,1,10,"another player no prompt");say(1,"yes");state(p,2,2,2,"first player own prompt")
for _,pair in ipairs({{-1,1},{3,1},{1,2}}) do p=init(1,pair[1],pair[2],12);say(1,"join");say(1,"yes");say(1,"mission");say(1,"yes");state(p,pair[1],pair[2],12,"inconsistent/other stage") end
print("PASS", checks, "prior M1 checks")
local prior=checks
ck(offer.names==nil and offer.id==7889 and offer.price==50 and offer.sub==1 and offer.name=="lock pick","shop exact trade-only offer")
local m2=1492493519
local function init2(id,quest,stage,count)
  local pp=init(id,quest,2,12)
  pp.s[m2]=stage
  pp.v=count
  pp.getItemCount=function(s,id) if id==227 then return s.v end assert(id==3044);return s.n end
  pp.removeItem=function(s,id,n) assert(id==227 and n==1); if s.failRemove then return false end s.v=s.v-1 return true end
  pp.addItemExact=function(s,id,n) assert(id==227);s.v=s.v+n return true end
  pp.setStorageValue=function(s,k,v) if s.failKey==k and v==3 then return false end s.s[k]=v return true end
  return pp
end
local function state2(pp,a,b,n,label) ck(pp.s[q]==a and pp.s[m]==2 and pp.s[m2]==b and pp.v==n and pp.n==12,label) end
p=init2(1,2,-1,1);say(1,"mission");state2(p,2,1,1,"M2 assigned");ck(type(h.says[#h.says][1])=="table" and #h.says[#h.says][1]==5,"five-part source speech")
say(1,"mission");say(1,"yes");state2(p,2,1,1,"no vase acquired stage")
p.s[m2]=2;say(1,"yes");state2(p,2,2,1,"bare confirmation")
say(1,"mission");say(1,"yes please");say(1,"yes");state2(p,2,2,1,"malformed consent")
say(1,"mission");say(1,"no");say(1,"yes");state2(p,2,2,1,"cancel")
say(1,"mission");say(1,"yes");state2(p,3,3,0,"turn in");say(1,"yes");say(1,"mission");say(1,"yes");state2(p,3,3,0,"repeat blocked")
p=init2(1,2,2,0);say(1,"mission");say(1,"yes");state2(p,2,2,0,"missing vase")
p=init2(1,2,2,1);p.failRemove=true;say(1,"mission");say(1,"yes");state2(p,2,2,1,"failed debit")
for _,key in ipairs({q,m2}) do p=init2(1,2,2,1);p.failKey=key;say(1,"mission");say(1,"yes");state2(p,2,2,1,"failed stage write") end
for _,cb in ipairs({CALLBACK_GREET,CALLBACK_FAREWELL,CALLBACK_CREATURE_DISAPPEAR,CALLBACK_ONRELEASEFOCUS,CALLBACK_ONTRADEREQUEST,CALLBACK_ONBUY,CALLBACK_PLAYER_CLOSECHANNEL}) do p=init2(1,2,2,1);say(1,"mission");h.callbacks[cb](1);say(1,"yes");state2(p,2,2,1,"prompt clear "..cb) end
p=init2(1,2,2,1);say(1,"mission");p.s[m2]=1;say(1,"yes");state2(p,2,1,1,"stale stage")
p=init2(1,2,2,1);say(1,"mission");p.s[q]=3;say(1,"yes");state2(p,3,2,1,"stale quest")
p=init2(1,2,2,1);say(1,"mission");h.callbacks[CALLBACK_CREATURE_SAY](1,1,"trade");say(1,"yes");state2(p,2,2,1,"intervening trade")
p=init2(1,2,2,1);local pp=init2(2,2,2,1);say(1,"mission");say(2,"yes");state2(pp,2,2,1,"isolated prompt");say(1,"yes");state2(p,3,3,0,"owner delivery")
p=init2(1,3,2,1);say(1,"mission");say(1,"yes");state2(p,3,2,1,"wrong quest")
p=init2(1,2,0,1);say(1,"lock pick");ck(h.says[#h.says][1]=="Yes, I sell lock picks. Ask me for a trade.","original shop dialog")
print("PASS", checks-prior, "new M2 checks")

local oldChecks=checks
local m3=1492493520
local function init3(id,qv,stage,count)
 local pp=init2(id,qv,3,0)
 pp.s[m3]=stage;pp.i=count
 pp.getItemCount=function(s,id) if id==7933 then return s.i elseif id==227 then return s.v else assert(id==3044);return s.n end end
 pp.removeItem=function(s,id,n)assert(id==7933 and n==1);if s.failRemove then return false end;s.i=s.i-n;return true end
 pp.addItemExact=function(s,id,n)assert(id==7933);s.i=s.i+n;return true end
 pp.setStorageValue=function(s,k,v)if s.failKey==k and v>2 then return false end;s.s[k]=v;return true end
 return pp
end
local function state3(p,a,b,n,label)ck(p.s[q]==a and p.s[m]==2 and p.s[m2]==3 and p.s[m3]==b and p.i==n and p.n==12 and p.v==0,label)end
p=init3(1,3,-1,1);say(1,"mission");state3(p,3,1,1,"M3 assignment");ck(type(h.says[#h.says][1])=="table" and #h.says[#h.says][1]==3,"three messages")
say(1,"mission");say(1,"yes");state3(p,3,1,1,"not acquired")
p.s[m3]=2;say(1,"yes");state3(p,3,2,1,"bare yes")
say(1,"mission");say(1,"yes please");say(1,"yes");state3(p,3,2,1,"malformed")
say(1,"mission");say(1,"no");say(1,"yes");state3(p,3,2,1,"cancel")
say(1,"mission");say(1,"yes");state3(p,4,3,0,"turnin");ck(type(h.says[#h.says][1])=="table" and #h.says[#h.says][1]==2,"two report messages")
say(1,"mission");say(1,"yes");state3(p,4,3,0,"duplicate")
p=init3(1,3,2,0);say(1,"mission");say(1,"yes");state3(p,3,2,0,"no invitation")
p=init3(1,3,2,1);p.failRemove=true;say(1,"mission");say(1,"yes");state3(p,3,2,1,"remove failure")
for _,key in ipairs({q,m3})do p=init3(1,3,2,1);p.failKey=key;say(1,"mission");say(1,"yes");state3(p,3,2,1,"storage failure") end
for _,cb in ipairs({CALLBACK_GREET,CALLBACK_FAREWELL,CALLBACK_CREATURE_DISAPPEAR,CALLBACK_ONRELEASEFOCUS,CALLBACK_ONTRADEREQUEST,CALLBACK_ONBUY,CALLBACK_PLAYER_CLOSECHANNEL})do p=init3(1,3,2,1);say(1,"mission");h.callbacks[cb](1);say(1,"yes");state3(p,3,2,1,"clear "..cb)end
p=init3(1,3,2,1);say(1,"mission");p.s[m3]=1;say(1,"yes");state3(p,3,1,1,"stale")
p=init3(1,3,2,1);local pp=init3(2,3,2,1);say(1,"mission");say(2,"yes");state3(pp,3,2,1,"isolated");say(1,"yes");state3(p,4,3,0,"owner")
print("PASS",checks-oldChecks,"new Dorian M3 checks")
local last=checks
local m4=1492493521
p=init3(1,4,3,0);p.s[m4]=-1
say(1,"yes");ck(p.s[m4]==-1,"bare yes")
say(1,"mission");ck(p.s[m4]==1 and p.s[q]==4 and p.s[m3]==3,"M4 assigned")
ck(type(h.says[#h.says][1])=="table" and #h.says[#h.says][1]==6,"six source chunks")
say(1,"mission");say(1,"yes");ck(p.s[m4]==1,"not duplicate")
for _,stage in ipairs({2,3,4,5,6,7,8})do p.s[m4]=stage;say(1,"mission");say(1,"yes");ck(p.s[m4]==stage and p.s[q]==4,"no later progression")end
p=init3(1,3,3,0);p.s[m4]=-1;say(1,"mission");ck(p.s[m4]==-1,"wrong quest")
p=init3(1,4,3,0);p.s[m4]=-1;h.focused[1]=false;say(1,"mission");ck(p.s[m4]==-1,"unfocused")
p=init3(1,4,3,0);p.s[m4]=-1;h.range[1]=false;say(1,"mission");ck(p.s[m4]==-1,"out of range")
p=init3(1,4,3,0);p.s[m4]=-1;p.setStorageValue=function()return false end;say(1,"mission");ck(p.s[m4]==-1,"failed write")
print("PASS",checks-last,"Dorian M4 assignment checks")

local m6=1492493523
local oldChecks=checks
local function init6(id,qv,stage,count)
 local pp=init3(id,qv,3,0)
 pp.s[m6]=stage;pp.f=count;pp.quarantined=false
 pp.isPersistenceQuarantined=function(s) return s.quarantined end
 pp.quarantinePersistence=function(s,reason) s.quarantined=true;s.reason=reason end
 pp.getItemCount=function(s,id) assert(id==7936);return s.f end
 pp.removeItem=function(s,id,n) assert(id==7936 and n==1); if s.failRemove then s.f=s.f-1;return false end;s.f=s.f-1;return true end
 pp.addItemExact=function(s,id,n) assert(id==7936);if not s.failRestore then s.f=s.f+n end end
 pp.setStorageValue=function(s,k,v) if s.failKey==k and (v==4 or v==7) then return false end;s.s[k]=v;return true end
 return pp
end
local function state6(p,a,b,f,label) ck(p.s[q]==a and p.s[m6]==b and p.f==f,label) end
p=init6(1,6,3,2);say(1,"yes");state6(p,6,3,2,"bare yes")
say(1,"mission");ck(h.says[#h.says][1]=="Have you finished your mission?","exact prompt");say(1,"no");say(1,"yes");state6(p,6,3,2,"cancel")
say(1,"mission");say(1,"yes please");say(1,"yes");state6(p,6,3,2,"malformed")
say(1,"mission");say(1,"yes");state6(p,7,4,1,"consume only one and advance");ck(h.says[#h.says][1]=="This little goldfish will bring us a hefty ransom! Just ask me if you're ready for another mission.","original success")
say(1,"yes");say(1,"mission");say(1,"yes");state6(p,7,4,1,"repeat")
for _,t in ipairs({{6,2,1},{5,3,1},{6,3,0}}) do p=init6(1,t[1],t[2],t[3]);say(1,"mission");say(1,"yes");state6(p,t[1],t[2],t[3],"wrong or missing") end
for _,k in ipairs({q,m6}) do p=init6(1,6,3,1);p.failKey=k;say(1,"mission");say(1,"yes");state6(p,6,3,1,"storage fail");ck(not p.quarantined,"exact rollback") end
p=init6(1,6,3,1);p.failRemove=true;say(1,"mission");say(1,"yes");state6(p,6,3,1,"partial debit rollback");ck(not p.quarantined,"exact rollback")
p=init6(1,6,3,1);p.failRemove=true;p.failRestore=true;say(1,"mission");say(1,"yes");ck(p.quarantined and p.reason=="thieves-m6-report-rollback","quarantine on impossible rollback")
p=init6(1,6,3,1);p.quarantined=true;say(1,"mission");say(1,"yes");state6(p,6,3,1,"quarantine guard")
p=init6(1,6,3,1);say(1,"mission");p.s[m6]=2;say(1,"yes");state6(p,6,2,1,"stale stage")
p=init6(1,6,3,1);say(1,"mission");p.s[q]=7;say(1,"yes");state6(p,7,3,1,"stale quest")
for _,cb in ipairs({CALLBACK_GREET,CALLBACK_FAREWELL,CALLBACK_CREATURE_DISAPPEAR,CALLBACK_ONRELEASEFOCUS,CALLBACK_ONTRADEREQUEST,CALLBACK_ONBUY,CALLBACK_PLAYER_CLOSECHANNEL}) do p=init6(1,6,3,1);say(1,"mission");h.callbacks[cb](1);say(1,"yes");state6(p,6,3,1,"clear "..cb) end
for _,attr in ipairs({"focused","range"}) do p=init6(1,6,3,1);say(1,"mission");h[attr][1]=false;say(1,"yes");h[attr][1]=true;say(1,"yes");state6(p,6,3,1,"focus/range") end
p=init6(1,6,3,1);local pp=init6(2,6,3,1);say(1,"mission");say(2,"yes");state6(pp,6,3,1,"another player");say(1,"yes");state6(p,7,4,0,"original player")
print("PASS", checks-oldChecks, "M6 report checks")

local m7=1492493524
local startChecks=checks
local function init7(id,qv,stage)
 local pp=init6(id,qv,4,0);pp.s[m7]=stage
 pp.setStorageValue=function(s,k,v)
  if s.failKey==k and v==1 then return false end
  s.s[k]=v;return true
 end
 return pp
end
local function state7(p,a,b,state,label) ck(p.s[q]==a and p.s[m6]==b and p.s[m7]==state and p.f==0,label) end
p=init7(1,7,-1);say(1,"yes");state7(p,7,4,-1,"bare yes")
say(1,"mission please");state7(p,7,4,-1,"exact keyword")
say(1,"mission");state7(p,7,4,1,"M7 assigned")
local words=h.says[#h.says][1]
ck(type(words)=="table" and #words==2 and words[1]=="We'd like to ease our lives somewhat. Therefore, we would appreciate the cooperation with one of the Venore city guards. ..." and words[2]=="Find some dirt about one of them. It's unimportant what it is. As soon as we have a foothold, we'll convince him to cooperate. Bring me whatever you may find.","exact two donor lines")
local n=#h.says;say(1,"mission");say(1,"yes");ck(#h.says==n,"no duplicate assignment or invented turnin")
state7(p,7,4,1,"repeat")
for _,v in ipairs({{6,-1},{8,-1},{7,2},{7,1}}) do p=init7(1,v[1],v[2]);say(1,"mission");state7(p,v[1],4,v[2],"wrong state") end
p=init7(1,7,0);say(1,"MiSSion");state7(p,7,4,1,"zero stage, case insensitive")
p=init7(1,7,-1);p.failKey=m7;n=#h.says;say(1,"mission");state7(p,7,4,-1,"failed write");ck(#h.says==n,"no success if write failed")
p=init7(1,7,-1);p.quarantined=true;say(1,"mission");state7(p,7,4,-1,"quarantine guard")
for _,attr in ipairs({"focused","range"}) do p=init7(1,7,-1);h[attr][1]=false;say(1,"mission");state7(p,7,4,-1,"focus/range") end
p=init7(1,7,-1);local other=init7(2,7,-1);say(1,"mission");state7(p,7,4,1,"actor assigned");state7(other,7,4,-1,"other player untouched")
print("PASS",checks-startChecks,"M7 assignment checks")
