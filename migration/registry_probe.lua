-- Only for an isolated startup test. Never install this observer in the gameplay overlay.
if not AngelionRegistryObserver then
    AngelionRegistryObserver = true
    for _, name in ipairs({'Action','MoveEvent','Weapon','Spell','TalkAction'}) do
        local meta = _G[name]
        local data = setmetatable({}, {__mode='k'})
        for _, field in ipairs({'id','type','words','runeId','name','register'}) do
            local method = meta and meta[field]
            if type(method)=='function' then
                meta[field]=function(event,...)
                    local d = data[event] or {}
                    data[event] = d
                    if field == 'register' then
                        local file=debug.getinfo(2,'S').source:gsub('\\','/'):match('data/scripts/.*') or '?'
                        local ok=method(event,...)
                        if ok ~= false then
                            print('ANGREG|'..name..'|'..file..'|'..table.concat(d,',')..'|')
                        end
                        return ok
                    end
                    for _,arg in ipairs({...}) do
                        d[#d+1]=field..'='..tostring(arg)
                    end
                    return method(event,...)
                end
            end
        end
    end
end
