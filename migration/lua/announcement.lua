-- Angelion donor: data/globalevents/scripts/autobroadcast.lua (GPL-3.0).
local information = GlobalEvent("AngelionInformation")
function information.onThink(interval)
    Game.broadcastMessage("Information: Global Server espero y lo disfruten y recuerden invitar a sus amigos :D.", MESSAGE_STATUS_CONSOLE_ORANGE)
    return true
end
information:interval(900000)
information:register()
