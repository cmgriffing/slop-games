"""Refresh just one prepared release from its inventoried source and, for Godot, the matching engine."""
import argparse
import gzip
import hashlib
import io
import json
from pathlib import Path
import tempfile
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from export_godot import GROUP, ONESHOT, PERSISTENT, ROOT, export_game, options
from frames import BINJGB, MOD, cartridge_files, frame, godot_files

RELEASES = ROOT / "releases" / GROUP
ORIGINALS = json.loads((ROOT / "archives/inventory.json").read_text())["versions"]
SOURCES = {v["id"]: v for v in ORIGINALS if v["root"] == f"games/{GROUP}/{v['id']}"}
GODOT = ROOT / SOURCES[PERSISTENT]["root"]
NESTED = "outputs/" + GROUP + "/"
GBC = "Gotta-Prompt-Them-All.gbc"


def sha(data):
    return hashlib.sha256(data).hexdigest()


def describe(path, data):
    return {"path": path, "bytes": len(data), "sha256": sha(data)}


def real(path):
    data = path.read_bytes()
    if data.startswith(b"version https://git-lfs.github.com/spec/v1"):
        raise ValueError(f"{path} is an unresolved Git LFS pointer. Run git lfs pull.")
    return data


def bundle(files):
    """Reproducible ZIP timestamps and UNIX permissions, including executable launchers."""
    buffer = io.BytesIO()
    with ZipFile(buffer, "w", ZIP_DEFLATED) as archive:
        for path, data in sorted(files.items()):
            item = ZipInfo(path)
            item.create_system = 3
            item.external_attr = (0o100755 if path.endswith(".command") else 0o100644) << 16
            archive.writestr(item, data, compress_type=ZIP_DEFLATED, compresslevel=9)
    return buffer.getvalue()


def source_files(source):
    files = {}
    for item in source["files"]:
        path = item["path"]
        if any(folder in path.split("/") for folder in ("save-states", "__pycache__")):
            continue
        if ".gbc.debug/" in path or path.endswith((".zip", ".pyc", ".gbstate.json")):
            continue
        if path.startswith(NESTED + "build/web/") and not path.endswith((".gbc", "js/README.md")):
            continue
        data = real(ROOT / source["root"] / path)
        if path.endswith("playtest-report.json"):
            # Keep the tested cartridge identity and results, not private paths or debug variables.
            report = json.loads(data)
            rom = report["nativeRom"]
            checks = report["playtest"]
            summary = {"game": report["game"], "version": report["version"],
                       "nativeRom": {"sha256": rom["sha256"], "sizeBytes": rom["sizeBytes"]},
                       "playtest": {"completePlaythrough": checks["completePlaythrough"],
                                    "runtime": checks["runtime"], "observedChecks": len(checks["checks"])},
                       "limits": report["limits"], "summary": "Raw debug and session records omitted."}
            data = (json.dumps(summary, indent=2) + "\n").encode()
        files[path] = data
    return files


def notices_for(source, files, player):
    notices = {}
    for path in source["notices"]:
        name = Path(path).name
        if name == "README.md":
            continue
        if name == "LICENSE.txt":
            name = "Lobe-Icons.txt"
        elif name == "LICENSE":
            # An extensionless public file is treated as a page route by Astro.
            name = "LICENSE.txt"
        notices[name] = files[path]
    if player == "binjgb":
        notices["Binjgb.txt"] = b"Copyright (C) 2017 Ben Smith\n" + real(BINJGB / "js/README.md")
    else:
        notices["Godot.txt"] = real(GODOT / "assets/licenses/Godot.txt")
    return {"Licenses/" + name: data for name, data in notices.items()}


def prepare(source, web):
    version = source["id"]
    player = "godot" if web else "binjgb"
    files = source_files(source)
    notices = notices_for(source, files, player)
    native = None
    if web:
        payload = godot_files(web)
        if sha(payload["index.wasm"]) != "fc74679e3b97f76878947fcd4fbe1268cbfa6188182a2e33bbc3f5dc9bfa57d0":
            raise ValueError("Expected the single-threaded Godot 4.7.2 release runtime")
        marker = b"data/models.json" if version == ONESHOT else b"game/main"
        if not payload["index.pck"].startswith(b"GDPC") or marker not in payload["index.pck"]:
            raise ValueError(f"Wrong or incomplete index.pck for {version}")
        runtime = "Godot 4.7.2 · Compatibility · single-threaded"
        changes = ["Versioned user directory and IndexedDB", "Viewport and transfer adapter", "Shared gzip runtime"]
        if version == ONESHOT:
            changes += ["Web preset, ETC2/ASTC import and 16:10 canvas shell in staging"]
    else:
        native = files["outputs/" + GBC] if version == "modretro" else files["build/GottaPrompt.gbc"]
        rom = native
        if version == "modretro":
            report = json.loads(real(MOD / "playtest-report.json"))
            if sha(native) != report["nativeRom"]["sha256"] or sha(native) != report["playtest"]["romSha256"]:
                raise ValueError("Native ROM disagrees with the ModRetro playtest report")
            rom = real(BINJGB / "rom/gotta-prompt-them-all.gbc")
        payload = cartridge_files(rom)
        runtime = "GB Studio 4.3.2 · Binjgb from " + SOURCES["modretro"]["revision"]
        changes = ["Versioned battery RAM with temporary storage fallback", "Viewport and transfer adapter",
                   "GB Studio debugger excluded"]
    prefix = version + "/"
    staged = {}

    def stage(path, data):
        staged[path] = data
        return describe(path, data)

    assets, standalone = [], []
    for name, data in payload.items():
        standalone.append({"name": name, **describe(name, data)})
        public = data
        compressed = name in ("index.pck", "index.wasm")
        if compressed:
            public = gzip.compress(data, compresslevel=9, mtime=0)
        shared = name not in ("index.pck", "game.gbc")
        folder = "shared/" + sha(public)[:16] + "/" if shared else prefix
        path = folder + name + (".gz.bin" if compressed else "")
        asset = {"name": name, **stage(path, public)}
        if compressed:
            asset["decoded"] = describe(name, data)
        assets.append(asset)

    entry = stage(prefix + "index.html", frame(version, player, [
        {**asset, "path": "../" + asset["path"]} for asset in assets], web))
    credits = (f"Gotta Prompt Them All / {version}\n{source['repository']} @ {source['revision']}\n"
               f"Runtime: {runtime}\nSee README.md and Licenses/ for credits and notices.\n"
               + "\n".join(changes) + "\n").encode()
    manual = NESTED if version == "modretro" else ""
    docs = {name: files[manual + name] for name in ["README.md", "LICENSE"]}
    if version == "modretro":
        for name in ("README.txt", "playtest-report.json"):
            docs[name] = files[manual + name]
    if player == "godot":
        docs.update({name: data for name, data in files.items()
                     if name.startswith("docs/") or name in ("assets/ART.md", "NOTICE.txt", "assets/art/homeward.png")})
    serving = f"""Gotta Prompt Them All / {version}
Extract the entire archive. From the directory containing index.html run

    python3 -m http.server 8068 --bind 127.0.0.1

Open http://127.0.0.1:8068/ in a current browser. Keep that terminal open.
Use the same address and browser profile next time to keep your save.
A browser with WebAssembly is required. The Godot games also need WebGL 2.
See the included manual for controls. Development links refer to the source ZIP.
"""
    independent = {**payload, **docs, **notices, "CREDITS.txt": credits, "PLAY.txt": serving.encode(),
                   "index.html": frame(version, player, standalone, web, standalone=True)}
    downloads = []
    for kind, data in (("source", bundle({**files, **notices, "CREDITS.txt": credits})),
                       ("web", bundle(independent)), ("rom", native)):
        if data:
            filename = version + ("-cartridge.gbc" if kind == "rom" else "-" + kind + ".zip")
            downloads.append({"kind": kind, **stage(prefix + filename, data)})
    manifest = {"group": GROUP, "id": version, "revision": source["revision"], "player": player,
                "runtime": runtime, "compatibility": changes, "entry": entry, "assets": assets,
                "notices": [stage(prefix + path, data) for path, data in {**notices, "CREDITS.txt": credits}.items()],
                "downloads": downloads}
    stage(prefix + "release.json", (json.dumps(manifest, indent=2, ensure_ascii=False) + "\n").encode())
    for path, data in staged.items():
        dest = RELEASES / path
        dest.parent.mkdir(parents=True, exist_ok=True)
        if dest.exists() and real(dest) == data:
            continue
        dest.write_bytes(data)
    print(version, "launch:", entry["bytes"] + sum(a["bytes"] for a in assets),
          "downloads:", {d["kind"]: d["bytes"] for d in downloads})


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("version", choices=SOURCES)
    options(cli)
    cli.add_argument("--web", type=Path, help="Use an existing staged Godot export from scripts/export_godot.py")
    args = cli.parse_args()
    with tempfile.TemporaryDirectory(prefix="slop-release-") as folder:
        web = None
        if args.version in (ONESHOT, PERSISTENT):
            web = args.web or export_game(args.version, args, Path(folder))
        prepare(SOURCES[args.version], web)


if __name__ == "__main__":
    main()
