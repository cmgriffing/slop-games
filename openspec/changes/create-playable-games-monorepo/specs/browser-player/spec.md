## ADDED Requirements

### Requirement: Opt-in launch with a size warning

Every version page SHALL open with full-viewport artwork, a clearly labeled Play control, and an estimated initial download size derived from its packaged launch files. The site MUST defer the game runtime, ROM, and game data until Play is activated.

#### Scenario: Inspect a version before playing

- **WHEN** a visitor opens a version URL in a fresh browser profile
- **THEN** the artwork, size warning, and Play control are available without scrolling
- **AND** the page makes no requests for the emulator, engine, cartridge, game pack, or optional downloads
- **AND** the estimate counts each distinct required launch asset once at its published size

#### Scenario: Start a game

- **WHEN** the visitor activates Play by pointer or keyboard
- **THEN** a single instance of the chosen game starts in the same page
- **AND** repeated activation during loading cannot start another instance
- **AND** the player can enter the world and perform a gameplay action in each of the four versions

### Requirement: Honest loading feedback and recovery

The player SHALL show a progress bar for measurable downloads, an indeterminate indicator for unknown totals or engine startup, and an actionable error when startup fails.

#### Scenario: Load several game files

- **WHEN** the player receives bytes for multiple payloads with known sizes
- **THEN** progress reflects aggregate bytes in matching units, stays within the displayed range, and distinguishes completed transfer from engine initialization

#### Scenario: Recover from startup failure

- **WHEN** a required request fails, the runtime cannot initialize, or the browser lacks a required feature
- **THEN** the player explains the failure, keeps documentation and downloads reachable, and offers a retry or appropriate compatibility guidance
- **AND** retry after a transient failure starts a clean instance without reloading the page

### Requirement: Full first viewport at native aspect ratio

The player area SHALL occupy the full visible browser viewport on each version page. The picture MUST remain centered at the largest size that fits without cropping or stretching. The player MUST offer fullscreen where supported and retain the existing game controls.

#### Scenario: Fit a desktop screen

- **WHEN** a game is running in a 1920 × 1080 content viewport
- **THEN** each 10:9 cartridge picture measures 1200 × 1080, the 16:10 one-shot picture measures 1728 × 1080, and the 16:9 persistent picture measures 1920 × 1080 in CSS pixels, within one pixel of rounding
- **AND** Game Boy pixels stay crisp and page navigation takes no space away from the player

#### Scenario: Resize or change fullscreen mode

- **WHEN** the viewport becomes wider, narrower, or taller, or fullscreen is entered or exited
- **THEN** the complete picture fits the new dimensions at its original ratio, with remaining space filled by dark margins
- **AND** input positions remain aligned and the running instance survives the transition

### Requirement: Read the manual during play

Players SHALL have a keyboard-accessible way to release game focus, reach the README and downloads, and resume the same game instance.

#### Scenario: Switch between a game and its controls

- **WHEN** a player leaves the focused game, consults the README, and returns
- **THEN** page navigation works while outside the game, and the game accepts input again on return without a restart or second download
- **AND** gameplay keys do not inadvertently scroll the page during play

### Requirement: Independent saves

Browser progress SHALL persist by stable version identity when storage is available. Each version MUST respect its existing save rules and keep other versions' data intact.

#### Scenario: Alternate between games on one origin

- **WHEN** a player saves distinguishable progress in all four games on the same origin and reopens each in the same browser profile
- **THEN** each game resumes from its own checkpoint
- **AND** updating one save leaves the other three unchanged even after a site rebuild with the same IDs

#### Scenario: Play with storage blocked

- **WHEN** the browser denies persistent storage
- **THEN** the player warns that progress is temporary and still permits play without overwriting other saves
