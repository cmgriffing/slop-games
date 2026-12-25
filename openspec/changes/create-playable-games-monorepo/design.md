## Context

The owner wants to retire three repositories without losing the ability to play, inspect, or rebuild four independent experiments. The destination starts with a license and project guidance. No game needs a live model service.

The import covers 584 tracked paths across four trees. Each row identifies a separate project under `games/gotta-prompt-them-all/`. The version directory also supplies the last segment of its public URL.

| Version directory | Repository and branch | Revision | Paths | Native picture |
| --- | --- | --- | ---: | --- |
| `gb-studio` | `gotta-prompt-em-all-gbs` · `oregon/main` | `759a671` | 130 | 160 × 144 |
| `modretro` | `gotta-prompt-em-all-modretro-skill` · `oregon/main` | `6a32b1c` | 106 | 160 × 144 |
| `godot-astra-6-2-oneshot` | `gotta-prompt-them-all-godot` · `oregon/astra-6.2-oneshot` | `fb9b90d` | 107 | 1440 × 900 |
| `godot-astra-6-3-persistent` | `gotta-prompt-them-all-godot` · `oregon/main` | `f1b61a0` | 241 | 1600 × 900 |

## Goals / Non-Goals

**Goals**

- Make a fresh clone sufficient for local play, documentation edits, and a static production build.
- Preserve the original experiments, including their differences, and make comparisons easy.
- Give each game the full first viewport and let players read its manual without losing their session.

**Non-goals**

- Publishing to Cloudflare, deleting upstream repositories, or changing gameplay.
- Retrofitting mobile controls, implementing cloud saves, or porting to additional native platforms.
- Inventing prompt text, timing, costs, evaluations, or other missing experiment data.

## Decisions

### 1. Keep editable trees and independent backups

Import from the pinned revisions. Godot's local `main` at discovery was the initial README and license. Resolve and record full commit IDs before copying. Preserve path names, executable bits, source notices, tests, release files, and the ModRetro `work/` and `outputs/` layout. Its project README stays beside `outputs/gotta-prompt-them-all/project.gbsproj`. Preserve the other three project roots directly. Put site metadata and prepared builds outside the imported trees so original files remain easy to compare.

Submodules would depend on the retiring hosts. Direct history import is complicated by [Git's different object formats](https://git-scm.com/docs/git-init). The cartridge repositories use SHA-1 and the Godot and destination repositories use SHA-256. Preserve three self-contained [Git bundles](https://git-scm.com/docs/git-bundle) in `archives/` with a provenance inventory and restoration instructions. Compare restored refs, files, content digests, and modes with the source inventories. Keep personal paths, test saves, caches, and debug data out of public releases. Account for excluded or relocated files in the inventory.

### 2. Generate the library and journal from local content

Use one static Astro application at the repository root. A second application or separate package for each engine would duplicate routing and player logic. Place the group README and a catalog file beside the four directories. The catalog maps each stable ID to its project root, display name, artwork, native dimensions, player type, release manifest, and experiment fields.

```text
/                                           Game library
/games/gotta-prompt-them-all/                Original prompt, notes, version comparison
/games/gotta-prompt-them-all/<version>/      Player, README, downloads, sibling versions
```

Use a dark library with artwork drawn from each game and readable journal typography. Reserve humor for the library's own copy. Keep the owner's words intact. When the group README has no prompt or notes yet, show the comparison immediately. A version link opens the player page directly.

Use [Astro content collections](https://docs.astro.build/en/guides/content-collections/) with a shared schema and a loader that selects only the mapped READMEs. Engine template READMEs must never become games. Resolve images and document links relative to the source file. Render the ModRetro plain-text manual alongside its Markdown. Route source-only links to the matching archive with the file path indicated. Keep local launcher instructions clearly labeled and render localhost addresses as examples.

| Experiment fields | Populated values |
| --- | --- |
| Model, reasoning effort, execution mode, assessment | Text |
| Duration in seconds, cost with currency | Nonnegative numbers with explicit units |
| Token count | Nonnegative integer |
| Skills, tools | Lists of names |
| Creation date | Valid calendar date |

Normalize omitted, null, and blank experiment values to unknown before validation. Omit empty lists from display. Retain numeric zero. Reject invalid populated values, duplicate IDs, and broken paths with the version and field identified. Require the fields needed for navigation and launch regardless of experiment completeness.

### 3. Prepare browser releases independently of Astro

Keep versioned release files under `releases/`. Build a small manifest per version recording source revision, runtime, entry file, asset sizes and digests, download names, and applicable notices. Share byte-identical runtime files. Ship only explicitly selected assets. Rebuilding engines on every site edit would add toolchains and make snapshot drift harder to detect.

- **Cartridges.** Reuse the licensed Binjgb player from the ModRetro web export. Stage `build/GottaPrompt.gbc` for GB Studio. Keep ModRetro's original web ROM for play and its native release ROM for download. These two binaries differ by six bytes. Record both identities and preserve the native playtest report's association with its tested ROM.
- **Godot.** Use matching Godot 4.7.2 web templates and [single-threaded Compatibility exports](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html). Run the persistent game's `tools/package_web.py` and retain its custom shell, progress, and storage warnings. Supply a web preset in a staging copy for one-shot, including its model JSON, dynamically loaded assets, and licenses. Keep both project directories independent.

### 4. Run each game in a same-origin frame after Play

The player occupies the full dynamic viewport. Overlay small navigation controls so the header consumes no play area. Fit the picture by the lesser of the width and height scale factors, center it, and use dark margins. Preserve crisp Game Boy pixels. Apply the same sizing in fullscreen. Keep the frame mounted as the user moves between the game and its README.

The initial page loads artwork and small metadata only. Display the estimated cold download using the sum of distinct shipped launch assets. Exclude optional downloads. Play creates the frame once. Count transferred payload bytes against their matching totals. Use an indeterminate display during initialization or when totals are unreliable. Show actionable errors and retry for failed loads. Maintain a keyboard path out of the frame because the games use Tab, Escape, arrows, or the wheel themselves.

A frame keeps engine input and styling local, but same-origin storage is shared. Replace Binjgb's fixed `extram` key in the prepared player with a stable group and version key. Use separate Godot user-data directories in staged exports and verify persistence for both `checkpoint.json` and `marigold.sav`. Warn when saves will only last for the session. Keep save identity stable across rebuilds.

### 5. Keep Git storage and published file sizes separate

Apply the root `AGENTS.md` Git LFS rule to assets over 50,000,000 bytes. Check sizes before staging and detect unresolved pointers before building. Only copy public release assets, rendered documentation, and downloads to `dist/`.

[Cloudflare Pages limits individual assets to 25 MiB](https://developers.cloudflare.com/pages/platform/limits/#file-size). The inspected [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) single-threaded runtime alone is 39,514,754 bytes uncompressed. Normal transfer compression leaves that file too large at upload.

Start with one shared, precompressed runtime. Have the game frame decode its payload using [browser decompression](https://developer.mozilla.org/en-US/docs/Web/API/DecompressionStream) and provide the expected WebAssembly response to the loader. For files still over the cap, emit ordered parts below the limit and reconstruct the original bytes on demand. Apply this to large downloads too, preserving the original filename and verifying the resulting digest. Test the packaged path on a plain static server. External storage would add deployment steps for the owner.

Provide source and standalone web archives per version, both native cartridges, and existing verified native releases where available. Include required notices and a local serving guide. An export script alone does not establish an available native release. Keep private archives and test fixtures out of downloadable packages.

## Browser verification

Check each version from a new game in a clean browser profile. Distinguish the games by what the player can actually do, since the title alone is identical across all four.

| Version | Opening check | Save and reopen |
| --- | --- | --- |
| GB Studio | Start with $24 and talk to Luz near the taco shop | Save at HOME, then choose Continue |
| ModRetro | Start with 180 credits and find Byte in the Modeldex | Use Start → Save in town, then Continue |
| Astra 6.2 one-shot | Start with $8.50 and find Alba Reyes in the Mission District | Save at home or a café and reload the checkpoint |
| Astra 6.3 persistent | Start with $14 and talk to June in Juniper Hill | Save at the internet café and continue there |

Repeat the save checks on the same origin in one profile. Update a single checkpoint, rebuild without changing IDs, and verify all four again. Use disposable profiles throughout.

## Risks / Trade-offs

- **Engine startup can outlast transfer.** Distinguish downloading from preparing the game. Test a cold start through the first playable action.
- **Stored exports can drift.** Compare manifest revisions and digests during the build and document explicit regeneration commands.
- **Reassembling large files uses memory.** Stream game assets where possible and verify downloads with a forced multipart fixture.
- **Snapshots contain local paths.** Review public manuals and archive contents separately from the complete recovery copies.

## Migration Plan

1. Record the four source inventories and restore all three bundles in temporary directories. Leave source repositories untouched.
2. Verify the imported trees. Prove the largest Godot runtime loads from a static build before preparing every release.
3. Generate the catalog, players, and downloads. Run the acceptance checks from a clean checkout with no source worktrees or engine installations available.
4. Deliver local build and recovery instructions. Keep deployment with the owner. For rollback, restore the previous catalog and matching release manifests and assets together. Keep backups intact.

## Open Questions

The owner will supply the original prompt and experiment notes. Native binaries and final pack sizes must be verified during release preparation. These inputs do not block the catalog or player work.
