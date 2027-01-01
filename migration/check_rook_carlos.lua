-- Run from repository root: lua migration/check_rook_carlos.lua migration/lua/rook_carlos.lua
-- Offline doubles; native evidence is separate.
-- Offline test doubles only; synthetic food/space for branch coverage, never native credit.
local states, speeches, focused, inrange = {}, {}, {}, {}
local H,S
Angelion18={environment=function() return _G end}
KeywordHandler={new=function()return {} end}
NpcHandler={new=function()
 H={callbacks={},messages={},shopItems={},talkStart={}}
 function H:setCallback(k,v) self.callbacks[k]=v end
 function H:setMessage(k,v) self.messages[k]=v end
 function H:addModule(m) m.npcHandler=self end
 function H:say(msg,cid) speeches[#speeches+1]={msg,cid} end
 function H:isFocused(cid) return focused[cid] end
 function H:isInRange(cid) return inrange[cid] end
 return H
end}
NpcSystem={parseParameters=function() end}
ShopModule={new=function()
 S={offers={}}
 function S:addSellableItem(names,id,price,name) assert(names==nil);self.offers[id]={price,name} end
 return S
end}
FocusModule={new=function()return{}end}
CALLBACK_ONRELEASEFOCUS=19;CALLBACK_GREET=5;CALLBACK_MESSAGE_DEFAULT=7;CALLBACK_ONTRADEREQUEST=20
MESSAGE_GREET=1;MESSAGE_FAREWELL=2;MESSAGE_WALKAWAY=3;MESSAGE_SENDTRADE=4;MESSAGE_INFO_DESCR=5
local st,lg,tr=819110686,1350865139,1483689099
local MEAT,HAM,GOLD=3577,3582,3031
Player=function(cid)
 local p=states[cid];if not p then return nil end
 return {
  getStorageValue=function(_,k)return p[k] or -1 end,
  setStorageValue=function(_,k,v)p[k]=v end,
  getName=function()return 'Test Actor '..cid end,
  sendTutorial=function(_,n)assert(n==12);p.tutorial=p.tutorial+1 end,
  sendOutfitWindow=function()p.outfit=p.outfit+1 end,
  getItemCount=function(_,k)return p.items[k] or 0 end,
  getSlotItem=function(_,k)local i=p.equipped[k];return i and {getId=function()return i end} or nil end,
  sendCancelMessage=function(_,v)p.cancel=v end,
  sendTextMessage=function(_,k,v)p.text=v end,
  exchangeItemsExact=function(_,rid,n,aid,m)
   p.exchanges=p.exchanges+1
   assert(aid==GOLD and m==n*2 and (rid==MEAT or rid==HAM))
   if p.nospace or (p.items[rid] or 0)<n then return false end
   p.items[rid]=p.items[rid]-n;p.items[aid]=(p.items[aid] or 0)+m
   return true
  end
 }
end
for i=1,4 do states[i]={items={},equipped={},tutorial=0,outfit=0,exchanges=0} end
assert(loadfile(arg[1]))()
assert(S.offers[MEAT][1]==2 and S.offers[HAM][1]==2)
local function say(i,w)H.callbacks[7](i,1,w)end
local function greet(i)focused[i]=true;inrange[i]=true;assert(H.callbacks[5](i))end
local function leave(i)focused[i]=nil;inrange[i]=nil;assert(H.callbacks[19](i))end
local function stage(i,s,l,t)assert((states[i][st] or -1)==s and (states[i][lg] or -1)==l and (states[i][tr] or -1)==t)end
local function trade(i) return H.callbacks[20](i) end
local function sell(i,id,n,ignore)return S:callbackOnSell(i,id,0,n,ignore==true,false)end
local function initial(i)
 greet(i);stage(i,1,1,-1);say(i,'outfits');stage(i,1,1,-1)
 say(i,'outfit');stage(i,2,2,-1);assert(states[i].outfit==1 and states[i].tutorial==1)
 say(i,'help');stage(i,3,3,-1);say(i,'food');stage(i,4,4,-1);say(i,'meat');stage(i,5,5,-1)
end
initial(1);assert(not trade(1));say(1,'meat');stage(1,5,5,-1);assert(not sell(1,MEAT,1));assert(states[1].exchanges==0)
greet(2);stage(2,1,1,-1);assert(not trade(2));leave(2);say(2,'outfit');stage(2,1,1,-1)
-- Food fixture from a hypothetical actual loot result; no native claim.
states[1].items[MEAT]=3;say(1,'meat');stage(1,6,6,1);assert(trade(1))
say(1,'ready');stage(1,6,6,1);say(1,'yes');stage(1,6,6,1)
assert(not sell(1,9999,1) and not sell(1,MEAT,0) and not sell(1,MEAT,1.5) and not sell(1,MEAT,10001) and not sell(1,MEAT,4))
inrange[1]=false;assert(not trade(1) and not sell(1,MEAT,1));inrange[1]=true
states[1].equipped[5]=MEAT;assert(not sell(1,MEAT,1,true));states[1].equipped[5]=nil
states[1].nospace=true;assert(not sell(1,MEAT,1));stage(1,6,6,1);assert(states[1].items[MEAT]==3 and not states[1].items[GOLD])
states[1].nospace=false;assert(sell(1,MEAT,2));stage(1,7,6,0)
assert(states[1].items[MEAT]==1 and states[1].items[GOLD]==4);assert(not sell(1,MEAT,1))
say(1,'ready');stage(1,8,7,0);assert(type(speeches[#speeches][1])=='table' and #speeches[#speeches][1]==3)
say(1,'ready');stage(1,8,7,0);assert(states[1].items[GOLD]==4)
leave(1);greet(1);assert(not trade(1));assert(not sell(1,MEAT,1))
initial(3);states[3].items[HAM]=1;say(3,'ham');stage(3,6,6,1);assert(trade(3))
leave(3);assert(not sell(3,HAM,1));greet(3);assert(trade(3));assert(sell(3,HAM,1));stage(3,7,6,0)
assert(states[3].items[HAM]==0 and states[3].items[GOLD]==2)
say(3,'ready');stage(3,8,7,0)
initial(4);states[4].items[MEAT]=1;say(4,'meat');stage(4,6,6,1);states[4][tr]=0;assert(not trade(4) and not sell(4,MEAT,1));stage(4,6,6,0)
print("PASS: exact tutorial keywords/outfit window; 2 native IDs at 2gp; no food, fake ready, invalid/count, distance, equipment exclusion, failed exchange, focus loss, stale trade and replay guarded; meat+ham fixture exchange success only.")
