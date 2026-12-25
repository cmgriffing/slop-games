## ADDED Requirements

### Requirement: Playable from a clean checkout

The monorepo SHALL commit prepared browser releases and a pnpm lockfile. Normal site development and production builds MUST use local releases without invoking engine tools, requiring upstream game repositories, or relying on a remote emulator.

#### Scenario: Start from the monorepo alone

- **WHEN** a contributor checks out the repository with its LFS objects, runs `pnpm install` and `pnpm dev`, and has neither Godot nor GB Studio installed
- **THEN** the library, comparison, documentation, and all four playable games work locally
- **AND** `pnpm build` emits a self-contained `dist/` with the same behavior over static HTTP

#### Scenario: Refresh a release

- **WHEN** a maintainer follows the documented engine-specific regeneration steps for one version
- **THEN** its release manifest records the correct source revision, entry point, launch assets, byte counts, content digests, and downloads
- **AND** a missing file, mismatched digest, or unresolved LFS pointer causes a clear build failure naming the affected asset

### Requirement: Version-specific downloads

Each version SHALL offer a source archive and a standalone browser archive with instructions and notices. The two Game Boy games MUST offer their corresponding native ROMs. Native desktop downloads MUST appear only for verified available releases.

#### Scenario: Inspect and launch downloads

- **WHEN** a visitor chooses a download
- **THEN** the link identifies its version, type, and size and yields the file recorded in that version's manifest
- **AND** the source archive contains the editable project, documentation, and license information
- **AND** serving an extracted web archive independently of the Astro site starts the matching game with its local runtime and data

#### Scenario: Distinguish ModRetro releases

- **WHEN** the visitor plays ModRetro in the browser and downloads its cartridge
- **THEN** the browser uses the original web ROM and the cartridge matches the native ROM identified by the playtest report
- **AND** no unavailable native desktop build is advertised

### Requirement: Git LFS asset policy

Repository assets larger than 50,000,000 bytes SHALL use Git LFS with tracking rules committed in the repository. Verification MUST evaluate actual asset size independently of filename or extension.

#### Scenario: Cross the repository threshold

- **WHEN** a new or rebuilt asset is 50,000,001 bytes and staged as a normal Git blob
- **THEN** the repository check fails with the file path and Git LFS remediation
- **AND** an asset of exactly 50,000,000 bytes does not trigger this size rule
- **AND** the check accepts a correctly tracked asset with its LFS object available

### Requirement: Static hosting compatibility

Every individual file in the Pages build SHALL fit the 25 MiB limit of 26,214,400 bytes. Public files MUST be selected explicitly to exclude recovery bundles, personal paths, local saves, editor caches, and debug records.

#### Scenario: Deliver an oversized runtime or download

- **WHEN** a runtime, game pack, or archive exceeds the hosting limit
- **THEN** the packaged representation fits the limit per file and the browser recovers the original bytes for play or download
- **AND** inspection of the resulting artifact confirms its original content digest
- **AND** the complete site works without a separate storage service, deployment, or special response headers

#### Scenario: Check the final output

- **WHEN** a file exceeds the hosting limit or private recovery data is copied into `dist/`
- **THEN** the production check rejects the output and identifies the offending path, regardless of Git LFS tracking
