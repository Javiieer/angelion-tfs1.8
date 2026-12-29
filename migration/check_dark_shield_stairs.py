"""Portable focused Dark Shield UID10055 generator/handler regression."""
import argparse
from pathlib import Path
import runpy
import zipfile

from lupa import LuaRuntime

HERE = Path(__file__).resolve().parent

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, default=HERE.parent,
                        help="Repository root containing artifacts/datapack-original.zip")
    parser.add_argument("--source", type=Path, default=HERE / "mechanisms.py",
                        help="Candidate migration/mechanisms.py")
    parser.add_argument("--generated", type=Path,
                        help="Optional generated profile root containing data/angelion")
    args = parser.parse_args()
    donor_zip = args.repo / "artifacts" / "datapack-original.zip"
    with zipfile.ZipFile(donor_zip) as archive:
        donor = archive.read("data/movements/scripts/dark_shield.lua").decode("utf-8")
    special = runpy.run_path(str(args.source))["special"]
    header = "-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n"
    callbacks = []
    for kind in ("StepIn", "StepOut"):
        result = special("dark_shield.lua", kind, donor)
        assert result and "player:isPlayer()" in result
        code = header + result + "\n"
        if args.generated:
            path = args.generated / "data" / "angelion" / kind / "dark_shield.lua"
            assert path.read_text(encoding="utf-8") == code, path
        callbacks.append(code)
    rt = LuaRuntime()
    for code in callbacks:
        rt.compile(code)
    tests = (HERE / "check_dark_shield_stairs.lua").read_text(encoding="utf-8")
    count = rt.execute(tests, *callbacks)
    assert count == 21, count
    print(f"PASS {count} focused Dark Shield cases, source generator and native callback syntax")

if __name__ == "__main__":
    main()
