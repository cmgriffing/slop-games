"""Build the Mac game from a temporary clean project, with an optional local template."""
import argparse
from pathlib import Path
import shutil
import subprocess
import tempfile

from check_game import ENGINE, verify
from export_game import BASE, NAME, add_licenses, export


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--engine", default=ENGINE)
    parser.add_argument("--template", type=Path, help="Optional macos.zip from the matching Godot export templates")
    parser.add_argument("--output", type=Path, default=BASE / "build", help="Directory for the game archive")
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="marigold-export-") as scratch:
        path = Path(scratch)
        app = path / f"{NAME}.app"
        export(args.engine, "macOS", app, path, args.template)
        subprocess.run(["codesign", "--verify", "--strict", "--verbose", str(app)], check=True)
        # Also boot the actual executable. A forced headless stop skips the normal quit dialog.
        verify([str(app / "Contents" / "MacOS" / NAME), "--headless", "--quit-after", "48",
                "--log-file", str(path / "startup.log")], "Standalone app startup", "Godot Engine", cwd=path)
        print("Standalone app started and exited cleanly.")
        # Exercise the release pack in isolation. None of the tests ship inside the app.
        pack = app / "Contents" / "Resources" / f"{NAME}.pck"
        for test, proof in (("play", "Play:"), ("transitions", "Transitions:"),
                            ("audio", "Audio:"), ("shutdown", "Shutdown:")):
            verify([args.engine, "--headless", "--main-pack", str(pack),
                    "--script", str(BASE / "tests" / f"{test}.gd"),
                    "--log-file", str(path / "game.log"), "--quit-after", "1800"],
                   f"Packaged {test}", proof, cwd=path)
        bundle = path / NAME
        bundle.mkdir()
        app = app.rename(bundle / app.name)
        add_licenses(bundle / "Licenses")
        shutil.copyfile(BASE / "docs" / "quickstart.txt", bundle / "Start Here.txt")
        archive = output / "Gotta-Prompt-Them-All-macOS.zip"
        subprocess.run(["ditto", "-c", "-k", "--keepParent", str(bundle), str(archive)], check=True)
        print(archive)


if __name__ == "__main__":
    main()
