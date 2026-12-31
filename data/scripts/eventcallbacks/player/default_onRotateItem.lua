local event = Event()

function event.onRotateItem(player, item)
	local oldId = item:getId()
	local newId = item:getType():getRotateTo()
	if newId == 0 then return end

	-- These two orientations are the same charged object, not a recharge.
	if oldId == 9034 or oldId == 9039 then
		local expected = oldId == 9034 and 9039 or 9034
		local remaining = item:getAttribute(ITEM_ATTRIBUTE_DURATION)
		if newId ~= expected or type(remaining) ~= "number" or remaining <= 0 then return end
		if item:transform(newId) and item:getId() == newId then
			item:setAttribute(ITEM_ATTRIBUTE_DURATION, remaining)
		end
		return
	end

	if newId ~= 0 then item:transform(newId) end
end

event:register()
