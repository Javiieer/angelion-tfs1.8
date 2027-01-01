-- Run from repository root: lua migration/check_bank_amount.lua
local file = arg[1] or 'migration/lua/bank.lua'
local callbacks={};local replies={};local players={};local operations={}
CALLBACK_GREET=1;CALLBACK_FAREWELL=2;CALLBACK_MESSAGE_DEFAULT=3
KeywordHandler={new=function() return {} end};FocusModule={new=function() return {} end}
NpcSystem={parseParameters=function() end}
NpcHandler={new=function() return {isFocused=function(_,id)return players[id]~=nil end,say=function(_,s,id)replies[id]=s end,setCallback=function(_,k,f)callbacks[k]=f end,addModule=function()end} end}
local function obj(id)
 return {getMoney=function()return 80 end,getBankBalance=function()return 70 end,getGuid=function()return id end,
 depositMoney=function(_,n)operations[#operations+1]={'deposit',id,n};return true end,
 withdrawMoney=function(_,n)operations[#operations+1]={'withdraw',id,n};return true end,
 transferMoneyTo=function(_,g,n)operations[#operations+1]={'transfer',id,n,g.guid};return true end,
 exchangeItemsExact=function(_,a,b,c,d)operations[#operations+1]={'exchange',id,a,b,c,d};return true end}
end
players[1]=obj(1);players[2]=obj(2)
Player=function(id)return players[id] end;ItemType=function(id)return {getName=function()return tostring(id) end} end
getPlayerGUIDByName=function(s)if s=='other' then return 2 end end
dofile(file)
local function say(id,s)callbacks[3](id,0,s);return replies[id] end
local function reset(id)callbacks[1](id) end
local function check(cond)assert(cond)end
local invalid = {'0', tostring(4294967296), 'yes'}
for _, code in ipairs({32, 43, 45, 46, 65, 101}) do
 local separator = string.char(code)
 invalid[#invalid + 1] = '1' .. separator .. '2'
end
for _,input in ipairs(invalid) do
 reset(1);check(say(1,'deposit')=='How many?');check(say(1,input)=='Invalid amount.');local n=#operations;say(1,'yes');check(#operations==n)
end
for _,op in ipairs({'deposit','withdraw','transfer','change gold','change crystal'}) do
 reset(1);check(say(1,op)=='How many?');check(say(1,'1' .. string.char(46) .. '2')=='Invalid amount.');local n=#operations;say(1,'yes');check(#operations==n)
end
reset(1);check(say(1,'deposit 10')=='Confirm deposit of 10 gold?');check(say(1,'yes')=='Done.');check(operations[#operations][3]==10)
reset(1);check(say(1,'withdraw')=='How many?');check(say(1,'  12  ')=='Confirm withdraw of 12 gold?');check(say(1,'yes')=='Done.');check(operations[#operations][3]==12)
reset(1);check(say(1,'deposit all')=='Confirm deposit of 80 gold?');check(say(1,'yes')=='Done.');check(operations[#operations][3]==80)
reset(1);check(say(1,'transfer 5')=='Who should receive the gold?');check(say(1,'other')=='Confirm transfer of 5 gold to other?');check(say(1,'yes')=='Done.');check(operations[#operations][4]==2)
reset(1);check(say(1,'change platinum')=='Change platinum to {gold} or {crystal}?');check(say(1,'gold')=='How many?');check(say(1,'2'):match('^Exchange 2 '));check(say(1,'yes')=='Done.');check(operations[#operations][4]==2 and operations[#operations][6]==200)
reset(1);check(say(1,'change platinum')=='Change platinum to {gold} or {crystal}?');check(say(1,'crystal')=='How many?');check(say(1,'2'):match('^Exchange 200 '));check(say(1,'yes')=='Done.')
reset(1);check(say(1,'deposit 8')=='Confirm deposit of 8 gold?');check(say(2,'withdraw 3')=='Confirm withdraw of 3 gold?');check(say(1,'no')=='Cancelled.');check(say(2,'yes')=='Done.');check(operations[#operations][2]==2)
reset(1);say(1,'deposit 4');callbacks[2](1);local n=#operations;say(1,'yes');check(#operations==n)
print('PASS malformed amount rejection, no stale confirmation, classic valid routes, denomination/transfer/actor isolation')
