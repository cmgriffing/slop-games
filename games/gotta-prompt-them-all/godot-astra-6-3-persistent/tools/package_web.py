"""Export a standalone static site and an upload-ready ZIP with index.html at its root."""
import argparse
import json
from pathlib import Path
import re
import shutil
import tempfile
import zipfile

from check_game import ENGINE
from export_game import BASE, NAME, add_licenses, export


def verify_game(site):
    for filename, magic in (("index.wasm", b"\0asm"), ("index.pck", b"GDPC")):
        with (site / filename).open("rb") as stream:
            if stream.read(4) != magic:
                raise SystemExit(f"Invalid Godot export file {filename}")
    page = (site / "index.html").read_text(encoding="utf-8")
    for value in (f"<title>{NAME}</title>", 'src="index.js"', "const threads = false;",
                  "window.Marigold", 'id="canvas"'):
        if value not in page:
            raise SystemExit(f"Web export missing {value}")
    settings = re.search(r"const config = (\{.*\});", page)
    if "$GODOT_" in page or not settings:
        raise SystemExit("Unresolved HTML template")
    config = json.loads(settings[1])
    if config["canvasResizePolicy"] != 0:
        raise SystemExit("The web shell needs canvas resize policy None")
    for name in ("index.pck", "index.wasm"):
        if config["fileSizes"][name] != (site / name).stat().st_size:
            raise SystemExit(f"Download size mismatch for {name}")
    for name in ("index.js", "index.icon.png", "index.apple-touch-icon.png",
                 "index.audio.worklet.js", "index.audio.position.worklet.js"):
        if not (site / name).stat().st_size:
            raise SystemExit(f"Missing web resource {name}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--engine", default=ENGINE)
    parser.add_argument("--template", type=Path, help="Matching Godot web_nothreads_release.zip")
    parser.add_argument("--output", type=Path, default=BASE / "build", help="Parent of web/ and the ZIP")
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    if output == BASE / "build":
        # Keep generated art and optional Playwright dependencies out of editor imports.
        (output / ".gdignore").touch()
    archive = output / "Gotta-Prompt-Them-All-web.zip"
    with tempfile.TemporaryDirectory(prefix="marigold-web-") as scratch:
        path = Path(scratch)
        site = path / "web"
        site.mkdir()
        export(args.engine, "Web", site / "index.html", path, args.template)
        verify_game(site)
        add_licenses(site / "Licenses")
        # Package the staged files only. Old local build output never enters the ZIP.
        with zipfile.ZipFile(path / archive.name, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as bundle:
            for file in sorted(site.rglob("*")):
                if file.is_file():
                    bundle.write(file, file.relative_to(site))
        with zipfile.ZipFile(path / archive.name) as bundle:
            if bundle.testzip() or "index.html" not in bundle.namelist():
                raise SystemExit("Could not verify the web archive")
            print(f"Verified {len(bundle.namelist())} files in the standalone web build.")
        shutil.copytree(site, output / "web", dirs_exist_ok=True)
        shutil.copyfile(path / archive.name, archive)
    print(output / "web" / "index.html")
    print(archive)


if __name__ == "__main__":
    main()
