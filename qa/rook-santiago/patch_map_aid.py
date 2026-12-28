"""Opt-in physical Santiago chest selector for the pinned R2 ClientID OTBM.

This prepares a NEW file; it never edits the original or starts the server.
Use with the companion PR12 Santiago NPC, reward and action scripts. The
three-byte insertion is intentionally restricted to the reviewed map SHA.
Re-audit the chest's exact coordinates before adding a new supported map.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path

BASE_SHA = "e57545554e12e83bbc7da1a6ab88e957b100a6755e80febb477880990c83e3bc"
CANDIDATE_SHA = "b4f8875e674ddbf81ad60f9011ea560e9ef48f533d3a622c649d2d35ff2f9a17"
NODE_OFFSET = 38_704_017
BEFORE = bytes.fromhex("fe064d1eff")  # exact item 7757, no attributes
SELECTOR = bytes.fromhex("04e4f3")   # OTBM action ID 62436, unescaped
POSITION = (32034, 32276, 5)


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def insert_selector(data: bytes, offset: int, expected_sha: str) -> bytes:
    if digest(data) != expected_sha:
        raise ValueError("Map hash differs from reviewed baseline")
    if offset < 4 or data[offset:offset + len(BEFORE)] != BEFORE:
        raise ValueError("Exact untagged chest node not found at reviewed offset")
    # Conservative collision check: even a false positive requires review.
    if SELECTOR in data:
        raise ValueError("Action ID bytes already occur; review collision first")
    cut = offset + len(BEFORE) - 1
    result = data[:cut] + SELECTOR + data[cut:]
    if result.count(SELECTOR) != 1 or result[:cut] + result[cut + 3:] != data:
        raise ValueError("Patch is not a single reversible selector insertion")
    return result


def prepare(source: Path, output: Path) -> dict:
    if source.resolve() == output.resolve():
        raise ValueError("Output must be different from source")
    original = source.read_bytes()
    patched = insert_selector(original, NODE_OFFSET, BASE_SHA)
    if digest(patched) != CANDIDATE_SHA:
        raise ValueError("Candidate does not match reviewed output")
    # Exclusive create intentionally refuses any existing file.
    with output.open("xb") as file:
        file.write(patched)
    return {
        "original_sha256": BASE_SHA,
        "candidate_sha256": CANDIDATE_SHA,
        "position": POSITION,
        "client_id": 7757,
        "action_id": 62436,
        "added_bytes": 3,
    }


def self_test() -> None:
    raw = bytes.fromhex("4f54424d") + BEFORE + bytes.fromhex("ff")
    candidate = insert_selector(raw, 4, digest(raw))
    assert candidate == raw[:8] + SELECTOR + raw[8:]
    for value, at, sha in (
        (raw, 4, "0" * 64),
        (raw, 5, digest(raw)),
        (raw + SELECTOR, 4, digest(raw + SELECTOR)),
        (candidate, 4, digest(candidate)),
    ):
        try:
            insert_selector(value, at, sha)
        except ValueError:
            pass
        else:
            raise AssertionError("Expected incompatible selector patch to fail")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, nargs="?")
    parser.add_argument("output", type=Path, nargs="?")
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        self_test()
        print("PASS: exact insertion and four rejection checks")
    elif args.source and args.output:
        print(json.dumps(prepare(args.source, args.output), indent=2))
    else:
        parser.error("Supply source and a NEW output path, or --self-test")


if __name__ == "__main__":
    main()
