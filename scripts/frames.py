"""Assemble game-local HTML shells. Fail on drift in the pinned engine templates."""
import json
from pathlib import Path
import re

from export_godot import GROUP, PERSISTENT, ROOT

PLAYER = ROOT / "scripts/player"
MOD = ROOT / "games" / GROUP / "modretro/outputs" / GROUP
BINJGB = MOD / "build/web"
TITLE = "Gotta Prompt Them All"


def replace(text, old, new):
    if text.count(old) != 1:
        raise ValueError("Unexpected player template near " + old)
    return text.replace(old, new)


def godot_files(web):
    js = (web / "index.js").read_text()
    # Web builds mount /userfs regardless of project name. Separate the backing
    # databases so an IDBFS sync cannot delete or overwrite the other game's files.
    js = replace(js, "IDBFS.indexedDB().open(name,", "IDBFS.indexedDB().open(GameFrame.key,")
    js = replace(js, "GodotFS._mount_points=[];GodotFS._idbfs=false;GodotRuntime.print(",
                 "GodotFS._mount_points=[];GodotFS._idbfs=false;GameFrame.temporary();GodotRuntime.print(")
    js = replace(js, "return fetch(file).then(function (response)",
                 "return GameFrame.response(file).then(function (response)")
    for suffix in ("audio.worklet.js", "audio.position.worklet.js"):
        js = replace(js, "return " + chr(96) + "$" + "{loadPath}." + suffix + chr(96) + ";",
                     'return GameFrame.url("index.' + suffix + '");')
    files = {name: (web / name).read_bytes() for name in
             ("index.wasm", "index.pck", "index.audio.worklet.js", "index.audio.position.worklet.js")}
    files["index.js"] = js.encode()
    return files


def cartridge_files(rom):
    script = (BINJGB / "js/script.js").read_text()
    config = json.loads((BINJGB / "gbstudio.json").read_text())
    config["rom"] = "game.gbc"
    script = replace(script, '''fetch("gbstudio.json")
  .then((response) => response.json())
  .catch(() => DEFAULT_WEB_CONFIG)''', "Promise.resolve(" + json.dumps(config) + ")")
    script = replace(script, "Binjgb();", 'Binjgb({ wasmBinary: GameFrame.get("binjgb.wasm") });')
    script = replace(script, 'localStorage.setItem("extram", JSON.stringify(Array.from(extram)))',
                     "GameFrame.saveCartridge(JSON.stringify(Array.from(extram)))")
    script = replace(script, 'JSON.parse(localStorage.getItem("extram"))', 'GameFrame.loadCartridge()')
    script = replace(script, "await fetch(webConfig.rom)", "await GameFrame.response(webConfig.rom)")
    script = replace(script, "  emulator.setBuiltinPalette(vm.palIdx);\n})();",
                     """  emulator.setBuiltinPalette(vm.palIdx);
  addEventListener("pagehide", () => { if (vm.extRamUpdated) vm.updateExtRam(); });
  requestAnimationFrame(GameFrame.ready);
})();""")
    return {"game.gbc": rom, "cartridge.js": script.encode(),
            "binjgb.js": (BINJGB / "js/binjgb.js").read_bytes(),
            "binjgb.wasm": (BINJGB / "js/binjgb.wasm").read_bytes()}


def persistent_shell(shell):
    # Keep the original loading art, district transitions, screen reader mirror,
    # storage feedback and input mapping. Use real transfer progress instead of
    # counting inflated bytes again as the engine consumes in-memory responses.
    start = shell.index('  <script src="index.js">')
    html = re.sub(r'<link[^>]+href="index\.[^>]+>', '', shell[:start])
    html = replace(html, '</head>', '<link rel="icon" href="data:,"></head>')
    code = shell[start:].split("<script>", 1)[1].split("</script>", 1)[0]
    code = replace(code, "  (() => {", "async function startGodot() {")
    code = replace(code, "function fail(description) {", "function fail(description) {\n      GameFrame.fail(description);")
    code = replace(code, "show(mode, text, selected) {",
                   "show(mode, text, selected) {\n        if (!canvas.dataset.ready) GameFrame.ready();")
    code = replace(code, "onProgress: progress,", "")
    code = replace(code, "    start().catch(error => {", "    await start().catch(error => {")
    code = replace(code, "  })();", "  }")
    code = replace(code, "download.hidden = false;", """download.hidden = false;
      panel.hidden = true;
      bar.removeAttribute("value");
      message.textContent = "Opening the Marigold line…";""")
    return html, code


def frame(version, player, assets, web=None, *, standalone=False):
    setup = {"player": player, "key": "slop-games/" + GROUP + "/" + version, "assets": assets}
    if standalone:
        setup["standalone"] = True
    html = ('<!doctype html><html lang="en"><head><meta charset="utf-8">'
            '<meta name="viewport" content="width=device-width,initial-scale=1">'
            '<link rel="icon" href="data:,"><title>' + TITLE + '</title></head><body>')
    engine = ""
    if player == "binjgb":
        html += '<style>' + (BINJGB / 'css/style.css').read_text() + '</style>'
        controls = (BINJGB / 'index.html').read_text().split('<body>')[1].split('<script')[0].strip()
        html += controls.replace('<canvas ', '<canvas tabindex="0" aria-label="Game Boy Color" ')
        ratio = "10 / 9"
    elif version == PERSISTENT:
        html, engine = persistent_shell((web / "index.html").read_text())
        ratio = "16 / 9"
    else:
        shell = (web / "index.html").read_text()
        setup["config"] = json.loads(re.search(r"const GODOT_CONFIG = (\{.*\});", shell)[1])
        html += '<canvas tabindex="0" id="one-shot" aria-label="Mission District"></canvas>'
        engine = (PLAYER / "oneshot.js").read_text()
        ratio = "16 / 10"
    # The embedded data is generated from release paths and verified byte counts.
    html += '<style>:root{--ratio:(' + ratio + ')}\n' + (PLAYER / "frame.css").read_text() + '</style>'
    html += '''
<section id="startup"><span role="status">Starting game…</span>
<progress max="1" aria-label="Game download"></progress><button hidden>Try again</button></section>
<p hidden role="status" id="storage">Storage unavailable. Saves last only for this session.</p>
<script id="release" type="application/json">''' + json.dumps(setup, separators=(",", ":")) + '</script>\n'
    html += '<script type="module">\n' + (ROOT / "src/lib/transfer.mjs").read_text()
    html += '\n' + (PLAYER / "boot.js").read_text() + '\n' + engine + '\n</script></body></html>\n'
    return html.encode()
