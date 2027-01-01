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
            self.assertEqual(len(before.getroot()), 21233)
            self.assertEqual(len(after.getroot()), 20858)
            self.assertTrue(all(len(group) for group in after.getroot()))
            self.assertEqual(len(list(after.iter("monster"))), 40043)
            self.assertEqual(len(list(after.iter("npc"))), 598)
            changes = 0
            for a, b in zip(before.iter("npc"), after.iter("npc"), strict=True):
                self.assertEqual(a.get("name").casefold(), b.get("name").casefold())
                changes += int(a.get("name") != b.get("name"))
                a.set("name", b.get("name"))
            self.assertEqual(changes, 9)
            # Reconstruct the exact allowed changes independently, then compare
            # every remaining group, timer, direction, name and coordinate.
            expected = before.getroot()
            empty = [g for g in expected if not len(g)]
            self.assertEqual(len(empty), 375)
            tail = expected[-1].tail
            for g in empty:
                expected.remove(g)
            expected[-1].tail = tail
            moves = {
                ("Orc Warrior", 33057, 31300, 6): (33059, 31299),
                ("Orc Warrior", 33092, 31357, 7): (33094, 31357),
                ("Orc", 33043, 31290, 7): (33041, 31290),
                ("Orc", 33078, 31351, 7): (33078, 31353),
                ("Snake", 32347, 32368, 7): (32347, 32369),
                ("Fire Elemental", 33152, 32866, 8): (33150, 32866),
                ("Vampire", 33152, 32868, 8): (33150, 32868),
            }
            aliases = {"Beholder": "Bonelord", "Elder Beholder": "Elder Bonelord", "Demon (Goblin)": "Demon Goblin"}
            renamed = dict.fromkeys(aliases, 0)
            for group in expected:
                x, y, z = (int(group.get(key)) for key in ("centerx", "centery", "centerz"))
                for mob in group.findall("monster"):
                    name = mob.get("name")
                    pos = name, x + int(mob.get("x")), y + int(mob.get("y")), z
                    if pos in moves:
                        tx, ty = moves.pop(pos)
                        self.assertLessEqual(max(abs(tx - x), abs(ty - y)), int(group.get("radius")))
                        mob.set("x", str(tx - x))
                        mob.set("y", str(ty - y))
                    if name in aliases:
                        mob.set("name", aliases[name])
                        renamed[name] += 1
            self.assertFalse(moves)
            self.assertEqual(renamed, {"Beholder": 241, "Elder Beholder": 38, "Demon (Goblin)": 25})
            self.assertEqual(ET.tostring(expected), ET.tostring(after.getroot()))
            (world / "spawn.xml").write_bytes(b"existing")
            with self.assertRaises(ValueError):
                installer.materialize(root)
            self.assertEqual((world / "spawn.xml").read_bytes(), b"existing")


if __name__ == "__main__":
    unittest.main()
