import { cpSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, symlinkSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join, resolve } from 'node:path'
import { unzipSync, zipSync } from 'fflate'
import { digest } from '../scripts/files.mjs'
import original from '../games/gotta-prompt-them-all/catalog.json' with { type: 'json' }

export const puzzle = 'switchboard'
export const first = 'gb-studio'
export const second = 'remix'
export const gameRoot = 'games/' + puzzle
export const journal = `# Original prompt

Connect the lights in a single loop.

## Switches

[Second panel](#switches-1) · [Wiring](notes/wiring.md#plan) · [Manual](gb-studio/README.md#switches)

![Panel](board.png)

## Switches

Try the corner first.
`

function write(path, bytes) {
  mkdirSync(dirname(path), { recursive: true })
  writeFileSync(path, bytes)
}

const json = file => JSON.parse(readFileSync(file))
const save = (file, value) => write(file, JSON.stringify(value))

// A catalog fixture, not a new engine. Use the real battery-backed cartridge
// under a different game identity so the browser test can save and continue.
export function addVersion(id) {
  const root = gameRoot + '/' + id
  const releaseRoot = 'releases/' + puzzle + '/'
  const template = 'releases/' + original.id + '/'
  const manifest = json(template + first + '/release.json')
  const inventory = json('archives/inventory.json')
  const revision = digest(root)
  inventory.versions.push({ id, root, revision })
  save('archives/inventory.json', inventory)

  const name = id === first ? 'Original circuit' : 'New circuit'
  const manual = `# Switchboard manual

## Switches

[First panel](#switches) · [Hints](docs/hints.md#corners)

![Board](tile.png)
`
  const files = {
    'README.md': Buffer.from(manual),
    'docs/hints.md': Buffer.from('# Corners\n\n[Back to switches](../README.md#switches)'),
    'tile.png': readFileSync(gameRoot + '/board.png'),
  }
  const source = 'games/' + original.id + '/' + first
  cpSync(source, root, { recursive: true })
  for (const [file, data] of Object.entries(files)) write(root + '/' + file, data)
  const rekey = bytes => Buffer.from(Buffer.from(bytes).toString()
    .replaceAll(original.id + '/' + first, puzzle + '/' + id)
    .replaceAll(first + '/', id + '/').replaceAll(original.title, 'Switchboard'))
  const credits = Buffer.from('Switchboard / ' + name + '\n' + revision + '\n')
  for (const file of [manifest.entry, ...manifest.assets, ...manifest.notices, ...manifest.downloads]) {
    let bytes = readFileSync(template + file.path)
    file.path = file.path.replaceAll(first, id)
    if (file === manifest.entry) bytes = rekey(bytes)
    if (file.path.endsWith('CREDITS.txt')) bytes = credits
    if (file.kind === 'web' || file.kind === 'source') {
      const entries = unzipSync(bytes)
      if (file.kind === 'web') entries['index.html'] = rekey(entries['index.html'])
      bytes = zipSync({ ...entries, ...files, 'CREDITS.txt': credits })
    }
    write(releaseRoot + file.path, bytes)
    file.bytes = bytes.length
    file.sha256 = digest(bytes)
  }
  const path = releaseRoot + id + '/release.json'
  save(path, { ...manifest, group: puzzle, id, revision })
  const catalog = json(gameRoot + '/catalog.json')
  catalog.versions.push({
    ...original.versions[0], id, name, artwork: 'board.png', preview: 'board.png', manifest: path,
    summary: id === first ? 'Light all four corners.' : 'Solve a board with crossed wires.',
    experiment: id === first ? { durationSeconds: 0, tokens: 0, cost: { amount: 0, currency: 'USD' } } : undefined,
  })
  save(gameRoot + '/catalog.json', catalog)
}

// The loader and Astro resolve inputs relative to the project. Give both a
// private checkout, including their output and caches, for the whole callback.
export async function withCollection(run) {
  const cwd = process.cwd()
  const directory = mkdtempSync(join(tmpdir(), 'slop-collection-'))
  try {
    for (const file of ['package.json', 'astro.config.mjs', 'tsconfig.json', 'src', 'scripts',
      'archives/inventory.json', 'games/' + original.id, 'releases/' + original.id]) {
      cpSync(file, join(directory, file), { recursive: true })
    }
    mkdirSync(join(directory, 'node_modules'))
    for (const name of readdirSync('node_modules').filter(name => !name.startsWith('.')))
      symlinkSync(resolve('node_modules', name), join(directory, 'node_modules', name), 'dir')
    process.chdir(directory)
    save(gameRoot + '/catalog.json', {
      id: puzzle, title: 'Switchboard', summary: 'Turn the tiles to light every bulb.',
      description: 'Find a loop on two different boards.', artwork: 'board.png', versions: [],
    })
    cpSync('games/' + original.id + '/' + first + '/assets/backgrounds/park.png', gameRoot + '/board.png')
    write(gameRoot + '/README.md', journal)
    write(gameRoot + '/notes/wiring.md', '# Plan\n\n[Notes](../README.md) · [Second panel](../README.md#switches-1)')
    addVersion(first)
    return await run()
  } finally {
    process.chdir(cwd)
    rmSync(directory, { recursive: true, force: true })
  }
}
