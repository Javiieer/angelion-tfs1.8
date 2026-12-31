local blessings = {
	"Twist of Fate", "Spiritual Shielding", "Embrace of Tibia",
 "Fire of the Suns", "Wisdom of Solitude", "Spark of the Phoenix"
}

local checkBless = Action()

function checkBless.onUse(player, item, fromPosition, target, toPosition,
                          isHotkey)
	local message = {"Received blessings:"}
	for i, blessing in pairs(blessings) do
		if player:hasBlessing(i) then message[#message + 1] = blessing end
	end

	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, #message == 1 and
		                       "No blessings received." or table.concat(message, '\n'))
	return true
end

checkBless:id(11468, 6561)
checkBless:register()
