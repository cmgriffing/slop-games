"""Bundle a clean editor project, documentation, tools and regression tests."""
import argparse
from pathlib import Path
import zipfile

BASE = Path(__file__).resolve().parents[1]
PROJECT = "Gotta Prompt Them All"
ROOT_FILES = (".gitignore", "project.godot", "export_presets.cfg", "play.command", "play-web.command",
              "README.md", "LICENSE", "NOTICE.txt")
FOLDERS = ("game", "assets", "tests", "tools", "docs", "web")
EXTENSIONS = {".gd", ".uid", ".tscn", ".gdshader", ".import", ".ogg", ".png", ".svg", ".ttf",
              ".md", ".txt", ".py", ".json", ".html", ".cjs"}


def sources():
    for name in ROOT_FILES:
        yield BASE / name
    for folder in FOLDERS:
        for path in sorted((BASE / folder).rglob("*")):
            if path.is_file() and not path.is_symlink() and (path.suffix in EXTENSIONS or path.name == ".gdignore"):
                yield path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=BASE / "build")
    dest = parser.parse_args().output.resolve()
    dest.mkdir(parents=True, exist_ok=True)
    archive = dest / "Gotta-Prompt-Them-All-source.zip"
    with zipfile.ZipFile(archive, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=8) as bundle:
        for path in sources():
            bundle.write(path, Path(PROJECT) / path.relative_to(BASE))
    with zipfile.ZipFile(archive, "r") as check:
        bad = check.testzip()
        if bad:
            raise SystemExit(f"Unreadable file {bad}")
        for name in ("play.command", "play-web.command"):
            launcher = check.getinfo(f"{PROJECT}/{name}")
            if not (launcher.external_attr >> 16) & 0o111:
                raise SystemExit(f"Set {name} executable before packaging")
        print(f"{len(check.infolist())} files verified")
    print(archive)


if __name__ == "__main__":
    main()
