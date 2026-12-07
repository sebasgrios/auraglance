import tempfile
import unittest
from pathlib import Path
from zipfile import ZipFile

from scripts.package_addon import ADDON, ROOT, build


class AddonPackageTests(unittest.TestCase):
    def test_build_uses_manifest_order_and_is_repeatable(self):
        source = ROOT / "addon" / ADDON
        with tempfile.TemporaryDirectory() as work:
            output = Path(work)
            artifact = build(source, output)
            self.assertRegex(artifact.name, r"^AuraGlance-v\d+\.\d+\.\d+\.zip$")
            with ZipFile(artifact) as archive:
                self.assertIsNone(archive.testzip())
                self.assertEqual(archive.namelist(), [
                    f"{ADDON}/{name}" for name in (
                        "AuraGlance.toc", "Auras.lua", "Options.lua", "View.lua", "Forever.lua", "LICENSE"
                    )
                ])
                for name in archive.namelist():
                    filename = Path(name).name
                    directory = ROOT if filename == "LICENSE" else source
                    self.assertEqual(archive.read(name), (directory / filename).read_bytes())
            first = artifact.read_bytes()
            self.assertEqual(first, build(source, output).read_bytes())

    def test_invalid_load_order_leaves_output_absent(self):
        with tempfile.TemporaryDirectory() as work:
            source = Path(work)
            manifest = source / f"{ADDON}.toc"
            output = source / "dist"
            manifest.write_text("## Version: 0.1.0\n../Outside.lua\n")
            with self.assertRaises(ValueError):
                build(source, output)
            self.assertFalse(output.exists())

    def test_missing_lua_preserves_previous_artifact(self):
        with tempfile.TemporaryDirectory() as work:
            source = Path(work)
            (source / f"{ADDON}.toc").write_text("## Version: 0.1.0\nMissing.lua\n")
            artifact = source / f"{ADDON}-v0.1.0.zip"
            artifact.write_bytes(b"existing candidate")
            with self.assertRaises(FileNotFoundError):
                build(source, source)
            self.assertEqual(artifact.read_bytes(), b"existing candidate")
