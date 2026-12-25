// Exercise the exported game as a player in a new, isolated browser profile.
// Run with node tests/web.cjs [web zip or directory] [screenshot directory] [campaign snapshots].
const assert = require("node:assert/strict");
const {spawn} = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");
const {createInterface} = require("node:readline");
const playwright = require("playwright");

const engine = process.env.PLAYWRIGHT_BROWSER || "chromium";
const source = process.argv[2] || "build/Gotta-Prompt-Them-All-web.zip";
const shots = process.argv[3];
const checkpoints = process.argv[4];
if (shots) fs.mkdirSync(shots, {recursive: true});
// A new WebGL context can spend tens of seconds preparing its first 3D scene.
const loadTimeout = 90000;

async function run() {
  const server = spawn(process.env.PYTHON || "python3",
    [path.resolve(__dirname, "../play-web.command"), "--no-open", "--port", "0", source],
    {stdio: ["ignore", "pipe", "pipe"]});
  server.stderr.on("data", chunk => {
    const lines = String(chunk).split("\n").filter(line => line && !/HTTP\/1\.1" (200|304) /.test(line));
    if (lines.length) console.error(lines.join("\n"));
  });
  let browser;
  try {
    const address = await new Promise((resolve, reject) => {
      server.on("error", reject);
      server.on("exit", code => reject(new Error("Preview server exited with " + code)));
      createInterface({input: server.stdout}).on("line", line => {
        const url = line.match(/http:\/\/127\.0\.0\.1:\d+\//);
        if (url) resolve(url[0]);
      });
    });
    const args = engine === "chromium" && process.platform === "darwin" ? ["--use-angle=metal"] : [];
    browser = await playwright[engine].launch({args, executablePath: process.env.PLAYWRIGHT_EXECUTABLE});
    console.log(engine, browser.version());
    const failures = [];
    const page = await browser.newPage({viewport: {width: 1280, height: 720}, hasTouch: true});
    page.setDefaultTimeout(25000);
    page.on("pageerror", error => failures.push(error.message));
    let reported = false;
    page.on("console", line => {
      if (line.type() === "error" || /\b(?:SCRIPT ERROR|ERROR|WARNING):/.test(line.text())) {
        failures.push(line.text());
      }
      if (line.type() === "warning") console.log(line.text());
      if (!reported && line.text().startsWith("OpenGL")) {
        console.log(line.text());
        reported = true;
      }
    });
    page.on("request", request => {
      if (/^https?:/.test(request.url()) && !request.url().startsWith(address)) {
        failures.push("External request " + request.url());
      }
    });
    let wasmServed = false;
    let wasmRevalidations = 0;
    page.on("response", response => {
      if (response.status() >= 400) failures.push(response.status() + " " + response.url());
      if (!response.url().endsWith(".wasm")) return;
      const type = response.headers()["content-type"]?.split(";")[0].trim().toLowerCase();
      // A 304 has no body. Only accept it after validating the original download.
      if (response.status() === 200 && type === "application/wasm") wasmServed = true;
      else if (response.status() === 304 && wasmServed) wasmRevalidations++;
      else failures.push("Unexpected WASM response " + response.status() + " with type " + type);
    });

    const key = value => page.keyboard.press(value);
    const text = () => page.locator("#screen").textContent();
    const selected = () => page.locator("#focus").textContent();
    const capture = async name => {
      if (shots) await page.screenshot({path: path.join(shots, name + ".png")});
    };
    const wait = async (mode, words = "", timeout = 25000) => {
      try {
        await page.waitForFunction(([mode, words]) =>
          document.querySelector("canvas")?.dataset.screen === mode &&
          document.querySelector("#screen").textContent.includes(words), [mode, words], {timeout});
      } catch (error) {
        console.error({mode, words, visible: await text(), failures});
        await capture("failure");
        throw error;
      }
    };
    const point = async (x, y, touch = false) => {
      const frame = await page.locator("canvas").boundingBox();
      const coords = [frame.x + frame.width * x / 1600, frame.y + frame.height * y / 900];
      if (touch) await page.touchscreen.tap(...coords);
      else await page.mouse.click(...coords);
    };
    const fit = () => page.waitForFunction(() => {
      const c = document.querySelector("canvas");
      const r = c.getBoundingClientRect();
      return r.width > 0 && r.height > 0 && c.width <= 1600 && c.height <= 900 &&
        Math.abs(r.width / r.height - 16 / 9) < .01 && Math.abs(c.width / c.height - 16 / 9) < .01 &&
        r.left >= -1 && r.top >= -1 && r.right <= innerWidth + 1 && r.bottom <= innerHeight + 1;
    }, undefined, {timeout: 6000}).catch(async error => {
      console.error(await page.evaluate(() => {
        const c = document.querySelector("canvas");
        return {window: [innerWidth, innerHeight], buffer: [c.width, c.height],
                canvas: c.getBoundingClientRect().toJSON()};
      }));
      await capture("fit");
      throw error;
    });

    await page.goto(address);
    await wait("title", "New game", loadTimeout);
    assert.equal(await selected(), "New game");
    assert.equal(await page.evaluate(() => !!document.querySelector("canvas").getContext("webgl2")), true);
    await page.locator("#loading").waitFor({state: "hidden"});
    await fit();
    await capture("title");
    await page.setViewportSize({width: 1920, height: 1200});
    await fit();
    await point(245, 760);
    await wait("settings", "Cinematic lighting");
    if ((await text()).includes("Fullscreen")) {
      await point(680, 572);
      await page.waitForFunction(() => document.fullscreenElement ||
        document.webkitFullscreenElement || !document.querySelector("#fullscreen-note").hidden);
      if (await page.locator("#fullscreen-note").isVisible()) {
        await wait("settings", "Fullscreen\nOFF");
        console.log("Browser refused fullscreen. Checked the warning and windowed mode.");
      } else {
        await wait("settings", "Fullscreen\nON");
        await page.evaluate(() => document.exitFullscreen ? document.exitFullscreen() : document.webkitExitFullscreen());
        await wait("settings", "Fullscreen\nOFF");
        await fit();
        console.log("Entered and exited fullscreen.");
      }
    }
    await point(700, 490);
    await wait("settings", "Cinematic lighting\nOFF");
    await point(700, 490);
    await wait("settings", "Cinematic lighting\nON");
    await key("Escape");
    await wait("title");
    await page.setViewportSize({width: 844, height: 390});
    await fit();
    await page.evaluate(() => {
      const c = document.querySelector("canvas");
      const loader = document.querySelector("#loading");
      const seen = new MutationObserver(() => {
        if (c.dataset.screen === "arrival" && !loader.hidden &&
            c.getAttribute("aria-busy") === "true" && loader.textContent.includes("Juniper Hill")) {
          window.sawArrival = true;
          seen.disconnect();
        }
      });
      seen.observe(c, {attributes: true, attributeFilter: ["data-screen"]});
    });
    const beforeIntro = Date.now();
    await point(265, 616, true);
    await wait("intro", "Begin", loadTimeout);
    console.log("First district ready in", (Date.now() - beforeIntro) / 1000, "seconds.");
    assert.equal(await page.evaluate(() => window.sawArrival), true);
    await page.locator("#loading").waitFor({state: "hidden"});
    await point(937, 739, true);
    await wait("dialogue");
    await key("Escape");
    await wait("walk", "$14.00");
    console.log("Menu, graphics settings, resize and touch passed.");
    await page.setViewportSize({width: 1280, height: 720});
    await fit();
    await capture("hill");
    await key("Tab");
    await wait("guide", "Party");
    await key("Tab");
    await wait("guide", "Inspect");
    await point(1399, 730);
    await wait("guide", "COLLECTION");
    await capture("model");
    await key("Escape");
    await wait("guide", "Inspect");
    await key("Escape");
    await wait("walk");
    await key("r");
    await wait("dialogue", "June");
    await capture("bakery");
    await key("Escape");
    await wait("offer", "Take job");
    await key("Enter");
    await wait("battle", "Choose a model");
    await capture("battle");
    await key("1");
    await wait("battle", "Set effort");
    assert.match(await text(), /Medium/);
    await key("2");
    await wait("battle", "Turn 2 / 7");
    await wait("battle", "Choose a model");
    assert.match(await text(), /\$12\.47/);
    await capture("paid-turn");
    await key("Escape");
    await wait("battle", "Keep working");
    await point(1000, 572);
    await wait("battle", "Job closed");
    await key("Enter");
    await wait("walk", "$12.47");
    await key("m");
    await wait("guide", "Cable car");
    await point(630, 439);
    await wait("site", "Internet café");
    assert.match(await text(), /Last save.*Home.*\$14\.00/);
    await capture("cafe");
    await key("Enter");
    await wait("walk", "Game saved");
    // Wait for the real browser transaction. A memory-only save cannot pass this check.
    await page.waitForFunction(() => new Promise(resolve => {
      const request = indexedDB.open("/userfs");
      request.onsuccess = () => {
        const db = request.result;
        const keys = db.transaction("FILE_DATA").objectStore("FILE_DATA").getAllKeys();
        keys.onsuccess = () => {
          db.close();
          resolve(["marigold.sav", "marigold.sav.bak"].every(file =>
            keys.result.some(key => key.endsWith("/" + file))));
        };
      };
    }));
    await page.reload();
    await wait("title", "Continue", loadTimeout);
    assert.equal(await selected(), "Continue");
    await key("Enter");
    await wait("walk", "Restored at the internet café", loadTimeout);
    await page.locator("#loading.arrival").waitFor({state: "hidden"});
    assert.equal(await page.locator("#game").textContent(), "Juniper Hill");
    assert.match(await text(), /\$12\.47/);
    await capture("restored");
    await key("e");
    await wait("site", "Internet café");
    assert.match(await text(), /Last save.*Juniper Hill café.*\$12\.47/);
    console.log("Party, encounter, $1.53 debit, map, café, backup and reload at $12.47 passed.");
    if (checkpoints) {
      await page.route(address + "fixtures", route => route.fulfill({
        contentType: "text/html", body: '<!doctype html><link rel="icon" href="data:,"><title>Test storage</title>'
      }));
      for (let area = 0; area <= 12; area++) {
        const id = area === 12 ? "ending" : "council-" + String(area).padStart(2, "0");
        await loadCheckpoint(page, address, path.join(checkpoints, id + ".sav"));
        await wait("title", area + " of 12 seals", loadTimeout);
        await key("Enter");
        await wait("walk", "Restored at the internet café", loadTimeout);
        const district = (await text()).split("\n")[0];
        await page.locator("#loading").waitFor({state: "hidden"});
        assert.equal(await page.locator("#game").textContent(), district);
        await capture(id + "-street");
        if (area === 12) {
          await wait("walk", "Explore San Faro");
          console.log("Restored completed campaign in", district);
          break;
        }
        await page.keyboard.down("Shift");
        await key("r");
        await wait("dialogue");
        await page.keyboard.up("Shift");
        await key("Escape");
        await wait("offer", area < 6 ? "Take job" : "Race");
        await key("Enter");
        await wait("battle", "Choose a model");
        assert.equal((await text()).includes("Rival"), area >= 6);
        await capture(id + "-battle");
        if (area >= 6) {
          await key("Enter");
          await wait("battle", "Set effort");
          await key("Enter");
          await wait("battle", "Add a skill");
          await key("Enter");
          await wait("battle", "Turn 2 /");
          await wait("battle", "Choose a model");
          await capture(id + "-race");
        }
        console.log("Passed", id, district, area >= 6 ? "race" : "contract");
      }
    }
    assert.equal(wasmServed, true, "Expected a fresh application/wasm download");
    assert.deepEqual(failures, []);
    console.log("WASM download verified. Cache revalidations:", wasmRevalidations);
    await page.close();
    await fallbacks(browser, address);
    console.log("Web checks passed.");
  } finally {
    if (browser) await browser.close();
    server.kill("SIGINT");
  }
}

async function loadCheckpoint(page, url, file) {
  // The engine has released the virtual filesystem before we put a real
  // native checkpoint into this test profile. The release includes no debug UI.
  await page.goto(url + "fixtures");
  await page.evaluate(bytes => new Promise((resolve, reject) => {
    const request = indexedDB.open("/userfs");
    request.onerror = () => reject(request.error);
    request.onsuccess = () => {
      const db = request.result;
      const tx = db.transaction("FILE_DATA", "readwrite");
      const store = tx.objectStore("FILE_DATA");
      tx.oncomplete = () => { db.close(); resolve() };
      tx.onabort = () => reject(tx.error);
      const keys = store.getAllKeys();
      keys.onsuccess = () => {
        const key = keys.result.find(k => k.endsWith("/marigold.sav"));
        if (!key) return reject(new Error("No browser checkpoint"));
        const save = store.get(key);
        save.onsuccess = () => {
          store.put({...save.result, contents: new Uint8Array(bytes), timestamp: new Date()}, key);
        };
      };
    };
  }), Array.from(fs.readFileSync(file)));
  await page.goto(url);
}

async function fallbacks(browser, url) {
  const blocked = await browser.newPage({reducedMotion: "reduce"});
  await blocked.addInitScript(() => {
    IDBFactory.prototype.open = () => { throw new DOMException("Storage blocked", "SecurityError") };
  });
  await blocked.goto(url);
  await blocked.waitForFunction(() =>
    document.querySelector("#screen")?.textContent.includes("Browser storage blocked"), undefined, {timeout: loadTimeout});
  await blocked.keyboard.press("Enter");
  await blocked.waitForFunction(() =>
    document.querySelector("#screen")?.textContent.includes("Temporary session"), undefined, {timeout: loadTimeout});
  assert.equal(await blocked.locator("#loading").isHidden(), true);
  await blocked.close();

  const unsupported = await browser.newPage();
  await unsupported.addInitScript(() => {
    const context = HTMLCanvasElement.prototype.getContext;
    HTMLCanvasElement.prototype.getContext = function (type, ...args) {
      return type === "webgl2" ? null : context.call(this, type, ...args);
    };
  });
  await unsupported.goto(url);
  await unsupported.locator("#problem").waitFor({state: "visible"});
  assert.match(await unsupported.locator("#problem").textContent(), /WebGL/i);
  await unsupported.close();
  console.log("Blocked storage and missing WebGL warnings passed.");
}

run().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
