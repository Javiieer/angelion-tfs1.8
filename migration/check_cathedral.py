#!/usr/bin/env python3
"""Focused Cathedral physical-UID regression on source and generated Lua."""
import argparse
from pathlib import Path
from lupa import LuaRuntime

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("generated", type=Path, help="Generated migration profile root")
    a = p.parse_args()
    root = Path(__file__).resolve().parent
    profile = a.generated / "data" / "angelion"
    rt = LuaRuntime()
    ids = rt.execute((profile / "items.lua").read_text(encoding="utf-8"))
    rt.execute("local ids=...; Angelion18={client=function(n) return assert(ids[n],n) end}", ids)
    test = (root / "check_cathedral.lua").read_text(encoding="utf-8")
    for file in (root / "lua" / "mechanisms.lua", profile / "mechanisms.lua"):
        code = file.read_text(encoding="utf-8")
        rt.compile(code)
        result = rt.execute(test, code)
        assert result == 16, result
        print(f"PASS {result} Cathedral mock cases: {file}")
if __name__ == "__main__":
    main()
