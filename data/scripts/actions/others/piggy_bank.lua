local action = Action()

function action.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	-- Keep the original single draw and denominations, but never put an
	-- uncarried reward on the floor or break the piggy bank before delivery.
	local broken = math.random(6) == 1
	local coin = broken and ITEM_GOLD_COIN or ITEM_PLATINUM_COIN
	local before = player:getItemCount(coin)
	if not player:addItemExact(coin, 1) then
		player:sendCancelMessage(RETURNVALUE_NOTENOUGHROOM)
		return true
	end
	if broken then
		item:transform(2996)
		if item:getId() ~= 2996 then
			if not player:removeItem(coin, 1) or player:getItemCount(coin) ~= before then
				player:quarantinePersistence("piggy-bank-reward-rollback")
			end
			player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
			return true
		end
		item:getPosition():sendMagicEffect(CONST_ME_POFF)
		player:addAchievementProgress("Allowance Collector", 50)
	else
		item:getPosition():sendMagicEffect(CONST_ME_SOUND_YELLOW)
	end
	return true
end

action:id(2995)
action:register()
