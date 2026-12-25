# San Faro in a browser

## Playing from the ZIP

Keep `play-web.command` beside `Gotta-Prompt-Them-All-web.zip`. With Python 3 installed, run the command below from that directory. On macOS, you can also double-click the executable launcher in the source project.

```sh
python3 play-web.command
```

The launcher unpacks the game to a temporary folder and serves it only on [127.0.0.1:8068](http://127.0.0.1:8068/). It opens your browser. Stop the server with Control-C when you finish. No Godot installation or internet connection is needed to play this way. You can pass the path to a ZIP or an extracted game folder, `--no-open` to print the URL, or `--port 8070` if the default port is busy.

With just the game ZIP, extract it, open a terminal in the folder containing `index.html`, and run the command below. Open [the local game](http://127.0.0.1:8068/) in a current browser with WebAssembly and WebGL 2 enabled. Opening `index.html` using a file URL prevents the game from fetching its data.

```sh
python3 -m http.server 8068 --bind 127.0.0.1
```

- Click the game or press Enter to begin. Sound starts after a user gesture.
- After choosing **New game** or **Continue**, wait for the district name to fade. The browser prepares the 3D lighting on the first visit. In a clean Firefox test on macOS this took about 45 seconds.
- The layout works best in landscape. Use the map and tap a stop to walk there. The controls are listed in the [readme](../README.md#controls).
- If frame rate drops, open **Settings** and turn off **Cinematic lighting**. The web version scales its drawing buffer up to 1600 × 900, uses lighter shadows, and adapts the lighting for WebGL.
- **Save at home or at a mint-striped internet café** before closing the tab. Look for the save message. Quitting, spending and completing jobs never save automatically.
- Return with the same browser profile, scheme, host and port. For example, `localhost` and `127.0.0.1` have separate storage. A new version at the same address can continue the existing save. The game stores one checkpoint and a fallback in IndexedDB. These are independent of the Mac app. Clearing site data, evicting storage or closing private browsing can erase them. If storage is blocked, the game warns that checkpoints last only for this tab.

## Exporting from Godot

Install the [standard editor and matching export templates](https://godotengine.org/download/archive/4.7.2-stable/). To use another editor path, set `GODOT` or pass `--engine`. Run the following commands at the project root.

```sh
python3 tools/package_web.py
python3 play-web.command
```

If you have the original release template ZIP, use `python3 tools/package_web.py --template /path/to/web_nothreads_release.zip`. The build tool checks the engine and pack headers, script files, download sizes and template substitutions before writing `build/web/` and `build/Gotta-Prompt-Them-All-web.zip`. Both contain license notices. The ZIP starts with the contents of the site, with `index.html` at its root.

The **Web** preset also works under **Project → Export**. Create `build/web/` first, use the default output name `index.html` and disable **Export With Debug** for a release. The preset selects the [custom HTML shell](../web/shell.html) and leaves canvas sizing to the page. The scripts, 3D scenes and full campaign are shared with desktop. Renderer overrides live in [project.godot](../project.godot).

## Hosting

Use an HTTPS static site. Publish the contents of `build/web/` together or use the ZIP on a game host that accepts HTML uploads. The paths are relative, so a project subdirectory also works. Leave the `index.*` filenames and audio worklets together. You can host locally over HTTP on the loopback address for development.

| File | HTTP media type |
| --- | --- |
| `.html` | `text/html` |
| `.js` | `text/javascript` |
| `.wasm` | `application/wasm` |
| `.pck` | `application/octet-stream` |

The release is single-threaded and works without cross-origin isolation headers. Enable Brotli or gzip for the large WebAssembly and game data files where supported. Use cache revalidation for these fixed filenames so a release updates the shell, runtime and pack together. If an embedded host restricts storage or fullscreen, opening the game directly may help. See [Godot’s web export guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html).

## Browser regression test

The optional [browser test](../tests/web.cjs) needs Node.js, Playwright, Python 3 and a WebGL 2 capable browser. It starts the actual launcher on a temporary loopback port and runs the exported game in a fresh browser profile. No test commands or sample saves are built into the game.

```sh
npm install --prefix build/browser-tests --no-save playwright
build/browser-tests/node_modules/.bin/playwright install chromium
NODE_PATH="$PWD/build/browser-tests/node_modules" node tests/web.cjs build/Gotta-Prompt-Them-All-web.zip build/web-shots
```

The second argument selects an optional screenshot directory. Use `PLAYWRIGHT_BROWSER=firefox` or `PLAYWRIGHT_BROWSER=webkit` with the corresponding Playwright browser installed. The default is Chromium. You can point `PLAYWRIGHT_EXECUTABLE` at an existing compatible browser binary. The test measures the first 3D load and checks the arrival screen, input, visiting a model in the guide, paying for one turn, leaving a job, saving at the café and reloading the expected balance and location. It also checks fallback messages for unavailable storage and WebGL.

To check later chapters, give the test an optional third argument with the checkpoints from an actual campaign run. The Godot test saves one snapshot at the café before each council encounter and another after the final vote. The browser test restores those saves one at a time, walks to each council, starts the job, plays a turn against each of the six developer leads and checks the completed campaign. Only the disposable test profile is used.

```sh
"$GODOT" --headless --path . --script tests/campaign.gd -- 27829 snapshots "$PWD/build/checkpoints"
NODE_PATH="$PWD/build/browser-tests/node_modules" node tests/web.cjs build/Gotta-Prompt-Them-All-web.zip build/web-shots build/checkpoints
```
