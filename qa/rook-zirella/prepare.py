"""Prepare reviewed, opt-in R2 tutorial repairs in a new overlay directory.

Never edits the input server or starts it. The resulting OTBM is generated
locally from the exact reviewed source, not distributed in this repository.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import re
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
MAP = Path("data/world/Angelion-ClientID.otbm")
SPAWN = Path("data/world/spawn.xml")
SANTIAGO = Path("data/npc/crystalserver/quests/santiago.lua")
ZIRELLA = Path("data/npc/crystalserver/quests/zirella.lua")
TOOLS = Path("data/scripts/lib/register_actions.lua")
BASE_MAP = "e57545554e12e83bbc7da1a6ab88e957b100a6755e80febb477880990c83e3bc"
STAGE1 = "b4f8875e674ddbf81ad60f9011ea560e9ef48f533d3a622c649d2d35ff2f9a17"
STAGE2 = "f39b3bb00b554107da1259a04634c23b0f3751dc9bfac3dbb903136c21cccada"
FINAL_MAP = "987438f14f282f3bab01c5278a76d8d097e921596046bdf6785577e73e3caeaf"
BASE_SPAWN = "b3a4c4239b51d3745be9c0e78356544a59fcf4454c3275a74071e81eaceaec82"
BASE_SANTIAGO = "e83d14b26fb9e6bca12cd3ec50abe34daaeb56f2719b5a1dee3d8efc4402a1bd"
BASE_ZIRELLA = "d38ed72ad6088b832d09380ca10e79d0e3f8abd9c06bef34c9fa6308d1046380"
FIXED_ZIRELLA = "24d0eac8b6e9b54658be5e2ce5967ee5c31fdde00be358a4efd61d3a133d14ba"
BASE_TOOLS = "e7ed63696e63b23ec139eb66b18434aa18d3f86288d43cc3d2e1aece2d9bbb13"
FIXED_TOOLS = "a05faf49b9a502fb9682d95c2cac455bd52688a8841fceb60ee692da4c988778"

def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()

def require_hash(data: bytes, allowed, name: str) -> bytes:
    if sha(data) not in allowed:
        raise ValueError(f"{name}: input does not match reviewed SHA-256")
    return data

def insert_phase(original, expected_before, expected_after, changes):
    require_hash(original, (expected_before,), "map phase")
    result = original
    for offset, payload in sorted(changes, reverse=True):
        if result[offset] != 255:
            raise ValueError(f"Expected reviewed OTBM node closing marker at {offset}")
        result = result[:offset] + payload + result[offset:]
    reverse = result
    for offset, payload in sorted(changes):
        if reverse[offset:offset+len(payload)] != payload:
            raise ValueError("Inserted payload mismatch")
        reverse = reverse[:offset] + reverse[offset+len(payload):]
    if reverse != original:
        raise ValueError("Patch is not exactly reversible")
    return require_hash(result, (expected_after,), "map output")

def patch_map(data: bytes) -> bytes:
    result = insert_phase(data, BASE_MAP, STAGE1, [(38704021, bytes.fromhex("04e4f3"))])
    result = insert_phase(result, STAGE1, STAGE2, [
        (38777603, bytes.fromhex("fe06491e04e5f3ff")), # (32067,32281,7)
        (38776902, bytes.fromhex("fe06491e04e5f3ff")), # (32073,32276,7)
        (38681570, bytes.fromhex("04e7f3")),          # cart
    ])
    return insert_phase(result, STAGE2, FINAL_MAP, [
        (38678951, bytes.fromhex("05a5c3")), # UID 50085 door
        (38679000, bytes.fromhex("05adc3")), # UID 50093 shovel
        (38761596, bytes.fromhex("05aec3")), # UID 50094 rope
    ])

OLD_SHOVEL = b"\tlocal groundId = ground:getId()\n\tlocal openHoleId = shovelHoles[groundId]\n"
NEW_SHOVEL = b"""\tlocal groundId = ground:getId()
\t-- The tutorial stone pile is a special, coordinate-specific 8.60 hole.
\tif groundId == 7749 and toPosition.x == 32070 and toPosition.y == 32266 and toPosition.z == 7 then
\t\tif item:getId() ~= 7883 or player:getStorageValue(Storage.QuestChests.TutorialShovel) < 1
\t\t\tor player:getStorageValue(Storage.Quest.U8_2.TheBeginningQuest.ZirellaNpcGreetStorage) < 8 then
\t\t\tplayer:sendCancelMessage("Claim Zirella's shovel first.")
\t\t\treturn true
\t\tend
\t\tif not ground:transform(7755) then return false end
\t\tground:decay()
\t\treturn true
\tend
\tlocal openHoleId = shovelHoles[groundId]
"""

def prepare(base: Path, out: Path, repo: Path = REPO) -> dict:
    base, out = base.resolve(), out.resolve()
    if out.exists() or out.is_relative_to(base):
        raise ValueError("Output must be new and outside the input server")
    src_map = (base / MAP).read_bytes()
    spawn = require_hash((base / SPAWN).read_bytes(), (BASE_SPAWN,), "spawn")
    require_hash((base / SANTIAGO).read_bytes(), (BASE_SANTIAGO,), "Santiago")
    require_hash((base / ZIRELLA).read_bytes(), (BASE_ZIRELLA, FIXED_ZIRELLA), "Zirella")
    tools = require_hash((base / TOOLS).read_bytes(), (BASE_TOOLS,), "tools")
    if tools.count(OLD_SHOVEL) != 1:
        raise ValueError("Shovel patch anchor differs")
    tools = require_hash(tools.replace(OLD_SHOVEL, NEW_SHOVEL), (FIXED_TOOLS,), "patched tools")
    # PR12 Santiago stock-only QA sources, already present in the repo.
    prior = repo / "qa/rook-santiago"
    zirella = require_hash((repo / ZIRELLA).read_bytes(), (FIXED_ZIRELLA,), "fixed Zirella")
    cellar = (prior / "cellar-spawn.xml").read_bytes().rstrip()
    closing = re.search(rb"</spawns>\s*\Z", spawn)
    if not closing or b'name="Zirella"' in spawn:
        raise ValueError("Unexpected spawn baseline")
    zspawn = b'<spawn centerx="32063" centery="32270" centerz="7" radius="1"><npc name="Zirella" x="0" y="0" z="7" spawntime="60" direction="2" /></spawn>'
    spawn = spawn[:closing.start()] + cellar + b"\n" + zspawn + b"\n" + spawn[closing.start():]
    before_config = (base / "config.lua").read_bytes() if (base / "config.lua").exists() else b""
    if before_config and b'npcSystem = "tfs"' in before_config:
        # A safe config delta is deliberately documented rather than copying
        # DB credentials or other private config into the overlay.
        config_change = 'Set npcSystem = "crystal" in the isolated QA runtime.'
    else:
        config_change = 'Verify npcSystem = "crystal" in the isolated QA runtime.'
    files = {
        MAP: patch_map(src_map), SPAWN: spawn, SANTIAGO: (prior/"santiago.lua").read_bytes(),
        ZIRELLA: zirella, TOOLS: tools,
        Path("data/lib/angelion/qa/santiago_rewards.lua"): (prior/"santiago_rewards.lua").read_bytes(),
        Path("data/scripts/angelion_qa/santiago_chest.lua"): (prior/"santiago_chest.lua").read_bytes(),
        Path("data/scripts/angelion_qa/zirella_branches.lua"): (HERE/"zirella_branches.lua").read_bytes(),
        Path("data/scripts/angelion_qa/zirella_access.lua"): (HERE/"zirella_access.lua").read_bytes(),
    }
    out.mkdir()
    for path, content in files.items():
        dest = out/path
        dest.parent.mkdir(parents=True, exist_ok=True)
        with dest.open("xb") as f: f.write(content)
    receipt = {"base_map_sha256": BASE_MAP, "map_sha256": FINAL_MAP, "config_change": config_change,
               "files": {str(path): sha(content) for path, content in files.items()}}
    (out/"receipt.json").write_text(json.dumps(receipt, indent=2))
    return receipt

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--repo-root", type=Path, default=REPO)
    args=parser.parse_args()
    print(json.dumps(prepare(args.base, args.output, args.repo_root), indent=2))

if __name__ == "__main__":
    main()
