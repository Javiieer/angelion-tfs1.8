local switch=Action()
function switch.onUse(_,item)
    local result=changes[item:getId()]
    return result and item:transform(result) or false
end
for id in pairs(changes) do switch:id(id) end
assert(switch:register())
