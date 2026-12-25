## Why

Four versions of *Gotta Prompt Them All* live in three repositories, with both Godot games on separate branches. Before retiring those repositories, the owner needs one durable home where people can compare the experiments, play each version, and recover its original source.

## What Changes

- Preserve all four versions in `slop-games` with their own source directories, READMEs, assets, tools, tests, licenses, and recoverable Git histories. Preserve the games as they were made.
- Build a static Astro library. A group page leads with the owner's original prompt and notes when supplied, then compares GB Studio, ModRetro, Godot Astra 6.2 one-shot, and Godot Astra 6.3 persistent.
- Give every version a direct URL. Fill the first viewport with artwork, a download-size warning, and Play. Load the game on demand, show progress, keep its native aspect ratio, and isolate saves.
- Render the source README below the running game. Offer source and standalone web downloads for each version, plus the applicable cartridges and available native releases.
- Enforce a shared metadata schema. Allow experiment details to stay empty when the owner has no record of them.
- Commit prepared browser builds so a fresh checkout with Git LFS objects can run all four games with pnpm. Track assets over 50 MB in Git LFS and check published files against the separate Cloudflare Pages size limit.

## Capabilities

### New Capabilities

- [`game-snapshots`](specs/game-snapshots/spec.md) preserves independently editable projects, their provenance, and restorable histories.
- [`game-catalog`](specs/game-catalog/spec.md) groups related games, validates metadata, and renders version documentation.
- [`browser-player`](specs/browser-player/spec.md) handles launch, sizing, loading feedback, controls, and save isolation.
- [`static-distribution`](specs/static-distribution/spec.md) covers site builds, downloadable releases, Git LFS, and hosting limits.

### Modified Capabilities

## Impact

This introduces the first Astro project, pnpm lockfile, game sources, archives, browser runtimes, and distribution checks in `slop-games`. Engine tools are needed only to refresh exports. The [design](design.md) and [implementation checklist](tasks.md) cover local verification through a production build. The owner handles publication and retirement of the original repositories separately. Gameplay changes and new mobile controls are out of scope.
