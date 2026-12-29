local A,B=268435548,268435549
local focus={[A]=true,[B]=true}
local opened,calls={},{}
local handler={isFocused=function(_,id)return focus[id] end}
ShopModule={new=function()
 local shop={}
 function shop:getShopItem(id,subtype)
  for _,item in ipairs(self.npcHandler.shopItems)do
   if item.id==id and (id~=2880 or item.subType==subtype)then return item end
  end
 end
 function shop:callbackOnBuy(cid,id,subtype,count,ignoreCap,inBackpacks)calls[#calls+1]={'buy',cid,id,subtype,count,ignoreCap,inBackpacks};return true end
 function shop:callbackOnSell(cid,id,subtype,count,ignoreEquipped)calls[#calls+1]={'sell',cid,id,subtype,count,ignoreEquipped};return true end
 return shop
end}
function openShopWindow(cid,items,buy,sell)opened[cid]={items=items,buy=buy,sell=sell}end
local offers={{name='war drum',id=2966,buy=1000},{name='twin hooks',id=10392,buy=1100,sell=500},{name='beer',id=2880,subType=3,buy=3},{name='sell-only',id=10415,sell=700}}
openOffers(handler,A,offers)
openOffers(handler,B,{{name='rope',id=3003,buy=50,sell=15},{name='water',id=2880,subType=1,buy=1}})
local n=0
local function action(customer,who,method,id,subtype,count,good)
 local before=#calls;local result=opened[who][method](customer,id,subtype,count,false,false)
 assert(result==good and #calls==before+(good and 1 or 0))
 if good then local c=calls[#calls];assert(c[1]==method and c[2]==who and c[3]==id and c[4]==subtype and c[5]==count and c[6]==false)end
 n=n+1
end
assert(type(owner)=='userdata' and type(other)=='userdata' and owner:getGuid()==other:getGuid())
action(owner,A,'buy',2966,0,1,true)
action(A,A,'buy',2966,0,1,true)
action(owner,A,'sell',10392,0,1,true)
action(A,A,'sell',10392,0,1,true)
action(other,A,'buy',2966,0,1,false)
action(other,A,'sell',10392,0,1,false)
action(92,A,'buy',2966,0,1,false)
action(nonplayer,A,'buy',2966,0,1,false)
action(nil,A,'buy',2966,0,1,false)
action(owner,A,'buy',2966,0,0,false)
action(owner,A,'buy',10415,0,1,false)
action(owner,A,'sell',2966,0,1,false)
action(owner,A,'buy',3003,0,1,false)
action(other,B,'buy',2966,0,1,false)
action(other,B,'buy',3003,0,1,true)
action(owner,A,'buy',2880,1,1,false)
action(owner,A,'buy',2880,3,1,true)
focus[A]=false;action(owner,A,'buy',2966,0,1,false)
action(other,B,'sell',3003,0,1,true)
action(badUserdata,A,'buy',2966,0,1,false)
action({getId=function()return A end,isPlayer=function()return true end},A,'buy',2966,0,1,false)
action(tostring(A),A,'buy',2966,0,1,false)
focus[A]=true
action(owner,A,'buy',2966,0,-1,false)
action(owner,A,'buy',2966,0,1.5,false)
action(owner,A,'buy',2966,0,10001,false)
action(owner,A,'buy',2966,0,nil,false)
return n
