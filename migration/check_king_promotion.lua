local function scenario_test(keywordSource,promoteSource,npcSource,scenario,level,money,vocation,already,premium)
 local storage=already
 local env=setmetatable({_G={}}, {__index=_G})
 local handler
 assert(load(keywordSource,'keyword','t',env))()
 local npc={}
 function npc:isFocused()return true end
 function npc:say() end
 function npc:resetNpc(cid) handler:reset(cid) end
 function npc:addModule() end
 env.NpcHandler={new=function(_,k) handler=k;return npc end};env.NpcSystem={parseParameters=function()end}
 env.FocusModule={new=function()return{}end};env.Angelion18={environment=function()return env end}
 env.PlayerStorageKeys={promotion=30018};env.BANNER_TYPE_PROMOTION_GRANTED=1
 local player={}
 function player:isPremium()return premium end
 function player:getVocation()local v={};function v:getPromotion() if vocation>=1 and vocation<=4 then return vocation+4 end end;return v end
 function player:getStorageValue()return storage end
 function player:getLevel()return level end
 function player:removeTotalMoney(cost) if money<cost then return false end;money=money-cost;return true end
 function player:setVocation(v)vocation=v end
 function player:setStorageValue(k,v)assert(k==30018);storage=v end
 function player:sendBannerType()end
 env.Player=function()return player end
 env.StdModule={}
 function env.StdModule.say(cid,msg,keywords,params,node) if params.reset then npc:resetNpc(cid) end;return true end
 assert(load(promoteSource,'promote','t',env))()
 assert(load(npcSource,'npc','t',env))()
 for _,s in ipairs(scenario) do handler:processMessage(1,s) end
 return money,vocation,storage
end

local function read_file(path) local f=assert(io.open(path,"rb")); local bytes=f:read("*a"); f:close(); return bytes end
local keyword=read_file(assert(arg[1],"usage: lua migration/check_king_promotion.lua <keywordhandler.lua> <modules.lua> <generated-King-Tibianus.lua>"))
local modules=read_file(assert(arg[2]))
local start=assert(modules:find("    function StdModule.promotePlayer(",1,true));local finish=assert(modules:find("    function StdModule.learnSpell(",start,true))
local promote=modules:sub(start,finish-1)
local npc=read_file(assert(arg[3]))
local cases={
 {{"promotion","yes no"},20,20000,4,-1,true,20000,4,-1},
 {{"promotion","yesterday"},20,20000,4,-1,true,20000,4,-1},
 {{"promotion","yes no","yes"},20,20000,4,-1,true,20000,4,-1},
 {{"promotion","no","yes"},20,20000,4,-1,true,20000,4,-1},
 {{"promotion","yes"},20,20000,4,-1,true,0,8,1},
 {{"promotion"," YES "},20,20000,4,-1,true,0,8,1},
 {{"promotion","yes"},19,20000,4,-1,true,20000,4,-1},
 {{"promotion","yes"},20,19999,4,-1,true,19999,4,-1},
 {{"promotion","yes"},20,20000,0,-1,true,20000,0,-1},
 {{"promotion","yes"},20,20000,8,1,true,20000,8,1},
 {{"promotion","yes no","promotion","yes"},20,20000,4,-1,true,0,8,1},
 {{"promotion","yes"},20,20000,4,-1,false,0,8,1},
}
for i,c in ipairs(cases) do local money,voc,fee=scenario_test(keyword,promote,npc,c[1],c[2],c[3],c[4],c[5],c[6]); assert(money==c[7] and voc==c[8] and fee==c[9],"case "..i) end
print("King Tibianus: 12/12 PASS")
