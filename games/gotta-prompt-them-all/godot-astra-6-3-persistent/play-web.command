#!/usr/bin/env python3
"""Serve the game on this computer. Put this file next to the web ZIP to play."""
import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import tempfile
import webbrowser
import zipfile

ROOT = Path(__file__).resolve().parent
NAME = "Gotta-Prompt-Them-All-web"


class GameHandler(SimpleHTTPRequestHandler):
    extensions_map = {**SimpleHTTPRequestHandler.extensions_map,
                      ".wasm": "application/wasm", ".js": "text/javascript",
                      ".pck": "application/octet-stream"}

    def list_directory(self, path):
        self.send_error(404)

    def end_headers(self):
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()


def find_game(source, stage):
    if source is None:
        source = next((item for item in (ROOT / "build" / "web", ROOT / NAME, ROOT,
                                         ROOT / (NAME + ".zip"), ROOT / "build" / (NAME + ".zip"))
                       if (item / "index.html").is_file() or item.is_file()), None)
    if source and source.is_file() and zipfile.is_zipfile(source):
        with zipfile.ZipFile(source) as archive:
            files = [name for name in archive.namelist() if name.startswith(("index.", "Licenses/"))]
            archive.extractall(stage, files)
        source = stage
    if not source or not all((source / name).is_file() for name in
                             ("index.html", "index.js", "index.wasm", "index.pck")):
        raise SystemExit(f"Place this launcher next to {NAME}.zip or build the game with python3 tools/package_web.py.")
    return source.resolve()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", nargs="?", type=Path, help="Game ZIP or folder containing index.html")
    parser.add_argument("--port", type=int, default=8068, help="Keep the same port between visits to see your save")
    parser.add_argument("--no-open", action="store_true", help="Print the URL without opening the browser")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="san-faro-") as tmp:
        site = find_game(args.source, Path(tmp))
        handler = partial(GameHandler, directory=str(site))
        with ThreadingHTTPServer(("127.0.0.1", args.port), handler) as server:
            url = f"http://127.0.0.1:{server.server_port}/"
            print(f"Gotta Prompt Them All  ·  {url}\nPress Control-C to stop the local server.", flush=True)
            if not args.no_open:
                webbrowser.open(url)
            try:
                server.serve_forever()
            except KeyboardInterrupt:
                pass


if __name__ == "__main__":
    main()
