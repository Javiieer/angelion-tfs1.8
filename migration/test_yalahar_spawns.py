#!/usr/bin/env python3
"""Portable candidate materializer tests. No runtime or real-world materialization."""
import hashlib
import lzma
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
import xml.etree.ElementTree as ET

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import install_world as installer
import apply_yalahar_spawns as generator
ROOT = HERE.parent
HASH = lambda b: hashlib.sha256(b).hexdigest()
MAP = b"tiny synthetic map"
CATALOG = b"synthetic catalog"
SPAWN = b"<spawns/>"
HOUSE = b"<houses/>"
OVERLAY = b"<spawns><spawn/></spawns>"
ARCHIVE = lzma.compress(MAP)

class MaterializerTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        for d in ("artifacts", "data/items", "data/world"):
            (self.root / d).mkdir(parents=True, exist_ok=True)
        self.artifacts = {
            "Angelion-ClientID.otbm.xz": ARCHIVE, "spawn.xml": SPAWN, "house.xml": HOUSE,
        }
        for name, data in self.artifacts.items():
            (self.root / "artifacts" / name).write_bytes(data)
        (self.root / "data/items/items.otb").write_bytes(CATALOG)
        self.world = self.root / "data/world"
        self.p = patch.multiple(
            installer, CATALOG=HASH(CATALOG), MAP_ARCHIVE=HASH(ARCHIVE),
            MAP_BYTES=len(MAP), WORLD={
                "Angelion-ClientID.otbm": HASH(MAP),
                "spawn.xml": HASH(SPAWN), "house.xml": HASH(HOUSE),
            }, YALAHAR_SPAWN_OUTPUT=HASH(OVERLAY),
        )
        self.p.start()
        self.addCleanup(self.p.stop)

    def files(self):
        return {p.name: p.read_bytes() for p in self.world.iterdir() if p.is_file()}

    def assert_source_intact(self):
        self.assertEqual({p.name:p.read_bytes() for p in (self.root/"artifacts").iterdir()}, self.artifacts)

    def test_default_unchanged_and_idempotent_no_generator(self):
        with patch.object(installer, "_yalahar_spawn_bytes", side_effect=AssertionError("default invokes generator")):
            self.assertEqual(installer.materialize(self.root, original=True), 3)
            self.assertEqual(installer.materialize(self.root, original=True), 0)
        self.assertEqual(self.files(), {"Angelion-ClientID.otbm": MAP, "spawn.xml": SPAWN, "house.xml": HOUSE})
        self.assert_source_intact()

    def test_opt_in_fresh_and_idempotent(self):
        with patch.object(installer, "_yalahar_spawn_bytes", return_value=OVERLAY) as g:
            self.assertEqual(installer.materialize(self.root, yalahar_spawns=True), 3)
            self.assertEqual(installer.materialize(self.root, yalahar_spawns=True), 0)
            g.assert_called_once_with(self.root / "artifacts/spawn.xml")
        self.assertEqual(self.files(), {"Angelion-ClientID.otbm": MAP, "spawn.xml": OVERLAY, "house.xml": HOUSE})
        self.assert_source_intact()

    def test_existing_original_cannot_be_replaced_opt_in(self):
        (self.world / "spawn.xml").write_bytes(SPAWN)
        with self.assertRaisesRegex(ValueError, "perfil contrario"):
            installer.materialize(self.root, yalahar_spawns=True)
        self.assertEqual(self.files(), {"spawn.xml": SPAWN})
        self.assert_source_intact()

    def test_existing_overlay_cannot_be_replaced_default(self):
        (self.world / "spawn.xml").write_bytes(OVERLAY)
        with self.assertRaisesRegex(ValueError, "perfil contrario"):
            installer.materialize(self.root, original=True)
        self.assertEqual(self.files(), {"spawn.xml": OVERLAY})

    def test_existing_corrupt_spawn_no_writes(self):
        (self.world / "spawn.xml").write_bytes(b"corrupt")
        with self.assertRaises(ValueError):
            installer.materialize(self.root, yalahar_spawns=True)
        self.assertEqual(self.files(), {"spawn.xml": b"corrupt"})

    def test_source_overlay_rejected_even_when_output_missing(self):
        (self.root / "artifacts/spawn.xml").write_bytes(OVERLAY)
        with self.assertRaises(ValueError):
            installer.materialize(self.root, yalahar_spawns=True)
        self.assertEqual(self.files(), {})

    def test_bad_generator_bytes_roll_back_only_new_files(self):
        (self.world / "house.xml").write_bytes(HOUSE)
        with patch.object(installer, "_yalahar_spawn_bytes", return_value=b"not overlay"):
            with self.assertRaisesRegex(ValueError, "SHA-256"):
                installer.materialize(self.root, yalahar_spawns=True)
        self.assertEqual(self.files(), {"house.xml": HOUSE})
        self.assert_source_intact()

    def test_generator_exception_roll_back(self):
        with patch.object(installer, "_yalahar_spawn_bytes", side_effect=ValueError("mock failure")):
            with self.assertRaises(ValueError):
                installer.materialize(self.root, yalahar_spawns=True)
        self.assertEqual(self.files(), {})

    def test_symlink_existing_output_rejected(self):
        link = self.world / "spawn.xml"
        try:
            link.symlink_to(self.root / "artifacts/spawn.xml")
        except (OSError, NotImplementedError):
            self.skipTest("symlink creation not permitted on this platform")
        with self.assertRaises(ValueError):
            installer.materialize(self.root, yalahar_spawns=True)
        self.assertTrue(link.is_symlink())
        self.assert_source_intact()

class ActualGeneratorReadOnlyTests(unittest.TestCase):
    def test_exact_actual_artifact(self):
        # Read-only; skip when standalone candidate is copied without source checkout.
        source = ROOT / "artifacts/spawn.xml"
        if not source.is_file():
            self.skipTest("real artifact not available")
        raw = source.read_bytes()
        out = generator.generate(raw)
        self.assertEqual(HASH(raw), generator.BASE_SHA)
        self.assertEqual(HASH(out), generator.OUTPUT_SHA)
        self.assertEqual(generator.generate(out), out)
        self.assertEqual(out, raw[:-len(generator.CLOSING)] + generator.BLOCKS + generator.CLOSING)
        self.assertEqual(len(ET.fromstring(raw)), 21227)
        self.assertEqual(len(ET.fromstring(out)), 21229)
        self.assertEqual(source.read_bytes(), raw)

if __name__ == "__main__":
    unittest.main(verbosity=2)
