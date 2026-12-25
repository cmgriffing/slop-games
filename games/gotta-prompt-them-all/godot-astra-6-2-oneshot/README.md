# Gotta Prompt Them All

A single-player third-person 3D Godot RPG about a new graduate taking freelance software gigs in San Francisco. Start with $8.50, DeepSeek V3, and gpt-oss-20b. Build a three-model party, land bigger contracts, and compete in the Ferry Plaza hackathon.

## Play

Import `project.godot` into Godot 4.7 and press **F6** with the World scene open, or **F5** from anywhere in the project. From a shell with Godot on your path, run `godot --editor --path .` to import the assets, then `godot --path .` to play.

| Control | Action |
| --- | --- |
| WASD or arrows | Walk relative to the camera |
| Right-drag | Orbit the camera and adjust its pitch |
| Q / R | Rotate the camera left or right |
| Mouse wheel | Zoom in or out |
| E | Talk or interact nearby |
| Click a character or map marker | Walk there and interact |
| Click a street | Walk to the selected spot |
| M / J | Open the model deck or journal |
| Esc | Go back |
| District map or a transit stop | Travel between the four districts |

**Find Alba Reyes** leads to the first brief. A contract checks the entire party against every brief before it starts. Each individual brief needs one equipped model that supports all its required inputs and outputs. Cleared contracts can be replayed to earn money for a different build.

Choose a model, its effort, and an optional purchased skill each turn. Higher effort can consume disproportionately more tokens. Failed generations still cost money. Later contracts pit you against a developer with a separate model, budget, and progress bar. A simultaneous final delivery goes to the player.

Buy models, permanent skills, and provider plans in the model deck. Plans replenish at the start of each encounter. Selecting an effort or skill displays its token count and exact cash charge, including any API overage. All billing is simulated and the game runs offline.

**Save at home or at a WiFi café.** Reopening the game resumes the latest checkpoint. Spending the last of your balance restores it. Before your first save you return to graduation day. Checkpoints use Godot’s per-user application data directory.

## Data and art

The seven model IDs, input/output modalities, and enumerated reasoning efforts come from a bundled snapshot of the [OpenRouter model catalog](https://openrouter.ai/api/v1/models). Models without enumerated efforts use a single standard action. Prices, throughput, subscriptions, skills, and ratings are game balance values.

The provider marks come from [Lobe Icons](https://github.com/lobehub/lobe-icons). Its license accompanies the assets. The interface uses Barlow Semi Condensed, DM Sans, and IBM Plex Mono under their bundled SIL Open Font Licenses. The four districts, characters, and encounter stage use native Godot meshes, dynamic lighting, and perspective cameras. The original [illustration studies](assets/ART.md) are included with the project.

Run the 3D gameplay smoke test with `godot --headless --fixed-fps 60 --path . --script res://tests/playable_3d.gd`. It walks to every interaction point, checks camera-relative movement, and plays an encounter turn in a fresh career.
