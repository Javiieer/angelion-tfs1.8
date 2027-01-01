"""Exercise the actual world in an isolated directory."""
from pathlib import Path
import shutil
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import install_world as installer


class CurrentWorldTests(unittest.TestCase):
    def test_current_world(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            world = root / "data/world"
            world.mkdir(parents=True)
            (root / "data/items").mkdir()
            shutil.copyfile(HERE.parent / "data/items/items.otb", root / "data/items/items.otb")
            source = root / "artifacts/current"
            shutil.copytree(HERE.parent / "artifacts/current", source)
            self.assertEqual(installer.materialize(root), 3)
            self.assertEqual(installer.materialize(root), 0)
            self.assertEqual(installer.digest(world / "Angelion-ClientID.otbm"), installer.CURRENT["Angelion-ClientID.otbm"])
            self.assertEqual(installer.digest(world / "house.xml"), installer.CURRENT["house.xml"])
            self.assertEqual(len({t.get("houseid") for t in ET.parse(world / "house.xml").getroot()}), 1021)
            before = ET.parse(source / "spawn.xml")
            after = ET.parse(world / "spawn.xml")
            self.assertEqual(len(after.getroot()), 21233)
            self.assertEqual(len(list(after.iter("monster"))), 40043)
            self.assertEqual(len(list(after.iter("npc"))), 598)
            changes = 0
            for a, b in zip(before.iter("npc"), after.iter("npc"), strict=True):
                self.assertEqual(a.get("name").casefold(), b.get("name").casefold())
                changes += int(a.get("name") != b.get("name"))
                a.set("name", b.get("name"))
            self.assertEqual(changes, 9)
            self.assertEqual(ET.tostring(before.getroot()), ET.tostring(after.getroot()))
            (world / "spawn.xml").write_bytes(b"existing")
            with self.assertRaises(ValueError):
                installer.materialize(root)
            self.assertEqual((world / "spawn.xml").read_bytes(), b"existing")


if __name__ == "__main__":
    unittest.main()
