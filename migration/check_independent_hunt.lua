local baseline,candidate,tasks=...
Angelion18={tasks=assert(load(tasks))()}
MESSAGE_EVENT_ADVANCE=1
local event
function CreatureEvent(name)local t={register=function()end};if name=='AngelionHunt' then event=t end;return t end
local function run(script,initial,name,opts)
 opts=opts or {};assert(load(script))();local s={};for k,v in pairs(initial)do s[k]=v end
 local writes,messages={},{}
 local player={isPlayer=function()return not opts.notPlayer end,getStorageValue=function(_,k)return s[k] or -1 end,setStorageValue=function(_,k,v)s[k]=v;writes[k]=(writes[k] or 0)+1 end,sendTextMessage=function(_,_,msg)messages[#messages+1]=msg end}
 local target={isMonster=function()return not opts.notMonster end,getMaster=function()return opts.summon and {} or nil end,getName=function()return name end}
 assert(event.onKill(player,target)==true)
 return s,writes,messages
end
local function eq(a,b)
 for k,v in pairs(a)do assert(b[k]==v,k)end
 for k,v in pairs(b)do assert(a[k]==v,k)end
end
local n=0
local function unchanged(initial,mob,opts)
 local a,w=run(candidate,initial,mob,opts);eq(a,initial);assert(next(w)==nil);n=n+1
end
local families={{14003,4000,{'necromancer','priestess'}},{14004,5000,{'minotaur','minotaur archer','minotaur guard','minotaur mage'}}}
for _,f in ipairs(families)do local key,cap,names=table.unpack(f)
 for _,mob in ipairs(names)do
  for _,start in ipairs({0,cap-1})do
   local a,w=run(candidate,{[key]=start},mob:upper());eq(a,{[key]=start+1});eq(w,{[key]=1});n=n+1
  end
  unchanged({},mob);unchanged({[key]=cap},mob);unchanged({[key]=cap+1},mob);unchanged({[key]=0},mob,{summon=true});unchanged({[key]=0},mob,{notPlayer=true});unchanged({[key]=0},mob,{notMonster=true})
 end
end
-- 48 checks. Exact previous active Grizzly journal/total behavior, including
-- minotaur variants not accepted in its original Grizzly family.
local function same(initial,mob)
 local old,ow,om=run(baseline,initial,mob);local new,nw,nm=run(candidate,initial,mob);eq(old,new);eq(ow,nw);eq(om,nm);n=n+1
end
local m={[64521]=27,[1536]=1,[65026]=21,[14004]=21,[15070]=21}
for _,name in ipairs({'minotaur','minotaur archer','minotaur guard','minotaur mage'})do same(m,name)end
local l={[64521]=28,[1537]=1,[65027]=31,[14003]=31,[15071]=31}
same(l,'necromancer');same(l,'priestess')
-- Raymond's exact previous direct writer including all six original species.
for _,name in ipairs({'pirate buccaneer','pirate corsair','pirate cutthroat','pirate ghost','pirate marauder','pirate skeleton'})do same({[14005]=8},name)end
-- An unrelated active Grizzly task cannot suppress a valid independent counter.
local a,w=run(candidate,{[64521]=1,[1510]=1,[65000]=0,[14003]=5,[14004]=2},'necromancer')
assert(a[14003]==6 and a[14004]==2 and a[65000]==0);eq(w,{[14003]=1});n=n+1
-- Grizzly 29's separate journal/total can increment alongside independent Lugri.
local b,bw=run(candidate,{[64521]=29,[1538]=1,[65028]=0,[14003]=5},'priestess')
assert(b[65028]==1 and b[15074]==1 and b[14003]==6);eq(bw,{[65028]=1,[15074]=1,[14003]=1});n=n+1
unchanged({[14003]=0},'minotaur')
unchanged({[14004]=0},'priestess')
unchanged({[14003]=0,[14004]=0,[14005]=0},'rat')
same({[64521]=27,[1536]=1,[65026]=5000,[14004]=5000,[15070]=5000},'minotaur')
same({[64521]=28,[1537]=1,[65027]=4000,[14003]=4000,[15071]=4000},'priestess')
return n
