"""Prepare only the runtime sources and requested release preset for Godot."""
from pathlib import Path
import re
import shutil

from check_game import verify

BASE = Path(__file__).resolve().parents[1]
NAME = "Gotta Prompt Them All"


def export(engine, platform, target, scratch, template=None):
    """Export to a new file in an empty staging directory."""
    project = scratch / "source"
    project.mkdir()
    for folder in ("game", "assets", "web"):
        if folder != "web" or platform == "Web":
            shutil.copytree(BASE / folder, project / folder, ignore=shutil.ignore_patterns(".DS_Store"))
    for file in ("project.godot", "LICENSE", "NOTICE.txt"):
        shutil.copyfile(BASE / file, project / file)

    # A custom template is only for this build. Keep editor presets portable.
    config = (BASE / "export_presets.cfg").read_text(encoding="utf-8")
    presets = re.split(r"(?m)(?=^\[preset\.\d+\]$)", config)
    preset, = (p for p in presets if f'platform="{platform}"' in p)
    preset = re.sub(r"(?m)^\[preset\.\d+", "[preset.0", preset)
    if template:
        override = template.resolve(strict=True).as_posix().replace('"', '\\"')
        preset = preset.replace('custom_template/release=""', f'custom_template/release="{override}"')
    (project / "export_presets.cfg").write_text(preset, encoding="utf-8")

    args = [engine, "--path", str(project), "--headless", "--quiet",
            "--log-file", str(project.parent / "export.log")]
    verify(args + ["--import"], "Clean asset import")
    verify(args + ["--export-release", platform, str(target)], f"{platform} release", timeout=300)


def add_licenses(folder):
    folder.mkdir()
    for src in [BASE / "LICENSE", BASE / "NOTICE.txt", *BASE.glob("assets/*/*.txt")]:
        shutil.copyfile(src, folder / src.name)
