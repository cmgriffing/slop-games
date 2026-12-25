# Slop Games

Slop Games is a library of games made with AI. Each title gets one cover, whether it stands alone or has several playable versions. Astro builds the static site and the games run in your browser. There are no model calls or accounts.

## Play locally

Use Node.js 24.16 or later and pnpm 12.30.1. Run the following from a checkout of this repository. If Git LFS lists any files, fetch the objects with `git lfs pull` first.

```sh
pnpm install
pnpm dev
```

Open the library at the address printed by Astro, normally [localhost:4321](http://localhost:4321/). A standalone cover opens the player. When a game has several versions, the cover opens its comparison page. “Surprise me” gives every game equal odds, then picks one of its versions at random. The player waits for you to press **Play game** before fetching the runtime or game data.

### Gotta Prompt Them All

The [comparison page](http://localhost:4321/games/gotta-prompt-them-all/) links to all four takes on this RPG. Each player address ends with the version ID in the table.

| Version ID | Original project and manual | First stop | Picture |
| --- | --- | --- | --- |
| `gb-studio` | [GB Studio](games/gotta-prompt-them-all/gb-studio/README.md) | Luz by the taco shop | 160 × 144 |
| `modretro` | [ModRetro](games/gotta-prompt-them-all/modretro/outputs/gotta-prompt-them-all/README.md) and [cartridge manual](games/gotta-prompt-them-all/modretro/outputs/gotta-prompt-them-all/README.txt) | Byte in the Modeldex | 160 × 144 |
| `godot-astra-6-2-oneshot` | [Astra 6.2 one-shot](games/gotta-prompt-them-all/godot-astra-6-2-oneshot/README.md) | Alba Reyes in the Mission District | 1440 × 900 |
| `godot-astra-6-3-persistent` | [Astra 6.3 persistent](games/gotta-prompt-them-all/godot-astra-6-3-persistent/README.md) | June in Juniper Hill | 1600 × 900 |

### Player controls and saves

- **Play game** fetches that version. The estimate counts the distinct shipped launch files, including the compressed Godot runtime. A warm browser cache can reduce the transfer. Use a current browser with WebAssembly. Godot also needs WebGL 2 and gzip decompression.
- **F2** switches between play and the manual. **Shift + Escape** leaves a focused game. The three dots on the player expose manual and fullscreen controls. The game stays mounted while you read.
- Use each game's own save action. Keep the same browser profile, scheme, host and port to continue. Each version has its own `slop-games/<game>/<version>` storage key. Cartridges store battery RAM in local storage. Godot mounts a separate IndexedDB database per version. Blocked storage makes the session temporary.
- To run a downloaded web ZIP, extract it and follow `PLAY.txt`. Serve the extracted directory over HTTP. A new origin has independent saves.

## Edit a page

The [catalog](games/gotta-prompt-them-all/catalog.json) lives in the game directory. Use `title`, `artwork` and a short `summary` of what the player does for the library cover. The longer `description` introduces the comparison page.

The [game journal](games/gotta-prompt-them-all/README.md) at `games/<game>/README.md` is optional. Add the owner's words under `## Original prompt` or `## Experiment notes` when available. Empty headings and comments stay hidden. With one version, notes and recorded facts appear below the player, before the manual. With several versions, the journal comes before the choices and each version lists its own facts.

Use ordinary relative Markdown paths and heading fragments in the journal. For example, `[Manual](gb-studio/README.md#route)` opens that version’s manual. The site prefixes journal heading IDs and adjusts links to them so the manual can use the same headings. Supporting pages stay at `/games/<game>/guide/<doc>/` for the journal and `/games/<game>/<version>/guide/<doc>/` for the manual.

Each version page renders the README beside the game project, plus the ModRetro text manual where applicable. Relative screenshots and linked documents are resolved from the Markdown file. Source links label their path in the downloadable ZIP. Local launcher commands belong to the original desktop project. Editing a manual updates the site on rebuild. Refresh the corresponding release separately to include the edit in downloads.

The [shared schema](src/lib/catalog.mjs) checks the catalog during build. Metadata paths for `project`, `readme` and `manual` start at the version directory. Artwork and preview paths start at the group directory. Manifest paths start at the repository root.

| Optional field under `experiment` | Value |
| --- | --- |
| `model`, `reasoningEffort`, `executionMode`, `assessment` | Text |
| `durationSeconds` | Nonnegative number in seconds |
| `tokens` | Nonnegative whole number |
| `cost` | Object containing numeric `amount` and a three-letter uppercase `currency` code |
| `skills`, `tools` | Lists of names |
| `created` | Calendar date in `YYYY-MM-DD` form |

Omit unknown fields or leave them null or blank. Empty lists are hidden. Zero tokens, zero cost and zero seconds are displayed. Keep IDs stable across releases so URLs and browser saves continue to work.

## Share previews

Every library, comparison, player and linked guide page gets a canonical URL, matching HTML, Open Graph and X metadata, and its own 1200 × 630 PNG. The manual and downloads share the player page’s preview. Embedded game frames keep their original release files.

**Before publishing**, set `SITE_URL` in the build environment to your permanent HTTPS origin. It takes precedence over the deployment’s `CF_PAGES_URL`, including on preview builds. Use just the origin, without credentials, a subdirectory, a query or a fragment. Cloudflare Pages builds need one of these public origins. An unconfigured local build uses `http://localhost:4321` and prints a warning. Use the same environment when rerunning `pnpm verify:dist`.

```sh
SITE_URL=https://games.example pnpm build
pnpm review:previews
```

Replace the example domain with yours. The review command writes a thumbnail sheet to `.work/preview-sheet.png` and prints the title, alt text and full-size path for each card. The original PNGs for review are in `.work/site-public/og/`. Only `dist/` is for publication. Its `og/` filenames change with the rendered bytes. The route index in `.work/previews.json` stays private.

### Add or customize a card

Link a Markdown or text document from a journal, a manual or another linked guide. Its preview uses the subject, opening prose and parent context, with a local illustration or a detail from the parent’s artwork. Removing the last link retires the guide and its image on rebuild. `pnpm dev` refreshes the previews when the catalog, documents, overrides or artwork change.

For editorial changes, add a key for the trailing-slash page path to [src/previews.json](src/previews.json). These entries are optional. For example, a new guide could use the following entry.

```json
{
  "/games/gotta-prompt-them-all/guide/street-map/": {
    "heading": "Street map",
    "label": "Field notes",
    "description": "Find the taco shop and the first client in the GB Studio edition of Gotta Prompt Them All.",
    "image": "art/mission.png",
    "alt": "A pixel-art street with the HOME and TACOS storefronts."
  }
}
```

Use `description` alone to change the shared text. `heading` sets the large card text and the guide subject. `label` sets the short caption. An `image` path starts in the owning game directory, or use `site:` for a file under `src/assets/`. A `crop` selects `[left, top, width, height]` in original pixels before fitting the frame. Supply descriptive `alt` text with any new image or crop. See the current guides for examples of the optional `style` field.

The renderer uses Sharp, the local controller, original captures, and the three TrueType fonts in the persistent edition. Normal builds need no running game or browser. To select another capture, use `pnpm test:browser sessions` after a local build. Inspect the canvas screenshots in `.work/browser/`, choose a clear moment without player controls or private data, and copy the image into `games/<game>/art/`. Set the catalog’s `preview` for a new gameplay capture, or use an override for a share-only illustration. Leave the historical projects intact.

## Refresh a Gotta Prompt Them All release

The site uses prepared files under `releases/<game>/`. Neither site development nor a production build invokes a game engine. The bundled Python exporter selects sources only from `games/gotta-prompt-them-all/`. Rebuild only the version being changed, from the repository root, with Python 3.10+.

```sh
pnpm release gb-studio
pnpm release modretro
```

These commands repackage the original cartridges with the local Binjgb player. They do not recompile the projects. GB Studio uses `build/GottaPrompt.gbc`. ModRetro plays its original web ROM and offers the separately tested `outputs/Gotta-Prompt-Them-All.gbc` for download. The two ModRetro ROMs differ by six bytes. The native playtest report identifies the latter. Keep its raw debug data in the snapshot. The public ZIP includes a summary.

For Godot, install **4.7.2 stable** and its matching single-threaded Web export template. Set `GODOT` to the engine executable if it is unavailable on PATH. Set `GODOT_WEB_TEMPLATE` to the official `web_nothreads_release.zip` if using a standalone template. The same options are available as `--engine` and `--template`.

```sh
pnpm release godot-astra-6-2-oneshot
pnpm release godot-astra-6-3-persistent
```

[Export staging](scripts/export_godot.py) copies the project to a temporary directory before making browser adaptations. The one-shot uses [its Web preset](scripts/oneshot.cfg), mobile texture import and a 16:10 shell. Persistent runs its own `tools/package_web.py` and keeps its loading artwork, accessibility mirror, controls and transitions. The [frame adapter](scripts/frames.py) directs engine requests to the measured payloads and namespaces storage. Original projects stay intact.

To iterate on the player without rerunning the engine, keep an intermediate export in the ignored `.work/` directory.

```sh
id=godot-astra-6-2-oneshot
python3 scripts/export_godot.py "$id"
pnpm release "$id" --web ".work/exports/$id/web"
```

Each `release.json` records its pinned source revision, compatibility changes, runtime, entry page, notices, assets, optional decoded digests and downloads. Byte-identical runtimes live in `shared/`. Only verified existing desktop releases should be added. No desktop binaries were found for these snapshots. Commit a refreshed manifest, affected files and new shared assets together. Retain any shared asset still referenced by another version. For rollback, restore the matching catalog and releases together.

## Add an unrelated game

1. Choose permanent lowercase IDs with hyphens. Create `games/<game>/<version>/` with the project, source, art, tools, tests, license and a required `README.md` beside the project file. A version ID must be unique within its game. An unrelated game can reuse it.
2. Pin the full revision and record the source tree in [the inventory](archives/inventory.json). The `inventory` function in [scripts/snapshots.mjs](scripts/snapshots.mjs) reads the revision's paths, modes and SHA-256 digests. For a retiring repository, create a full `git bundle create <absolute-bundle-path> --all` from that repository and record its object format, refs and bundle digest. Test restoration.
3. Create `games/<game>/catalog.json` following the [current example](games/gotta-prompt-them-all/catalog.json). Match the game ID to its directory and start `versions` with one entry. Give it a display name, platform, summary, local artwork, gameplay preview, project and README paths, player type, native width and height, and a manifest at `releases/<game>/<version>/release.json`. You can omit the game journal and `experiment` object entirely.
4. Prepare a matching standalone player and editable source ZIP with notices. The bundled Python exporter is specific to these four snapshots. Extend it or supply a game-specific exporter following [the release schema](src/lib/release.mjs). A new engine needs an adapter for loading, focus, save isolation and the [player messages](src/scripts/player.ts). Never add private saves, build caches or restoration bundles to a release.
5. Add a smoke test for the first playable interaction and a save/continue check. Run the checks below. Astro discovers the catalog automatically. The cover links straight to `/games/<game>/<version>/`. A ROM, web ZIP, desktop build and source archive for the same game build are downloads on that page.

## Add another version of a game

Add a new sibling directory, inventory entry and prepared release using the same steps. Append the new version to the existing catalog’s `versions` array. Give the choices distinct names and summaries. Keep the original IDs, directories, manifests and files in place. The next build adds a comparison at `/games/<game>/`, moves the journal there and updates the cover and guide links. There is no standalone flag or redirect to maintain.

Keep linking directly to `/games/<game>/<version>/` to bookmark a specific build. Its `#manual` and `#downloads` links keep working. Every release must use its own `slop-games/<game>/<version>` save key, including in its embedded player. Keep the hosting origin stable so browsers can still access earlier saves.

## Verify and build

```sh
pnpm check
pnpm test
pnpm verify:imports
pnpm verify:archives
pnpm verify:lfs
pnpm build
pnpm test:browser
```

- The import check compares all 584 original paths, executable bits and digests. It reports intentional source or README edits too. The archive check independently restores three histories and verifies all refs and pinned trees. See [recovery instructions](archives/README.md) before considering retirement.
- The tests require Git with SHA-256 support and Git LFS. **Before staging**, inspect actual file sizes, including archives. For each file over **50,000,000 bytes**, run `git lfs track --filename "<relative-path>"` and stage `.gitattributes` with the asset. Check `git lfs ls-files` and run `pnpm verify:lfs` on the staged index. The initial release has no assets over this threshold.
- The browser suite uses Python 3, Playwright and an isolated Chrome or Chromium profile. It detects Chrome on macOS. Otherwise set `PLAYWRIGHT_EXECUTABLE` or run `pnpm exec playwright install chromium`. Run after `pnpm build`. It serves the site on loopback, checks downloads and standalone ZIPs, plays and saves all four original versions, then rebuilds and verifies the saves on the same origin. Captures go in `.work/browser/`. Run `pnpm test:browser pages downloads` for a shorter check.
- Run `pnpm test:browser collection` to check a standalone game becoming a comparison. This part of the full suite builds an isolated temporary catalog alongside the four real versions. It reuses a cartridge to test actual saves. The fixture and its builds stay out of the published site.
- `pnpm build` creates static `dist/` and runs `pnpm verify:dist`. This checks page links and anchors, metadata, preview ownership, dimensions and distinct pixels, the public allowlist, file lengths, SHA-256 digests, unresolved LFS pointers and the **26,214,400-byte** Pages limit per file. Godot runtime and game data are precompressed and decoded in the browser. Oversized archives are split into ordered parts, reassembled and verified on localhost or HTTPS, then saved under the original filename. Extracted web ZIPs use whole files.
- Run `pnpm preview` to inspect the result. Only `dist/` is intended for static hosting. Publishing and retiring the original repositories are separate owner decisions.
