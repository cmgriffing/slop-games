# Slop Games

Build a static Astro site with pnpm. Keep each game playable and editable from this
repository after the original repositories are retired. The owner will publish to
Cloudflare Pages separately.

## Preserve the experiments

- Treat each version as a historical snapshot. Preserve gameplay, balance, art,
  and quirks. Keep browser compatibility fixes in the player or export process
  where possible. Document any necessary changes to a snapshot.
- Keep source, assets, tools, tests, licenses, and a `README.md` together under
  `games/<game>/<version>/`. Preserve the original histories in restorable Git
  bundles outside the public site. Verify the imports and test restoration before
  relying on the monorepo alone.
- Give every version a stable ID, directory, URL, and independent save storage.
  Both Game Boy cartridges share a title, and the bundled emulator uses one
  `extram` key. Namespace saves by version ID.

### Gotta Prompt Them All

Use `gotta-prompt-them-all` for the group. Import all four versions separately.

| Version | Source repository | Source ref and revision | Aspect ratio |
| --- | --- | --- | --- |
| GB Studio | `gotta-prompt-em-all-gbs` | `oregon/main` · `759a671` | 10:9 |
| ModRetro | `gotta-prompt-em-all-modretro-skill` | `oregon/main` · `6a32b1c` | 10:9 |
| Godot · Astra 6.2 one-shot | `gotta-prompt-them-all-godot` | `oregon/astra-6.2-oneshot` · `fb9b90d` | 16:10 |
| Godot · Astra 6.3 persistent | `gotta-prompt-them-all-godot` | `oregon/main` · `f1b61a0` | 16:9 |

The local Godot `main` at discovery contained only the initial README and license.
Use the revisions above. Include the ModRetro instructions from `README.txt`.

## Pages and metadata

- Combine an artwork-led, dark game library with a readable experiment journal
  and a playful voice. Lead each group page with the owner's original prompt and
  experiment notes, then compare versions. Leave room for material the owner
  has yet to supply.
- Render each version's source README on its page. Resolve relative images and
  links. Keep one copy of the documentation.
- Validate version metadata at build time with a shared schema. Require the
  identifiers and paths needed to render and play the game. Allow empty experiment
  fields for model, reasoning effort, execution mode, duration, token usage, cost,
  skills, tools, creation date, and the owner's assessment. Validate populated
  values, preserve meaningful zeros, and omit unknown values from the page.

## Player and downloads

- Use the entire first browser viewport on the version page. Center the largest
  picture that fits at the native aspect ratio. Allow letterboxing, avoid cropping
  or stretching, and keep pixel art crisp. Desktop is the priority. Preserve
  existing touch controls without requiring mobile support across all games.
- Open on full-screen artwork with a Play button and a clear download-size
  warning based on the shipped assets. Fetch the runtime and game data only
  after the player selects Play. Use a progress bar when the byte total is known
  and an indeterminate indicator during startup or when the total is unavailable.
- Offer fullscreen and a keyboard-accessible way to reach the README below the
  player. Keep the game session alive when reading instructions and returning.
- Offer available ROMs, standalone web builds, native builds, and source archives.
  Check that downloads contain the correct version, credits, and license notices.

## Builds and large files

- Commit prepared browser builds. A fresh clone with any Git LFS objects fetched
  should play every version with `pnpm install` and `pnpm dev`. Keep engine export
  commands separate from normal Astro development and builds.
- **Use Git LFS for every asset larger than 50 MB (50,000,000 bytes).** Check
  actual file sizes before staging new or rebuilt assets, including archives.
  From the repository root, use `git lfs track --filename "<relative-path>"`,
  commit `.gitattributes` with the asset, and verify with `git lfs ls-files`.
  Check that builds and downloads contain real files instead of LFS pointers.
- Check `pnpm build` output separately against the 25 MiB per-file limit on
  [Cloudflare Pages](https://developers.cloudflare.com/pages/platform/limits/#file-size).
  Git LFS only addresses repository storage. Check the Godot runtime, game packs,
  and downloadable archives in particular.
