local function scenario(path, messages)
 local values,callbacks,focused = {},{},true
 local npc={}
 function npc:isFocused() return focused end
 function npc:setCallback(k,v) callbacks[k]=v end
 function npc:setMessage() end
 function npc:addModule() end
 function npc:say() end
 local env=setmetatable({
  KeywordHandler={new=function() return {} end},NpcHandler={new=function()return npc end},
  NpcSystem={parseParameters=function()end},FocusModule={new=function()return{}end},
  CALLBACK_GREET=1,CALLBACK_MESSAGE_DEFAULT=2,MESSAGE_GREET=3,TRUE=true,
  getPlayerStorageValue=function(cid,k) return values[cid] or -1 end,
  setPlayerStorageValue=function(cid,k,v) assert(k==8647); values[cid]=v end,
  msgcontains=function(msg,key) if msg==nil or key==nil then return false end; msg,key=msg:lower(),key:lower(); if msg==key then return true end; return msg:find(key) and not msg:find("(%w+)"..key) end,
  _G={}
 },{__index=_G})
 env.Angelion18={environment=function()return env end}
 assert(load(path,'test','t',env))()
 callbacks[1](1)
 for _,msg in ipairs(messages) do
  if msg=="GREETING" then callbacks[1](1)
  else assert(callbacks[2](1,1,msg)) end
 end
 return values[1] or -1
end

local source=assert(io.open(assert(arg[1],"usage: lua migration/check_chrak.lua <generated-zaoarena.lua>"),"rb"))
local bytes=source:read("*a"); source:close()
local cases={
 {{"battle","no","yes"},-1},
 {{"battle","yes no"},-1},
 {{"battle","yes no","yes"},-1},
 {{"battle","yes"},1},
 {{"yes"},-1},
 {{"battle","GREETING","yes"},-1},
 {{"battle","rulez","yes"},-1},
 {{"battle","no","battle","yes"},1},
}
for i,c in ipairs(cases) do assert(scenario(bytes,c[1])==c[2],"case "..i) end
print("Chrak: 8/8 PASS")
