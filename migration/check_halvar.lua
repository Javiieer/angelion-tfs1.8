local function scenario_test(keyword_source,npc_source,scenario,level,money,arena,fee)
 local storage={[42355]=arena,[42351]=fee}
 local env=setmetatable({_G={}}, {__index=_G})
 local handler
 assert(load(keyword_source,'keyword','t',env))()
 local h={}
 function h:isFocused() return true end
 function h:say() end
 function h:resetNpc(cid) handler:reset(cid) end
 function h:setMessage() end
 function h:addModule() end
 env.NpcHandler={new=function(_,k) handler=k;return h end}
 env.NpcSystem={parseParameters=function()end}
 env.FocusModule={new=function()return{}end}
 env.Angelion18={environment=function()return env end}
 env.getPlayerStorageValue=function(_,k)return storage[k] or -1 end
 env.setPlayerStorageValue=function(_,k,v) storage[k]=v end
 env.getPlayerLevel=function()return level end
 env.getPlayerMoney=function()return money end
 env.doPlayerRemoveMoney=function(_,cost) if money<cost then return false end money=money-cost;return true end
 assert(load(npc_source,'npc','t',env))()
 for _,s in ipairs(scenario) do handler:processMessage(1,s) end
 return money,storage[42351]
end

local function read_file(path) local f=assert(io.open(path,"rb")); local bytes=f:read("*a"); f:close(); return bytes end
local keyword=read_file(assert(arg[1],"usage: lua migration/check_halvar.lua <keywordhandler.lua> <generated-Halvar.lua>"))
local npc=read_file(assert(arg[2]))
local cases={
 {{"arena","yes no"},30,1000,0,-1,1000,-1},
 {{"arena","yesterday"},30,1000,0,-1,1000,-1},
 {{"arena","yes no","yes"},30,1000,0,-1,1000,-1},
 {{"arena","no","yes"},30,1000,0,-1,1000,-1},
 {{"arena","yes"},30,1000,0,-1,0,1},
 {{"arena"," YES "},30,1000,0,-1,0,1},
 {{"arena","yes"},29,1000,0,-1,1000,-1},
 {{"arena","yes"},30,999,0,-1,999,-1},
 {{"fight","yes"},50,5000,1,-1,0,1},
 {{"fight","yes"},80,10000,2,-1,0,1},
 {{"arena","yes"},100,20000,3,-1,20000,-1},
 {{"arena","yes"},30,1000,0,1,1000,1},
 {{"arena","yes no","arena","yes"},30,1000,0,-1,0,1},
}
for i,c in ipairs(cases) do local money,fee=scenario_test(keyword,npc,c[1],c[2],c[3],c[4],c[5]); assert(money==c[6] and fee==c[7],"case "..i) end
print("Halvar: 13/13 PASS")
