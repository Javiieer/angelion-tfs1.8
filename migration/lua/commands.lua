-- Angelion donor: money.lua, pvp.lua, spells.lua (GPL-3.0).
local money = TalkAction("!q")
function money.onSay(player, words, param)
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "You have " .. player:getMoney() .. " gold.")
    return false
end
money:register()

local worlds = {
    [WORLD_TYPE_NO_PVP] = "No-PVP",
    [WORLD_TYPE_PVP] = "PVP",
    [WORLD_TYPE_PVP_ENFORCED] = "PVP-Enforced",
}
local pvp = TalkAction("!pvp")
function pvp.onSay(player, words, param)
    if param and param:lower()=="info" then
        local lines={}
        for _,name in ipairs({"PZ_LOCKED","PROTECTION_LEVEL","WHITE_SKULL_TIME","KILLS_TO_RED","FRAG_TIME","KILLS_TO_BLACK"}) do
            lines[#lines+1]=name.."  "..configManager.getNumber(configKeys[name])
        end
        lines[#lines+1]="FREE_PREMIUM  "..tostring(configManager.getBoolean(configKeys.FREE_PREMIUM))
        player:popupFYI(table.concat(lines,"\n"))
        return false
    end
    local world = worlds[Game.getWorldType()]
    if world then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "World type is currently set to " .. world .. ".")
    end
    return false
end
pvp:separator(" ")
pvp:register()

local spellList = TalkAction("!spell")
function spellList.onSay(player, words, param)
    local spells = {}
    for _, spell in ipairs(player:getInstantSpells()) do
        if spell.level > 0 then
            spells[#spells + 1] = spell
        end
    end
    table.sort(spells, function(a, b)
        return a.level == b.level and a.words < b.words or a.level < b.level
    end)
    local lines, previousLevel = {}, nil
    for _, spell in ipairs(spells) do
        if spell.level ~= previousLevel then
            if previousLevel then lines[#lines + 1] = "" end
            lines[#lines + 1] = "Spells for Level " .. spell.level
            previousLevel = spell.level
        end
        local mana = spell.manapercent > 0 and (spell.manapercent .. "%") or spell.mana
        lines[#lines + 1] = " " .. spell.words .. " - " .. spell.name .. " : " .. mana
    end
    -- Donor OTB server id 2175 -> client id 648 (nature magic spellbook).
    player:showTextDialog(648, #lines > 0 and table.concat(lines, "\n") or "No spells available.", false)
    return false
end
spellList:register()
