-- Compatibility local to converted modules, using the 1.8 result API.
local function attach(api, class)
    local resultType=class()
    resultType:setAttributes({id=-1,query=""})
    function resultType:getID() return self.id end
    function resultType:setID(id) self.id=id end
    function resultType:getQuery() return self.query end
    function resultType:setQuery(query) self.query=query end
    function resultType:free()
        if self.id==-1 then return false end
        local id=self.id
        self.id,self.query=-1,""
        return result.free(id)
    end
    function resultType:create(query)
        if self.id~=-1 then self:free() end
        self.query=query
        self.id=db.storeQuery(query) or -1
        return self.id
    end
    function resultType:next()
        return self.id~=-1 and result.next(self.id)
    end
    function resultType:getRows(release)
        if self.id==-1 then return 0 end
        local query,count=self.query,1
        while self:next() do count=count+1 end
        self:free()
        -- Old getRows reopens the cursor. Do not repeat a non-SELECT statement.
        if not release and query:lower():match("^%s*select%s") then self:create(query) end
        return count
    end
    resultType.numRows=resultType.getRows
    for old,current in pairs({getDataInt="getNumber",getDataLong="getNumber",
                               getDataString="getString",getDataStream="getStream"}) do
        resultType[old]=function(self,field)
            assert(self.id~=-1,"Result is not set")
            return result[current](self.id,field)
        end
    end
    api.Result=resultType
    api.db=setmetatable({getResult=function(query)
        if type(query)~="string" then return nil end
        local cursor=resultType:new()
        cursor:create(query)
        return cursor
    end},{__index=db})
end

-- TFS stores the first IPv4 octet in the low byte. Use one byte order in both directions.
local function parse(text,wildcards)
    local a,b,c,d=text:match("^([^.]+)%.([^.]+)%.([^.]+)%.([^.]+)$")
    if not d then return nil end
    local address,mask=0,0
    for i,part in ipairs({a,b,c,d}) do
        if not (wildcards and (part=="x" or part=="*")) then
            if not part:match("^%d%d?%d?$") or tonumber(part)>255 then return nil end
            local shift=(i-1)*8
            address=address | (tonumber(part)<<shift)
            mask=mask | (255<<shift)
        end
    end
    return address,mask
end

return function(api,class)
    attach(api,class)
    function api.doConvertIpToInteger(text)
        if type(text)~="string" then return 0,0 end
        local base,subnet=text:match("^([^:]+):([^:]+)$")
        local ip,mask=parse(base or text,not subnet)
        if subnet then mask=parse(subnet,false) end
        if not ip or not mask then return 0,0 end
        return ip,mask
    end
    function api.doConvertIntegerToIp(address,mask)
        local ip=Game.convertIpToString(address & 0xffffffff)
        if mask==nil or mask==0xffffffff then return ip end
        local bytes={}
        for i=0,3 do
            local byte=(mask>>(i*8)) & 255
            if byte~=0 and byte~=255 then
                return ip..":"..Game.convertIpToString(mask & 0xffffffff)
            end
            bytes[i+1]=byte==0 and "*" or (address>>(i*8)) & 255
        end
        return table.concat(bytes,".")
    end
    function api.doRevertIp(text)
        if not parse(text,false) then return nil end
        local a,b,c,d=text:match("^(%d+)%.(%d+)%.(%d+)%.(%d+)$")
        return table.concat({d,c,b,a},".")
    end
end
