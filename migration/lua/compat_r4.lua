-- Scoped adapters for the parts of the 0.4 libraries still used by Angelion.
local Queue={}
Queue.__index=Queue
function Queue:new(handler) return setmetatable({handler=handler,customers={}},self) end
function Queue:setHandler(handler) self.handler=handler end
function Queue:peek() return self.customers[1] end
function Queue:empty() return #self.customers==0 end
function Queue:getSize() return #self.customers end
function Queue:isInQueue(cid)
    for _,id in ipairs(self.customers) do if id==cid then return true end end
    return false
end
function Queue:push(cid)
    if not Player(cid) or self:isInQueue(cid) then return false end
    self.customers[#self.customers+1]=cid
    return true
end
function Queue:pop() return table.remove(self.customers,1) end
function Queue:canGreet(cid)
    return self.handler and Player(cid) and self.handler:isInRange(cid) and not self.handler:isFocused(cid)
end
function Queue:greet(cid) return self.handler:greet(cid) end
function Queue:greetNext(callback)
    while not self:empty() do
        local cid=self:pop()
        if self:canGreet(cid) and (not callback or callback(cid)) then
            self:greet(cid)
            return true
        end
    end
    return false
end

local function install(api,client)
    api.Queue=Queue
    api.TRUE,api.FALSE=true,false
    api.TALKTYPE_ORANGE_1,api.TALKTYPE_ORANGE_2=TALKTYPE_MONSTER_SAY,TALKTYPE_MONSTER_YELL
    api.TALKTYPE_MONSTER=TALKTYPE_MONSTER_SAY
    api.ITEM_MECHANICAL_FISH,api.ITEM_NAIL,api.ITEM_MECHANICAL_FISHING_ROD=10224,8309,10223
    api.comparePos=api.doComparePositions
    api.isNumber=function(value) return tonumber(value)~=nil end
    api.isPlayerPremiumCallback=function(cid)
        local player=Player(cid)
        return player and player:isPremium() or false
    end
    api.getNpcPos=function() return getCreaturePosition(getNpcCid()) end
    api.getNpcDistanceToCreature=function(cid)
        local target=Creature(cid)
        if not target then return -1 end
        local pos=api.getNpcPos()
        local other=target:getPosition()
        if pos.z~=other.z then return -1 end
        return math.max(math.abs(pos.x-other.x),math.abs(pos.y-other.y))
    end
    api.getItemPluralNameById=function(sid) return ItemType(client(sid)):getPluralName() end
    api.getItemArticleById=function(sid) return ItemType(client(sid)):getArticle() end
    api.isItemStackable=function(sid) return ItemType(client(sid)):isStackable() end
    api.getItemDescriptions=function(sid) return getItemDescriptions(client(sid)) end
    api.getPlayerVocationName=function(cid) return Player(cid):getVocation():getName() end
    api.getPlayerGroupName=function(cid) return Player(cid):getGroup():getName() end
    api.getPlayerMasterPos=function(cid) return Player(cid):getTown():getTemplePosition() end
    api.destroyItem=function(cid,thing,pos)
        local player=Player(cid)
        local target=thing and thing.uid and thing.uid>65535 and Item(thing.uid)
        if not player or not target or target:getActionId()~=0 or not pos or pos.x==CONTAINER_POSITION then return false end
        return destroyItem(player,target,Position(pos))
    end
end
return install
