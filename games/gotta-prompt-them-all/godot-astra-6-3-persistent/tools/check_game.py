"""Import the game, run engine-level checks, and optionally play all three campaign endings."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

BASE = Path(__file__).resolve().parents[1]
ENGINE = (os.getenv("GODOT") or shutil.which("godot4") or shutil.which("godot")
          or "/Applications/Godot.app/Contents/MacOS/Godot")


def verify(command, label, expected="", timeout=180, cwd=BASE):
    result = subprocess.run(command, cwd=cwd, capture_output=True, text=True, timeout=timeout)
    output = result.stdout + result.stderr
    errors = ("ERROR:", "SCRIPT ERROR:", "WARNING:", "FAILED ", "Assertion failed")
    if result.returncode or expected not in output or any(marker in output for marker in errors):
        print(output, flush=True)
        raise SystemExit(f"{label} failed (exit {result.returncode}). Expected {expected!r}.")
    for row in output.splitlines():
        if row and not row.startswith(("Godot Engine", "Metal ", "Vulkan ")):
            print(row, flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--engine", default=ENGINE)
    parser.add_argument("--full", action="store_true", help="Play the story and all optional jobs")
    parser.add_argument("--render", type=Path, help="Also render the walkthroughs to this directory")
    parser.add_argument("--seed", default=27829, type=int)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="marigold-checks-") as scratch:
        common = [args.engine, "--path", str(BASE), "--log-file", str(Path(scratch) / "run.log")]
        headless = common + ["--headless"]
        verify(headless + ["--quiet", "--import"], "Import")
        print("Imported game resources.", flush=True)

        def suite(test, cap, expected, flags=(), params=(), graphics=False):
            engine = common + ["--audio-driver", "Dummy", "--resolution", "1280x720"] if graphics else headless
            cmd = engine + ["--script", f"tests/{test}.gd", "--quit-after", str(cap), *flags]
            if params:
                cmd += ["--", *params]
            verify(cmd, test, expected, timeout=300)

        fixed = ("--fixed-fps", "60")
        suite("rules", 120, "Rules:")
        suite("navigation", 320, "Navigation:")
        suite("play", 240, "Play:", fixed)
        suite("controls", 1500, "Controls:", fixed)
        suite("layout", 6500, "Layout:", fixed)
        # Live transitions and audio need the mixer's real-time clock.
        suite("transitions", 1800, "Transitions:")
        suite("audio", 480, "Audio:")
        suite("shutdown", 360, "Shutdown:")
        if args.full:
            suite("campaign", 3000, "0 failures. 96 jobs", params=(str(args.seed + 24012), "main", "no-cards", "community"))
            suite("campaign", 3000, "0 failures. 96 jobs", params=(str(args.seed + 13112), "main", "grant"))
            suite("campaign", 3000, "0 failures. 120 jobs", params=(str(args.seed),))
        if args.render:
            destination = args.render.resolve()
            destination.mkdir(exist_ok=True, parents=True)
            for scene, limit, expected in (("play", 460, "Play:"), ("gallery", 1600, "Gallery:")):
                suite(scene, limit, expected, fixed, (str(destination),), graphics=True)
        print("All requested Godot checks passed.")


if __name__ == "__main__":
    main()
