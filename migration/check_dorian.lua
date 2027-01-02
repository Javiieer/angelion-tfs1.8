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
local function say(id,msg) return h.callbacks[CALLBACK_MESSAGE_DEFAULT](id,1,msg) end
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
print("PASS", checks, "Dorian guild and first-mission state assertions")
