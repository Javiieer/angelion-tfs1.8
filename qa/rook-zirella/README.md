# Opt-in R2 tutorial repair: Santiago and Zirella

This is an **isolated QA overlay**, not a production deploy and not an OTBM
replacement for arbitrary map versions. It does not alter the main data
tree, motor, account database, or spawn baseline automatically.

Run from a checkout of this branch:

    python qa/rook-zirella/prepare.py <pinned R2 server> <new overlay>

The source map must have SHA-256
e57545554e12e83bbc7da1a6ab88e957b100a6755e80febb477880990c83e3bc.
The generated map has SHA-256
987438f14f282f3bab01c5278a76d8d097e921596046bdf6785577e73e3caeaf.
The 31 added bytes are exactly reversible; no existing map payload byte
was replaced. A baseline scan of 2,724,611 item nodes found no collisions
for the selected AIDs or UIDs. Patch refuses every other map hash or an
existing destination. No raw map or private QA data is included.

## Changes

- Physical Santiago chest AID 62436 and the already-reviewed PR12 QA
  Santiago scripts/explicit four reconstructed cellar spawns.
- Place the two missing dead trees at the tutorial's exact historical
  positions; AID 62437 for both, AID 62439 on the exact cart, and
  per-player dynamic branch AID 62438. Use/drag the branch on the actual
  ground; only its owning player may deliver it and only at stage 6.
- UID 50085 on the exact door, 50093 and 50094 on the two tutorial
  chests. UID-specific movement registration avoids the generic quest
  door ID movement override and preserves the stage gate.
- Shovel 7883 opens the exact documented stone pile; native hole floor
  transition and exact tutorial rope action. No global hole family edit.
- Reuse the corrected Zirella multipart dialogue from main.

## Verification (native 8.60 protocol, isolated cloud)

- Physical Santiago AID observed without a dynamic startup setter;
  segmented prior tests verified chest, outfit equipment, club, three
  cockroach kills/loot and return, health instruction/food, stage 13.
- Actual 30-step route from Santiago to Zirella, including native stairs.
- Stage 5→6 delivers all four instruction chunks and repeat explanation.
- Stage 6→8: real tree use, duplicate-tree denial, 11 item drag packets,
  cart use-with removes only the actual branch, exactly 50 XP.
- Stage 8: UID door open/walk/close, exactly one shovel and rope (both
  repeats denied), ground transform 7749→7755, actual descent to
  (32070,32266,8), native rope escape to (32070,32267,7).
- All isolated runs restored inputs and preserved the separate 35-member
  roster. Native tests are segmented fixtures, not a completed whole
  campaign. Multi-player ownership/door denial regression remains
  pending, so this change stays in draft until reviewed and tested.

An isolated runtime must use the Crystal NPC compatibility profile;
keep its own config, DB and credentials. Never copy the overlay onto a
live instance without a map/catalog-specific preflight and verified
backup. The exact active Windows map has a different SHA and must be
audited separately.
