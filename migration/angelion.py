"""Build an isolated Angelion QA overlay for Mateuzkl TFS 1.8 (8.60)."""
import argparse
import collections
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET
import zipfile

from convert_otbm_clientid import catalog
import mechanisms as mech

ROOT = Path(__file__).resolve().parents[1]
LUA = ROOT / 'migration/lua'
INDEX = json.loads((ROOT/'docs/angelion-map.json').read_text('utf8'))
STAGE = ROOT/'qa/actions-movements/data/scripts'
HEADER = '-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'


def write(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content.rstrip()+'\n', encoding='utf8', newline='\n')


def decode(raw):
    try:
        return raw.decode('utf-8-sig')
    except UnicodeDecodeError:
        return raw.decode('cp1252', 'replace')


def lua_table(values):
    if isinstance(values, (list, tuple)):
        return '{' + ', '.join(map(lua_table, values)) + '}'
    if isinstance(values, dict):
        return '{' + ', '.join('['+lua_table(k)+'] = '+lua_table(v) for k, v in values.items()) + '}'
    return json.dumps(values, ensure_ascii=False)


def selectors(t):
    for k, att in [('uid', 'uniqueid'), ('aid', 'actionid'), ('id', 'itemid')]:
        text = t.get(att, t.get('from'+k, t.get('id') if k == 'id' else None))
        if text:
            for chunk in text.split(';'):
                limits = chunk.split('-')
                yield from ((k, n) for n in range(int(limits[0]), int(t.get('to'+k, limits[-1]))+1))


def source_name(t):
    return t.get('script') or (t.get('value') if t.get('event') == 'script' else None)


def native_uid_table_keys(lua, source, table_name):
    # Evaluate the trusted stock table in an empty environment; if the table
    # cannot be resolved, fail generation rather than silently shadowing it.
    read = lua.eval("""function(code, name)
        local env = {}
        local chunk = assert(load(code, '@native_uid_table', 't', env))
        chunk()
        local definitions = assert(env[name], name .. ' missing')
        assert(type(definitions) == 'table', name .. ' is not a table')
        local keys = {}
        for k in pairs(definitions) do
            assert(type(k) == 'number' and k == math.floor(k) and k > 0,
                name .. ' contains a non-numeric UID')
            keys[#keys + 1] = k
        end
        return keys
    end""")
    return {int(k) for k in read(source, table_name).values()}


def mapped_aid2000_root_uids(index, claimed):
    # The active AID2000 route owns its exact map anchors. Prefer the specific
    # stock UID table where it actually defines the same UID; broad empty
    # ranges must not swallow mapped generic reward containers.
    if ('Use', 'aid', 2000) not in claimed:
        return set()
    aids = collections.Counter((tuple(p), cid) for p, cid in index.get('aid', {}).get('2000', []))
    owners = collections.defaultdict(list)
    for uid, anchors in index.get('uid', {}).items():
        for p, cid in anchors:
            owners[tuple(p), cid].append(int(uid))
    return {uids[0] for anchor, uids in owners.items()
            if aids[anchor] == 1 and len(uids) == 1
            and len(index['uid'][str(uids[0])]) == 1}


class Port:
    def __init__(self, destination, target):
        from lupa.lua55 import LuaRuntime
        self.lua = LuaRuntime()
        self.z = zipfile.ZipFile(ROOT/'artifacts/datapack-original.zip')
        self.names = {n.lower(): n for n in self.z.namelist()}
        self.destination = destination
        self.data = destination/'data'
        self.target = target
        self.files = {n: 'Pendiente' for n in self.z.namelist() if n.endswith('.lua')}
        self.events = []
        self.npcs = {}
        self.messages = []
        old = catalog(self.z.read('data/items/items.otb'), False)
        new = catalog((target/'items/items.otb').read_bytes(), True)
        self.ids = {i: v[0] for i, v in sorted(old.items()) if v[0] in new}
        self.quests = []
        self.claimed = set()

    def source(self, name):
        return decode(self.z.read(self.names[name.lower()])).replace('\r', '')

    def output(self, rel, code):
        self.lua.compile(code, name=str(rel))
        write(self.data/rel, code)

    def convert(self, value):
        sid = int(value)
        if sid not in self.ids:
            raise ValueError(f'ítem {sid} sin ClientID')
        return str(self.ids[sid])

    def npc_script(self, name):
        code = self.source(name).replace(r"I\m the captain", "I am the captain")
        code = code.replace('getVocationInfo(v).name', 'Vocation(v):getName()')
        code = code.replace('NPCHANDLER_CONVBEHAVIOR == CONVERSATION_DEFAULT and 0 or cid', 'cid')
        code = code.replace('NPCHANDLER_CONVBEHAVIOR == CONVERSATION_PRIVATE and 0 or cid', 'cid')
        if name in ('data/npc/scripts/Herbert.lua', 'data/npc/scripts/Carina.lua',
                    'data/npc/scripts/Chantalle.lua'):
            assert 'NpcSystem.parseParameters' in code and 'FocusModule:new()' in code
            assert 'setPlayerStorageValue' not in code and 'setStorageValue' not in code
            return HEADER + (LUA/'thieves_fishnapping_npc.lua').read_text('utf8')
        if name == 'data/npc/scripts/Oswald.lua':
            assert 'NpcSystem.parseParameters' in code and 'FocusModule:new()' in code
            assert 'setPlayerStorageValue' not in code and 'setStorageValue' not in code
            return HEADER + (LUA/'oswald.lua').read_text('utf8')
        if name == 'data/npc/scripts/Dorian.lua':
            # The default TFS NPC is greeting-only. Restore the first guild
            # mission without enabling the separate Crystal NPC profile.
            assert 'NpcSystem.parseParameters' in code and 'FocusModule:new()' in code
            assert 'setPlayerStorageValue' not in code and 'setStorageValue' not in code
            return HEADER + (LUA/'dorian.lua').read_text('utf8')
        if name == 'data/npc/scripts/Zirella.lua':
            # The original donor is a generic greeting-only NPC, while
            # Crystal holds the already-proven tutorial dialogue. Keep TFS
            # XML backend and restore just the dialogue; map gates remain external.
            assert 'NpcSystem.parseParameters' in code and 'FocusModule:new()' in code
            assert 'setPlayerStorageValue' not in code and 'setStorageValue' not in code
            return HEADER + (LUA/'rook_zirella.lua').read_text('utf8')
        if name == 'data/npc/scripts/Carlos.lua':
            # Restore the original tutorial dialogue and shop only in this
            # donor's greeting-only XML NPC. Native sale is the only path to stage 7.
            assert 'NpcSystem.parseParameters' in code and 'FocusModule:new()' in code
            assert 'setPlayerStorageValue' not in code and 'setStorageValue' not in code
            return HEADER + (LUA/'rook_carlos.lua').read_text('utf8')
        if name in ('data/npc/scripts/Chief Grarkharok.lua','data/npc/scripts/Jerom.lua'):
            # Local native QA: stage 2/3 advanced even without inventory reward,
            # and Jerom accepted a missing family necklace. Keep other NPCs unchanged.
            if name.endswith('/Chief Grarkharok.lua'):
                # Fresh native player storage is -1; no other writer initializes 42329.
                initial = 'if storage == 0 then'
                assert code.count(initial) == 1, name
                code = code.replace(initial, 'if storage == -1 or storage == 0 then')
                pattern, replacement = 'npcHandler:say\\("Hrhrhr, take Jerom\'s family necklace and give it him back Hrhrhr\\.", cid\\)\\s*setPlayerStorageValue\\(cid, 42329, 2\\)\\s*local item3 = doPlayerAddItem\\(cid, 8584, 1\\)', 'local player = Player(cid)\n        if not player or not player:isPlayer() then return false end\n        if not player:addItemExact(Angelion18.client(8584), 1) then\n            npcHandler:say("Make room for Jerom\'s family necklace first.", cid)\n            return true\n        end\n        player:setStorageValue(42329, 2)\n        npcHandler:say("Hrhrhr, take Jerom\'s family necklace and give it him back Hrhrhr.", cid)'
            else:
                pattern, replacement = 'npcHandler:say\\("Ohh, my Family necklace, thank you very much adventurer! Here take \\{elvenhair rope\\} as a reward\\.", cid\\)\\s*setPlayerStorageValue\\(cid, 42329, 3\\)\\s*doSendMagicEffect\\(getCreaturePosition\\(cid\\), CONST_ME_HOLYAREA\\)\\s*local item3 = doPlayerAddItem\\(cid, 7731, 1\\)\\s*doPlayerRemoveItem\\(cid, 8584, 1\\)', 'local player = Player(cid)\n        if not player or not player:isPlayer() then return false end\n        local necklace, rope = Angelion18.client(8584), Angelion18.client(7731)\n        if player:getItemCount(necklace) < 1 then\n            npcHandler:say("Bring me my family necklace first.", cid)\n            return true\n        end\n        -- Atomic native exchange: inventory-only reward, exact removal and\n        -- engine-managed rollback of the original necklace if add fails.\n        if not player:exchangeItemsExact(necklace, 1, rope, 1) then\n            npcHandler:say("Make room for the elvenhair rope first.", cid)\n            return true\n        end\n        player:setStorageValue(42329, 3)\n        npcHandler:say("Ohh, my Family necklace, thank you very much adventurer! Here take {elvenhair rope} as a reward.", cid)\n        doSendMagicEffect(getCreaturePosition(cid), CONST_ME_HOLYAREA)'
            code, count = re.subn(pattern, lambda _: replacement, code)
            assert count == 1, name
        if name == 'data/npc/scripts/Exchanger.lua':
            # All four original exchanges require current per-player consent
            # and atomic carried-only material/reward exchange. The original
            # verified native spirit container bypasses a legacy name collision.
            assert all(x in code for x in (
                "msgcontains(msg, 'warrior\\'s sweat')", 'getPlayerItemCount(cid,2475) >= 4',
                'getPlayerItemCount(cid,2392) >= 3', 'getPlayerItemCount(cid,2195) >= 1',
                'getPlayerItemCount(cid,2498) >= 2', 'doPlayerAddItem(cid,5885,1)',
                'doPlayerAddItem(cid,5904,1)', 'doPlayerAddItem(cid,5891,1)',
                'doPlayerAddItem(cid,5884,1)')), name
            assert all(self.convert(old) == actual for old, actual in (
                (2475, '3369'), (5885, '5885'), (2392, '3280'), (5904, '5904'),
                (2195, '3079'), (5891, '5891'), (2498, '3392'), (5884, '4853'))), name
            return HEADER + (LUA/'exchanger.lua').read_text('utf8')
        if name == 'data/npc/scripts/Chester Kahs.lua':
            # Native active/inactive life ring creation transforms the stock pair.
            # Guard exact consent and one inventory-only receipt without floor fallback.
            assert all(x in code for x in ('getPlayerItemCount(cid,2177)', 'doPlayerRemoveItem(cid,2177,1)', 'doPlayerAddItem(cid,2205,1)', "addChildKeyword({'yes'}, lifecrystalTrade")), name
            return HEADER + (LUA/'chester.lua').read_text('utf8')
        if name == 'data/npc/scripts/Al Dee.lua':
            # Rook pickaxe barter: only current explicit confirmation; one
            # native exact inventory exchange, untouched XML shop.
            assert all(x in code for x in ("msgcontains(msg, 'pick')", "msgcontains(msg, 'yes')", 'doPlayerRemoveItem(cid,2559,1)', 'doPlayerAddItem(cid,2553,1)')), name
            return HEADER + (LUA/'aldee.lua').read_text('utf8')
        if name == 'data/npc/scripts/Elathriel.lua':
            # Classic 5000 gp tagged copper key: preserve donor dialogue and
            # denomination ordering, exact carried-only payment/change.
            assert all(x in code for x in ('doPlayerRemoveMoney(cid,5000)', 'doPlayerAddItem(cid, 2089, 1)', 'doSetItemActionId(item, 3012)', "addChildKeyword({'yes'}, key, {})")), name
            return HEADER + (LUA/'elathriel.lua').read_text('utf8')
        if name == 'data/npc/scripts/Shirith.lua':
            # Original carried 50 gp key sale, strict confirmation and inventory-only
            # exact payment/change with authentic tagged silver key.
            assert all(x in code for x in ('doPlayerRemoveMoney(cid,50)', 'doPlayerAddItem(cid, 2088, 1)', 'doSetItemActionId(item, 3033)', "addChildKeyword({'yes'}, key, {})")), name
            return HEADER + (LUA/'shirith.lua').read_text('utf8')
        if name == 'data/npc/scripts/Amber.lua':
            # The donor accepts bare confirmations and has a misspelled
            # fallback handler. Keep its classic repeatable item trade and XML
            # lore; scope consent and use the native exact carried exchange.
            assert all(x in code for x in ("msgcontains(msg, 'book')", "msgcontains(msg, 'yes')",
                        'doPlayerRemoveItem(cid,2325,1)', 'doPlayerAddItem(cid,2406,1)',
                        'pcHandler:say("Come back when you have my notebook."')), name
            assert self.convert(2325) == '3212' and self.convert(2406) == '3294', name
            return HEADER + (LUA/'amber.lua').read_text('utf8')
        if name == 'data/npc/scripts/Billy.lua':
            # Donor talkUser undefined in current TFS NPC callback; scope
            # one exact pan barter to one focused explicit confirmation.
            assert all(x in code for x in ('talkState[talkUser] = 1', 'doPlayerRemoveItem(cid,2563,1)', 'doPlayerAddItem(cid,8704,1)', 'Have you found a pan for me?')), name
            return HEADER + (LUA/'billy.lua').read_text('utf8')
        if name == 'data/npc/scripts/Oldrak.lua':
            # Keep quest intro and completion dialogue; replace only unsafe purchase.
            old = '\t\t\tif getPlayerMoney(cid) >= 1000 then\n\t\t\t\tif doPlayerRemoveItem(cid,2386, 1) and doPlayerRemoveMoney(cid,1000) then\n\t\t\t\t\tnpcHandler:say("Let\'s see....<mumbles a prayer>....here we go. The blessing on this axe will be absorbed by all the demonic energy around here. I presume it will not last very long, so better hurry. Actually, I can refresh the blessing as often as you like.",cid)\n\t\t\t\t\tdoPlayerAddItem(cid,8293, 1)\n\t\t\t\t\tNpc():getPosition():sendMagicEffect(CONST_ME_YELLOWENERGY)\n\t\t\t\t\ttalkState[talkUser] = 0\n\t\t\t\telse\n\t\t\t\t\tnpcHandler:say("There is no axe with you.",cid)\n\t\t\t\t\ttalkState[talkUser] = 0\n\t\t\t\tend\n\t\t\telse\n\t\t\t\tnpcHandler:say("There is not enough of money with you.",cid)\n\t\t\t\ttalkState[talkUser] = 0\n\t\t\tend'
            assert code.count(old) == 1, name
            code = code.replace(old, '            local player = Player(cid)\n            if not player or not player:isPlayer() then return false end\n            local ok, message = blessAxe(player)\n            talkState[talkUser] = 0\n            if not ok then\n                npcHandler:say(message, cid)\n                return true\n            end\n            npcHandler:say("Let\'s see....<mumbles a prayer>....here we go. The blessing on this axe will be absorbed by all the demonic energy around here. I presume it will not last very long, so better hurry. Actually, I can refresh the blessing as often as you like.",cid)\n            Npc():getPosition():sendMagicEffect(CONST_ME_YELLOWENERGY)')
            marker = 'local function creatureSayCallback(cid, type, msg)'
            assert code.count(marker) == 1, name
            code = code.replace(marker, '-- Oldrak only: reserve change in inventory, charge exact coins, commit native\n-- item exchange last. No reverse exchange can consume a pre-existing reward.\n-- The three stock currency IDs are from items.otb.\nlocal function blessAxe(player)\n    local axe, hallowed = Angelion18.client(2386), Angelion18.client(8293)\n    local gold, platinum, crystal = Angelion18.client(2148), Angelion18.client(2152), Angelion18.client(2160)\n    local ids = {gold, platinum, crystal}\n    local before = {}\n    for _, id in ipairs(ids) do before[id] = player:getItemCount(id) end\n    local money = player:getMoney()\n    if money < 1000 then return false, "There is not enough of money with you." end\n    if player:getItemCount(axe) < 1 then return false, "There is no axe with you." end\n    local pay, change = {}, 0\n    pay[platinum] = math.min(before[platinum], 10)\n    pay[gold] = 1000 - 100 * pay[platinum]\n    pay[crystal] = 0\n    if before[gold] < pay[gold] then\n        -- A single crystal covers the price; all change must fit in inventory.\n        if before[crystal] < 1 then return false, "There is not enough of money with you." end\n        pay[gold], pay[platinum], pay[crystal], change = 0, 0, 1, 90\n    end\n    -- The API reports zero for both exact-full and already-overweight. Refuse\n    -- that ambiguous initial state before debiting; a failed exchange must be\n    -- able to restore every original coin without invoking floor fallback.\n    if player:getFreeCapacity() <= 0 then\n        return false, "You do not have enough room or capacity."\n    end\n    local function rollback()\n        -- Restore only count differences from this synchronous callback.\n        -- Remove reserved change before restoring any debited native coins.\n        for _, id in ipairs(ids) do\n            local excess = player:getItemCount(id) - before[id]\n            if excess > 0 then player:removeItem(id, excess) end\n        end\n        for _, id in ipairs(ids) do\n            local missing = before[id] - player:getItemCount(id)\n            if missing > 0 then player:addItemExact(id, missing) end\n        end\n        local restored = true\n        for _, id in ipairs(ids) do restored = restored and player:getItemCount(id) == before[id] end\n        assert(restored and player:getMoney() == money, "Oldrak: exact payment rollback failed")\n    end\n    if change > 0 and not player:addItemExact(platinum, change) then\n        rollback()\n        return false, "Make room for your change first."\n    end\n    for _, id in ipairs(ids) do\n        if pay[id] > 0 then\n            local count = player:getItemCount(id)\n            if not player:removeItem(id, pay[id]) or player:getItemCount(id) ~= count - pay[id] then\n                rollback()\n                return false, "There is not enough of money with you."\n            end\n        end\n    end\n    if player:getMoney() ~= money - 1000 then\n        rollback()\n        return false, "There is not enough of money with you."\n    end\n    -- The native exact exchange is the last mutation. It restores original axe\n    -- identity/attributes via its own backup on failure; never reverse-swap a\n    -- hallowed axe because the player may have another pre-existing one.\n    if not player:exchangeItemsExact(axe, 1, hallowed, 1) then\n        rollback()\n        return false, "You do not have enough room or capacity."\n    end\n    return true\nend\n\n' + marker)
        if name == 'data/npc/scripts/ulala.lua':
            # The donor unconditional else can consume partial materials and grant
            # repeat crests before accepting. Override only this NPC callback.
            assert all(x in code for x in ('72372','11109','5876','5878','11111','10000')), name
            return HEADER + (LUA/'ulala.lua').read_text('utf8')
        if name == 'data/npc/scripts/A Ghostly Knight.lua':
            # The donor shared topic 1 enables a fresh failed->yes bypass.
            assert all(x in code for x in ('8300','2681','concealed','duties','exception')), name
            return HEADER + (LUA/'ghostly_knight.lua').read_text('utf8')
        if name == 'data/npc/scripts/Zalamon.lua':
            # Children-only cancellation and inventory-only serpent crest.
            # The external bookcase/portal/wave progression remains unchanged.
            assert all(x in code for x in ('93800','93802','39721','8823','11112')), name
            return HEADER + (LUA/'zalamon.lua').read_text('utf8')
        if name.endswith(('/Azerus.lua','/Palimuth.lua')):
            code = re.sub(r'function doCreatureSayWithDelay.*?(?=function creatureSayCallback)', '', code,flags=re.S)
            code = re.sub(r'doNPCTalkALot\((msgs1?),(\d+)\)',r'npcHandler:say(\1,cid,false,true,\2)',code)
        if name in ('data/npc/scripts/bone.lua','data/npc/scripts/dream.lua'):
            from orders import npc
            return npc(name)
        if name in ('data/npc/scripts/The Bone Master.lua','data/npc/scripts/The Dream Master.lua'):
            from reserve import module_with
            first,male,shield=(21161,278,6433) if 'Bone' in name else (28341,268,6391)
            assert all(str(i) in code for i in (first,first+1,male,male+1,shield,6500))
            return HEADER+module_with('master',first=first,male=male,shield=self.ids[shield],essence=self.ids[6500])
        if name=='data/npc/scripts/Sell/food.lua':
            code=code.replace("{'grape'}, 2680,", "{'grape'}, 2681,")
        if name.endswith(('/Aldo.lua','/bootmaker.lua')):
            if not hasattr(self, 'bootmaker'):
                catalog = ET.parse(self.target/'items/items.xml')
                worn, repaired = self.ids[10021], self.ids[6132]
                base = catalog.find(f"./item[@id='{repaired}']")
                active = base.find("./attribute[@key='transformequipto']").get('value')
                equipped = catalog.find(f"./item[@id='{active}']")
                assert int(equipped.find("./attribute[@key='decayTo']").get('value')) == worn
                duration = int(equipped.find("./attribute[@key='duration']").get('value')) * 1000
                self.bootmaker = HEADER + f'local worn,repaired,duration={worn},{repaired},{duration}\n' + (LUA/'bootmaker.lua').read_text('utf8')
            return self.bootmaker
        if name.lower()=='data/npc/scripts/a sweaty cyclops.lua':
            assert all(marker in code for marker in ('3212','24*60*60','52180','52186','2152,50','8266,1'))
            return HEADER+(LUA/'cyclops.lua').read_text('utf8')
        if name == 'data/npc/scripts/Sam.lua':
            return HEADER+(LUA/'sam.lua').read_text('utf8')
        if name == 'data/npc/scripts/Kroox.lua':
            code=code.replace('msgcontains(msg, "Sam send me")',
                '(msgcontains(msg:lower(), "sam send me") or msgcontains(msg:lower(), "sam sent me"))')
        if name.endswith('/cityguard.lua'):
            return HEADER+(LUA/'cityguard.lua').read_text('utf8')
        if name.endswith('/ruby.lua'):
            return HEADER+code.replace('getNpcCid(), cid','Npc():getId(), cid')
        if name.endswith('/example82.lua'):
            return HEADER+"""local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)
function onCreatureAppear(c) npcHandler:onCreatureAppear(c) end
function onCreatureDisappear(c) npcHandler:onCreatureDisappear(c) end
function onCreatureSay(c,t,m) npcHandler:onCreatureSay(c,t,m) end
function onThink() npcHandler:onThink() end
local shop=ShopModule:new()
npcHandler:addModule(shop)
for i,v in ipairs({{2160,10000,10000},{2152,100,100},{2148,1,1},{2173,10000,5000}}) do
    shop:addBuyableItem({"Test"..i},Angelion18.client(v[1]),v[2],1,"Test"..i)
    shop:addSellableItem({"Test"..i},Angelion18.client(v[1]),v[3],"Test"..i)
end
npcHandler:addModule(FocusModule:new())"""
        if name.endswith('/addons.lua'):
            outfits=[int(node.get('looktype')) for node in ET.parse(self.target/'XML/outfits.xml').iter('outfit')
                     if node.get('enabled')=='yes' and node.get('unlocked')=='yes']
            code=code.replace('isPlayerPremiumCallback == nil or (isPlayerPremiumCallback(cid) and premium)',
                              'not premium or Player(cid):isPremium()')
            code=code.replace('doPlayerAddAddons(cid, addon)',
                'for _,look in ipairs('+lua_table(outfits)+') do Player(cid):addOutfitAddon(look,addon) end')
        if name.endswith('/Demonguard.lua'):
            return HEADER + (LUA/'demonguard.lua').read_text('utf8')
        if name.lower().endswith('/lubo.lua'):
            return HEADER + (LUA/'lubo.lua').read_text('utf8')
        if name.endswith('/unna.lua'):
            return HEADER + (LUA/'lazaran.lua').read_text('utf8')
        if name == 'data/npc/scripts/Skjaar.lua':
            return HEADER + (LUA/'skjaar.lua').read_text('utf8')
        if name == 'data/npc/scripts/Marina.lua':
            return HEADER + (LUA/'marina.lua').read_text('utf8')
        if name == 'data/npc/scripts/Daniel Steelsoul.lua':
            return HEADER + (LUA/'daniel_steelsoul.lua').read_text('utf8')
        if name == 'data/npc/scripts/Storkus.lua':
            return HEADER + (LUA/'storkus.lua').read_text('utf8')
        if name == 'data/npc/scripts/Norf.lua':
            # Local classic Norf blessing; exact historical cost/coins,
            # native named ID5, and original per-keyword cancellation.
            start = "local node1 = keywordHandler:addKeyword({'first bless'}"
            finish = 'npcHandler:addModule(FocusModule:new())'
            assert code.count(start) == code.count(finish) == 1, name
            a, b = code.index(start), code.index(finish)
            old = code[a:b]
            assert old.count('number = 4, premium = true, baseCost = 2000, levelCost = 200, startLevel = 30, endLevel = 120') == 2
            assert old.count("node1:addChildKeyword({'yes'}, StdModule.bless") == 2
            assert old.count("node2:addChildKeyword({'yes'}, StdModule.bless") == 0
            assert "local node2 = keywordHandler:addKeyword({'spiritual shielding'}" in old
            assert "Here in the whiteflower temple you may receive the blessing of spiritual shielding. But we must ask of you to sacrifice 2000 gold. Are you still interested?" in old and "Oh. You do not have enough money." in old and "Oh. You do not have enough money." in old
            code = code[:a] + "local function blessingPrice(level)\n    return 2000 + 200 * math.max(0, math.min(120, level) - 30)\nend\n\nlocal function blessingOffer(cid, message, keywords, parameters, node)\n    if not npcHandler:isFocused(cid) then return false end\n    local player = Player(cid)\n    if not player then return false end\n    return StdModule.say(cid, message, keywords, {\n        npcHandler = npcHandler, onlyFocus = true,\n        text = ('Here in the whiteflower temple you may receive the blessing of spiritual shielding. But we must ask of you to sacrifice %d gold. Are you still interested?'):format(blessingPrice(player:getLevel()))\n    }, node)\nend\n\nlocal function blessNorf(cid, message, keywords, parameters, node)\n    if not npcHandler:isFocused(cid) or Game.getWorldType() == WORLD_TYPE_PVP_ENFORCED then return false end\n    local player = Player(cid)\n    if not player then return false end\n    if not player:isPremium() then\n        npcHandler:say(\"You need a premium account in order to be blessed.\", cid)\n    elseif player:hasBlessing(5) then\n        npcHandler:say(\"Gods have already blessed you with this blessing!\", cid)\n    elseif not player:removeMoney(blessingPrice(player:getLevel())) then\n        npcHandler:say(\"You don't have enough money for blessing.\", cid)\n    else\n        player:addBlessing(5)\n        npcHandler:say(\"You have been blessed by one of the five gods!\", cid)\n    end\n    npcHandler:resetNpc(cid)\n    return true\nend\n\nlocal node1 = keywordHandler:addKeyword({'first bless'}, blessingOffer, {npcHandler = npcHandler, onlyFocus = true})\nnode1:addChildKeyword({'yes'}, blessNorf, {npcHandler = npcHandler})\nnode1:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, reset = true, text = 'Oh. You do not have enough money.'})\n\nlocal node2 = keywordHandler:addKeyword({'spiritual shielding'}, blessingOffer, {npcHandler = npcHandler, onlyFocus = true})\nnode2:addChildKeyword({'yes'}, blessNorf, {npcHandler = npcHandler})\nnode2:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, reset = true, text = 'Oh. You do not have enough money.'})\n\n" + code[b:]
        if name == 'data/npc/scripts/Pydar.lua':
            # Local classic Pydar blessing; exact historical cost/coins,
            # native named ID3, and original per-keyword cancellation.
            start = "local node1 = keywordHandler:addKeyword({'fifth bless'}"
            finish = 'npcHandler:addModule(FocusModule:new())'
            assert code.count(start) == code.count(finish) == 1, name
            a, b = code.index(start), code.index(finish)
            old = code[a:b]
            assert old.count('number = 2, premium = true, baseCost = 2000, levelCost = 200, startLevel = 30, endLevel = 120') == 2
            assert old.count("node1:addChildKeyword({'yes'}, StdModule.bless") == 2
            assert old.count("node2:addChildKeyword({'yes'}, StdModule.bless") == 0
            assert "local node2 = keywordHandler:addKeyword({'spark of the phoenix'}" in old
            assert "Here you may receive the blessing Spark of The Phoenix. But we must ask of you to sacrifice 2000 gold. Are you still interested?" in old and "Too expensive, eh?" in old and "Oh. You do not have enough money." in old
            code = code[:a] + "local function blessingPrice(level)\n    return 2000 + 200 * math.max(0, math.min(120, level) - 30)\nend\n\nlocal function blessingOffer(cid, message, keywords, parameters, node)\n    if not npcHandler:isFocused(cid) then return false end\n    local player = Player(cid)\n    if not player then return false end\n    return StdModule.say(cid, message, keywords, {\n        npcHandler = npcHandler, onlyFocus = true,\n        text = ('Here you may receive the blessing Spark of The Phoenix. But we must ask of you to sacrifice %d gold. Are you still interested?'):format(blessingPrice(player:getLevel()))\n    }, node)\nend\n\nlocal function blessPydar(cid, message, keywords, parameters, node)\n    if not npcHandler:isFocused(cid) or Game.getWorldType() == WORLD_TYPE_PVP_ENFORCED then return false end\n    local player = Player(cid)\n    if not player then return false end\n    if not player:isPremium() then\n        npcHandler:say(\"You need a premium account in order to be blessed.\", cid)\n    elseif player:hasBlessing(3) then\n        npcHandler:say(\"Gods have already blessed you with this blessing!\", cid)\n    elseif not player:removeMoney(blessingPrice(player:getLevel())) then\n        npcHandler:say(\"You don't have enough money for blessing.\", cid)\n    else\n        player:addBlessing(3)\n        npcHandler:say(\"You have been blessed by one of the five gods!\", cid)\n    end\n    npcHandler:resetNpc(cid)\n    return true\nend\n\nlocal node1 = keywordHandler:addKeyword({'fifth bless'}, blessingOffer, {npcHandler = npcHandler, onlyFocus = true})\nnode1:addChildKeyword({'yes'}, blessPydar, {npcHandler = npcHandler})\nnode1:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, reset = true, text = 'Too expensive, eh?'})\n\nlocal node2 = keywordHandler:addKeyword({'spark of the phoenix'}, blessingOffer, {npcHandler = npcHandler, onlyFocus = true})\nnode2:addChildKeyword({'yes'}, blessPydar, {npcHandler = npcHandler})\nnode2:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, reset = true, text = 'Oh. You do not have enough money.'})\n\n" + code[b:]
        if name == 'data/npc/scripts/Humphrey.lua':
            # Local classic Humphrey blessing; exact historical cost/coins,
            # native named ID6, and original per-keyword cancellation.
            start = "local node1 = keywordHandler:addKeyword({'second bless'}"
            finish = 'npcHandler:addModule(FocusModule:new())'
            assert code.count(start) == code.count(finish) == 1, name
            a, b = code.index(start), code.index(finish)
            old = code[a:b]
            assert old.count('number = 5, premium = true, baseCost = 2000, levelCost = 200, startLevel = 30, endLevel = 120') == 2
            assert old.count("node1:addChildKeyword({'yes'}, StdModule.bless") == 1
            assert old.count("node2:addChildKeyword({'yes'}, StdModule.bless") == 1
            assert "local node2 = keywordHandler:addKeyword({'embrace of tibia'}" in old
            assert "Here on my Mountain you may receive the blessing The Embrace of Tibia. But we must ask of you to sacrifice 2000 gold. Are you still interested?" in old and "Too expensive, eh?" in old and "Oh. You do not have enough money." in old
            code = code[:a] + "local function blessingPrice(level)\n    return 2000 + 200 * math.max(0, math.min(120, level) - 30)\nend\n\nlocal function blessingOffer(cid, message, keywords, parameters, node)\n    if not npcHandler:isFocused(cid) then return false end\n    local player = Player(cid)\n    if not player then return false end\n    return StdModule.say(cid, message, keywords, {\n        npcHandler = npcHandler, onlyFocus = true,\n        text = ('Here on my Mountain you may receive the blessing The Embrace of Tibia. But we must ask of you to sacrifice %d gold. Are you still interested?'):format(blessingPrice(player:getLevel()))\n    }, node)\nend\n\nlocal function blessHumphrey(cid, message, keywords, parameters, node)\n    if not npcHandler:isFocused(cid) or Game.getWorldType() == WORLD_TYPE_PVP_ENFORCED then return false end\n    local player = Player(cid)\n    if not player then return false end\n    if not player:isPremium() then\n        npcHandler:say(\"You need a premium account in order to be blessed.\", cid)\n    elseif player:hasBlessing(6) then\n        npcHandler:say(\"Gods have already blessed you with this blessing!\", cid)\n    elseif not player:removeMoney(blessingPrice(player:getLevel())) then\n        npcHandler:say(\"You don't have enough money for blessing.\", cid)\n    else\n        player:addBlessing(6)\n        npcHandler:say(\"You have been blessed by one of the five gods!\", cid)\n    end\n    npcHandler:resetNpc(cid)\n    return true\nend\n\nlocal node1 = keywordHandler:addKeyword({'second bless'}, blessingOffer, {npcHandler = npcHandler, onlyFocus = true})\nnode1:addChildKeyword({'yes'}, blessHumphrey, {npcHandler = npcHandler})\nnode1:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, reset = true, text = 'Too expensive, eh?'})\n\nlocal node2 = keywordHandler:addKeyword({'embrace of tibia'}, blessingOffer, {npcHandler = npcHandler, onlyFocus = true})\nnode2:addChildKeyword({'yes'}, blessHumphrey, {npcHandler = npcHandler})\nnode2:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, reset = true, text = 'Oh. You do not have enough money.'})\n\n" + code[b:]
        if name == 'data/npc/scripts/Edala.lua':
            # Local classic Fire of the Suns blessing. Preserve the donor
            # level formula and carried-money payment, use native named ID4
            # (legacy number3), and attach each confirmation to its own node.
            start = "local node1 = keywordHandler:addKeyword({'third bless'}"
            finish = 'npcHandler:addModule(FocusModule:new())'
            assert code.count(start) == code.count(finish) == 1, name
            a, b = code.index(start), code.index(finish)
            old = code[a:b]
            assert old.count('number = 3, premium = true, baseCost = 2000, levelCost = 200, startLevel = 30, endLevel = 120') == 2
            assert old.count("node1:addChildKeyword({'yes'}, StdModule.bless") == 2
            assert "local node2 = keywordHandler:addKeyword({'fire of the suns'}" in old
            assert all(x in old for x in ('Too expensive, eh?', 'Oh. You do not have enough money.', 'The Fire of The Suns.'))
            code = code[:a] + "local function blessingPrice(level)\n    return 2000 + 200 * math.max(0, math.min(120, level) - 30)\nend\n\nlocal function blessingOffer(cid, message, keywords, parameters, node)\n    if not npcHandler:isFocused(cid) then return false end\n    local player = Player(cid)\n    if not player then return false end\n    return StdModule.say(cid, message, keywords, {\n        npcHandler = npcHandler, onlyFocus = true,\n        text = ('Here on the Suntower you may receive the blessing The Fire of The Suns. But we must ask of you to sacrifice %d gold. Are you still interested?'):format(blessingPrice(player:getLevel()))\n    }, node)\nend\n\nlocal function blessEdala(cid, message, keywords, parameters, node)\n    if not npcHandler:isFocused(cid) or Game.getWorldType() == WORLD_TYPE_PVP_ENFORCED then return false end\n    local player = Player(cid)\n    if not player then return false end\n    if not player:isPremium() then\n        npcHandler:say(\"You need a premium account in order to be blessed.\", cid)\n    elseif player:hasBlessing(4) then\n        npcHandler:say(\"Gods have already blessed you with this blessing!\", cid)\n    elseif not player:removeMoney(blessingPrice(player:getLevel())) then\n        npcHandler:say(\"You don't have enough money for blessing.\", cid)\n    else\n        player:addBlessing(4)\n        npcHandler:say(\"You have been blessed by one of the five gods!\", cid)\n    end\n    npcHandler:resetNpc(cid)\n    return true\nend\n\nlocal node1 = keywordHandler:addKeyword({'third bless'}, blessingOffer, {npcHandler = npcHandler, onlyFocus = true})\nnode1:addChildKeyword({'yes'}, blessEdala, {npcHandler = npcHandler})\nnode1:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, reset = true, text = 'Too expensive, eh?'})\n\nlocal node2 = keywordHandler:addKeyword({'fire of the suns'}, blessingOffer, {npcHandler = npcHandler, onlyFocus = true})\nnode2:addChildKeyword({'yes'}, blessEdala, {npcHandler = npcHandler})\nnode2:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, reset = true, text = 'Oh. You do not have enough money.'})\n\n" + code[b:]
        if name == 'data/npc/scripts/Myra.lua':
            # Single historical claim for both sex looktypes. Preserve both donor
            # keywords and payment; native ownership (including bit mask 3)
            # must deny before any inventory debit or storage change.
            assert all(marker in code for marker in ('ssummoner    = 22621',
                        'doPlayerAddOutfit(cid, 133, 2)', 'doPlayerAddOutfit(cid, 141, 2)',
                        "addKeyword({'cloak'}", "addKeyword({'tiara'}")), name
            original = "    addon = getPlayerStorageValue(cid,ssummoner)\n    if addon == -1 then"
            replacement = "    addon = getPlayerStorageValue(cid,ssummoner)\n    local player = Player(cid)\n    if addon == -1 and player and not player:hasOutfit(133, 2) and not player:hasOutfit(141, 2) then"
            assert code.count(original) == 1, name
            code = code.replace(original, replacement, 1)
        if name == 'data/npc/scripts/Zoltan.lua':
            return HEADER + (LUA/'zoltan_paradox.lua').read_text('utf8')
        if name == 'data/npc/scripts/Padreia.lua':
            return HEADER + (LUA/'padreia_paradox.lua').read_text('utf8')
        if name == 'data/npc/scripts/Henricus.lua':
            return HEADER + (LUA/'henricus.lua').read_text('utf8')
        if name == 'data/npc/scripts/Swolt.lua':
            assert all(marker in code for marker in ('getPlayerStorageValue(cid, 85300) >= 4',
                        'doPlayerRemoveItem(cid, 11239, 1)', 'doPlayerAddItem(cid, 11240, 10)'))
            return HEADER + (LUA/'swolt_rice.lua').read_text('utf8')
        if Path(name).stem in ('Pompan','Esrik','Cael','Swolt','Arkulius'):
            if name.endswith('/Pompan.lua'):
                code = code.replace('itemsList[#itemsList] =', 'itemsList[#itemsList + 1] =')
                code = re.sub(r'local function setNewTradeTable.*?(?=local function creatureSayCallback)', '', code, flags=re.S)
                code = re.sub(r'local items = setNewTradeTable.*?openShopWindow\(cid, getTable\(player\), onBuy, onSell\)',
                              'openAngelionShop(npcHandler, cid, getTable(player))', code, flags=re.S)
            else:
                code = re.sub(r'openShopWindow\(cid, items,.*?\n\s*\)', 'openAngelionShop(npcHandler, cid, items)', code, flags=re.S)
            lines = []
            for line in code.splitlines():
                match = re.search(r'\bid\s*=\s*(\d+)', line)
                if match and 'name=' in line:
                    if int(match[1]) not in self.ids:
                        self.messages.append([Path(name).stem, 'dinámica', 'sin ClientID', [match[1]]])
                        continue
                    line = line[:match.start(1)]+self.convert(match[1])+line[match.end(1):]
                lines.append(line)
            code = '\n'.join(lines)
        if name == 'data/npc/scripts/Captain Max.lua':
            # The original paid Yalahar passage requires an explicit yes.
            start = "local travelNode = keywordHandler:addKeyword({'yalahar'},"
            yes = "travelNode:addChildKeyword({'yes'}, StdModule.travel, {npcHandler = npcHandler, premium = true, level = 0, cost = 400, destination = {x=32803, y=31270, z=6} })"
            assert code.count(start) == code.count(yes) == 1, name
            guard = """local function confirmYalahar(cid, message, keywords, parameters, node)
    if message:lower():match("^%s*(.-)%s*$") ~= "yes" then
        npcHandler:resetNpc(cid)
        return true
    end
    return StdModule.travel(cid, message, keywords, parameters, node)
end

"""
            code = code.replace(start, guard + start, 1)
            code = code.replace(yes, yes.replace("StdModule.travel", "confirmYalahar"), 1)
        if name in ('data/npc/scripts/King Tibianus.lua', 'data/npc/scripts/Queen Eloise.lua'):
            # The donor's promotion offer requires explicit consent.
            start = "local node1 = keywordHandler:addKeyword({'promot'},"
            yes = "node1:addChildKeyword({'yes'}, StdModule.promotePlayer,"
            assert code.count(start) == code.count(yes) == 1, name
            guard = """local function confirmPromotion(cid, message, keywords, parameters, node)
    if message:lower():match("^%s*(.-)%s*$") ~= "yes" then
        npcHandler:resetNpc(cid)
        return true
    end
    return StdModule.promotePlayer(cid, message, keywords, parameters, node)
end

"""
            code = code.replace(start, guard + start, 1)
            code = code.replace(yes, "node1:addChildKeyword({'yes'}, confirmPromotion,", 1)
        if name.endswith('/Halvar.lua'):
            code = code.replace('local cost = 0', '''local levelneeded, cost = 0, 0
    if getPlayerStorageValue(cid, 42355) >= 3 then
        npcHandler:say("You have completed all three levels.", cid)
        return true
    end
    if getPlayerStorageValue(cid, 42351) == 1 then
        npcHandler:say("Your entry is already paid.", cid)
        return true
    end''').replace('doPlayerRemoveMoney(cid, cost)', 'if not doPlayerRemoveMoney(cid, cost) then return true end')
        if name == 'data/npc/scripts/Halvar.lua':
            # The original fee prompt is an explicit yes/no decision.
            gate = '\tlocal levelneeded, cost = 0, 0'
            assert code.count(gate) == 1, name
            consent = """    local answer = message:lower():match("^%s*(.-)%s*$")
    local keyword = string.lower(keywords[1])
    if (keyword == 'yes' or keyword == 'no') and answer ~= keyword then
        npcHandler:resetNpc(cid)
        return true
    end
"""
            code = code.replace(gate, consent + gate, 1)
        code = code.replace('npcHandler:resetNpc()', 'npcHandler:resetNpc(cid)')
        if name.endswith('/bank.lua'):
            return HEADER + (LUA/'bank.lua').read_text('utf8')
        if Path(name).stem.casefold() == 'seymour':
            return HEADER + (LUA/'seymour.lua').read_text('utf8')
        if name in ('data/npc/scripts/lugri.lua', 'data/npc/scripts/budrik.lua'):
            # TFS 1.8 selfSay accepts strings, not donor tables. Keep all
            # original lines and order, including Lugri's final releaseFocus.
            # NpcHandler:say(table) queues messages which releaseFocus cancels.
            # Native handler queues player-scoped lines and cancels them on
            # focus release. Final Lugri speech immediately releases focus:
            # deliver those two strings synchronously before releasing it.
            def native_lines(match):
                lines = match.group(1)
                if 'So you had the guts to enter that room.' in lines:
                    return f'for _, line in ipairs({lines}) do selfSay(line, cid) end'
                return f'npcHandler:say({lines}, cid)'
            code, count = re.subn(r'selfSay\((\{[^\n]+\}), cid\)', native_lines, code)
            assert count == (4 if name.endswith('/lugri.lua') else 1), name
        # Five active openAngelionShop callers were audited against original
        # offer labels, original item XML/OTB and native item XML/OTB. These
        # exact rows were misnamed in the donor or mapped to a different item.
        # Correct only the per-NPC offer, not the global ID map or assets.
        if name == 'data/npc/scripts/Elane.lua':
            # Both original Hunter offers have sex-specific semantic bits.
            # Keep the native XML sniper-glove sale, use the donor's "second"
            # addon alias (and exact explicit disambiguation) for hand-in.
            assert 'fhunter        = 22003' in code and 'shunter        = 22004' in code
            assert 'setPlayerStorageValue(cid,fhunter,1)' in code and 'setPlayerStorageValue(cid,shunter,1)' in code
            for item, amount in ((5947,1),(5876,100),(5948,100),(5891,5),(5887,1),(5888,1),(5889,1),(5875,1)):
                assert f'doPlayerRemoveItem(cid,{item},{amount})' in code
            for male,female in ((1,2),(2,1)):
                assert f'doPlayerAddOutfit(cid, 129, {male})' in code and f'doPlayerAddOutfit(cid, 137, {female})' in code
            assert "addKeyword({'second'}" in code and 'if isPremium(cid) then' in code
            return HEADER + (LUA/'hunter_addon.lua').read_text('utf8')
        if name == 'data/npc/scripts/Irmana.lua':
            # Source Nobleman paid addon guard, exact carried price and
            # denominations. Exact cloth aliases avoid native generic shop
            # keyword collision while preserving the original exchanges.
            assert 'fnobleman    = 22009' in code and 'snobleman    = 22010' in code
            assert code.count('doPlayerRemoveMoney(cid,150000)')==2
            assert 'function NoblemanFirst' in code and 'function NoblemanSecond' in code
            for item,amount,reward in ((2655,1,5911),(2663,1,5912),(2652,150,5910)):
                assert f'doPlayerRemoveItem(cid,{item},{amount})' in code and f'doPlayerAddItem(cid,{reward},1)' in code
            return HEADER + (LUA/'irmana.lua').read_text('utf8')
        if name == 'data/npc/scripts/Uzgod.lua':
            # Original two requests, 98238 receipt, exact two materials.
            # Native baseline lost lance when steel was absent. Preflight
            # both and compensate steel if the native lance exchange fails.
            for part in ('local storage = 98238','setPlayerStorageValue(cid, storage, 1)',
                         'doPlayerRemoveItem(cid,2425,1) and doPlayerRemoveItem(cid,5889,1) and getPlayerStorageValue(cid, storage) == 1',
                         'doPlayerAddItem(cid, 5908, 1)','setPlayerStorageValue(cid, storage, 2)',
                         "msgcontains(msg, 'piece of draconian steel')","msgcontains(msg, 'obsidian knife')"):
                assert part in code
            return HEADER + (LUA/'uzgod.lua').read_text('utf8')
        if name == 'data/npc/scripts/An Old Dragonlord.lua':
            # Preserve the original trade and focused confirmation; exchange carried items atomically.
            old = '        if getPlayerItemCount(cid,2787) >= 1 then\n        if doPlayerRemoveItem(cid,2787,1) then\n            npcHandler:say(itemgive)\n            doPlayerAddItem(cid,2319,1)\n        end\n        else\n            npcHandler:say(noitems)\n        end\n    end'
            new = '    local player = Player(cid)\n    if not player or not player:isPlayer() then return false end\n    local mushroom, dragonfetish = Angelion18.client(2787), Angelion18.client(2319)\n    if player:getItemCount(mushroom) < 1 then\n        npcHandler:say(noitems, cid)\n    elseif player:exchangeItemsExact(mushroom, 1, dragonfetish, 1) then\n        npcHandler:say(itemgive, cid)\n    else\n        npcHandler:say("You do not have enough room or capacity.", cid)\n    end\n    -- Honor the original yes node\'s reset=true: a new offer needs a new prompt.\n    npcHandler:resetNpc(cid)\n    return true\nend'
            assert code.count(old) == 1, name
            code = code.replace(old, new)
        if name == "data/npc/scripts/Lee'Delle.lua":
            # Native capacity baseline lost the flower and put reward on
            # the ground. Preserve direct repeatable request and XML lore.
            old = ('\t\tnpcHandler:say("Oh, thank you so much! Please take this piece of armor as reward.", cid)\n'
                   '\t\tdoPlayerRemoveItem(cid,2103,1)\n'
                   '\t\tdoPlayerAddItem(cid,2468,1)')
            new = ('        local player = Player(cid)\n'
                   '        if not player or not player:isPlayer() then return false end\n'
                   '        if player:exchangeItemsExact(Angelion18.client(2103), 1, Angelion18.client(2468), 1) then\n'
                   '            npcHandler:say("Oh, thank you so much! Please take this piece of armor as reward.", cid)\n'
                   '        else\n'
                   '            npcHandler:say("Make room for your piece of armor first.", cid)\n'
                   '        end')
            assert code.count(old)==1 and "msgcontains(msg, 'honey flower') and getPlayerItemCount(cid,2103) >= 1" in code
            code=code.replace(old,new)
        if name == 'data/npc/scripts/Willie.lua':
            # Original Rook quest granted reward and receipt even if the
            # banana removal or reward inventory addition failed.
            assert 'local StuddedQuestStorage = 64113' in code
            assert 'doPlayerRemoveItem(cid,2676,1)' in code and 'doPlayerAddItem(cid,2526,1)' in code
            assert 'setPlayerStorageValue(cid, StuddedQuestStorage, 1)' in code
            assert "Have you found a banana for me?" in code
            return HEADER + (LUA/'willie.lua').read_text('utf8')
        if name == 'data/npc/scripts/Hjaern.lua':
            # Original independent 5/10 Frostheart shard offers. Require the
            # native locked outfit base already owned; no natural base route
            # or new first-addon prerequisite. Leave original XML trade.
            assert code.count('if isPremium(cid) then')==2
            assert re.search(r'\bonorseman\s*=\s*22022',code)
            q=lambda value: '"'+value.replace('"','\"')+'"'
            offers=[]
            for var,key,bit,words,count,prompt,success in (
                ('fnorseman',22023,1,('spear','addon'),5,
                 'To get norseman spear you need give me 5 shards. Do you have them with you?',
                 'Excellent, you collected 5 frostheart shards. Take this. It might suit your Nordic outfit fine.'),
                ('snorseman',22024,2,('hood','earmuffs','second'),10,
                 'To get norseman hood or norseman earmuffs you need give me 10 shards. Do you have them with you?',
                 'Excellent, you collected 15 frostheart shards. Take this. It might suit your Nordic outfit fine. From now on we only can give you 2000 gold pieces for each shard.')):
                assert re.search(r'\b'+var+r'\s*=\s*'+str(key),code)
                assert f'setPlayerStorageValue(cid,{var},1)' in code
                assert f'doPlayerAddOutfit(cid, 251, {bit})' in code and f'doPlayerAddOutfit(cid, 252, {bit})' in code
                assert f'doPlayerRemoveItem(cid,7290,{count})' in code
                for word in words: assert "addKeyword({'"+word+"'}" in code
                assert prompt in code and success in code
                offers.append('{key='+str(key)+',male=251,female=252,bit='+str(bit)+',words={'+','.join(q(w) for w in words)+'},materials={{7290,'+str(count)+'}},prompt='+q(prompt)+',success='+q(success)+'}')
            return HEADER + (LUA/'norse_addon.lua').read_text('utf8').replace('@OFFERS@','{'+','.join(offers)+'}')
        if name == 'data/npc/scripts/Simon the Beggar.lua':
            # Only the two original addon hand-ins: premium, existing stock
            # base, exact receipts and materials. Preserve unbound lore
            # function and unrelated original Fibula key dialogue byte exact.
            assert code.count('if isPremium(cid) then')==2
            assert code.count('doPlayerRemoveMoney(cid,20000)')==1
            assert 'doPlayerRemoveMoney(cid,800)' in code and 'doSetItemActionId(item, 3940)' in code
            q=lambda value: '"'+value.replace('"','\"')+'"'
            offers=[]
            for var,key,bit,words,materials,price,prompt,success in (
                ('fbeggar',22029,1,('addon','dress'),((5883,100),),20000,
                 'For the small fee of 20000 gold pieces I will help you mix this potion. Just bring me 100 pieces of ape fur, which are necessary to create this potion. ...Do we have a deal?',
                 'Ah, right! The beggar beard or beggar dress! Here you go.'),
                ('sbeggar',22030,2,('staff',),((6107,1),),0,
                 "To get beggar staff you need to give me simon the beggar's staff. Do you have it with you?",
                 'Ah, right! The Beggar Staff! Here you go.')):
                assert re.search(r'\b'+var+r'\s*=\s*'+str(key),code)
                assert f'setPlayerStorageValue(cid,{var},1)' in code
                assert f'doPlayerAddOutfit(cid, 153, {bit})' in code and f'doPlayerAddOutfit(cid, 157, {bit})' in code
                for item, amount in materials: assert f'doPlayerRemoveItem(cid,{item},{amount})' in code
                for word in words: assert "addKeyword({'"+word+"'}" in code
                assert prompt.replace("'", "\\'") in code and success in code
                rows=','.join('{'+str(i)+','+str(n)+'}' for i,n in materials)
                offers.append('{key='+str(key)+',male=153,female=157,bit='+str(bit)+',price='+str(price)+',words={'+','.join(q(w) for w in words)+'},materials={'+rows+'},prompt='+q(prompt)+',success='+q(success)+'}')
            a,b=code.index('function BeggarFirst('),code.index('function key(')
            snippet=(LUA/'beggar_addon.lua').read_text('utf8').replace('@OFFERS@','{'+','.join(offers)+'}')
            code=code[:a]+snippet+'\n'+code[b:]
            a,b=code.index('node1 = keywordHandler:addKeyword'),code.index('node4 = keywordHandler:addKeyword')
            code=code[:a]+code[b:]
        if name == 'data/npc/scripts/Sandra.lua':
            # The original item is a lottery ticket, but legacy OTB maps 5957
            # to ClientID 5952, which the stock catalog identifies as a poem.
            # Bypass the legacy map only for this exact reward; the real stock
            # lottery action owns 5957. Keep the donor dialogue and price.
            old = 'doPlayerAddItem(cid, 5957, 1)'
            assert code.count(old) == 1 and self.ids[5957] == 5952
            assert 'doPlayerRemoveItem(cid, 7636,100)' in code
            catalog = ET.parse(self.target/'items/items.xml')
            assert catalog.find("./item[@id='5952']").get('name') == 'poem scroll'
            assert catalog.find("./item[@id='5957']").get('name') == 'lottery ticket'
            code = code.replace(old, 'Player(cid):addItem(5957, 1)')
            # Both donor fluid-belt aliases use the identical sex-specific
            # outfit bit. Preserve that pair and both historical receipts;
            # never consume another winning ticket for an owned addon.
            assert re.search(r'\bfmage\s*=\s*22005', code)
            assert re.search(r'\bfsummoner\s*=\s*22011', code)
            assert code.count('doPlayerRemoveItem(cid,5958,1)') == 2
            assert code.count('doPlayerAddOutfit(cid, 133, 1)') == 2
            assert code.count('doPlayerAddOutfit(cid, 138, 1)') == 2
            a, b = code.index('function MageFirst('), code.index('-------------------------------------------------SHOP')
            code = code[:a] + (LUA/'sandra_fluid_belt.lua').read_text('utf8') + '\n' + code[b:]
        if name == 'data/npc/scripts/Bozo.lua':
            # Original two Jester addons: exact carried 10000 gold plus
            # original materials; base must already exist in native stock.
            # Keep donor premium policy and the independent canonical receipts.
            assert code.count('if isPremium(cid) then')==code.count('doPlayerRemoveMoney(cid,10000)')==2
            assert re.search(r'\bojester\s*=\s*22035',code)
            for legacy in (2148,2152,2160): assert code.count(f'getPlayerItemCount(cid,{legacy})')==2
            q=lambda value: '"'+value.replace('"','\"')+'"'
            offers=[]
            for var,key,bit,word,materials,prompt,success in (
                ('fjester',22036,1,'staff',((5879,1),(5878,4)),
                 'To get jester staff you need to give me a giant spider silk, 4 minotaur leathers and 10000 gold coins. Do you have them with you?',
                 "You're hell of a guy, I bet you enjoyed it. As you represent everything a fool stands for, I give you this fool's sceptre to spiceup your jester outfit."),
                ('sjester',22037,2,'hat',((5909,5),),
                 'To get jester hat you need to give me 5 white piece of cloth and 10000 gold coins. Do you have them with you?',
                 'By Kurik, I knew you have it in you. You are a fool after my fancy. Take this jester hat, you deserve it. It will go nicely with your jester costume.')):
                assert re.search(r'\b'+var+r'\s*=\s*'+str(key),code)
                assert f'setPlayerStorageValue(cid,{var},1)' in code
                assert f'doPlayerAddOutfit(cid, 273, {bit})' in code and f'doPlayerAddOutfit(cid, 270, {bit})' in code
                for item, amount in materials: assert f'doPlayerRemoveItem(cid,{item},{amount})' in code
                assert "addKeyword({'"+word+"'}" in code
                assert prompt in code and success.replace("'", "\\'") in code
                rows=','.join('{'+str(i)+','+str(n)+'}' for i,n in materials)
                offers.append('{key='+str(key)+',male=273,female=270,bit='+str(bit)+',words={'+q(word)+'},materials={'+rows+'},prompt='+q(prompt)+',success='+q(success)+'}')
            return HEADER + (LUA/'jester_addon.lua').read_text('utf8').replace('@OFFERS@','{'+','.join(offers)+'}')
        if name == 'data/npc/scripts/Chondur.lua':
            # Local correction only: stock Shaman base must already be owned.
            # Donor plain Dworc voodoo doll3955 is native3002, not numbered9177.
            # Preserve donor earning policy (no explicit premium callback).
            assert 'isPremium' not in code
            q=lambda value: '"'+value.replace('"','\"')+'"'
            offers=[]
            for var,key,bit,words,materials,prompt,success in (
                ('fshaman',22020,2,('staff','first'),((3955,5),(5015,1),(5810,5)),
                 'To get shaman staff you need give me 5 Pirate Voodoo Doll, 5 Dworc Voodoo Dolls and 1 Mandrake. Do you have them with you?',
                 'Ah, right! The shaman staff! Here you go.'),
                ('sshaman',22021,1,('mask','second'),((3966,5),(3967,5)),
                 'To get shaman mask you need give me 5 banana staffs and 5 tribal masks. Do you have them with you?',
                 'Ah, right! The shaman mask! Here you go.')):
                assert re.search(r'\b'+var+r'\s*=\s*'+str(key),code)
                assert f'setPlayerStorageValue(cid,{var},1)' in code
                assert f'doPlayerAddOutfit(cid, 154, {bit})' in code and f'doPlayerAddOutfit(cid, 158, {bit})' in code
                for item, amount in materials: assert f'doPlayerRemoveItem(cid,{item},{amount})' in code
                for word in words: assert "addKeyword({'"+word+"'}" in code
                assert prompt in code and success in code
                rows=','.join('{3002,'+str(n)+',native=true}' if i==3955 else '{'+str(i)+','+str(n)+'}' for i,n in materials)
                offers.append('{key='+str(key)+',male=154,female=158,bit='+str(bit)+',words={'+','.join(q(w) for w in words)+'},materials={'+rows+'},prompt='+q(prompt)+',success='+q(success)+'}')
            return HEADER + (LUA/'shaman_addon.lua').read_text('utf8').replace('@OFFERS@','{'+','.join(offers)+'}')
        if name in ('data/npc/scripts/Atrad.lua','data/npc/scripts/Erayo.lua',
                    'data/npc/scripts/Ariella.lua','data/npc/scripts/Duncan.lua'):
            # Four source addon callbacks implicitly grant locked stock base
            # when absent. Existing native base ownership required before
            # debit; no new base acquisition or global catalog changes.
            var,key,male,female,bit,words,materials,prompt,success = {
                'Atrad': ('sassassin',22027,152,156,2,('addon',),((5804,1),(5930,1)),
                          'To get assassin katana you need give me 1 behemoth claw and 1 nose ring. Do you have them with you?',
                          'Ah, right! The assassin katana! Here you go.'),
                'Erayo': ('fassassin',22026,152,156,1,('addon',),((5909,50),(5910,50),(5911,50),(5912,50),(5913,50),(5914,50),(5886,10)),
                          'To get assassin headpiece you need give me 50 blue piece of cloth, 50 green piece of cloth, 50 red piece of cloth, 50 brown piece of cloth, 50 yellow piece of cloth, 50 white piece of cloth and 10 spider silk yarns. Do you have them with you?',
                          'Ah, right! The assassin headpiece! Here you go.'),
                'Ariella': ('spirate',22034,151,155,2,('hat','addon'),((6101,1),(6102,1),(6100,1),(6099,1)),
                            "To get pirate hat you need give me brutus bloodbeard's hat, lethal lissy's shirt, ron the ripper's sabre and deadeye devious' eye patch. Do you have them with you?",
                            'Ah, right! The pirate hat! Here you go.'),
                'Duncan': ('fpirate',22033,151,155,1,('sabre','addon'),((6126,100),(6097,100),(6098,100)),
                           'To get pirate sabre you need give me 100 hooks, 100 peg legs and 100 eye patches. Do you have them with you?',
                           'Ah, right! The pirate sabre! Here you go.')
            }[Path(name).stem]
            assert re.search(r'\b'+var+r'\s*=\s*'+str(key),code)
            assert f'setPlayerStorageValue(cid,{var},1)' in code and 'if isPremium(cid) then' in code
            assert f'doPlayerAddOutfit(cid, {male}, {bit})' in code and f'doPlayerAddOutfit(cid, {female}, {bit})' in code
            for item,amount in materials:assert f'doPlayerRemoveItem(cid,{item},{amount})' in code
            assert prompt.replace("'", "\\'") in code and success in code
            q=lambda value: '"'+value.replace('"','\\"')+'"'
            offer='{key='+str(key)+',male='+str(male)+',female='+str(female)+',bit='+str(bit)+',words={'+','.join(q(w) for w in words)+'},materials={'+','.join('{'+str(i)+','+str(n)+'}' for i,n in materials)+'},prompt='+q(prompt)+',success='+q(success)+'}'
            return HEADER + (LUA/'locked_outfit_addon.lua').read_text('utf8').replace('@OFFERS@','{'+offer+'}')
        if name == 'data/npc/scripts/Ceiron.lua':
            # Exact original Druid second addon receipt and marked chain.
            # Tom/Ustan first addon 12004 is separate; no new prerequisite.
            assert 'sdruid        = 22042' in code and 'setPlayerStorageValue(cid,sdruid,1)' in code
            assert 'doPlayerAddOutfit(cid, 144, 2)' in code and 'doPlayerAddOutfit(cid, 148, 2)' in code
            for item,amount in ((5937,1),(5906,100),(5942,1),(5940,1)):
                assert f'doPlayerRemoveItem(cid,{item},{amount})' in code
            assert 'if isPremium(cid) then' in code
            return HEADER + (LUA/'ceiron.lua').read_text('utf8')
        if name in ('data/npc/scripts/Ajax.lua','data/npc/scripts/Bron.lua'):
            # Stock Barbarian receipts, no invented Ajax prerequisite. Native
            # Bron proof rejected authentic fighting spirit and took ectoplasm;
            # bypass the bad global mapping only for this exact offer.
            var,key,bit,materials,prompt,success = {
                'Ajax': ('fbarbarian',22015,1,((5880,100),(5892,1),(5893,50),(5876,50)),
                         'To get barbarian axe you need give me 100 iron ore, a chunk of crude iron, 50 behemoth fangs and 50 lizard leathers. Do you have them with you?',
                         'Ah, right! The barbarian axe! Here you go.'),
                'Bron': ('sbarbarian',22016,2,((5884,1),(5885,1),(5911,50),(5910,50),(5886,10)),
                         "To get barbarian wig you need give me a fighting spirit, the warrior's sweat, 50 red pieces of cloth, 50 green pieces of cloth and 10 spider silk yarns. Do you have them with you?",
                         'Ah, right! The barbarian wig! Here you go.')
            }[Path(name).stem]
            assert re.search(r'\b'+var+r'\s*=\s*'+str(key),code)
            assert f'setPlayerStorageValue(cid,{var},1)' in code and 'if isPremium(cid) then' in code
            assert f'doPlayerAddOutfit(cid, 143, {bit})' in code and f'doPlayerAddOutfit(cid, 147, {bit})' in code
            for item,amount in materials:assert f'doPlayerRemoveItem(cid,{item},{amount})' in code
            if Path(name).stem=='Ajax':assert 'getPlayerStorageValue(cid,barbarian)' in code and not re.search(r'\bbarbarian\s*=',code)
            assert prompt.replace("'", "\\'") in code and success in code
            q=lambda value: '"'+value.replace('"','\\"')+'"'
            offer='{key='+str(key)+',male=143,female=147,bit='+str(bit)+',words={"addon"},materials={'+','.join('{'+str(i)+','+str(n)+(',true' if i==5884 and Path(name).stem=='Bron' else '')+'}' for i,n in materials)+'},prompt='+q(prompt)+',success='+q(success)+'}'
            return HEADER + (LUA/'barbarian_addon.lua').read_text('utf8').replace('@OFFERS@','{'+offer+'}')
        if name in ('data/npc/scripts/Morgan.lua','data/npc/scripts/Gregor.lua','data/npc/scripts/Trisha.lua'):
            # Four distinct stock receipts and original material lists. Morgan
            # compound phrase no longer selects earlier generic sword keyword.
            # Trisha alone uses the authentic native fighting spirit CID5884.
            specs = {
                'Morgan': [
                    ('fknight',22007,131,139,1,('sword','knight','knight sword'),((5892,1),(5880,100)),
                     'To get knight sword you need give me a chunk of crude iron and 100 iron ores. Do you have it with you?',
                     'Ah, right! The knight sword! Here you go.'),
                    ('swarrior',22039,134,142,2,('warrior','warrior addon','warrior sword'),((5887,1),(5880,100)),
                     'To get warrior sword you need give me 100 iron ores and a piece of royal steel. Do you have them with you?',
                     'Ah, right! The warrior sword! Here you go.')],
                'Gregor': [('sknight',22008,131,139,2,('addon',),((5893,100),(5924,1),(5885,1),(5887,1)),
                     "To get knight horned helmet you need give me 100 perfect behemoth fangs, a damaged steel helmet, warrior's sweat and a royal steel. Do you have them with you?",
                     'Ah, right! The knight horned helmet or adorned helmet! Here you go.')],
                'Trisha': [('fwarrior',22038,134,142,1,('shoulder spike','addon'),((5925,100),(5899,100),(5884,1),(10020,1)),
                     'To get warrior shoulder spike you need give me 100 hardened bones, 100 turtle shells, a fighting spirit and a dragon claw. Do you have it with you?',
                     'Ah, right! The warrior shoulder spike! Here you go.')]
            }[Path(name).stem]
            rows=[]
            for var,key,male,female,bit,words,materials,prompt,success in specs:
                assert re.search(r'\b'+var+r'\s*=\s*'+str(key),code)
                assert f'setPlayerStorageValue(cid,{var},1)' in code and 'if isPremium(cid) then' in code
                assert f'doPlayerAddOutfit(cid, {male}, {bit})' in code and f'doPlayerAddOutfit(cid, {female}, {bit})' in code
                for item,amount in materials:assert f'doPlayerRemoveItem(cid,{item},{amount})' in code
                assert prompt.replace("'", "\\'") in code and success in code
                q=lambda value: '"'+value.replace('"','\\"')+'"'
                rows.append('{key='+str(key)+',male='+str(male)+',female='+str(female)+',bit='+str(bit)+',words={'+','.join(q(w) for w in words)+'},materials={'+','.join('{'+str(i)+','+str(n)+(',true' if i==5884 and Path(name).stem=='Trisha' else '')+'}' for i,n in materials)+'},prompt='+q(prompt)+',success='+q(success)+'}')
            return HEADER + (LUA/'knight_warrior.lua').read_text('utf8').replace('@OFFERS@','{'+','.join(rows)+'}')
        if name in ('data/npc/scripts/Ishina.lua', 'data/npc/scripts/Habdel.lua',
                    'data/npc/scripts/Razan.lua', 'data/npc/scripts/Miraia.lua'):
            # Two byte-identical donor pairs, different canonical addon keys.
            # Native source baseline proved malformed yes and undefined key2.
            first = Path(name).stem in ('Ishina', 'Habdel')
            bit, key = (1, 22017) if first else (2, 22018)
            mats = [(5945,1)] if first else [(5883,100),(5895,100),(5891,2),(5912,100)]
            for item, amount in mats:
                assert f'doPlayerRemoveItem(cid,{item},{amount})' in code
            assert f'doPlayerAddOutfit(cid, 146, {bit})' in code and f'doPlayerAddOutfit(cid, 150, {bit})' in code
            assert 'if isPremium(cid) then' in code
            if first:
                assert 'foriental    = 22017' in code and 'setPlayerStorageValue(cid,foriental,1)' in code
                keyword, title, alt, cost = 'scimitar', 'oriental scimitar', 'oriental scimitar', 'a mermaid comb'
                success = 'Ah, right! The oriental scimitar or oriental jewelled belt! Here you go.'
            else:
                assert 'oriental    = 22017' in code and 'oriental    = 22018' in code
                assert 'setPlayerStorageValue(cid,soriental,1)' in code and not re.search(r'\bsoriental\s*=', code)
                keyword, title, alt, cost = 'turban', 'oriental turban', 'oriental veil', '100 ape furs, 100 fish fins, 2 enchanted chicken wings and 100 blue pieces of cloth'
                success = 'Ah, right! The oriental turban or oriental veil! Here you go.'
            pronoun = 'it' if first else 'them'
            prompt1 = f'To get {title} you need give me {cost}. Do you have {pronoun} with you?'
            prompt2 = f'To get {alt} you need give me {cost}. Do you have {pronoun} with you?'
            assert prompt1 in code and prompt2 in code and success in code
            template = (LUA/'oriental_addon.lua').read_text('utf8')
            for token, value in (('BIT',str(bit)),('KEY',str(key)),('MATERIALS','{'+','.join('{'+str(i)+','+str(n)+'}' for i,n in mats)+'}'),('KEYWORD',keyword),('PROMPT1',prompt1),('PROMPT2',prompt2),('SUCCESS',success)):
                template=template.replace('@'+token+'@',value)
            return HEADER + template
        if name in ('data/npc/scripts/Tom.lua', 'data/npc/scripts/Ustan.lua'):
            # Exact stock Druid paws dialogue conflicts with native literal
            # shop keyword "bear paw"; keep XML trade unchanged.
            assert 'local addonStatus = 12004' in code and 'storage = 12005' in code
            assert "msgcontains(msg, 'bear paws')" in code
            assert 'doPlayerRemoveItem(cid, 5896, 50)' in code and 'doPlayerRemoveItem(cid, 5897, 50)' in code
            assert 'doPlayerAddOutfit(cid, 144, 1)' in code and 'doPlayerAddOutfit(cid, 148, 1)' in code
            return HEADER + (LUA/'tom_paws.lua').read_text('utf8')
        if name in ('data/npc/scripts/Norma.lua', 'data/npc/scripts/Hanna.lua'):
            # Shared Citizen hat journal, distinct source dialogue; keep all XML
            # keyword/shop modules unchanged, no new premium gate.
            assert 'local addonStatus = 12002' in code and 'storage = 12003' in code
            assert 'doPlayerAddOutfit(cid, 128, 2)' in code and 'doPlayerAddOutfit(cid, 136, 2)' in code
            for item, amount in ((5890,100),(5902,50),(2480,1)):
                assert f'doPlayerRemoveItem(cid, {item}, {amount})' in code
            opening = {
                'data/npc/scripts/Norma.lua': r"Pretty, isn\'t it? I made it myself, but I could teach you how to do that if you like. What do you say?",
                'data/npc/scripts/Hanna.lua': r"Pretty, isn\'t it? My friend Norma taught me how to make it, but I could help you with one if you like. What do you say?",
            }[name]
            assert opening in code
            return HEADER + (LUA/'citizen_hat.lua').read_text('utf8').replace('@OPENING@', opening)
        if name == 'data/npc/scripts/Lynda.lua':
            # Classic Mage wand only: exact original materials, canonical receipt;
            # donor female look mistakenly grants Summoner and male omits receipt.
            assert 'fmage        = 22663' in code and 'doPlayerAddOutfit(cid, 141, 1)' in code
            assert "node2:addChildKeyword({'yes'}, SummonerFirst, {})" in code and 'function SummonerFirst' not in code
            for item, amount in ((2181,1),(2182,1),(2183,1),(2185,1),(2186,1),(2187,1),(2188,1),(2189,1),(2190,1),(2191,1),(5904,10),(2193,20),(5809,1)):
                assert f'doPlayerRemoveItem(cid,{item},{amount})' in code
            return HEADER + (LUA/'lynda.lua').read_text('utf8')
        if name == 'data/npc/scripts/Banshee Queen.lua':
            # Stock Wizard addon one-time grant; keep canonical donor storage.
            assert 'wizard        = 21314' in code and 'doPlayerRemoveItem(cid,5922,50)' in code
            return HEADER + (LUA/'banshee_queen.lua').read_text('utf8')
        if name in ('data/npc/scripts/Pompan.lua', 'data/npc/scripts/Esrik.lua'):
            fixes = {
                'data/npc/scripts/Pompan.lua': (
                    ('expedition backpack', 10330, 10324), ('expedition bag', 10331, 10325),
                    ('dragon backpack', 10332, 10326), ('minotaur backpack', 10333, 10327),
                    ('dragon tapestry', 10353, 10347), ('corrupted flag', 10415, 10409),
                    ('high guard flag', 10421, 10415), ('legionnaire flags', 10423, 10417),
                    ('zaogun flag', 10419, 10413), ('watch', 112, 2906), ('inkwell', 127, 3509),
                ),
                'data/npc/scripts/Esrik.lua': (('dagger', 3238, 3267),),
            }
            for label, old_id, new_id in fixes[name]:
                pattern = r'(\{name\s*=\s*["\']' + re.escape(label) + r'["\']\s*,\s*id\s*=\s*)' + str(old_id) + r'\b'
                code, count = re.subn(pattern, lambda m: m[1] + str(new_id), code)
                assert count == 1, (name, label)
            if name.endswith('/Esrik.lua'):
                # Reserve only these exact offers: mapped boots are a door,
                # alternate boots have different asset/balance, and both
                # available sais are modern fist weapons, not donor sword.
                for label, old_id in (('draken boots', 11705), ('sais', 10389)):
                    pattern = r'^([ \t]*)table\.insert\(items,\s*\{name="' + re.escape(label) + r'",\s*id=' + str(old_id) + r',[^\n]+\)[ \t]*$'
                    code, count = re.subn(pattern, r'\1-- Reserved pending original asset/catalog identity.', code, flags=re.M)
                    assert count == 1, (name, label)
        if name == 'data/npc/scripts/Cael.lua':
            # Tome hand-in must follow an affirmative reply, never an
            # arbitrary message. Cancel stale offers at greeting/release.
            opening = '''if(not npcHandler:isFocused(cid)) then
		return false
	elseif msgcontains(msg, "tome") then'''
            guarded = '''if(not npcHandler:isFocused(cid)) then
		return false
	end
	local answer = msg:lower():match("^%s*(.-)%s*$")
	if Topic[cid] == 1 and answer ~= "yes" then
		Topic[cid] = 0
		if answer == "no" then
			npcHandler:say("Alright, come back when you are ready.", cid)
			return true
		end
	end
	if msgcontains(msg, "tome") then'''
            assert code.count(opening) == 1 and code.count('elseif Topic[cid] == 1 then') == 1, name
            code = code.replace(opening, guarded, 1)
            code = code.replace('elseif Topic[cid] == 1 then', 'elseif Topic[cid] == 1 and answer == "yes" then', 1)
            hook = 'npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)'
            assert code.count(hook) == 1, name
            code = code.replace(hook, '''local function resetTopic(cid)
	Topic[cid] = 0
	return true
end
npcHandler:setCallback(CALLBACK_GREET, resetTopic)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, resetTopic)
''' + hook, 1)
            # The native shop opens successfully, but stale TFS0.4 talkUser
            # is undefined here; reset only the focused player's topic.
            assert code.count('Topic[talkUser] = 0') == 1, name
            code = code.replace('Topic[talkUser] = 0', 'Topic[cid] = 0', 1)
            # Cael's original two furniture hand-ins are heavier than their
            # input. Commit the exact carried exchange before updating the
            # weekly throne timestamp; keep other dialogue/topics intact.
            assert self.convert(11200) == '10289' and self.convert(11127) == '10216', name
            assert self.convert(5911) == '5911' and self.convert(11199) == '10288', name
            for obsolete in ('\telseif Topic[cid] == 2 and msgcontains(msg, "yes") and doPlayerRemoveItem(cid, 11200, 1) == TRUE then\n\t\tdoPlayerAddItem(cid, 11127, 1)\n\t\tnpcHandler:say("Let\'s put this little lantern here.. there you go. I wrap it up for you, just unwrap it in your house again!", cid)\n\t\tTopic[cid] = 0\n', '\telseif Topic[cid] == 3 and msgcontains(msg, "yes") and doPlayerRemoveItem(cid, 5911, 1) == TRUE then\n\t\tdoPlayerAddItem(cid, 11199, 1)\n\t\tnpcHandler:say("Let\'s put this cloth over the seat.. there you go. I wrap it up for you, just unwrap it in your house again!", cid)\n\t\tsetPlayerStorageValue(cid, clothTime, os.time())\n\t\tTopic[cid] = 0\n'):
                assert code.count(obsolete) == 1, name
                code = code.replace(obsolete, '', 1)
            assert code.count('function creatureSayCallback(cid, type, msg)') == 1, name
            code = code.replace('function creatureSayCallback(cid, type, msg)', '-- These two donated furniture exchanges are heavier than the original\n-- material. Keep the carried material and weekly entitlement on failure.\nlocal function furnitureReply(cid, _, msg)\n    local topic = Topic[cid]\n    if topic ~= 2 and topic ~= 3 then return true end\n    Topic[cid] = 0\n    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return true end\n    local answer = msg:lower():match("^%s*(.-)%s*$")\n    if answer ~= "yes" and answer ~= "no" then return true end\n    local player = Player(cid)\n    if not player or not player:isPlayer() then return true end\n    if answer == "no" then\n        npcHandler:say("Alright, come back when you are ready.", cid)\n        npcHandler.talkStart[cid] = os.time()\n        return false\n    end\n    local now = os.time()\n    local redLantern, redCloth = Angelion18.client(11200), Angelion18.client(5911)\n    local statueKit, throneKit = Angelion18.client(11127), Angelion18.client(11199)\n    local material = topic == 2 and redLantern or redCloth\n    local reward = topic == 2 and statueKit or throneKit\n    local allowed = player:getStorageValue(tomes) >= (topic == 2 and 11 or 12)\n        and (topic == 2 or os.difftime(now, player:getStorageValue(clothTime)) >= 604800)\n    if not allowed then\n        npcHandler:say("I cannot make that for you right now.", cid)\n    elseif player:getItemCount(material) < 1 then\n        npcHandler:say(topic == 2 and "Bring me a red lantern first." or "Bring me a piece of red cloth first.", cid)\n    elseif not player:exchangeItemsExact(material, 1, reward, 1) then\n        npcHandler:say("Make room for the package first. Keep your material for now.", cid)\n    elseif topic == 2 then\n        npcHandler:say("Let\'s put this little lantern here.. there you go. I wrap it up for you, just unwrap it in your house again!", cid)\n    else\n        player:setStorageValue(clothTime, now)\n        npcHandler:say("Let\'s put this cloth over the seat.. there you go. I wrap it up for you, just unwrap it in your house again!", cid)\n    end\n    npcHandler.talkStart[cid] = now\n    return false\nend\n\n' + 'function creatureSayCallback(cid, type, msg)', 1)
            code = code.replace(hook, 'npcHandler:setCallback(CALLBACK_CREATURE_SAY, furnitureReply)\n' + hook, 1)
        if name in ('data/npc/scripts/iodpaladin.lua', 'data/npc/scripts/iodknight.lua',
                    'data/npc/scripts/ioddruid.lua', 'data/npc/scripts/iodsorcerer.lua'):
            # Donor vow contains "yes" and was intercepted by the broad
            # yes branch. Native classic IoD already establishes level 8,
            # unvocated player and island-town requirements, no starter gear.
            classes = {'iodpaladin':('paladin',3),'iodknight':('knight',4),
                       'ioddruid':('druid',2),'iodsorcerer':('sorcerer',1)}
            vocation, vocation_id = classes[Path(name).stem]
            assert f'doPlayerSetVocation(cid, {vocation_id})' in code
            assert f'Say it Proudly: Yes, I Want to Become a {vocation}!' in code
            assert code.count("item = 'You do not have the required Level or You Already have a Vocation!.'") == 1
            assert code.count('npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)') == 1
            begin = code.index("item = 'You do not have the required Level")
            end = code.index('npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)')
            replacement = """local vocationName = "__VOC__"
local vocationId = __ID__
local pending = {}
local unavailable = "You do not have the required Level or You Already have a Vocation!."
local function eligible(player)
    local island = Town("Island of Destiny")
    return player and player:isPlayer() and island
        and player:getTown():getId() == island:getId()
        and player:getLevel() >= 8 and player:getVocation():getId() == 0
        and player:getStorageValue(43211) ~= 1
end
local function clearChoice(cid)
    pending[cid] = nil
    return true
end
function creatureSayCallback(cid, type, msg)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then
        pending[cid] = nil
        return false
    end
    local answer = msg:lower():match("^%s*(.-)%s*$")
    local prior = pending[cid]
    pending[cid] = nil
    local player = Player(cid)
    if answer == "no" then
        if prior then npcHandler:say("Ok than.", cid) end
        return true
    end
    if answer ~= "ok" and answer ~= "yes" and answer ~= ("yes, i want to become a " .. vocationName .. "!") then
        return true
    end
    if not eligible(player) then
        npcHandler:say(unavailable, cid)
        return true
    end
    if answer == "ok" then
        pending[cid] = 1
        npcHandler:say("Do you Want to become a {" .. vocationName .. "}?", cid)
    elseif answer == "yes" and prior == 1 then
        pending[cid] = 2
        npcHandler:say("Say it Proudly: Yes, I Want to Become a " .. vocationName .. "!", cid)
    elseif answer == ("yes, i want to become a " .. vocationName .. "!") and prior == 2 then
        local vocation = Vocation(vocationId)
        if vocation and player:setVocation(vocation) and player:getVocation():getId() == vocationId then
            player:setStorageValue(43211, 1)
            npcHandler:say("Congratulations now you are " .. vocationName .. ", Go to the dungeon and take your items and hunt.", cid)
            doSendMagicEffect(getCreaturePosition(cid), 14)
        else
            npcHandler:say(unavailable, cid)
        end
    end
    return true
end
npcHandler:setCallback(CALLBACK_GREET, clearChoice)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, clearChoice)
local function clearOnOtherSpeech(cid, _, msg)
    local answer = msg:lower():match("^%s*(.-)%s*$")
    if answer ~= "ok" and answer ~= "yes" and answer ~= "no" and answer ~= ("yes, i want to become a " .. vocationName .. "!") then
        pending[cid] = nil
    end
    return true
end
npcHandler:setCallback(CALLBACK_CREATURE_SAY, clearOnOtherSpeech)
"""
            code = code[:begin] + replacement.replace('__VOC__', vocation).replace('__ID__', str(vocation_id)) + code[end:]
        if name == 'data/npc/scripts/Arkulius.lua':
            # Legacy stage2 removes the matter, drops a failed inventory grant
            # on the floor and advances stage3 even when no reward fits.
            # Native exact exchange preserves inventory and identity on failure.
            old = '''if --[[getPlayerStorageValue(cid, storageKill) == 2 and]] doPlayerRemoveItem(cid, 8310, 1) == TRUE then
				npcHandler:say("AMAZING!! I'm going to start immediately with the research. If it turns out the way I expect it, Alverus will be revived soon!! Here, take this as a reward and try to collect more of this substance. I'll make you a good offer, I promise. ", cid)
				doPlayerAddItem(cid, isSorcerer(cid) and 8867 or isDruid(cid) and 8869 or isPaladin(cid) and 8853 or isKnight(cid) and 8883, 1)
				setPlayerStorageValue(cid, storageMain, 3)
			end'''
            new = '''local player = Player(cid)
			if not player or not player:isPlayer() then return false end
			local reward = isSorcerer(cid) and 8867 or isDruid(cid) and 8869 or isPaladin(cid) and 8853 or isKnight(cid) and 8883
			local matter = Angelion18.client(8310)
			if not reward or player:getItemCount(matter) < 1 then return true end
			if not player:exchangeItemsExact(matter, 1, Angelion18.client(reward), 1) then
				npcHandler:say("You do not have enough room or capacity.", cid)
				return true
			end
			player:setStorageValue(storageMain, 3)
			npcHandler:say("AMAZING!! I'm going to start immediately with the research. If it turns out the way I expect it, Alverus will be revived soon!! Here, take this as a reward and try to collect more of this substance. I'll make you a good offer, I promise. ", cid)'''
            assert code.count(old) == 1, name
            code = code.replace(old, new, 1)

            # First sphere mission needs explicit consent. The donor only
            # offers it to one of the four professions, at level >=80.
            # A decline or unrelated reply must consume the pending offer.
            start = 'function creatureSayCallback(cid, type, msg)'
            hook = 'npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)'
            assert code.count(start) == code.count(hook) == 1, name
            helper = """local function sphereEligible(cid)
    local player = Player(cid)
    return player and player:isPlayer() and player:getLevel() >= 80
        and (player:isSorcerer() or player:isDruid() or player:isPaladin() or player:isKnight())
end
local function resetSphereOffer(cid)
    Topic[cid] = 0
    return true
end
local function sphereReply(cid, _, msg)
    if Topic[cid] ~= 1 then return true end
    local answer = msg:lower():match("^%s*(.-)%s*$")
    if answer ~= "yes" or not npcHandler:isFocused(cid)
            or not npcHandler:isInRange(cid) or not sphereEligible(cid)
            or getPlayerStorageValue(cid, storageMain) >= 1 then
        Topic[cid] = 0
    end
    return true
end

"""
            code = code.replace(start, helper + start, 1)
            gate = 'if getPlayerLevel(cid) >= 80 then\n\t\t\t\tif'
            assert code.count(gate) == 1, name
            code = code.replace(gate, 'if sphereEligible(cid) then\n\t\t\t\tif', 1)
            old_yes = 'elseif Topic[cid] == 1 and msgcontains(msg, "yes") then'
            assert code.count(old_yes) == 1, name
            code = code.replace(old_yes, 'elseif Topic[cid] == 1 and msg:lower():match("^%s*(.-)%s*$") == "yes" then', 1)
            code = code.replace(hook, 'npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, resetSphereOffer)\nnpcHandler:setCallback(CALLBACK_CREATURE_SAY, sphereReply)\n' + hook, 1)
        if name == 'data/npc/scripts/zaoarena.lua':
            # Chrak: a rejected or ambiguous offer cannot authorize the arena.
            old = '  if msgcontains(msg, "yes") and Topic[talkUser] == 1 and getPlayerStorageValue(cid, storage) < 1 then'
            new = """  local answer = msg:lower():match("^%s*(.-)%s*$")
  if answer == "no" and Topic[talkUser] == 1 then
    Topic[talkUser] = 0
    return true
  end
  if answer == "yes" and Topic[talkUser] == 1 and getPlayerStorageValue(cid, storage) < 1 then"""
            assert code.count(old) == 1, name
            code = code.replace(old, new, 1)
            old = '  elseif msgcontains(msg, "battle")'
            new = """  elseif (msgcontains(msg, "yes") or msgcontains(msg, "no")) and Topic[talkUser] == 1 then
    Topic[talkUser] = 0
    return true
  elseif msgcontains(msg, "battle")"""
            assert code.count(old) == 1, name
            code = code.replace(old, new, 1)
        if name.endswith('/raymondstriker.lua'):
            code = code.replace('tasks["pirate ghost"]', '{storage = 14005, amount = 3000}')
            code = code.replace('elseif (getPlayerStorageValue(cid, pirate.storage) == pirate.amount) then',
                                'elseif getPlayerStorageValue(cid, 14005) == 3000 then\n'
                                '            if getPlayerStorageValue(cid, 14105) < 1 then setPlayerStorageValue(cid, 14105, 1) end')
        if name.endswith('/iodship.lua'):
            code = re.sub(r'''npcHandler:say\("Nope, wha'ever.*?\n\s*Topic\[cid\] = 5''',
                          'npcHandler:say("Please choose a valid city.", cid)\\n            Topic[cid] = 4', code)
            code = code.replace('local v = getTownId(Town[cid])', 'local v = getTownId(Town[cid])\n'
                                '            if not v then Topic[cid] = 4 return true end')
        if name.split('/')[-1] in ('Lightfoot.lua', 'Golem Guardian.lua', 'Dustrunner.lua', 'Demon Skeleton.lua'):
            code = self.source('data/npc/scripts/default.lua')
        if name.endswith('/killinginthenameof.lua'):
            return HEADER + (LUA/'grizzly.lua').read_text('utf8')
        if re.search(r'\b(?:db\.|io\.|os\.execute|dofile\(|loadfile\(|require\(|loadstring|doItemSetAttribute|doPlayerAddAddons|doTargetCombatCondition|openShopWindow|doNpcSellItem|doNPCTalkALot|getVocationInfo|doCreatureSayWithDelay|isSkulled|doNpcSetCreatureFocus)', code):
            raise ValueError('API especial, SQL o tienda personalizada')
        if 'NpcSystem.parseParameters' not in code or 'onCreatureSay' not in code:
            raise ValueError('protocolo NPC personalizado')
        # The 1.8 XML backend sends userdata to NpcHandler, which passes numeric
        # cids to dialogue callbacks. Publish only the engine entry points.
        code = re.sub(r'\bdoPlayerSetStorageValue\b', 'setPlayerStorageValue', code)
        code = re.sub(r'\btable\.maxn\(([\w.]+)\)', r'#\1', code)
        code = re.sub(r'\bunpack\(', 'table.unpack(', code)
        for voc in ('Sorcerer', 'Druid', 'Knight', 'Paladin'):
            code = re.sub(r'\bis'+voc+r'\((\w+)\)', r'Player(\1):is'+voc+'()', code)
        # These named stock vendors reproduce a donor typo: the single energy
        # field offer uses the fire field ID. The donor's own backpack-energy
        # offer identifies 2277; keep every price, subtype and other row intact.
        if Path(name).stem in {'Asima','Chuckles','Fenech','Frans','Frederik','Nelly','Rabaz',
                               'Rachel','Shiriel','Sigurd','Tandros','Topsy','Xodet'}:
            energy = r"(:addBuyableItem\(\{'energy field'\},\s*)2301(,\s*\d+,\s*\d+,\s*'energy field rune'\))"
            code, count = re.subn(energy, r'\g<1>2277\2', code)
            assert count == (2 if Path(name).stem == 'Shiriel' else 1), name
        # Resolve only item arguments. Never translate prices, subtypes or storages.
        def shop(m):
            result = m[1]+self.convert(m[2])
            if m[3]:
                result += ', '+self.convert(m[3])
            return result
        for method in ('addBuyableItemContainer', 'addSellableItem', 'addBuyableItem'):
            tail = r',\s*(\d+)' if method.endswith('Container') else '()'
            code, count = re.subn(r'(:'+method+r'\s*\(\s*\{[^}]*\}\s*,\s*)(\d+)'+tail, shop, code)
            if count != code.count(':'+method+'('):
                raise ValueError('tienda dinámica')
        code = re.sub(r'(:addBuyableItem\(\s*\{[^}]*\}\s*,\s*\d+\s*,\s*\d+\s*,\s*)([\'"])',
                      r'\g<1>1, \2', code)
        # Arito's original mug of water has the same speech alias as fish.
        # Preserve exactly its converted container ID, one-gold price and water subtype.
        if name == 'data/npc/scripts/Arito.lua':
            old = "shopModule:addBuyableItem({'fish'}, 2012, 1, 1,'mug of water')"
            assert self.source(name).count(old) == 1, name
            assert self.source(name).count("shopModule:addBuyableItem({'fish'}, 2667, 6, 1,'fish')") == 1, name
            assert self.convert('2012') == '2880' and self.convert('2667') == '3578', name
            old = "shopModule:addBuyableItem({'fish'}, 2880, 1, 1,'mug of water')"
            new = old.replace("{'fish'}", "{'mug of water'}")
            assert code.count(old) == 1 and new not in code, name
            code = code.replace(old, new, 1)
        # These three named Lua offers are exact donor ordinary items, not the
        # quest items selected by the global legacy mapping. Restrict the fix
        # to the original row; preserve every other Lua/XML offer and mapping.
        ordinary_offer = {
            'data/npc/scripts/Boozer.lua': ('cookie', 2687, 130, 3598, 5),
            'data/npc/scripts/Clyde.lua': ('cookie', 2687, 130, 3598, 2),
            'data/npc/scripts/Shiantis.lua': ('watch', 2036, 112, 2906, 20),
        }.get(name)
        if ordinary_offer:
            label, donor_id, mapped_id, native_id, price = ordinary_offer
            def row(item):
                return f"shopModule:addBuyableItem({{'{label}'}}, {item}, {price}, 1,'{label}')"
            assert self.source(name).count(row(donor_id)) == 1, name
            assert self.convert(donor_id) == str(mapped_id), name
            assert code.count(row(mapped_id)) == 1 and row(native_id) not in code, name
            code = code.replace(row(mapped_id), row(native_id), 1)
        # The thirteen stock first-wand/rod vendors share the same one-time
        # receipt. Replace only their original grant callback(s); every shop
        # registration and Shiriel's duplicated donor structure stay intact.
        if Path(name).stem in {'Asima','Chuckles','Fenech','Frans','Frederik','Nelly','Rabaz',
                               'Rachel','Shiriel','Sigurd','Tandros','Topsy','Xodet'}:
            marker = r'function creatureSayCallback\(cid, type, msg\).*?npcHandler:addModule\(FocusModule:new\(\)\)'
            original = re.findall(marker, code, flags=re.S)
            expected = 2 if Path(name).stem == 'Shiriel' else 1
            assert len(original) == expected and all(
                all(part in block for part in ('local items = {[1] = 2190, [2] = 2182, [5] = 2190, [6] = 2182}',
                                               'getPlayerStorageValue(cid, 30002) == -1',
                                               'doPlayerAddItem(cid, items[getPlayerVocation(cid)], 1)',
                                               'setPlayerStorageValue(cid, 30002, 1)'))
                for block in original), name
            code, count = re.subn(marker, lambda _: (LUA/'starter_magic_claim.lua').read_text('utf8'),
                                  code, flags=re.S)
            assert count == expected, name
        # Inject only the two M4 referral callbacks after legacy catalog conversion;
        # keep the NPC XML, original shop and prices, and all other generated code.
        if name in ('data/npc/scripts/Snake Eye.lua', 'data/npc/scripts/Ahmet.lua'):
            marker = 'npcHandler:addModule(FocusModule:new())'
            assert code.count(marker) == 1 and 'CALLBACK_MESSAGE_DEFAULT' not in code, name
            referral = 'snake_eye_referral.lua' if name.endswith('/Snake Eye.lua') else 'ahmet_referral.lua'
            code = code.replace(marker, (LUA/referral).read_text('utf8') + marker)
        export = '\n'.join(f'_G.{fn} = {fn}' for fn in
                           ('onCreatureAppear', 'onCreatureDisappear', 'onCreatureSay', 'onThink',
                            'onCreatureMove', 'onPlayerCloseChannel', 'onPlayerEndTrade')
                           if re.search(r'function\s+'+fn+r'\s*\(', code))
        return HEADER + 'local _ENV = Angelion18.environment()\n' + code + '\n' + export

    def build_npcs(self):
        from lupa.lua55 import LuaSyntaxError
        scripts = {}
        spawns = collections.defaultdict(set)
        for npc in ET.parse(ROOT/'artifacts/spawn.xml').iter('npc'):
            name = npc.get('name')
            spawns[name.lower()].add(name)
        for name in self.files:
            if name.startswith('data/npc/scripts/'):
                try:
                    code = self.npc_script(name)
                    self.lua.compile(code, name=name)
                    scripts[name] = code
                    self.files[name] = 'Sin XML activo'
                except (ValueError, LuaSyntaxError) as exc:
                    self.files[name] = 'Revisar '+str(exc).splitlines()[0]
        for path in sorted(self.z.namelist()):
            if not re.fullmatch('data/npc/[^/]+[.]xml', path):
                continue
            stem = Path(path).stem
            try:
                doc = ET.fromstring(self.source(path))
                rel = re.sub('^data/npc/scripts/', '', doc.get('script', '').replace('\\','/'), flags=re.I)
                if stem in ('Sam','Rose','Chantalle') and rel.lower()=='default.lua':
                    rel = stem+'.lua'
                key = self.names.get('data/npc/scripts/'+rel.lower())
                if key not in scripts:
                    raise ValueError(self.files.get(key, 'Sin script '+rel))
                look = doc.find('look')
                if stem == 'Marina' and look is not None and look.get('head') == '5811':
                    look.attrib.clear()
                    look.set('typeex', '5811')  # Mermaid sprite, not an outfit colour
                shops = {}
                for param in doc.iter('parameter'):
                    if param.get('key', '').lower() not in ('shop_buyable', 'shop_sellable'):
                        continue
                    direction = param.get('key').lower()
                    if stem == 'Obi':
                        direction = 'shop_buyable' if direction == 'shop_sellable' else 'shop_sellable'
                        param.set('key', direction)
                    offers = {}
                    for offer in param.get('value', '').split(';'):
                        if not offer.strip():
                            continue
                        cols = offer.strip().split(',')
                        if len(cols) < 3 or not cols[1].strip().isdigit() or not cols[2].strip().isdigit():
                            raise ValueError('oferta mal formada '+offer[:50])
                        # Kroox donor XML wrote the article 'a' instead of item names.
                        # The real donor names match native catalog identities. Correct only
                        # these original aliases so Sam's quest dialogue reaches its callback.
                        if stem == 'Kroox' and cols[0] == 'a':
                            cols[0] = {'2457': 'steel helmet', '2458': 'chain helmet', '2459': 'iron helmet', '2460': 'brass helmet', '2462': 'devil helmet', '2463': 'plate armor', '2464': 'chain armor', '2465': 'brass armor', '2473': 'viking helmet', '2475': 'warrior helmet', '2477': 'knight legs', '2478': 'brass legs', '2509': 'steel shield', '2510': 'plate shield', '2511': 'brass shield', '2512': 'wooden shield', '2513': 'battle shield', '2525': 'dwarven shield', '2647': 'plate legs', '2648': 'chain legs'}[cols[1]]
                        # Brasith's donor food list repeats "carrot" for
                        # seven other foods. Names below follow the original and
                        # native item catalogs; preserve exact prices and order.
                        # Leave the discarded melon price8 duplicate unchanged.
                        if stem == 'Brasith' and direction == 'shop_buyable' and cols[0] == 'carrot':
                            classic_foods = {
                                ('2679', '1'): ('3590', 'cherry'),
                                ('2686', '3'): ('3597', 'corncob'),
                                ('2681', '3'): ('3592', 'grapes'),
                                ('2682', '3'): ('3593', 'melon'),
                                ('8838', '4'): ('8010', 'potato'),
                                ('2683', '10'): ('3594', 'pumpkin'),
                                ('2680', '1'): ('3591', 'strawberry'),
                            }
                            key_food = tuple(cols[1:])
                            if key_food in classic_foods:
                                native_id, label = classic_foods[key_food]
                                assert self.convert(cols[1]) == native_id
                                cols[0] = label
                        # Serafin's donor labels three other fruits as mango
                        # and a white mushroom as strawberry. Preserve the
                        # genuine mango/strawberry, all identities and prices.
                        if stem == 'Serafin' and direction == 'shop_buyable':
                            serafin_foods = {
                                ('mango', '2686', '3'): ('3597', 'corncob'),
                                ('mango', '2681', '3'): ('3592', 'grapes'),
                                ('mango', '8841', '3'): ('8013', 'lemon'),
                                ('strawberry', '2787', '10'): ('3723', 'white mushroom'),
                            }
                            key_food = tuple(cols)
                            if key_food in serafin_foods:
                                native_id, label = serafin_foods[key_food]
                                assert self.convert(cols[1]) == native_id
                                cols[0] = label
                        # Bashira's second crowbar alias masks the mechanical fishing rod.
                        # The two catalogs agree on both IDs; retain all prices and order.
                        if stem == 'Bashira' and direction == 'shop_buyable' and tuple(cols) == ('crowbar', '10223', '1000'):
                            assert self.convert(cols[1]) == '9306'
                            cols[0] = 'mechanical fishing rod'
                        # Cornelia's original armor shop uses copied mail aliases.
                        # Match exact direction/donor tuples and preserve IDs/prices/order.
                        if stem == 'Cornelia':
                            cornelia_offers = {
                                ('shop_buyable', 'label', '2467', '35'): ('3361', 'leather armor'),
                                ('shop_buyable', 'parcel', '2464', '200'): ('3358', 'chain armor'),
                                ('shop_buyable', 'letter', '2465', '450'): ('3359', 'brass armor'),
                                ('shop_buyable', 'letter', '2461', '12'): ('3355', 'leather helmet'),
                                ('shop_buyable', 'letter', '2458', '52'): ('3352', 'chain helmet'),
                                ('shop_buyable', 'letter', '2460', '120'): ('3354', 'brass helmet'),
                                ('shop_buyable', 'letter', '2473', '265'): ('3367', 'viking helmet'),
                                ('shop_buyable', 'letter', '2478', '195'): ('3372', 'brass legs'),
                                ('shop_buyable', 'letter', '2648', '80'): ('3558', 'chain legs'),
                                ('shop_buyable', 'letter', '2511', '65'): ('3411', 'brass shield'),
                                ('shop_buyable', 'letter', '2510', '125'): ('3410', 'plate shield'),
                                ('shop_buyable', 'letter', '2512', '15'): ('3412', 'wooden shield'),
                                ('shop_sellable', 'label', '2465', '112'): ('3359', 'brass armor'),
                                ('shop_sellable', 'parcel', '2464', '40'): ('3358', 'chain armor'),
                                ('shop_sellable', 'letter', '2467', '5'): ('3361', 'leather armor'),
                                ('shop_sellable', 'letter', '2463', '240'): ('3357', 'plate armor'),
                                ('shop_sellable', 'letter', '2460', '30'): ('3354', 'brass helmet'),
                                ('shop_sellable', 'letter', '2458', '12'): ('3352', 'chain helmet'),
                                ('shop_sellable', 'letter', '2461', '3'): ('3355', 'leather helmet'),
                                ('shop_sellable', 'letter', '2457', '293'): ('3351', 'steel helmet'),
                                ('shop_sellable', 'letter', '2473', '66'): ('3367', 'viking helmet'),
                                ('shop_sellable', 'letter', '2478', '49'): ('3372', 'brass legs'),
                                ('shop_sellable', 'letter', '2648', '20'): ('3558', 'chain legs'),
                                ('shop_sellable', 'letter', '2513', '60'): ('3413', 'battle shield'),
                                ('shop_sellable', 'letter', '2511', '16'): ('3411', 'brass shield'),
                                ('shop_sellable', 'letter', '2510', '45'): ('3410', 'plate shield'),
                                ('shop_sellable', 'letter', '2512', '3'): ('3412', 'wooden shield'),
                            }
                            cornelia_key = (direction, *cols)
                            if cornelia_key in cornelia_offers:
                                native_id, label = cornelia_offers[cornelia_key]
                                assert self.convert(cols[1]) == native_id
                                cols[0] = label
                        # Omur's original seven fruit and vegetable offers use
                        # ham/meat aliases. Match exact donor tuples, keeping
                        # native identities and prices unchanged.
                        if stem == 'Omur' and direction == 'shop_buyable':
                            omur_foods = {
                                ('ham', '2676', '3'): ('3587', 'banana'),
                                ('meat', '2681', '5'): ('3592', 'grapes'),
                                ('meat', '2682', '10'): ('3593', 'melon'),
                                ('meat', '2675', '7'): ('3586', 'orange'),
                                ('meat', '2684', '4'): ('3595', 'carrot'),
                                ('meat', '2683', '10'): ('3594', 'pumpkin'),
                                ('meat', '2685', '5'): ('3596', 'tomato'),
                            }
                            key_food = tuple(cols)
                            if key_food in omur_foods:
                                cid, label = omur_foods[key_food]
                                assert self.convert(cols[1]) == cid
                                cols[0] = label
                        # Tokel's original donor repeats carrot for four foods.
                        # Keep all original IDs/prices and restore catalog names.
                        if stem == 'Tokel' and direction == 'shop_buyable':
                            tokel_foods = {
                                ('carrot', '2689', '3'): ('3600', 'bread'),
                                ('carrot', '2696', '5'): ('3607', 'cheese'),
                                ('carrot', '2671', '8'): ('3582', 'ham'),
                                ('carrot', '2666', '5'): ('3577', 'meat'),
                            }
                            key_food = tuple(cols)
                            if key_food in tokel_foods:
                                native_id, label = tokel_foods[key_food]
                                assert self.convert(cols[1]) == native_id
                                cols[0] = label
                        # Mugluf's donor mislabels the salmon as a second meat.
                        # Preserve genuine meat, ham, all prices and identities.
                        if stem == 'Mugluf' and direction == 'shop_buyable' and tuple(cols) == ('meat', '2668', '6'):
                            assert self.convert(cols[1]) == '3579'
                            cols[0] = 'salmon'
                        # Maryza's original food shop repeats bread/meat for
                        # distinct goods. Correct labels; the ordinary cookie
                        # is handled by the existing exact native-cookie rule.
                        if stem == 'Maryza' and direction == 'shop_buyable':
                            maryza_offers = {
                                ('bread', '2691', '3'): ('3602', 'brown bread'),
                                ('meat', '2690', '2'): ('3601', 'roll'),
                                ('meat', '2687', '2'): ('130', 'cookie'),
                                ('meat', '2347', '150'): ('3234', 'cookbook'),
                            }
                            key_food = tuple(cols)
                            if key_food in maryza_offers:
                                mapped_id, label = maryza_offers[key_food]
                                assert self.convert(cols[1]) == mapped_id
                                cols[0] = label
                        # Sarina's equipment XML repeats food labels for tools
                        # and containers. Keep genuine prices/identities, and
                        # route the ordinary watch through the existing rule.
                        if stem == 'Sarina' and direction == 'shop_buyable':
                            sarina_offers = {
                                ('carrot', '2001', '20'): ('2868', 'purple backpack'),
                                ('cherry', '1994', '5'): ('2860', 'purple bag'),
                                ('cookie', '2120', '50'): ('3003', 'rope'),
                                ('roll', '1949', '5'): ('2815', 'scroll'),
                                ('roll', '2550', '50'): ('3453', 'scythe'),
                                ('roll', '2554', '50'): ('3457', 'shovel'),
                                ('roll', '2050', '2'): ('2920', 'torch'),
                                ('roll', '2036', '20'): ('112', 'watch'),
                                ('roll', '3976', '1'): ('3492', 'worm'),
                            }
                            key_offer = tuple(cols)
                            if key_offer in sarina_offers:
                                mapped_id, label = sarina_offers[key_offer]
                                assert self.convert(cols[1]) == mapped_id
                                cols[0] = label
                        # Chephan's XML has one positive-cost malformed fluid
                        # subtype30, and a separate zero-price duplicate. The
                        # authentic donor Lua registers pot for 30 gp/subtype3.
                        # Keep the XML row position using exactly that same
                        # valid offer so legacy "buy pot" does not select an
                        # unrelated first keyword. Same id/subtype merges in
                        # ShopModule; preserve the Lua and zero-price handling.
                        if stem == 'Chephan' and direction == 'shop_buyable' and cols == ['pot', '2562', '2', '30']:
                            assert param.get('value', '').split(';').count('pot,2562,2,30') == 1
                            assert param.get('value', '').split(';').count('pot,2562,0,30') == 1
                            assert self.source('data/npc/scripts/Chephan.lua').count("shopModule:addBuyableItem({'pot'}, 2562, 30, 3, 'pot')") == 1
                            assert self.convert(2562) == '3465', stem
                            cols[2:] = ['30', '3']
                        # Rashid's donor uses placeholder names for 124
                        # sell offers. Keep all exact IDs/prices/order and the
                        # genuine glacier robe label. The second ancient amulet
                        # row is already discarded as a duplicate: leave it
                        # unchanged for identical duplicate-audit reporting.
                        if (stem == 'Rashid' and direction == 'shop_sellable'
                                and cols[0] in ('glacier robe', 'g', 'aha')
                                and cols != ['g', '2142', '250']):
                            legacy = int(cols[1])
                            classic_sell = {
                                7897: ('glacier robe', 824, 11000, 'glacier robe'),
                                7898: ('glacier robe', 825, 11000, 'lightning robe'),
                                7899: ('glacier robe', 826, 11000, 'magma coat'),
                                7463: ('glacier robe', 7463, 6000, 'mammoth fur cape'),
                                8891: ('glacier robe', 8063, 15000, 'paladin armor'),
                                6095: ('glacier robe', 6095, 500, 'pirate shirt'),
                                8889: ('glacier robe', 8061, 18000, 'skullcracker armor'),
                                7884: ('glacier robe', 811, 11000, 'terra mantle'),
                                7896: ('glacier robe', 823, 11000, 'glacier kilt'),
                                7895: ('glacier robe', 822, 11000, 'lightning legs'),
                                7894: ('glacier robe', 821, 11000, 'magma legs'),
                                7464: ('glacier robe', 7464, 850, 'mammoth fur shorts'),
                                5918: ('glacier robe', 5918, 200, 'pirate knee breeches'),
                                7885: ('glacier robe', 812, 11000, 'terra legs'),
                                2541: ('glacier robe', 3441, 80, 'bone shield'),
                                2535: ('glacier robe', 3435, 5000, 'castle shield'),
                                2521: ('glacier robe', 3421, 400, 'dark shield'),
                                2520: ('glacier robe', 3420, 30000, 'demon shield'),
                                2536: ('glacier robe', 3436, 9000, 'medusa shield'),
                                7460: ('glacier robe', 7460, 1500, 'norse shield'),
                                2540: ('glacier robe', 3440, 2000, 'scarab shield'),
                                6131: ('glacier robe', 6131, 150, 'tortoise shield'),
                                3972: ('glacier robe', 3408, 7500, 'beholder helmet'),
                                2462: ('glacier robe', 3356, 1000, 'devil helmet'),
                                7902: ('glacier robe', 829, 2500, 'glacier mask'),
                                7461: ('glacier robe', 7461, 200, 'krimhorn helmet'),
                                7901: ('glacier robe', 828, 2500, 'lightning headband'),
                                7900: ('glacier robe', 827, 2500, 'magma monocle'),
                                6096: ('glacier robe', 6096, 1000, 'pirate hat'),
                                7462: ('glacier robe', 7462, 400, 'ragnir helmet'),
                                5741: ('glacier robe', 5741, 40000, 'skull helmet'),
                                7903: ('glacier robe', 830, 2500, 'terra hood'),
                                3982: ('glacier robe', 3556, 1000, 'crocodile boots'),
                                7457: ('glacier robe', 7457, 2000, 'fur boots'),
                                7892: ('glacier robe', 819, 2500, 'glacier shoes'),
                                7893: ('glacier robe', 820, 2500, 'lightning boots'),
                                7891: ('glacier robe', 818, 2500, 'magma boots'),
                                2641: ('glacier robe', 3550, 2000, 'patched boots'),
                                5462: ('glacier robe', 5461, 3000, 'pirate boots'),
                                2645: ('glacier robe', 3554, 30000, 'steel boots'),
                                7886: ('glacier robe', 813, 2500, 'terra boots'),
                                7414: ('glacier robe', 7414, 20000, 'abyss hammer'),
                                7426: ('glacier robe', 7426, 8000, 'amber staff'),
                                7404: ('glacier robe', 7404, 20000, 'assassin dagger'),
                                3962: ('glacier robe', 3344, 1500, 'beastslayer axe'),
                                7403: ('glacier robe', 7403, 40000, 'berserker'),
                                7379: ('glacier robe', 7379, 1500, "brutetamer's staff"),
                                7427: ('glacier robe', 7427, 9000, 'chaos mace'),
                                7415: ('glacier robe', 7415, 30000, 'cranial basher'),
                                7449: ('glacier robe', 7449, 600, 'crystal sword'),
                                2439: ('glacier robe', 3327, 110, 'daramanian mace'),
                                2440: ('glacier robe', 3328, 1000, 'daramanian waraxe'),
                                7382: ('glacier robe', 7382, 36000, 'demonrage sword'),
                                7387: ('glacier robe', 7387, 3000, 'diamond sceptre'),
                                7402: ('glacier robe', 7402, 15000, 'dragon slayer'),
                                7430: ('glacier robe', 7430, 3000, 'dragonbone staff'),
                                7409: ('glacier robe', 7409, 10000, 'northern star'),
                                2438: ('glacier robe', 3326, 8000, 'epee'),
                                7432: ('glacier robe', 7432, 1000, 'furry club'),
                                2427: ('glacier robe', 3315, 11000, 'guardian halberd'),
                                2444: ('glacier robe', 3332, 30000, 'hammer of wrath'),
                                2452: ('glacier robe', 3340, 50000, 'heavy mace'),
                                2442: ('glacier robe', 3330, 90, 'heavy machete'),
                                7389: ('glacier robe', 7389, 30000, 'heroic axe'),
                                7422: ('glacier robe', 7422, 25000, 'jade hammer'),
                                7424: ('glacier robe', 7424, 5000, 'lunar staff'),
                                7381: ('glacier robe', 7381, 300, 'mammoth whopper'),
                                7386: ('glacier robe', 7386, 12000, 'mercenary sword'),
                                7384: ('glacier robe', 7384, 30000, 'mystic blade'),
                                2426: ('glacier robe', 3314, 2000, 'naginata'),
                                7418: ('glacier robe', 7418, 35000, 'nightmare blade'),
                                7456: ('glacier robe', 7456, 10000, 'noble axe'),
                                7383: ('glacier robe', 7383, 25000, 'relic sword'),
                                6553: ('glacier robe', 6553, 45000, 'ruthless axe'),
                                7437: ('glacier robe', 7437, 7000, 'sapphire hammer'),
                                2402: ('glacier robe', 3290, 500, 'silver dagger'),
                                7452: ('glacier robe', 7452, 5000, 'spiked squelcher'),
                                7425: ('glacier robe', 7425, 500, 'taurus mace'),
                                7388: ('glacier robe', 7388, 30000, 'vile axe'),
                                2454: ('glacier robe', 3342, 12000, 'war axe'),
                                7408: ('glacier robe', 7408, 1500, 'wyvern fang'),
                                7866: ('g', 791, 30000, 'earth cranial basher'),
                                7756: ('g', 672, 30000, 'fiery cranial basher'),
                                7775: ('g', 691, 30000, 'icy cranial basher'),
                                7881: ('g', 808, 30000, 'energy cranial basher'),
                                7748: ('g', 664, 15000, 'fiery dragon slayer'),
                                7767: ('g', 683, 15000, 'icy dragon slayer'),
                                7858: ('g', 783, 15000, 'earth dragon slayer'),
                                7873: ('g', 798, 15000, 'energy dragon slayer'),
                                7751: ('g', 667, 30000, 'fiery heroic axe'),
                                7770: ('g', 686, 30000, 'icy heroic axe'),
                                7861: ('g', 786, 30000, 'earth heroic axe'),
                                7876: ('aha', 803, 30000, 'energy heroic axe'),
                                7746: ('g', 662, 30000, 'fiery mystic blade'),
                                7765: ('g', 681, 30000, 'icy mystic blade'),
                                7856: ('g', 781, 30000, 'earth mystic blade'),
                                7871: ('g', 796, 30000, 'energy mystic blade'),
                                7745: ('g', 661, 25000, 'fiery relic sword'),
                                7764: ('g', 680, 25000, 'icy relic sword'),
                                7855: ('g', 780, 25000, 'earth relic sword'),
                                7870: ('g', 795, 25000, 'energy relic sword'),
                                7753: ('g', 669, 12000, 'fiery war axe'),
                                7772: ('g', 688, 12000, 'icy war axe'),
                                7863: ('g', 788, 12000, 'earth war axe'),
                                7878: ('g', 805, 12000, 'energy war axe'),
                                2142: ('g', 3025, 200, 'ancient amulet'),
                                2125: ('g', 3008, 400, 'crystal necklace'),
                                6301: ('g', 6300, 1000, 'death ring'),
                                2136: ('g', 3019, 32000, 'demonbone amulet'),
                                2127: ('g', 3010, 800, 'emerald bangle'),
                                7888: ('g', 815, 1500, 'glacier amulet'),
                                2179: ('g', 3063, 8000, 'gold ring'),
                                7889: ('g', 816, 1500, 'lightning pendant'),
                                7890: ('g', 817, 1500, 'magma amulet'),
                                2171: ('g', 3055, 2500, 'platinum amulet'),
                                2123: ('g', 3006, 30000, 'ring of the sky'),
                                2133: ('g', 3016, 2000, 'ruby necklace'),
                                2135: ('g', 3018, 200, 'scarab amulet'),
                                2134: ('g', 3017, 150, 'silver brooch'),
                                7887: ('g', 814, 1500, 'terra amulet'),
                                2110: ('g', 2991, 200, 'doll'),
                                5710: ('g', 5710, 300, 'light shovel'),
                                5810: ('g', 5810, 500, 'pirate voodoo doll'),
                                3955: ('g', 9177, 400, 'voodoo doll'),
                                6300: ('g', 6299, 1000, 'death ring'),
                            }
                            assert len(classic_sell) == 125
                            old_name, cid, price, name = classic_sell[legacy]
                            assert cols[0] == old_name and self.convert(legacy) == str(cid) and int(cols[2]) == price
                            cols[0] = name
                        # Buddel and its four original counterparts explicitly
                        # ask for compasses, but the donor sale alias is 'i'.
                        # Preserve the exact original ID, price and direction.
                        if (stem in {'Buddel', 'Buddel Helheim', 'Buddel Okolnir',
                                     'Buddel Raider Camp', 'Buddel Tyrsung'}
                                and direction == 'shop_sellable'
                                and tuple(cols) == ('i', '11213', '45')):
                            assert self.convert(cols[1]) == '10302'
                            cols[0] = 'compass'
                        # The nine original furniture shops use '/ pillow'
                        # for the catalog's small blue pillow. Preserve ID and price.
                        if (stem in {'Edvard', 'Nydala', 'Janz', 'Gamon', 'Iwar',
                                     'Feizuhl', 'Eddy', 'Dorbin', 'Yoem'}
                                and direction == 'shop_buyable'
                                and tuple(cols) == ('/ pillow', '1681', '25')):
                            assert self.convert(cols[1]) == '2389'
                            cols[0] = 'small blue pillow'
                        if stem == 'Willie':
                            cols[1] = dict(meat=2666, salmon=2668, ham=2671, cherry=2679,
                                           carrot=2684, bread=2689, egg=2695, cheese=2696)[cols[0]]
                        # Four original ordinary-cookie XML offers (donor 2687).
                        # The global mapping resolves to exploding cookie (130), not food.
                        # Keep native identity local, preserving all other offers and prices.
                        cookie_offer = (stem, direction, cols[0], str(cols[1]), cols[2])
                        if cookie_offer in {
                            ('Lily', 'shop_sellable', 'cookie', '2687', '1'),
                            ('Imalas', 'shop_buyable', 'cookie', '2687', '2'),
                            ('Maryza', 'shop_buyable', 'cookie', '2687', '2'),
                            ('Maria', 'shop_buyable', 'cookie', '2687', '5'),
                            ('Urkalio', 'shop_buyable', 'cookie', '2687', '5'),
                        }:
                            cols[1] = '3598'
                        elif cookie_offer in {
                            ('Thomas', 'shop_buyable', 'inkwell', '2600', '8'),
                            ('Beatrice', 'shop_sellable', 'inkwell', '2600', '8'),
                            ('Halif', 'shop_sellable', 'inkwell', '2600', '8'),
                        }:
                            # Match the donor's ordinary inkwell, not magical quest ink.
                            # Preserve the direction, original price and every other mapping.
                            cols[1] = '3509'
                        elif cookie_offer == ('Donald McRonald', 'shop_buyable', 'cucumber', '7245', '3'):
                            # Donor misassigns the cucumber to a piece of cactus.
                            # Preserve the one named offer/price and every other mapping.
                            assert self.convert(7245) == '7245' and self.convert(8842) == '8014'
                            cols[1] = '8014'
                        elif cookie_offer == ('Thomas', 'shop_buyable', 'spellbook', '2175', '150'):
                            # The classic vendor sells the defensive spellbook, not nature lore.
                            cols[1] = '3059'
                        elif ((stem in {'Bashira', 'Gree Dee', 'Bertha', 'Gorn', 'Ahmet', 'Beatrice', 'Halif', 'Red Lilly', 'Sarina'}
                               and direction == 'shop_buyable' and cols[2] == '20')
                              or (stem in {'Beatrice', 'Halif'} and direction == 'shop_sellable' and cols[2] == '6')) \
                             and cols[0] == 'watch' and str(cols[1]) == '2036':
                            # Ordinary watch, not the magical quest item. Only the eleven
                            # original named XML offers; preserve other roll labels
                            # and distinct noble-looking Perod source for later review.
                            cols[1] = '2906'
                        else:
                            cols[1] = self.convert(cols[1])
                        item_key = (cols[1], cols[3] if len(cols) > 3 else '')
                        if item_key in offers or int(cols[2]) <= 0:
                            if offers.get(item_key) != cols:
                                self.messages.append([stem, direction, 'duplicada o sin precio', cols])
                            continue
                        offers[item_key] = cols
                    shops[direction] = (param, offers)
                prices = shops.get('shop_buyable', (None, {}))[1]
                for direction, (param, offers) in shops.items():
                    valid = []
                    for item_key, cols in offers.items():
                        if direction == 'shop_sellable' and item_key in prices and int(prices[item_key][2]) < int(cols[2]):
                            self.messages.append([stem, direction, 'recompra superior al precio', cols])
                        else:
                            valid.append(','.join(cols))
                    param.set('value', ';'.join(valid))
                rel = 'angelion/'+key.removeprefix('data/npc/scripts/')
                doc.set('script', rel)
                self.output('npc/scripts/'+rel, scripts[key])
                self.files[key] = 'NPC XML'
                for alias in sorted(spawns.get(stem.lower(), {stem})):
                    if Path(alias).name != alias:
                        raise ValueError('nombre de NPC inesperado')
                    xml = ET.tostring(doc, encoding='unicode', xml_declaration=True)
                    write(self.data/'npc'/(alias+'.xml'), xml)
                self.npcs[stem] = key
            except (ValueError, ET.ParseError) as exc:
                self.npcs[stem] = 'Pendiente '+str(exc)
        self.missing = sorted(alias for aliases in spawns.values() for alias in aliases
                              if not (self.data/'npc'/(alias+'.xml')).is_file())


    def build_hunt(self):
        tasks = {}
        journal = {**{n: 14002+n for n in range(5, 20)}, 20: 14001, 21: 14022,
                   22: 14002, 27: 14004, 28: 14003, 30: 14006}
        bosses = {5: 14007, 6: 14008, 10: 14012, 17: 14019, 18: 14020,
                  19: 14021, 20: 14001, 21: 14022, 22: 14002, 25: 14005, 27: 14004, 28: 14003}
        npc = self.source('data/npc/scripts/killinginthenameof.lua')
        for line in npc.splitlines():
            m = re.search(r'\[(\d+)\] = \{questStarted = (\d+), questStorage = (\d+), killsRequired = (\d+), raceName = "([^"]+)"', line)
            if not m:
                continue
            i, started, total, limit = map(int, m.groups()[:4])
            row = dict(started=started, total=total, limit=limit, name=m[5], monsters={})
            for key, number in re.findall(r'type = "(\w+)", values = (\d+)', line):
                row['experience' if key == 'exp' else key] = int(number)
            if i == 30:
                row['flag'] = 65535
            if i in journal:
                row['journal'] = journal[i]
            if i in bosses:
                row['boss'] = bosses[i]
            tasks[i] = row
        path = 'data/creaturescripts/scripts/killinginthenameof.lua'
        for name, start, total, key, limit in re.findall(
                r'\["([^"]+)"\] = \{questStarted = (\d+), questStorage = (\d+), creatureStorage = (\d+), killsRequired = (\d+)', self.source(path)):
            row = tasks[int(start)-1509]
            if row['limit'] != int(limit) or row['total'] != int(total):
                raise ValueError(name)
            row['monsters'][name.replace('carriom worm', 'carrion worm')] = int(key)
        if len(tasks) != 30 or sum(len(t['monsters']) for t in tasks.values()) != 76:
            raise ValueError('Catálogo de cacerías incompleto')
        self.quests = tasks
        self.files[path] = 'Cacerías'
        self.output('angelion/tasks.lua', HEADER+'return {\n'+''.join(
            f'  [{i}] = {lua_table(t)},\n' for i, t in tasks.items())+'}\n')
        self.output('scripts/angelion/hunting.lua', HEADER+(LUA/'hunting.lua').read_text('utf8'))
        journal_xml = self.source('data/XML/quests.xml')
        for mission in ET.fromstring(journal_xml).iter('mission'):
            key = int(mission.get('storageid'))
            if key not in (14501, 14502):
                if not any(t.get('journal') == key and t['limit'] == int(mission.get('endvalue'))
                           for t in tasks.values()):
                    raise ValueError(mission.get('name'))
        self.journal = [t.attrib for t in ET.fromstring(journal_xml).iter('mission')]
        write(self.data/'XML/quests.xml', journal_xml)

    def reward(self, rel, uid, code):
        if rel == 'quests/arenareward.lua':
            block = code.split(f'item.actionid == {uid} then')[1].split('elseif')[0].split('end')[0]
            sid = re.search(r'doCreateItemEx\((\d+),', block)[1]
            contents = [[int(self.convert(i)),int(n)] for i,n in
                        re.findall(r'doAddContainerItem\(reward, (\d+), (\d+)\)', block)]
            result = dict(key=uid//10*10+1, arena=(uid-42350)//10, item=int(self.convert(sid)),
                          count=1, message='You received your arena prize.', empty='It is empty.')
            if contents:
                result['contents'] = contents
            return result
        if rel in ('quests/bkkey.lua', 'quests/fibula.lua'):
            values = dict(re.findall(r'(storage|key_id|key_aid) = (\d+)',code))
            return dict(key=int(values['storage']), aid=int(values['key_aid']), allowZero=True,
                        item=int(self.convert(values['key_id'])), count=1,
                        message='You have found a key.', empty='It is empty.')
        if rel == 'quests/bk.lua':
            key, sid, name, effect = {20000:(50309,2519,'Crown Shield',28),
                                      20001:(50308,2487,'Crown Armor',29)}[uid]
            return dict(key=key, item=int(self.convert(sid)), count=1, effect=effect,
                        message=f'You have found a {name}.', empty='The dead tree is empty.')
        choice = rel.startswith('other/poba') or rel in ('quests/copy of annihilator.lua', 'quests/azeruschest.lua', 'island of destiny/knight/weapons.lua', 'quests/inqchests.lua', 'quests/poirewards.lua')
        if choice:
            branches = re.split(r'(?:else)?if\s+item\.(?:uid|actionid)\s*==\s*(\d+)\s+then', code)
            code = dict(zip(branches[1::2], branches[2::2])).get(str(uid), '')
        elif not rel.startswith(('starting/', 'quests/')):
            return
        config = dict(re.findall(r'\b(storage|item|key_id)\s*=\s*(\d+)', code))
        code = re.sub(r'config\.(storage|key_id|item)\b', lambda m: config.get(m[1], m[0]), code)
        read = re.findall(r'getPlayerStorageValue\(\s*cid,\s*(\d+)\)', code)
        grant = re.findall(r'doPlayerAddItem\(\s*cid,\s*(\d+),\s*(\d+)\)', code)
        saved = re.findall(r'setPlayerStorageValue\(\s*cid,\s*(\d+),\s*1\)', code)
        messages = re.findall(r'doPlayerSendTextMessage\(cid,\s*(?:22|25|MESSAGE_INFO_DESCR),\s*"([^"]*)"', code)
        if len(read) != 1 or len(grant) != 1 or len(messages) != 2 or not saved:
            return
        if read != saved and uid != 61906:
            return
        calls = set(re.findall(r'\b(\w+)\s*\(', code))
        if not choice and (calls - {'onUse', 'if', 'getPlayerStorageValue', 'setPlayerStorageValue',
                                    'doPlayerSendTextMessage', 'doPlayerAddItem', 'doAddContainerItem',
                                    'doSetItemActionId','doSetItemText'} or
                           code.count('if ') != 1 or '== -1' not in code):
            return
        prize = dict(key=int(read[0]), item=int(self.convert(grant[0][0])), count=int(grant[0][1]),
                     message=messages[0], empty=messages[1])
        if uid in range(1300, 1309):
            prize['outfit'] = True
        children = re.findall(r'doAddContainerItem\(\w+,\s*(\d+),\s*(\d+)\)', code)
        if uid == 10548:
            children = [(sid, 1) for sid in (12520, 12522, 12526, 12524)]
        elif len(children) != code.count('doAddContainerItem'):
            return
        if children:
            prize['contents'] = [[int(self.convert(i)), int(n)] for i, n in children]
        if 'doSetItemActionId' in code:
            prize['aid'] = int(re.search(r'doSetItemActionId\(\w+,\s*(\d+)\)', code)[1])
        if 'doSetItemText' in code and uid != 10552:
            text = re.search(r'doSetItemText\(\w+,\s*"([^"]+)"\)', code)
            if not text:
                return
            if uid == 16440:
                prize['contents'][-1].append(text[1].replace('\\n','\n'))
            else:
                prize['text'] = text[1].replace('\\n','\n')
        if uid == 10552:
            prize['text'] = re.search(r'doSetItemText\(book,"([^"]+)"', code)[1].replace('\\n', '\n')
        return prize


    def adapted(self, rel, kind, code):
        if rel == 'quests/winter_rope.lua' and kind == 'Use':
            # UID12568 is a targetless native Action. The legacy generic
            # wrapper attempts pushThing(target) on a non-Thing and fails
            # before the donor script. Resolve only this exact event item.
            assert 'x=30077, y=63, z=11' in code
            assert 'item.uid == 12568 and item.itemid == 1945' in code
            assert 'item.uid == 12568 and item.itemid == 1946' in code
            assert code.count('doTeleportThing(cid,pos)') == 2
            assert code.count('doSendMagicEffect(pos,10)') == 2
            assert 'doTransformItem(item.uid,item.itemid+1)' in code
            assert 'doTransformItem(item.uid,item.itemid-1)' in code
            return """return function(player, item, position)
    if item:getUniqueId() ~= 12568 then return true end
    local source = item:getPosition()
    if source.x ~= 32199 or source.y ~= 32362 or source.z ~= 7
        or position.x ~= source.x or position.y ~= source.y or position.z ~= source.z then return true end
    local id = item:getId()
    if id ~= 2772 and id ~= 2773 then return true end
    local destination = Position(30077, 63, 11)
    local tile = Tile(destination)
    if not tile or not tile:getGround() or tile:getGround():getId() ~= 431
        or tile:getCreatureCount() ~= 0 or tile:hasProperty(CONST_PROP_BLOCKSOLID)
        or tile:hasFlag(TILESTATE_FLOORCHANGE) then return true end
    if not player:teleportTo(destination, false) then return true end
    destination:sendMagicEffect(10)
    item:transform(id == 2772 and 2773 or 2772)
    return true
end"""
        if rel=='doc.lua' and kind=='Use':
            return 'return dofile("data/angelion/orders.lua").lever'
        if rel=='pythiustherotten/pythiustherotten_enterance.lua':
            return 'return Angelion18.pythius.'+('enter' if kind=='StepIn' else 'drop')
        if rel == 'katanaquestdoor.lua' and kind == 'Use':
            return (LUA / 'katanaquestdoor.lua').read_text('utf8').rstrip()
        if rel == 'quests/arenadoors.lua' and kind == 'Use':
            return (LUA / 'arena_doors.lua').read_text('utf8').rstrip()
        if rel == 'pitsofinferno/blightwalkertile.lua' and kind in ('StepIn', 'StepOut'):
            return 'return Angelion18.blightwalker.'+kind.lower()
        if rel == 'childrenrev.lua' and kind == 'StepIn':
            # Both portals carry 3932. Only the interior one is the return path.
            marker = 'if getPlayerStorageValue(cid, 39721) == 1 and item.actionid == 3932 then'
            if code.count(marker) != 1 or code.count('elseif item.actionid == 3931 then') != 1:
                raise ValueError('Unexpected childrenrev portal logic')
            code = code.replace(marker, '''local inside = item.actionid == 3932 and pos.x == 33261 and pos.y == 31077 and pos.z == 8
    if not inside and getPlayerStorageValue(cid, 39721) == 1 and item.actionid == 3932 then''')
            code = code.replace('elseif item.actionid == 3931 then', 'elseif inside or item.actionid == 3931 then')
        if rel=='banutashortcut.lua' and kind=='StepIn':
            from recovered import shortcut
            return shortcut(code)
        from quest_routes import FILES
        if kind=='StepIn' and rel in FILES:
            return 'return Angelion18.questRoute'
        special = mech.special(rel,kind,code)
        if special:
            return special
        if rel=='unna/skull.lua':
            code=code.replace('isInRange(getCreaturePosition(cid), from, tooo)', 'Position(getCreaturePosition(cid)):isInRange(from, tooo)')
        if rel == 'hometown/isle of solitude_citizen.lua':
            code = code.replace('doPlayerSetTown(cid,4)', 'doPlayerSetTown(cid,21)')
        if rel == 'quests/annihilator.lua':
            return (LUA/'annihilator.lua').read_text('utf8')
        if rel == 'unna/bones.lua':
            return '''return function(player)
    if player:getStorageValue(17935) == 2 then
        if player:addItemExact(Angelion18.client(11073), 1) then
            player:setStorageValue(17935, 3)
            player:say("You dig out the skull Lazaran talked about.", TALKTYPE_MONSTER_SAY)
        else
            player:sendCancelMessage("You do not have enough room or capacity.")
        end
    end
    return true
end'''
        if rel == 'quests/inqlever.lua':
            return '''return function(player)
    if player:getStorageValue(6079) < 1 then
        player:setStorageValue(6079, 1)
        player:say("You may now access the rewards room.", TALKTYPE_MONSTER_SAY)
        player:getPosition():sendMagicEffect(15)
    else
        player:sendCancelMessage("You already have access.")
    end
    return true
end'''
        if rel in ('arenaroom.lua', 'leavearena.lua', 'didarenalevel.lua'):
            return 'return Angelion18.arenaStep'
        if rel == 'arenagoblet.lua':
            if kind == 'StepOut':
                return 'return function(_, item) item:transform(item:getId()+1) return true end'
            return '''return function(player, item, pos)
    local aid = item:getActionId()
    local level = (aid-42350)//10
    if player:getStorageValue(42355) >= level and player:getStorageValue(aid) < 1 then
        local trophy = Game.createItem(Angelion18.client(5808-level), 1, Position(pos.x,pos.y-1,pos.z))
        if trophy then
            trophy:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, "Awarded to "..player:getName().." in the barbarian arena.")
            player:setStorageValue(aid, 1)
        end
    end
    item:transform(item:getId()-1)
    return true
end'''
        if rel == 'tasks.lua':
            rooms = code.partition('local function getCreaturesInArea')[0]
            return rooms + """
local enter = dofile('data/angelion/bosses.lua')
return function(player, item, _, from) return enter(teleports, player, item, from) end"""
        if rel == 'sorcererguildthaistile.lua' and kind == 'StepIn':
            # The legacy Thing carries the map UID, but native Item(uid) can
            # fail to resolve these tagged grounds. Use the actual event Item.
            assert code.count('doTransformItem(item.uid, 447)') == 1
            assert 'getPlayerVocation(cid) == 1 or getPlayerVocation(cid) == 5' in code
            assert 'local notSorc = {x=32299, y=32267, z=7}' in code
            assert 'local notSorc2 = {x=32299, y=32268, z=7}' in code
            assert code.count('Sorry, you are not a Sorcerer.') == 2
            return """return function(player, item)
    local uid = item:getUniqueId()
    if uid ~= 9500 and uid ~= 9501 then return true end
    local vocation = player:getVocation():getId()
    if vocation == 1 or vocation == 5 then
        item:transform(Angelion18.client(447))
    else
        local destination = Position(32299, uid == 9500 and 32267 or 32268, 7)
        player:teleportTo(destination, false, CONST_ME_NONE)
        player:getPosition():sendMagicEffect(14)
        player:sendTextMessage(MESSAGE_INFO_DESCR, "Sorry, you are not a Sorcerer.")
    end
    return true
end"""
        if rel == 'rook_leveltile.lua':
            return """return function(player, item, position, from)
    if player:getLevel() < 2 and player:getGroup():getId() == 1 then
        player:teleportTo(from, true)
    end
    return true
end"""
        if kind not in ('StepIn', 'StepOut', 'Use') or not re.search(r'function\s+on'+kind+r'\s*\(', code):
            raise ValueError('firma de evento')
        code = re.sub(r'--[^\n]*', '', code)
        if kind == 'StepIn' and rel in (
            'alters/alterstpab.lua', 'alters/alterstpankrahmun.lua', 'alters/alterstpcarlin.lua',
            'alters/alterstpdarashia.lua', 'alters/alterstpedron.lua', 'alters/alterstpkazo.lua',
            'alters/alterstplb.lua', 'alters/alterstpph.lua', 'alters/alterstpsvar.lua',
            'alters/alterstpthais.lua', 'alters/alterstpvenore.lua', 'alters/alterstpyala.lua',
        ):
            # The donor explicitly says both base and promoted casters need
            # level 30 and premium. Lua AND precedes OR in the ungrouped test.
            for base, promoted, label in ((2, 6, 'Druids'), (1, 5, 'Sorcerers')):
                vocation = f'getPlayerVocation(cid) == {base} or getPlayerVocation(cid) == {promoted}'
                requirements = ' and getPlayerLevel(cid) >= 30 and isPremium(cid) == TRUE'
                message = f'Only Premium {label} of level 30 or higher are able to enter this portal'
                assert code.count(vocation + requirements) == 2 and code.count(message) == 2
                code = code.replace(vocation + requirements, '(' + vocation + ')' + requirements)
        functions = set(re.findall(r'(?<![.:\w])(\w+)\s*\(', code))
        known = set("""Position onUse onStepIn onStepOut onAddItem onRemoveItem isPlayer if elseif and or not
            getPlayerStorageValue getCreatureStorage setPlayerStorageValue doPlayerSetStorageValue
            doSendMagicEffect doCreatureSay doTeleportThing getCreaturePosition getPlayerPosition
            doPlayerSendTextMessage doPlayerSendCancel doPlayerSetTown getPlayerLevel getPlayerVocation
            isPremium isKnight isDruid isSorcerer isPaladin doMoveCreature getPlayerLookDir
            getThingfromPos getThingFromPos doTransformItem doRemoveItem doCreateItem doDecayItem doCreateTeleport
            getPlayerItemCount doPlayerRemoveItem getTileItemById doCreatureAddHealth getCreatureHealth
            doSendAnimatedText isInArray getCreatureName getThingPos getThingPosition getThing
            doSummonCreature doRelocate getTopCreature getPlayerSex getPlayerGroupId pairs ipairs tonumber tostring type""".split())
        unknown = functions - known
        if unknown:
            raise ValueError('dependencia '+', '.join(sorted(unknown)))
        if re.search(r'\b(?:db|os|io|exhaustion|configManager|arena)\.', code):
            raise ValueError('dependencia de sistema')
        if 'lastPosition, fromPosition' in code:
            code = code.replace('lastPosition, fromPosition, toPosition, actor', 'fromPosition')
        if kind == 'Use':
            args = 'player:getId(), Angelion18.thing(item), pos, Angelion18.thing(target), dest'
            if rel == 'piano.lua':
                # Original success falls through to FALSE after teleport: do not send cancel on success.
                call = 'doTeleportThing(cid, {x=toPosition.x-3, y=toPosition.y, z=toPosition.z}, FALSE)'
                end_fx = 'doSendMagicEffect(fromPosition, CONST_ME_SOUND_GREEN)'
                assert code.count(call) == code.count(end_fx) == 1
                code = code.replace(call, 'local moved = ' + call).replace(end_fx, end_fx + '\n            return moved')
            if rel in ('bookcase.lua', 'unna/cryst.lua', 'unna/skull.lua', 'piano.lua', 'zaoquest.lua', 'other/yalahar_brama.lua', 'door.lua'):
                # Plain USE passes a zero-Thing table. These donors never use the target.
                args = 'player:getId(), Angelion18.thing(item), pos, nil, dest'
        else:
            args = 'player:getId(), Angelion18.thing(item), pos, target'
        return 'local _ENV = Angelion18.environment()\n'+code+f"""
return function(player, item, pos, target, dest)
    return on{kind}({args})
end"""

    def build_events(self):
        from lupa.lua55 import LuaSyntaxError
        registrations = ["local bind = dofile('data/angelion/bind.lua')",
                         "local grant = dofile('data/angelion/rewards.lua')"]
        # The old data.lua only sourced arena.lua. Load the generated arena exactly once.
        if self.source('data/lib/data.lua').strip() != 'dofile(getDataDir() .. "lib/arena.lua")':
            raise ValueError('Unexpected data/lib/data.lua initializer')
        self.files['data/lib/data.lua']='Arena'
        arena = self.source('data/lib/arena.lua')
        names = {int(k): v for k,v in re.findall(r'''arena_monsters\[(\d+)\] = ['"](.+?)['"]\s*(?:--.*)?$''', arena, re.M)}
        if len(names) != 30:
            raise ValueError('Arena incompleta')
        loc = {i:INDEX['uid'][str(i)][0][0] for i in range(42300,42310)}
        self.output('angelion/arena.lua', HEADER+'local names = '+lua_table(names)+'\nlocal locations = '+
                    lua_table(loc)+'\n'+(LUA/'arena.lua').read_text('utf8'))
        registrations.append("Angelion18.arenaStep = dofile('data/angelion/arena.lua')")
        self.files['data/lib/arena.lua'] = self.files['data/creaturescripts/scripts/arenakill.lua'] = 'Arena'
        from recovered import lighthouse_config
        for name, config in [('mechanisms',dict(lighthouse=lighthouse_config(),bridges=mech.BRIDGES,gates=mech.GATES,walls=mech.WALLS,portals=mech.PORTALS,puzzles=mech.PUZZLES)),
                             ('waves',dict(waves=mech.waves(self)))]:
            source = ''.join('local '+k+' = '+lua_table(v)+'\n' for k,v in config.items())
            self.output('angelion/'+name+'.lua', HEADER+source+(LUA/(name+'.lua')).read_text('utf8'))
        self.output('angelion/pythius.lua',HEADER+(LUA/'pythius.lua').read_text('utf8'))
        rel='scripts/actions/tools/tools.lua'
        tools=(self.target/rel).read_text('utf8')
        assert tools.count('{ ids = {3456}, callback = onUsePick }')==1
        self.output(rel,tools.replace('{ ids = {3456}, callback = onUsePick }',
            '{ ids = {3456}, callback = function(...) return Angelion18.pythius.pick(...) end }'))
        registrations.append("Angelion18.pythius = dofile('data/angelion/pythius.lua')")
        self.output('angelion/blightwalker_bridge.lua', HEADER+(LUA/'blightwalker_bridge.lua').read_text('utf8'))
        registrations.append("Angelion18.blightwalker = dofile('data/angelion/blightwalker_bridge.lua')")
        registrations += ["Angelion18.mech = dofile('data/angelion/mechanisms.lua')",
                          "Angelion18.waves = dofile('data/angelion/waves.lua')","local callbacks = {}"]
        from quest_routes import install as install_routes
        self.routes,portals=install_routes(self)
        registrations.append("Angelion18.questRoute = dofile('data/angelion/quest_routes.lua')")
        handlers = {}
        from previous_qa import install
        previous = install(self)
        staged = set()
        for p in STAGE.rglob('*.lua'):
            code = p.read_text('utf8')
            self.output('scripts/'+p.relative_to(STAGE).as_posix(), code)
            for match in re.finditer(r'^(reward|stepFlag)\((\d+),', code, re.M):
                staged.add(('Use' if match[1] == 'reward' else 'StepIn',
                            'uid' if match[1] == 'reward' else 'aid', int(match[2])))
        for group in ('actions', 'movements'):
            for node in ET.fromstring(self.source(f'data/{group}/{group}.xml')):
                kind = node.get('type', 'Use')
                rel = source_name(node)
                path = self.names.get(f'data/{group}/scripts/{rel}'.lower())
                for selector, n in selectors(node):
                    binding = (kind, selector, n)
                    anchors = INDEX.get(selector, {}).get(str(n), [])
                    dynamic = rel == 'inq.lua' and 1001 <= n <= 1006
                    if dynamic:
                        # These AIDs are created on boss death. AID 1001 is also used by 350 unrelated items.
                        anchors = [[portals[n], self.ids[9773]]]
                    if n==60126 and selector=='aid' and rel.lower().endswith('pythiustherotten_enterance.lua'):
                        dynamic=True
                        anchors=[[[32551,31376,15],self.ids[1387]]]
                    if rel=='unna/skull.lua' and n==24151:
                        dynamic=True
                        anchors=[[[65535,0,0],self.ids[11073]]]
                    if selector=='aid' and ((n in mech.PORTALS and rel.startswith('dcq/go')) or (n==5408 and rel=='pillow.lua')):
                        anchors = [[mech.PORTALS.get(n,[32826,32347,9]),self.ids[1387]]]
                        dynamic = True
                    if n==11004 and selector=='aid':
                        anchors=[v for v in anchors if v[1]==(2772 if kind=='Use' else 431)]
                    row = dict(kind=kind, selector=selector, number=n, file=path or rel or node.get('value'),
                               anchors=anchors, dynamic=dynamic, status='Pendiente')
                    self.events.append(row)
                    if not rel:
                        row['status'] = 'Función del motor, cotejar'
                    elif not path:
                        row['status'] = 'Falta fuente'
                    elif selector == 'id':
                        row['status'] = 'Cotejar registro nativo por ítem'
                        row['client'] = self.ids.get(n)
                    elif rel=='quests/system.lua' and n in (2001,2002,2005) and all(a[1]==1949 for a in anchors):
                        row['status'] = 'Portal de StepIn'
                    elif rel=='quests/azerus.lua' and n==58263:
                        row['status'] = 'Temporizador interno'
                    elif not anchors:
                        row['status'] = 'Sin anclaje'
                    elif selector == 'uid' and len(anchors) != 1:
                        row['status'] = 'UID duplicado'
                    elif binding in self.claimed:
                        row['status'] = 'Conflicto XML'
                    elif binding in previous:
                        self.claimed.add(binding)
                        row['pr'] = previous.pop(binding)
                        self.files[path] = row['status'] = 'Paquete QA'
                    elif binding in staged:
                        self.claimed.add(binding)
                        self.files[path] = row['status'] = 'Lote previo'
                    else:
                        code = self.source(path)
                        try:
                            prize = self.reward(rel.lower(), n, code) if kind == 'Use' else None
                            if prize:
                                callback = f'function(player) return grant(player, {lua_table(prize)}) end'
                                row['reward'] = prize
                            else:
                                key = (path, kind)
                                if key not in handlers:
                                    adapted = self.adapted(rel.lower(), kind, code)
                                    if kind=='Use' and n in mech.SPECIAL:
                                        adapted='return Angelion18.mech.'+mech.SPECIAL[n]
                                        if n==10284:
                                            positions=mech.coordinates(code)
                                            assert len(positions)==17
                                            adapted='local p='+lua_table(positions)+'\nreturn function(player,item) return Angelion18.mech.seals(player,item,p) end'
                                    sub = f'angelion/{kind}/'+path.split('/scripts/')[1]
                                    self.output(sub, HEADER+adapted)
                                    handlers[key] = sub
                                    registrations.append(f'callbacks[{len(handlers)}] = dofile("data/{sub}")')
                                callback = 'callbacks['+str(list(handlers).index(key)+1)+']'
                            registrations.append(f'bind("{kind}", "{selector}", {n}, {lua_table(anchors)}, {callback})')
                        except (ValueError, LuaSyntaxError) as exc:
                            row['status'] = 'Revisar '+str(exc).splitlines()[0]
                            continue
                        self.claimed.add(binding)
                        row['status'] = 'RevScript'
                        self.files[path] = 'RevScript'
        if previous:
            raise ValueError(f'QA selectors without a donor binding: {previous}')
        self.output('scripts/angelion/events.lua', HEADER+'\n'.join(registrations))
        for event in self.events:
            path = event['file']
            if path in self.files and self.files[path] == 'RevScript' and event['status'] not in (
                    'RevScript', 'Sin anclaje', 'Portal de StepIn', 'Temporizador interno'):
                self.files[path] = 'Parcial'

    def build(self):
        self.build_hunt()
        self.build_npcs()
        self.build_events()
        from native import compare
        from extra import items
        compare(self)
        items(self)
        for name in ('bridge', 'bind', 'rewards', 'bosses', 'legacy', 'legacy_data', 'compat_r4', 'rook_bridge'):
            self.output('angelion/'+name+'.lua', HEADER+(LUA/(name+'.lua')).read_text('utf8'))
        self.output('angelion/items.lua', HEADER+'return '+lua_table(self.ids))
        lib = (self.target/'lib/lib.lua').read_text('utf8')
        if 'angelion/bridge' in lib:
            raise ValueError('Se requiere un motor limpio')
        self.output('lib/lib.lua', lib+"\ndofile('data/angelion/bridge.lua')")
        mapped_coffers = mapped_aid2000_root_uids(INDEX, self.claimed)
        for filename, fn, ranges, table_file, table_name in [
                ('quest_reward_common', 'questReward', [(5000,9000),(10000,12000)], 'chest.lua', 'ChestUnique'),
                ('teleport_item','teleportItem', [(15001,20000)], 'teleport_item.lua', 'TeleportItemUnique')]:
            rel = 'scripts/actions/systems/'+filename+'.lua'
            source = (self.target/rel).read_text('utf8')
            configured = native_uid_table_keys(self.lua,
                (self.target/'startup/tables'/table_file).read_text('utf8'), table_name)
            explicit = {n for kind, selector, n in self.claimed if kind == 'Use' and selector == 'uid'}
            candidates = explicit | (mapped_coffers - configured)
            skip = {n: True for n in sorted(candidates) if any(a <= n <= b for a, b in ranges)}
            line = fn+':uid(uniqueRange)'
            if source.count(line) != len(ranges):
                raise ValueError('Registro nativo inesperado '+filename)
            code = 'local angelionUID = '+lua_table(skip)+'\n'+source.replace(
                line, 'if not angelionUID[uniqueRange] then '+line+' end')
            self.output(rel, code)
        self.output('scripts/movements/angelion_rook_carlos_border.lua', HEADER+(LUA/'rook_carlos_border.lua').read_text('utf8'))
        self.output('scripts/actions/quests/rook_zirella_firewood.lua', (LUA/'rook_zirella_firewood.lua').read_text('utf8'))
        self.output('scripts/angelion/inquisition.lua', HEADER+(LUA/'inquisition.lua').read_text('utf8'))
        self.files['data/creaturescripts/scripts/Inquisition.lua'] = 'Portales'
        # TFS stores movement IDs as uint16. The native reset range wraps around.
        patches = {
            'movements/system/reset_tile.lua': ('resetTile:aid(aid)',
                'if aid % 65536 ~= 19911 and aid % 65536 ~= 19914 then resetTile:aid(aid) end'),
            'movements/system/forge_instance_portal.lua': ('portalMovement:register()',
                '-- AID 1001 reserved for Inquisition on this map')
        }
        for filename, (before, after) in patches.items():
            rel = 'scripts/'+filename
            code = (self.target/rel).read_text('utf8')
            if code.count(before) != 1:
                raise ValueError(rel)
            self.output(rel, code.replace(before, after))
        for filename, methods in [('actions/systems/boss_room.lua', ['exitMovement']),
                                  ('movements/system/imbuments_instance_portal.lua', ['entryMovement','exitMovement']),
                                  ('movements/system/dungeon_instance.lua', ['entryMovement','exitMovement'])]:
            rel = 'scripts/'+filename
            code = (self.target/rel).read_text('utf8')
            for method in methods:
                register = method+':register()'
                assert code.count(register) == 1
                code = code.replace(register, '-- '+method+' disabled on the Angelion map (Inquisition)')
            self.output(rel, code)
        rel='scripts/talkactions/gm/condition.lua'
        condition=(self.target/rel).read_text('utf8')
        if 'local talk = TalkAction("/condition")' in condition and 'promote:register()' in condition:
            self.output(rel,condition.replace('promote:','talk:'))
        for name in ('commands','announcement'):
            self.output('scripts/angelion/'+name+'.lua', (LUA/(name+'.lua')).read_text('utf8'))
        for name in ('spells', 'money', 'pvp'):
            self.files['data/talkactions/scripts/'+name+'.lua'] = 'QA previo'
        self.files['data/globalevents/scripts/autobroadcast.lua'] = 'QA previo'
        from systems import install
        install(self)
        from reserve import reserve
        from batch_r4 import migrate, finish
        migrate(self)
        reserve(self)
        finish(self)
        from orders import install as install_orders
        install_orders(self)
        from batch_r5 import audit
        batch_r5=audit(self)
        from batch_r6 import audit as audit_r6
        batch_r6=audit_r6(self,batch_r5)
        # Zirella's current-world physical objects intentionally have no new UID.
        # Run after the existing door/tool transformations to preserve them.
        self.output('angelion/rook_zirella_access.lua', HEADER+(LUA/'rook_zirella_access.lua').read_text('utf8'))
        self.output('scripts/actions/angelion_rook_zirella_access.lua', HEADER+(LUA/'rook_zirella_access_actions.lua').read_text('utf8'))
        rel='angelion/quest_doors.lua'
        code=(self.data/rel).read_text('utf8')
        import_line="local zirellaAccess=dofile('data/angelion/rook_zirella_access.lua')\n"
        for marker,call in (
            ('function M.use(player,item,p)', 'zirellaAccess.useDoor(player,item,p)'),
            ('function M.step(creature,item,p,from)', 'zirellaAccess.stepDoor(creature,item,p,from)'),
        ):
            assert code.count(marker)==1
            code=code.replace(marker, marker+'\n    local handled='+call+'\n    if handled~=nil then return handled end')
        assert code.count('return M')==1
        code=code.replace('return M', 'function M.close(creature,item,p) return zirellaAccess.closeDoor(creature,item,p) end\nreturn M')
        self.output(rel,import_line+code)
        rel='scripts/movements/others/closing_door.lua'
        code=(self.data/rel).read_text('utf8')
        marker='function closingDoor.onStepOut(creature, item, position, fromPosition)'
        assert code.count(marker)==1 and code.count("local angelionDoors=dofile('data/angelion/quest_doors.lua')")==1
        self.output(rel,code.replace(marker,marker+'\n\tlocal handled=angelionDoors.close(creature,item,position)\n\tif handled~=nil then return handled end'))
        rel='scripts/actions/tools/tools.lua'
        code=(self.data/rel).read_text('utf8')
        marker='callback = onUseShovel }'
        assert code.count(marker)==1
        self.output(rel,import_line+code.replace(marker,'callback = zirellaAccess.shovel }'))
        write(self.destination/'report.json', json.dumps(dict(quest_routes=self.routes,batch_r6=batch_r6,batch_r5=batch_r5,batch_r4=self.batch_r4,aliases=self.aliases,native=self.native,offers=self.messages, files=self.files, events=self.events, npcs=self.npcs,
              missing=self.missing, tasks=self.quests, missions=self.journal), indent=2, ensure_ascii=False))
        print(collections.Counter(self.files.values()).most_common(14))
        print('NPC XML', sum(v.startswith('data/') for v in self.npcs.values()), 'missing', self.missing)
        print(collections.Counter(r['status'] for r in self.events).most_common(15))


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--target', type=Path, required=True, help='Carpeta data del motor limpio')
    ap.add_argument('--output', type=Path, required=True)
    args = ap.parse_args()
    args.output.mkdir(parents=True, exist_ok=False)
    Port(args.output, args.target).build()
