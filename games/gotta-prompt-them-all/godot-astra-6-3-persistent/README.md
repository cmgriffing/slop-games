# Gotta Prompt Them All

Kit Vale graduated yesterday. She has two borrowed AI models, $14 and a receipt printer that can fly. Before June opens her bakery, Kit has to figure out why one order for breakfast turned into 112.

That bug leads to Marigold, a public network built by Kit’s grandmother. A citywide shutdown is days away. Get twelve neighborhood councils behind a counterbid, work out what the network has been trying to say, and decide who gets to run it.

![Kit and Pip on their first contract in Juniper Hill](docs/screenshots/bakery.png)

## Play

- **Browser** — Put `play-web.command` next to `Gotta-Prompt-Them-All-web.zip` and run `python3 play-web.command`. It starts a local server and opens [the game](http://127.0.0.1:8068/). Keep that terminal open while playing. A current browser with WebGL 2 and WebAssembly is required. See [playing and hosting on the web](docs/web.md) for alternatives.
- **Mac game archive** — Extract `Gotta-Prompt-Them-All-macOS.zip` and open **Gotta Prompt Them All.app**. This universal build is signed locally with an ad hoc signature and has no Apple notarization. If your Mac prevents the downloaded app from opening, the Godot project is another way to play.
- **Godot project** — Use [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/), standard edition. Import [project.godot](project.godot), wait for asset import and press **F5**. On macOS or Linux, `./play.command` also imports and starts the project. Set `GODOT` to the executable if it is outside the normal search path.
- **Graphics** — The Mac build uses Forward+ with Metal. The web build uses the Compatibility renderer. Both keep a 16∶9 composition. Turn off cinematic lighting in Settings for a lighter graphics workload.

Both versions use the same local game logic and a bundled snapshot of real model names, media capabilities and effort settings from [OpenRouter](https://openrouter.ai/api/v1/models). The balances, ratings, pricing and subscriptions are fictional. No API key, model download or real purchase is involved. The Mac game and the local web ZIP can run offline.

**Browser saves belong to the site and browser profile where you played.** Use the same address and port next time. The Mac app has a separate save. Private windows, blocked storage and clearing site data can remove browser progress.

## Your first morning

1. Follow the gold star or press **R**. Talk to June with **E**. Try gpt-oss-20B on medium for the dashboard. Keep some money for the bread count.
2. Select a model, an effort, then a skill if you own one. The last selection spends immediately. Misses cost tokens. An unfinished task stays on screen with its percentage.
3. Save at your red front door or a mint-striped internet café with a large coffee cup and Wi-Fi sign. An initial checkpoint is made at home. **Travel, wins and quitting do not save the game.**
4. Use **B** to license models and **Tab** to manage the six active slots. A client checks the entire job. Reading an image and making one require different capabilities. An edit needs both on a single model.
5. Blue side jobs and floating postcards help cover early purchases. Home and cafés also have guaranteed paid deliveries. They cost no tokens. If you run out of funds mid-contract, the game restores your last checkpoint.
6. Repair each gold junction and beat its council lead. Choosing community ownership discounts future models. Taking funding adds cash now. Your decisions shape the ending.

![Kit and Pip at Ferry Landing](docs/screenshots/ferry.png)

## Controls

| Action | Keyboard | Controller |
| --- | --- | --- |
| Walk or move focus | WASD or arrows | Left stick or D-pad |
| Run | Hold Shift | Hold X |
| Talk, select or rotate tile | E, Enter, Space or Z | A |
| Back, skip dialogue or pause in town | Esc or Backspace | B or Start |
| Field guide | Tab or P | Y |
| Follow the current objective | R | LB |
| Map and cable car | M | RB |
| Model exchange | B | Guide → Models |
| Guide tabs | Q and Tab, or [ and ] | LB and RB |
| List pages | Page Up or Page Down | Navigate through the list |
| Pick a battle option | 1–6 or move and select | Move and select |
| Toggle battle effects speed | F | X |
| Set one junction tile correctly | H | Y |
| Toggle fullscreen | F11 | Settings |

Click or tap a street, a marker or a map stop to walk there. Select the current objective to follow it. Right-click backs out. Scroll the guide with the mouse wheel. Buttons above follow Xbox-style controller names. In a browser, use Settings for fullscreen where available. F11 can be reserved by the browser.

## What’s in San Faro

- **12 districts** with distinct landmarks, connected streets, internet cafés and cable-car travel. Explore a conservatory, a night market, a waterfront arcade and a late-night hackathon.
- **96 story contracts and 24 side jobs**, with 696 individual tasks. The 25 developer races use the same task, compatibility and spending rules for both sides.
- **28 models from seven providers**, collectible 3D chips, five reusable skills, three subscription tiers, model mastery, 16 career ranks and three specializations.
- **12 junction puzzles**, 36 story postcards, 12 council seals and three endings. You can keep exploring after the final vote.

![A developer race in Glass Market](docs/screenshots/race.png)

A main route is designed for **roughly 3–5 hours**. That estimate uses automated runs and assumptions about reading and decision time. No human completion time has been measured. See [gameplay and balance](docs/gameplay.md) for the counts, costs, progression and assumptions.

## Work on the game

The standard-library Python runner imports the project, then uses Godot for all gameplay and rendering checks. The full suite plays three routes from the starting balance. Tests use separate temporary checkpoints.

```sh
python3 tools/check_game.py
python3 tools/check_game.py --full --render /tmp/marigold-shots
```

[Development and builds](docs/development.md) covers the scene structure, chapter format, data refresh, original score, tests, recording and packaging. See [NOTICE.txt](NOTICE.txt) for the [Lobe Icons](https://github.com/lobehub/lobe-icons) provider marks, fonts, engine notices and licenses. [Homeward](assets/art/homeward.png) is the title illustration. Its [creation note](docs/art.md) includes the prompt used with the built-in image generation tool.

[MIT license](LICENSE)
