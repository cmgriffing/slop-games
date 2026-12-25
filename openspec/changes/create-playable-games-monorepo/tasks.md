## 1. Preserve and verify the original games

- [x] 1.1 Resolve the four revisions in the design to full commit IDs. Inventory refs, tracked paths, modes, content digests, and licenses before import. Confirm the local Godot main branch is excluded as a source for the persistent game.
- [x] 1.2 Create one self-contained Git bundle per source repository under `archives/`. Restore each into an empty temporary location using its original Git format and verify both Godot revisions and the two cartridge trees.
- [x] 1.3 Import the GB Studio and ModRetro projects into separate version directories. Preserve ModRetro's nested README, plain-text manual, authoring layout, and both ROM identities.
- [x] 1.4 Import the Godot projects separately, preserving executable launchers, art, tests, export scripts, and notices. Verify each main scene resolves independently.
- [x] 1.5 Compare all 584 source entries against the inventory. Document any relocation or compatibility changes and test detection of a missing file, altered asset, and changed executable mode.

## 2. Set up static builds and distribution checks

- [x] 2.1 Initialize a root Astro project with pnpm, a lockfile, and separate site and engine commands. Keep imported projects and recovery files outside the public directory.
- [x] 2.2 Enforce the root Git LFS policy for staged assets. Test 50,000,000 and 50,000,001 bytes, commit tracking rules with qualifying files, and reject unresolved pointers during packaging.
- [x] 2.3 Define a release manifest for each version. Verify its revision, entry point, asset and download paths, sizes, digests, and notices. Test missing and stale files.
- [x] 2.4 Export the persistent Godot game with its 4.7.2 single-threaded template and custom shell. Prove the compressed runtime starts on a plain static server and reaches the first playable scene.
- [x] 2.5 Handle remaining oversized assets and downloads with ordered parts. Test reconstruction against original bytes and check that final output rejects files above 26,214,400 bytes.

## 3. Prepare the four playable releases

- [x] 3.1 Stage the one-shot Godot Web export with its own preset, JSON data, dynamic resources, and notices. Verify camera controls and the first interaction in the browser.
- [x] 3.2 Package both cartridges with the local Binjgb runtime, correct per-game ROMs, controls, and notices. Confirm each title starts the intended campaign.
- [x] 3.3 Isolate storage by stable version ID in the prepared players. Verify both cartridge save keys and both Godot user directories, including a storage-denied session.
- [x] 3.4 Package each editable source and independent web release with documentation and credits. Include both native cartridges and only verified available desktop builds. Exclude personal paths, private test data, caches, and recovery bundles.
- [x] 3.5 Record all release manifests and commit the prepared browser assets. Regenerate one release separately and verify original gameplay files and unrelated releases remain unchanged.

## 4. Build the catalog and documentation

- [x] 4.1 Define the shared catalog schema and four entries. Test empty experiment fields, meaningful zeros, bad types, invalid dimensions and dates, duplicate identities, and broken references.
- [x] 4.2 Create the dark library and group comparison page with version artwork and known metadata. Support the owner's prompt and notes in the group README, checking both absent and populated states.
- [x] 4.3 Generate four stable version routes with sibling navigation and a link back to the group. Render source READMEs and the ModRetro manual, resolving screenshots, supporting documents, credits, and source links.
- [x] 4.4 Show each version's downloads with format and size. Verify downloaded bytes and serve every standalone web archive independently of Astro.

## 5. Implement the full-viewport player

- [x] 5.1 Render artwork, the deduplicated launch-size warning, and Play in the first viewport. Verify a cold page requests no game payload or optional downloads before activation.
- [x] 5.2 Launch one focused game frame per activation. Aggregate measurable progress, distinguish startup from transfer, and test duplicate input, failed requests, unsupported WebGL, and retry.
- [x] 5.3 Fit each native aspect ratio with dark margins and crisp cartridge pixels. Check dimensions at 1920 × 1080, a taller window, and ultrawide, then test resize and fullscreen transitions.
- [x] 5.4 Provide keyboard-accessible controls for fullscreen, the manual, and returning to play. Verify reading the README preserves the session, input alignment, and existing touch controls.

## 6. Verify the complete local release

- [x] 6.1 Exercise the original GB Studio campaign and recovery checks, compare ModRetro with its native playtest report, and run the one-shot 3D smoke test and persistent game's browser checks.
- [x] 6.2 Run the [browser checks](design.md#browser-verification) against the built site. Verify each opening interaction, save distinct checkpoints in one profile, reload, update one save, and confirm the others survive a rebuild.
- [ ] 6.3 From an independent checkout with LFS files present and no game engines or upstream checkouts, run `pnpm install`, `pnpm dev`, and `pnpm build`. Verify direct URLs, local assets, documentation links, and all downloads against the static output.
- [x] 6.4 Document installation, release regeneration, adding a game, editing the journal, restoring bundles, and checking the Pages output. Leave publication and repository retirement to the owner.
