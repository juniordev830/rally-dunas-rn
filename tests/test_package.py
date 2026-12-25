import hashlib
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
import zipfile
from tools.build_source_release import FILES, build

class PackageTests(unittest.TestCase):
    def test_source_package(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            first, second = root / "first.zip", root / "second.zip"
            build(first)
            build(second)
            original = first.read_bytes()
            self.assertEqual(original, second.read_bytes())
            with self.assertRaises(FileExistsError):
                build(first)
            self.assertEqual(original, first.read_bytes())
            with zipfile.ZipFile(first) as archive:
                self.assertIsNone(archive.testzip())
                self.assertEqual(set(archive.namelist()), set(FILES) | {"SHA256SUMS"})
                archive.extractall(root / "source")
            for line in (root / "source/SHA256SUMS").read_text().splitlines():
                digest, name = line.split("  ", 1)
                self.assertEqual(hashlib.sha256((root / "source" / name).read_bytes()).hexdigest(), digest)
            result = subprocess.run([sys.executable, "core.py"], cwd=root / "source",
                                    capture_output=True, text=True, check=True, timeout=5)
            self.assertEqual(result.stdout.strip(), "Lap finished in 2.0 seconds")
