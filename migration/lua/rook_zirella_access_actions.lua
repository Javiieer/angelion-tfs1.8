local access=dofile('data/angelion/rook_zirella_access.lua')
local chest=Action()
function chest.onUse(player,item,fromPosition,target,toPosition,isHotkey)
    return access.chest(player,item,fromPosition)
end
assert(chest:position(Position(32059,32265,7)), "Zirella shovel chest position failed")
assert(chest:position(Position(32067,32264,8)), "Zirella rope chest position failed")
assert(chest:register(),'Zirella chest positions failed')
local rope=Action()
rope.onUse=access.rope
rope:id(7884)
assert(rope:register(),'Zirella tutorial rope registration failed')
