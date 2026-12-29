#!/usr/bin/env python3
"""Check the four anchored Zao transports against donor and generated Lua."""
import argparse
from pathlib import Path
from zipfile import ZipFile
from lupa import LuaRuntime
from mechanisms import special


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("generated", type=Path, help="Generated migration profile root")
    args = parser.parse_args()
    migration = Path(__file__).resolve().parent
    with ZipFile(migration.parent / "artifacts" / "datapack-original.zip") as archive:
        donor = archive.read("data/actions/scripts/zaolever.lua").decode("utf-8-sig")
    body = special("zaolever.lua", "Use", donor)
    assert body and "Angelion18.thing" not in body
    assert special("zaolever.lua", "StepIn", donor) is None
    assert special("other/zaolever.lua", "Use", donor) is None
    # Exact dispatch only; fail closed if the donor route table changes.
    changed = donor.replace("{x=32991,y=31539,z=4}", "{x=32991,y=31539,z=5}", 1)
    assert changed != donor
    try:
        special("zaolever.lua", "Use", changed)
    except AssertionError:
        pass
    else:
        raise AssertionError("changed donor route unexpectedly accepted")
    path = args.generated / "data" / "angelion" / "Use" / "zaolever.lua"
    code = path.read_text(encoding="utf-8")
    header = "-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n"
    assert code == header + body.rstrip() + "\n", "generated Zao callback differs from generator"
    runtime = LuaRuntime()
    runtime.compile(code)
    cases = runtime.execute((migration / "check_zao.lua").read_text(encoding="utf-8"), code)
    assert cases == 64, cases
    print(f"PASS {cases} Zao mock cases, exact donor dispatch and generated callback: {path}")


if __name__ == "__main__":
    main()
