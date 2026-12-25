"""Export a staged copy. Never let Godot write .import or .uid files into a snapshot."""
import argparse
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
GROUP = "gotta-prompt-them-all"
PERSISTENT = "godot-astra-6-3-persistent"
ONESHOT = "godot-astra-6-2-oneshot"
TEMPLATE_SHA256 = "d3ee2f08cef0cf3cf6678a6355a92a8db48ccdd35cbd2e8bfd5f0e8a0b4032a0"


def options(parser):
    parser.add_argument("--engine", default=os.environ.get("GODOT") or shutil.which("godot4")
                        or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot")
    parser.add_argument("--template", type=Path, default=os.environ.get("GODOT_WEB_TEMPLATE"),
                        help="Path to Godot 4.7.2 web_nothreads_release.zip if not installed")


def export_game(version, args, output):
    engine = args.engine
    if not subprocess.check_output([engine, "--version"], text=True).startswith("4.7.2.stable"):
        raise SystemExit("These releases require Godot 4.7.2 stable.")
    template = args.template and args.template.resolve(strict=True)
    if template and hashlib.sha256(template.read_bytes()).hexdigest() != TEMPLATE_SHA256:
        raise SystemExit("Expected the official 4.7.2 web_nothreads_release.zip")
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="slop-export-") as scratch:
        project = Path(scratch) / "source"
        shutil.copytree(ROOT / "games" / GROUP / version, project,
                        ignore=shutil.ignore_patterns(".godot", ".DS_Store", "__pycache__", "build", "dist"))
        config = project / "project.godot"
        settings = '[application]\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="' + GROUP + '/' + version + '"'
        source = config.read_text().replace("[application]", settings)
        if version == ONESHOT:
            # The Web preset includes mobile texture formats. Godot checks this before export.
            source = source.replace("[rendering]", "[rendering]\ntextures/vram_compression/import_etc2_astc=true")
        config.write_text(source)
        if version == PERSISTENT:
            command = [sys.executable, "tools/package_web.py", "--engine", engine, "--output", str(output)]
            if template:
                command += ["--template", str(template)]
            subprocess.run(command, check=True, cwd=project)
        else:
            preset = (ROOT / "scripts" / "oneshot.cfg").read_text()
            if template:
                preset = preset.replace('custom_template/release=""', 'custom_template/release="' + template.as_posix() + '"')
            (project / "export_presets.cfg").write_text(preset)
            site = output / "web"
            site.mkdir(exist_ok=True)
            common = [engine, "--headless", "--path", str(project), "--quiet",
                      "--log-file", str(Path(scratch) / "export.log")]
            for flags in (["--import"], ["--export-release", "Web", str(site / "index.html")]):
                result = subprocess.run(common + flags, text=True, capture_output=True)
                log = result.stdout + result.stderr
                if result.returncode or "ERROR:" in log:
                    raise SystemExit("Godot export failed\n" + log)
        for name, magic in (("index.wasm", b"\0asm"), ("index.pck", b"GDPC")):
            with (output / "web" / name).open("rb") as file:
                if file.read(4) != magic:
                    raise SystemExit("Invalid export: " + name)
    return output / "web"


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("version", choices=[ONESHOT, PERSISTENT])
    options(cli)
    parsed = cli.parse_args()
    print(export_game(parsed.version, parsed, ROOT / ".work" / "exports" / parsed.version))
