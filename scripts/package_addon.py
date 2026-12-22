"""Build the client ZIP from its TOC version, Lua load order and icon."""

import argparse
import re
from tempfile import TemporaryDirectory
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
ADDON = "AuraGlance"
VERSION = re.compile(r"(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)")
ICON_TEXTURE = re.compile(r"Interface\\AddOns\\AuraGlance\\([A-Za-z][A-Za-z0-9_]*)(?:\.tga)?")


def build(source: Path, output: Path) -> Path:
    manifest = source / f"{ADDON}.toc"
    lines = manifest.read_text(encoding="utf-8").splitlines()
    versions = [line.partition(":")[2].strip() for line in lines if line.startswith("## Version:")]
    if len(versions) != 1 or not VERSION.fullmatch(versions[0]):
        raise ValueError("The TOC must declare one major.minor.patch version")

    files = [line.strip() for line in lines if line.strip() and not line.lstrip().startswith("#")]
    if not files or len(files) != len(set(files)):
        raise ValueError("The TOC must declare a nonempty, unique Lua load order")
    for filename in files:
        if not re.fullmatch(r"[A-Za-z][A-Za-z0-9_]*\.lua", filename):
            raise ValueError(f"Unsupported TOC entry: {filename}")

    icons = [line.partition(":")[2].strip() for line in lines if line.startswith("## IconTexture:")]
    if icons:
        texture = ICON_TEXTURE.fullmatch(icons[0])
        if len(icons) != 1 or texture is None:
            raise ValueError("The TOC IconTexture must reference one local addon TGA")
        files.append(f"{texture[1]}.tga")

    # Read all inputs before opening a destination that might already exist.
    members = [(name, (source / name).read_bytes()) for name in (manifest.name, *files)]
    members.append(("LICENSE", (ROOT / "LICENSE").read_bytes()))
    output.mkdir(parents=True, exist_ok=True)
    artifact = output / f"{ADDON}-v{versions[0]}.zip"
    with TemporaryDirectory(dir=output) as temporary_dir:
        candidate = Path(temporary_dir) / artifact.name
        with ZipFile(candidate, "w") as archive:
            for name, content in members:
                entry = ZipInfo(f"{ADDON}/{name}")
                entry.external_attr = 0o100644 << 16
                archive.writestr(entry, content, compress_type=ZIP_DEFLATED)
        with ZipFile(candidate) as archive:
            bad_entry = archive.testzip()
            if bad_entry is not None:
                raise ValueError(f"ZIP verification failed for {bad_entry}")
        candidate.replace(artifact)
    return artifact


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path, default=ROOT / "dist")
    args = parser.parse_args()
    print(build(ROOT / "addon" / ADDON, args.output_dir))
