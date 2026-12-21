"""Materialize this opt-in QA overlay; never modify inputs or start services."""
import argparse
import hashlib
import re
import xml.etree.ElementTree as ET
from pathlib import Path
from prepare_beach_profile import build as build_profile

ROOT = Path(__file__).resolve().parent
NPC = Path("data/npc/crystalserver/quests/santiago.lua")
SPAWN = Path("data/world/spawn.xml")
NPC_HASH = "e83d14b26fb9e6bca12cd3ec50abe34daaeb56f2719b5a1dee3d8efc4402a1bd"
SPAWN_HASH = "b3a4c4239b51d3745be9c0e78356544a59fcf4454c3275a74071e81eaceaec82"

def canonical_sha256(content):
    # Git for Windows may check out the donor XML as CRLF. Ignore only CRLF.
    return hashlib.sha256(content.replace(b"\r\n", b"\n")).hexdigest()

def prepare(base, output):
    output, base = output.resolve(), base.resolve()
    if output.exists() or output.is_relative_to(base):
        raise ValueError("Output must be new and outside the prepared server.")
    npc = (base/NPC).read_bytes()
    if canonical_sha256(npc) != NPC_HASH:
        raise ValueError("Crystal Santiago baseline did not match; do not mix overlays.")
    spawn = (base/SPAWN).read_bytes()
    if canonical_sha256(spawn) != SPAWN_HASH:
        raise ValueError("Spawn baseline did not match pinned donor bytes.")
    block = (ROOT/"cellar-spawn.xml").read_bytes()
    xml = ET.fromstring(block)
    assert xml.tag=="spawn" and len(xml)==4 and {m.get("name") for m in xml}=={"Cockroach"}
    match = re.search(rb"</spawns>\s*\Z", spawn)
    assert match
    sep = b"\r\n" if b"\r\n" in spawn else b"\n"
    payload = sep.join(block.splitlines()) + sep
    patched = spawn[:match.start()] + payload + spawn[match.start():]
    assert len(ET.fromstring(patched)) == len(ET.fromstring(spawn)) + 1
    build_profile(base, output)
    for rel, content in {
        NPC: (ROOT/"santiago.lua").read_bytes(),
        SPAWN: patched,
        Path("data/lib/angelion/qa/santiago_rewards.lua"): (ROOT/"santiago_rewards.lua").read_bytes(),
        Path("data/scripts/angelion_qa/santiago_chest.lua"): (ROOT/"santiago_chest.lua").read_bytes(),
    }.items():
        target = output/rel
        target.parent.mkdir(parents=True,exist_ok=True)
        with target.open("xb") as f: f.write(content)
    print("Prepared Santiago overlay: 7 files, no changes applied.")

if __name__=="__main__":
    p = argparse.ArgumentParser()
    p.add_argument("baseline", type=Path)
    p.add_argument("output", type=Path)
    a = p.parse_args()
    prepare(a.baseline, a.output)
