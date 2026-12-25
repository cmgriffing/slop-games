## ADDED Requirements

### Requirement: Browsable game groups

The static site SHALL provide a library at `/`, a comparison page at `/games/<game>/`, and a directly addressable player page at `/games/<game>/<version>/` for each version. The library MUST use game artwork, a dark visual style, and readable journal sections.

#### Scenario: Choose a version of Gotta Prompt Them All

- **WHEN** a visitor follows the library entry to `/games/gotta-prompt-them-all/`
- **THEN** the page offers GB Studio, ModRetro, Godot Astra 6.2 one-shot, and Godot Astra 6.3 persistent as distinct choices with artwork and links
- **AND** each link opens its own version page with a path back to the group and access to the sibling versions
- **AND** a direct visit or refresh at any of those URLs loads the same version

#### Scenario: Add the owner's experiment notes

- **WHEN** the owner supplies the original prompt and experiment notes in the group README
- **THEN** the next build presents those sections before the version comparison
- **AND** when either is absent, the comparison remains available without invented text or empty headings

### Requirement: Validated catalog and experiment fields

The build SHALL validate all versions against one shared schema. Every entry MUST have a unique stable identity, a display name, a valid project and README path, artwork, native dimensions, player type, and a matching release manifest. Experiment fields MUST support missing or empty values.

#### Scenario: Publish partial experiment records

- **WHEN** model, reasoning effort, execution mode, duration, token count, cost, skills, tools, creation date, or assessment are omitted, null, or blank
- **THEN** the build succeeds if the required fields are valid and the page omits the unknown details
- **AND** recorded zero cost or zero tokens remain visible

#### Scenario: Validate recorded facts

- **WHEN** experiment fields are populated
- **THEN** the comparison displays the supplied text, named skills and tools, valid dates, and measurements with their units
- **AND** the build rejects a negative duration or cost, a fractional or negative token count, an invalid date, or malformed lists with a version and field diagnostic

#### Scenario: Catch a broken catalog entry

- **WHEN** two versions share an identity or URL, a required path is missing, or the player lacks valid dimensions or a supported runtime
- **THEN** the build fails and identifies the affected entry and cause

### Requirement: One source for documentation

The version page SHALL render its project's README below the player, preserving headings, tables, controls, graphics, credits, and links. ModRetro MUST also present the instructions in `README.txt`.

#### Scenario: Edit the source manual

- **WHEN** a maintainer edits a project's README and rebuilds the site
- **THEN** the corresponding page shows the new content without a parallel copy of the manual
- **AND** unrelated asset and plugin READMEs do not appear as games

#### Scenario: Follow the original documentation

- **WHEN** a visitor reads the persistent game's manual or the ModRetro instructions
- **THEN** screenshots resolve, links to supporting documents or downloadable source identify the correct target, and local-only launcher instructions are clearly distinguished from browser play
- **AND** the ModRetro page includes the plain-text controls, rules, and credits
