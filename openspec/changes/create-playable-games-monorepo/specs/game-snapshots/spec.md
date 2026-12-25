## ADDED Requirements

### Requirement: Four independent source projects

The repository SHALL preserve each version of *Gotta Prompt Them All* in a separate directory under `games/gotta-prompt-them-all/`. Each version MUST include its editable project, README beside the project file, assets, tools, tests, and license notices from the source revision.

#### Scenario: Import the two cartridges

- **WHEN** the cartridge projects are imported
- **THEN** `gb-studio/` contains the project at `759a671`, including its contract engine plugin, ROM, reference data, and emulator tests
- **AND** `modretro/` contains the project at `6a32b1c`, including its nested project, authoring scripts, manuals, playtest report, and original web and native releases

#### Scenario: Import both Godot branches

- **WHEN** the Godot repository is imported
- **THEN** `godot-astra-6-2-oneshot/` contains the independent `oregon/astra-6.2-oneshot` project at `fb9b90d` with `scenes/World.tscn`
- **AND** `godot-astra-6-3-persistent/` contains the `oregon/main` project at `f1b61a0` with `game/main.tscn`, the custom web shell, export presets, and packaging scripts
- **AND** each project opens from its own `project.godot` with the other project absent

### Requirement: Complete and recoverable provenance

The repository SHALL contain an inventory of original repository names, refs, full revisions, paths, file content digests, and modes, plus a self-contained Git bundle for each source repository. Recovery MUST work without the original remotes, nested repositories, or linked worktrees.

#### Scenario: Recover the retired sources

- **WHEN** a maintainer restores the three bundles in empty directories using the documented procedure
- **THEN** all four pinned trees are recoverable, including both branches of the Godot repository
- **AND** the 130 GB Studio, 106 ModRetro, 107 one-shot, and 241 persistent entries match their original content and modes
- **AND** the inventory identifies the preserved location of every file excluded from the editable tree or moved during import

#### Scenario: Detect a damaged import

- **WHEN** a file is absent without an inventory entry, its bytes differ unexpectedly, or a launcher loses its executable bit
- **THEN** verification fails with the affected version and path

### Requirement: Historical gameplay fidelity

The import SHALL preserve game rules, balance, visual assets, and behavior. Necessary compatibility changes MUST be isolated from the original projects where possible and documented with their scope and reason.

#### Scenario: Adapt a game for browser play

- **WHEN** a maintainer regenerates a player, adjusts web storage, or supplies the missing one-shot export preset
- **THEN** the original source revision remains recoverable
- **AND** the resulting release identifies the source and any compatibility changes
- **AND** regeneration leaves tracked original gameplay files unchanged
