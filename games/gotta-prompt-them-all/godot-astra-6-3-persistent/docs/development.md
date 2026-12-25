# Project notes

## Running from source

The project targets the standard edition of Godot 4.7.2. It uses Forward+ on desktop and Compatibility for the web. It has no plugins or separate backend. The checked-in source assets include import settings and stable UIDs. Godot generates its own `.godot/` cache.

```sh
./play.command
```

To use a particular engine, set `GODOT` to its executable. For example, on macOS you can run the following from the project root.

```sh
export GODOT=/Applications/Godot.app/Contents/MacOS/Godot
"$GODOT" --headless --path . --import
"$GODOT" --path .
```

Godot stores one campaign at `user://marigold.sav`, with a previous generation at `user://marigold.sav.bak`. Settings use `user://preferences.cfg`. These paths are shared between editor and native builds with this project name. Use **Project → Open User Data Folder** to locate them in the editor. The tests create temporary slots outside the campaign folder. A browser has a separate virtual filesystem backed by IndexedDB.

## Code map

| Area | Entry point | Responsibility |
| --- | --- | --- |
| Scene director | [main.tscn](../game/main.tscn), [main.gd](../game/main.gd) | Mode transitions, input, recovery, travel and dialogue continuations |
| Simulation | [core](../game/core) | Career, job graph, prices, turn resolution, saves, junction logic and audio |
| Content | [data](../game/data) | Model snapshot, Pip’s notes and twelve chapter scripts |
| World | [city.gd](../game/world/city.gd), [plan.gd](../game/world/plan.gd), [streets.gd](../game/world/streets.gd) | Navigation, points of interest, scenery, traffic and camera |
| Encounters | [arena.gd](../game/world/arena.gd), [duel.gd](../game/ui/duel.gd) | Battle staging and effects, quote selection, turn animation and receipts |
| Other 3D spaces | [workspace.gd](../game/world/workspace.gd), [finale.gd](../game/world/finale.gd) | Save interiors and the final ceremony |
| Assets | [sculpt.gd](../game/world/sculpt.gd), [actors](../game/actors), [shaders](../game/shaders) | Procedural 3D meshes, joint animation, water, grass, sky and drifting foliage |
| Interface | [ui](../game/ui) | Screen-space drawing, text fitting, control navigation, guide, puzzles and isolated collectible previews |
| Browser | [shell.html](../web/shell.html), [browser.gd](../game/core/browser.gd) | Launch progress, canvas sizing, text for assistive technology, storage availability and fullscreen support |

Most nodes are constructed at runtime. Run the project and use Godot’s **Remote** scene tree to inspect them. The root scene stays small. The scene director keeps the street while visiting a room or playing an encounter. The six party slots, collection, wallet, progression and counters belong to a single career. A battle updates that wallet when an action is committed. Inspecting a price is side-effect free.

## Writing a job

Each [chapter](../game/data/chapters) contains a first-visit conversation, the council decision, two possible responses, a transition to the next chapter, three postcard notes and ten job arrays. A job provides a name, role, title, opening dialogue, success dialogue and a pipe-separated list of tasks. A pipe in dialogue starts a new page. A task cue starts with a kind and a scope from 1 to 10, followed by the title.

```gdscript
["June", "Baker", "The order book",
 "Can you fix the counter?|It says we have 112 orders.",
 "Twelve! Beautiful.",
 "c1 Build a small bakery dashboard|k1 Reconcile the morning bread count"]
```

| Task cues | Requirement |
| --- | --- |
| c, k, d | Coding, knowledge, design |
| p, i, x | Read, generate, edit images |
| a, s, r | Read, generate, edit audio |
| v, f, e | Read, generate, edit video |
| m, h | Image to video, image to audio |

Job slots 0–6 form the district’s prerequisite graph. Slot 7 is the council trial. Slots 8 and 9 form a side story. The chapter index and slot form persistent IDs. Preserve those IDs when editing a published chapter. Update [campaign.gd](../game/core/campaign.gd) and [plan.gd](../game/world/plan.gd) together if moving or adding encounters. The gate uses the full list of tasks, including late media requests.

## Model data and scoring

`tools/roster.json` stores an internal ID, OpenRouter slug, display name, required seals, license fee in dollars, cents per 1,000 tokens, speed, and eight game ratings. The order is coding, knowledge, tool calling, design, image, audio, video, consistency. The generator gets input/output modalities and supported effort levels from the selected [OpenRouter models directory](https://openrouter.ai/api/v1/models) records. Only the four playable modalities are shown. The checked-in catalog is sufficient to play.

Refresh intentionally, using either a local API response or a network request.

```sh
python3 tools/sync_models.py /path/to/models.json
# Or fetch the current directory
python3 tools/sync_models.py
git diff -- game/data/models.gd
```

Review changes against the [field notes](../game/data/field_notes.gd), starting roster, available opponents, skill economy and media gates. A removed model, unknown reasoning level or mismatched media rating needs manual review. The generator validates the roster before writing output.

The [gameplay guide](gameplay.md) explains the balance knobs. To regenerate the original music, install NumPy and FFmpeg with the libvorbis encoder, then run `python3 tools/score.py`. You can also name specific pieces, for example `python3 tools/score.py park race`. Runtime playback uses the included Oggs. Short UI and encounter sounds are synthesized in [audio.gd](../game/core/audio.gd).

## Testing

Python 3 and Godot are sufficient for the test runner. The rendering pass needs a display and a Forward+ compatible GPU. Use a directory outside the project for render captures or put a `.gdignore` file in it before the next editor import.

```sh
python3 tools/check_game.py
python3 tools/check_game.py --full --render /tmp/marigold-shots
```

The runner imports resources, fails on script errors and warnings, and requires the expected completion message from each suite. The first command covers the data, money, save integrity, route geometry, actual starting scene, input actions, text layout, live scene transitions, audio and shutdown. A real-time test interrupts a paid turn with a close prompt, resumes it and checks that Kit only pays once. The optional passes add the following checks.

- `--full` plays three seeded careers through the final vote. One skips both optional jobs and postcards. One takes every grant. The third plays all 120 jobs and splits the council votes. Each starts at $14, re-equips models and saves at cafés.
- `--render DIR` captures a playable opening and selected later scenes using scripted fixtures. The gallery uses staged rosters, balances, voting history and time for visual checks. Those screenshots are independent of the pacing measurements.
- `--seed N` changes the base seed for the full campaign tests. To run just the battle balance probe, use the two commands below. This probe sets a large cash reserve and sample parties so that a failed deadline can be studied in isolation.

```sh
"$GODOT" --headless --path . --script tests/balance.gd -- 100
"$GODOT" --headless --path . --script tests/balance.gd -- 100 skilled
```

The frame-time probe samples four outdoor scenes, a rival encounter and reduced lighting. Run it with a display. It skips shader warm-up and reports median and 95th percentile frame times, draw calls, primitive counts and video memory. Window size, hardware and background activity affect these numbers.

```sh
"$GODOT" --path . --disable-vsync --audio-driver Dummy --script tests/performance.gd
```

The reproducible gameplay reel follows a seeded opening, then jumps between hand-picked districts with a demonstration party. Record to a writable location with sufficient disk space.

```sh
"$GODOT" --path . --disable-vsync --fixed-fps 30 --write-movie /tmp/marigold.avi --script tests/showcase.gd
ffmpeg -i /tmp/marigold.avi -c:v libx264 -pix_fmt yuv420p -crf 17 -c:a aac -b:a 192k -movflags +faststart /tmp/marigold.mp4
```

## Distribution

```sh
python3 tools/package_source.py
python3 tools/package_macos.py
python3 tools/package_web.py
```

All three default to `build/` and accept `--output DIR`. The first command writes a source archive without imported caches or exports. Both release builds stage just the game files and a single export preset in a temporary project. They accept installed Godot export templates or an explicit template matching the editor version.

The Mac packager runs on macOS and accepts `--template /path/to/macos.zip`. It exports a universal release, checks its ad hoc signature with `codesign`, runs the standalone app headlessly and exercises the packaged resources with Godot using `--main-pack`. It adds a quick start guide and licenses alongside the app. No Apple signing identity, notarization or external upload is used.

The [web build](web.md) produces an unpacked site and a single ZIP. It uses the same game scenes, assets, rules and chapter data as the Mac app. See the web guide for launch, hosting and browser tests.
