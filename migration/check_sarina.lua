local source=assert(arg[1], "usage: lua migration/check_sarina.lua data/scripts/actions/quests/angelion_thieves_sarina.lua")
local act={}
Action=function()
 local t={positions={}}
 t.position=function(s,pos)table.insert(s.positions,pos)end
 t.id=function(s,id)s.cid=id end
 t.register=function(s)table.insert(act,s)end
 return t
end
Position=function(x,y,z)return{x=x,y=y,z=z}end
Tile=function(p)return true end
MESSAGE_EVENT_ADVANCE=1
Storage=nil
local q,m=1279985507,1492493519
local c=0
local function ck(v,msg)assert(v,msg);c=c+1 end
dofile(source)
ck(#act==2 and #act[1].positions==2 and act[2].cid==7889,"registration without Storage")
local p={s={[q]=2,[m]=1},v=0}
p.getStorageValue=function(s,k)return s.s[k]end
p.setStorageValue=function(s,k,v)if not s.failState then s.s[k]=v end end
p.sendTextMessage=function()end
p.sendCancelMessage=function()end
p.isPzLocked=function(s)return s.locked end
p.teleportTo=function(s,pos)s.pos=pos end
p.addItem=function(s,id,n,drop)assert(id==227 and n==1 and not drop);if s.full then return nil end;s.v=s.v+1;return {remove=function()s.v=s.v-1;return true end} end
local tool={n=2,getId=function()return 7889 end,getTopParent=function()return p end,remove=function(s,n)s.n=s.n-n;return true end}
local target={getId=function()return 7892 end,isItem=function()return true end,getPosition=function()return Position(32337,31812,6) end}
local function use(t,x) return act[2].onUse(p,t or tool,nil,x or target,nil,false) end
local oldrandom=math.random
math.random=function(n)return 30 end
ck(use() and p.s[m]==2 and p.v==1 and tool.n==2,"success boundary 30, lockpick survives")
ck(use() and p.v==1 and tool.n==2,"duplicate")
p.s[m]=1;p.full=true;ck(use() and p.s[m]==1 and p.v==1,"full bag no reward");p.full=false
p.failState=true;ck(use() and p.s[m]==1 and p.v==1,"failed storage removes vase");p.failState=false
math.random=function(n)return 31 end
ck(use() and p.s[m]==1 and tool.n==1,"failure boundary 31 consumes one")
p.s[q]=3;ck(use() and tool.n==1,"wrong quest no debit");p.s[q]=2
local wrong={getId=function()return 7892 end,isItem=function()return true end,getPosition=function()return Position(32337,31813,6)end}
ck(not use(tool,wrong) and tool.n==1,"wrong coordinates")
local other={getId=function()return 7889 end,getTopParent=function()return {}end}
ck(not use(other) and tool.n==1,"foreign pick")
local vine={getId=function()return 7890 end,getPosition=function()return Position(32337,31814,7)end}
ck(act[1].onUse(p,vine) and p.pos.x==32336 and p.pos.y==31813 and p.pos.z==6,"up")
local win={getId=function()return 7891 end,getPosition=function()return Position(32337,31814,6)end}
ck(act[1].onUse(p,win) and p.pos.x==32337 and p.pos.y==31815 and p.pos.z==7,"down")
p.locked=true;ck(act[1].onUse(p,vine) and p.pos.z==7,"PZ lock")
math.random=oldrandom
print("PASS",c,"Sarina checks")
