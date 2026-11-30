"""The sharded GUT runner covers every configured test script exactly once."""
import importlib.util
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
spec = importlib.util.spec_from_file_location("run_tests", ROOT / "tools/run_tests.py")
r = importlib.util.module_from_spec(spec)
spec.loader.exec_module(r)


class ShardTests(unittest.TestCase):
    def test_every_configured_script_is_found(self):
        scripts = r.test_scripts()
        on_disk = sorted("res://" + p.relative_to(ROOT).as_posix()
                         for d in ("tests/unit", "tests/integration") for p in (ROOT / d).rglob("test_*.gd"))
        self.assertEqual(scripts, on_disk)
        self.assertGreater(len(scripts), 100)
        self.assertFalse(any("fixtures" in s for s in scripts), "fixtures are not tests")

    def test_shards_partition_the_scripts_exactly(self):
        scripts = r.test_scripts()
        groups = r.shards(scripts, r.SHARDS)
        self.assertEqual(len(groups), r.SHARDS)
        flat = [s for g in groups for s in g]
        self.assertEqual(sorted(flat), scripts, "every script exactly once")
        self.assertEqual(len(flat), len(set(flat)))
        sizes = [len(g) for g in groups]
        self.assertLessEqual(max(sizes) - min(sizes), 1, "balanced by count")

    def test_shards_handle_small_lists(self):
        self.assertEqual(r.shards(["a", "b", "c"], 2), [["a", "c"], ["b"]])
        self.assertEqual(r.shards([], 2), [[], []])


if __name__ == "__main__":
    unittest.main()
