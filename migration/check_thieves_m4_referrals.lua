local dir=assert(arg[1], "usage: lua migration/check_thieves_m4_referrals.lua generated/data/npc/scripts/angelion")
Angelion18={environment=function()return _G end}
KeywordHandler={new=function()return {reset=function(self,cid)self.resetCid=cid end}end}
FocusModule={new=function()return{}end}
NpcSystem={parseParameters=function()end}
local h,offers
NpcHandler={new=function()
 h={focus={},range={},speech={},talkStart={}}
 for _,k in ipairs({"onCreatureAppear","onCreatureDisappear","onCreatureSay","onThink","addModule"})do h[k]=function()end end
 h.setCallback=function(s,k,f)s.cb=f;s.kind=k end
 h.isFocused=function(s,id)return s.focus[id]end
 h.isInRange=function(s,id)return s.range[id]end
 h.say=function(s,msg,id)table.insert(s.speech,{msg,id})end
 return h
end}
ShopModule={new=function()
 return {addBuyableItem=function(s,aliases,id,price,sub,name)table.insert(offers,{id,price,sub,name})end}
end}
CALLBACK_MESSAGE_DEFAULT=1
CALLBACK_CREATURE_SAY=2
local q,m=1279985507,1492493521
local ps={}
Player=function(id)return ps[id]end
local n=0
local function ck(v,label)assert(v,label);n=n+1 end
local function init(id,quest,stage)
 local p={s={[q]=quest,[m]=stage,[510029257]=77,[1257531590]=88}}
 p.getStorageValue=function(s,k)return s.s[k]end
 p.setStorageValue=function(s,k,v)if not s.fail then s.s[k]=v end end
 ps[id]=p;h.focus[id]=true;h.range[id]=true
 return p
end
local function say(id,msg)local r=h.cb(id,1,msg);if h.kind==CALLBACK_CREATURE_SAY then return not r end;return r end
for _,row in ipairs({{"Snake Eye.lua",1,2},{"Ahmet.lua",2,3}})do
 offers={}
 dofile(dir.."/"..row[1])
 if row[2]==1 then ck(#offers==4 and offers[1][1]==3600 and offers[1][2]==4 and offers[2][1]==3578 and offers[2][2]==5 and offers[3][1]==2880 and offers[3][2]==5 and offers[3][3]==3 and offers[4][1]==3577 and offers[4][2]==6,"Snake Eye baseline shop")else ck(#offers==0,"Ahmet XML-only shop")end
 local p=init(1,4,row[2])
 ck(not say(1,"yes") and p.s[m]==row[2],"bare consent")
 ck(not say(1,"document") and p.s[m]==row[2],"ordinary document shop alias remains")
 ck(not say(1,"documents please") and p.s[m]==row[2],"exact word")
 ck(say(1," DOCUMENTS ") and p.s[m]==row[3] and p.s[q]==4,"correct ref")
 ck(p.s[510029257]==77 and p.s[1257531590]==88,"independent quests untouched")
 local spoken=h.speech[#h.speech][1]
 ck(row[2]==1 and type(spoken)=="string" or row[2]==2 and type(spoken)=="table" and #spoken==2,"original speech")
 say(1,"documents");ck(p.s[m]==row[3],"repeat untouched")
 p=init(1,3,row[2]);say(1,"documents");ck(p.s[m]==row[2],"wrong quest")
 p=init(1,4,row[2]-1);say(1,"documents");ck(p.s[m]==row[2]-1,"premature")
 p=init(1,4,row[2]);h.focus[1]=false;ck(not say(1,"documents") and p.s[m]==row[2],"not focused")
 p=init(1,4,row[2]);h.range[1]=false;ck(not say(1,"documents") and p.s[m]==row[2],"out of range")
 p=init(1,4,row[2]);p.fail=true;say(1,"documents");ck(p.s[m]==row[2],"storage fail")
 local p1=init(1,4,row[2]);local p2=init(2,4,row[2]);say(1,"documents");ck(p1.s[m]==row[3] and p2.s[m]==row[2],"two players")
end
print("PASS",n,"referral/shop checks")
