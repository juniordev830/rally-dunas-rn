"""Build a deterministic source-only package; engine installed separately."""
import argparse
import hashlib
import io
from pathlib import Path
import zipfile

ROOT = Path(__file__).resolve().parents[1]
FILES = (
    ".github/workflows/ci.yml", ".github/workflows/godot-rally.yml",
    ".gitignore", "LICENSE", "README.md", "CHANGELOG.md", "core.py",
    "docs/ENGENHARIA_REVERSA.md", "docs/specs/recorde-confirmado.md",
    "project.godot", "scenes/main.tscn", "scripts/car.gd",
    "scripts/driving_rules.gd", "scripts/rally.gd", "tests/test_core.py",
    "tests/test_driving_rules.gd", "tests/test_record_scene.gd",
    "tests/test_restart_input.gd", "tests/test_scene_start.gd",
    "tests/test_record_integrity.gd", "tests/test_pause_scene.gd",
    "tests/test_hud_layout.gd",
    "tests/test_package.py", "tools/build_source_release.py",
)

def build(output):
    files = {}
    for name in FILES:
        source = ROOT / name
        if source.is_symlink() or not source.is_file():
            raise ValueError(f"Missing or linked source: {name}")
        files[name] = source.read_bytes()
    files["SHA256SUMS"] = "".join(
        f"{hashlib.sha256(value).hexdigest()}  {name}\n"
        for name, value in sorted(files.items())
    ).encode()
    result = io.BytesIO()
    with zipfile.ZipFile(result, "w", compression=zipfile.ZIP_STORED) as archive:
        for name, value in sorted(files.items()):
            entry = zipfile.ZipInfo(name, (1980, 1, 1, 0, 0, 0))
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, value)
    with Path(output).open("xb") as out:
        out.write(result.getbuffer())

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    build(args.output)
