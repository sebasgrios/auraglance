import tempfile
import unittest
from pathlib import Path
from struct import unpack_from
from zipfile import ZipFile

from scripts.package_addon import ADDON, ROOT, build


class AddonPackageTests(unittest.TestCase):
    def test_build_uses_manifest_order_and_is_repeatable(self):
        source = ROOT / "addon" / ADDON
        with tempfile.TemporaryDirectory() as work:
            output = Path(work)
            artifact = build(source, output)
            self.assertEqual(artifact.name, "AuraGlance-v1.2.0.zip")
            with ZipFile(artifact) as archive:
                self.assertIsNone(archive.testzip())
                self.assertEqual(archive.namelist(), [
                    f"{ADDON}/{name}" for name in (
                        "AuraGlance.toc", "Auras.lua", "Options.lua", "View.lua", "Forever.lua", "Icon.tga", "LICENSE"
                    )
                ])
                for name in archive.namelist():
                    filename = Path(name).name
                    directory = ROOT if filename == "LICENSE" else source
                    self.assertEqual(archive.read(name), (directory / filename).read_bytes())
                toc = archive.read(f"{ADDON}/{ADDON}.toc").decode().splitlines()
                self.assertIn("## Category: Glance", toc)
                self.assertIn(r"## IconTexture: Interface\AddOns\AuraGlance\Icon", toc)
                icon = archive.read(f"{ADDON}/Icon.tga")
                self.assertEqual(icon[2], 2)  # Uncompressed true-color image.
                self.assertEqual(unpack_from("<HHB", icon, 12), (64, 64, 32))
                self.assertEqual(len(icon), 18 + 64 * 64 * 4)
                self.assertEqual(icon[17] & 0x0F, 8)
                alpha = icon[21::4]
                rows, columns = zip(*(divmod(index, 64) for index, opacity in enumerate(alpha) if opacity))
                self.assertEqual((min(rows), max(rows), min(columns), max(columns)), (3, 60, 3, 60))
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

    def test_icon_must_resolve_inside_addon_before_an_artifact_is_written(self):
        with tempfile.TemporaryDirectory() as work:
            source = Path(work)
            manifest = source / f"{ADDON}.toc"
            (source / "Core.lua").touch()
            local_prefix = r"Interface\AddOns\AuraGlance"
            for path, error in (
                (local_prefix + r"\..\Icon", ValueError),
                (local_prefix + r"\Missing", FileNotFoundError),
            ):
                with self.subTest(path=path):
                    manifest.write_text(f"## Version: 0.1.0\n## IconTexture: {path}\nCore.lua\n")
                    with self.assertRaises(error):
                        build(source, source / "dist")
                    self.assertFalse((source / "dist").exists())
