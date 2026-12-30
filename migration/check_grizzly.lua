local script, tasks = ...
Angelion18 = {tasks=assert(load(tasks))()}
local cb, active, player, messages
KeywordHandler={new=function()return {} end}
NpcHandler={new=function()return {
    isFocused=function()return active end,
    say=function(self,msg,cid) assert(cid==42);messages[#messages+1]=msg end,
    setCallback=function(self,_,fn)cb=fn end,
    addModule=function()end,
}end}
NpcSystem={parseParameters=function()end};FocusModule={new=function()return {} end}; CALLBACK_MESSAGE_DEFAULT=1
Player=function(cid)assert(cid==42);return player end
msgcontains=function(msg,needle)return msg:find(needle,1,true)~=nil end
assert(load(script))()
local tests=0
local function fixture(index, count, room)
 local task=Angelion18.tasks[index]
 messages={};active=true
 local c={ [3031]=9,[3035]=3,[3043]=1 }
 local st={ [64521]=index,[32150]=0,[14501]=0,[14502]=0,[14503]=1,[task.started]=1,[task.total]=count }
 local p={coins=c,st=st,xp=0,room=room,added={},removed={},quarantined=false}
 function p:getStorageValue(k)return self.st[k] or -1 end
 function p:setStorageValue(k,v)self.st[k]=v end
 function p:addExperience(n,show)assert(show);self.xp=self.xp+n end
 function p:getItemCount(id)return self.coins[id] or 0 end
 function p:getFreeCapacity()return self.room end
 function p:isPersistenceQuarantined()return self.quarantined end
 function p:quarantinePersistence(stage)assert(stage=='grizzly-reward-rollback');self.quarantined=true;return true end
 function p:addItemExact(id,n)
  self.added[#self.added+1]={id,n}
  assert(n>0 and not self.quarantined)
  if self.failId==id then return false end
  if self.room<10*n then return false end
  self.room=self.room-10*n
  self.coins[id]=self.coins[id]+n
  if self.partialId==id then self.coins[id]=self.coins[id]-1;self.room=self.room+10;return false end
  return true
 end
 function p:removeItem(id,n)
  self.removed[#self.removed+1]={id,n}
  if self.failRollback then return false end
  if self.coins[id]<n then return false end
  self.coins[id]=self.coins[id]-n;self.room=self.room+n*10;return true
 end
 function p:addMoney()error('unsafe floor fallback called') end
 player=p;return p,task
end
local function expectNoProgress(p,t,index)
 assert(p.st[64521]==index and p.st[t.started]==1 and p.xp==0)
 assert(p.st[32150]==0 and p.st[14501]==0 and p.st[14502]==0)
 assert(not t.flag or not p.st[t.flag])
 assert(not t.boss or not p.st[t.boss+100])
 assert(p.coins[3031]==9 and p.coins[3035]==3 and p.coins[3043]==1)
end
local function expectProgress(p,t,index)
 assert(p.st[64521]==index+1 and p.st[t.started]==2 and p.xp==(t.experience or 0))
 local money=t.money or 0
 assert(p.coins[3043]==1+math.floor(money/10000))
 assert(p.coins[3035]==3+math.floor(money%10000/100))
 assert(p.coins[3031]==9+money%100)
 assert(p.st[32150]==(t.points or 0) and p.st[14501]==(t.points or 0))
 assert(not t.flag or p.st[t.flag]==1)
 assert(not t.boss or p.st[t.boss+100]==1)
 assert(messages[#messages]=='Task '..index..' completed! Good job.'..(t.boss and ' You can now enter the boss room.' or ''))
end
for index,t in ipairs(Angelion18.tasks) do
 local p=fixture(index,t.limit,100000)
 assert(cb(42,4,'report'));expectProgress(p,t,index)
 local c1,c2,c3,xp=p.coins[3031],p.coins[3035],p.coins[3043],p.xp
 assert(cb(42,4,'report'));assert(p.coins[3031]==c1 and p.coins[3035]==c2 and p.coins[3043]==c3 and p.xp==xp and p.st[64521]==index+1);tests=tests+1
 p=fixture(index,t.limit-1,100000);assert(cb(42,4,'report'));expectNoProgress(p,t,index);assert(#p.added==0);tests=tests+1
 if t.money then
  p=fixture(index,t.limit,0);assert(cb(42,4,'report'));expectNoProgress(p,t,index);assert(#p.added==0 and messages[#messages]=='Please make room for your reward.');tests=tests+1
 end
end
local p,t=fixture(2,Angelion18.tasks[2].limit,100000);p.failId=3031
assert(cb(42,4,'report'));expectNoProgress(p,t,2);assert(#p.added==2 and p.added[1][1]==3035 and p.added[1][2]==2 and p.added[2][1]==3031 and p.added[2][2]==50);assert(#p.removed==1 and p.removed[1][1]==3035 and p.removed[1][2]==2);tests=tests+1
p.failId=nil;assert(cb(42,4,'report'));expectProgress(p,t,2);tests=tests+1
p,t=fixture(2,Angelion18.tasks[2].limit,100000);p.partialId=3031;assert(cb(42,4,'report'));expectNoProgress(p,t,2);assert(#p.removed==2);tests=tests+1
p,t=fixture(2,Angelion18.tasks[2].limit,100000);p.failId=3031;p.failRollback=true;assert(cb(42,4,'report'));assert(p.quarantined and p.st[64521]==2 and p.st[t.started]==1 and p.xp==0);assert(cb(42,4,'report'));assert(p.st[64521]==2 and p.xp==0);tests=tests+1
p,t=fixture(2,Angelion18.tasks[2].limit,519);assert(cb(42,4,'report'));expectNoProgress(p,t,2);assert(#p.added==0);tests=tests+1
p,t=fixture(2,Angelion18.tasks[2].limit,520);assert(cb(42,4,'report'));expectProgress(p,t,2);assert(p.room==0);tests=tests+1
p,t=fixture(6,Angelion18.tasks[6].limit,100000);p.failId=3035;assert(cb(42,4,'report'));expectNoProgress(p,t,6);tests=tests+1
p,t=fixture(1,100,100000);active=false;assert(not cb(42,4,'report'));expectNoProgress(p,t,1);assert(#p.added==0);tests=tests+1
p,t=fixture(1,100,100000);p.st[t.started]=-1;assert(cb(42,4,'report'));assert(p.st[64521]==1 and p.st[t.started]==-1 and p.xp==0 and #p.added==0);tests=tests+1
return tests
