# Recovery copies

These bundles include all source repository refs at import, including remote-tracking refs. Keep them outside the public site. The SHA-1 cartridge histories and SHA-256 Godot history are independent. `inventory.json` records the original refs, bundle hashes, pinned trees, notices, file modes and SHA-256 digests. The path under each version's `root` is unchanged. All 584 entries are present, including ModRetro's original test states and build metadata. No source files were relocated or patched for the browser.

Run `pnpm verify:imports` to compare the editable trees with the initial import. Intentional edits, including README changes, will show up here. Run `pnpm verify:archives` to restore the bundles into fresh temporary repositories and check all refs, Git objects and pinned trees independently of your current edits.

To keep a restored repository, run the following from the monorepo root with a fresh destination and a Git version supporting SHA-256 and version 3 bundles. Use `sha1` for either cartridge and `sha256` for Godot. Use the full remote ref from the inventory to create each working branch. The original local Godot `main` has only the initial license and README.

```sh
name=gotta-prompt-them-all-godot
format=sha256
dest=../recovered-godot
bundle="$PWD/archives/$name.bundle"
git init --object-format="$format" --initial-branch=recovery "$dest"
git -C "$dest" bundle verify "$bundle"
git -C "$dest" fetch "$bundle" '+refs/*:refs/*'
git -C "$dest" fsck --full
git -C "$dest" switch -c restored-main refs/remotes/oregon/main
# For the second Godot project
git -C "$dest" switch -c restored-oneshot refs/remotes/oregon/astra-6.2-oneshot
```

For the cartridges, substitute `gotta-prompt-em-all-gbs` or `gotta-prompt-em-all-modretro-skill`, choose a new destination and omit the last command. The two ModRetro cartridges have distinct hashes. The native playtest report refers to `outputs/Gotta-Prompt-Them-All.gbc`. Browser play uses the nested `build/web/rom/` copy.
