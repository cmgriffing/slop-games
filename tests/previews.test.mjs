import { test } from 'node:test'
import assert from 'node:assert/strict'
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { library } from '../scripts/library.mjs'
import { pageCopy, previewPages, resolvePreviews } from '../scripts/previews.mjs'
import { renderManual } from '../src/lib/manuals.mjs'

const catalog = library()
const game = catalog.groups.find(g => g.id === 'gotta-prompt-them-all')

test('the library, comparison, players and guides have distinct page owners', () => {
  const pages = previewPages([game])
  const playersAndGuides = game.versions.reduce((n, v) => n + 1 + v.guide.docs.length, 0)
  assert.equal(pages.size, 2 + playersAndGuides + game.journal.docs.length)
  assert.equal(pages.get('/').groups[0], game)
  assert.equal(pages.get(game.path).group, game)
  for (const version of game.versions) assert.equal(pages.get(version.path).version, version)
  for (const doc of game.journal.docs) assert.equal(pages.get(doc.path).doc, doc)
  for (const path of pages.keys()) assert(!path.includes('#') && !path.startsWith('/play/'))
})

test('a new game discovers reachable journal and manual documents and drops removed links', t => {
  const root = mkdtempSync(join(tmpdir(), 'preview-'))
  t.after(() => rmSync(root, { recursive: true, force: true }))
  for (const [file, text] of Object.entries({
    'Notes.md': '[More](More.md#history)', 'More.md': '# History\n\n[Back](Notes.md)',
    'Map.md': '[Return](README.md#manual)', 'README.md': '',
  })) writeFileSync(join(root, file), text)
  const version = { readme: 'README.md', path: '/games/new/first/', release: {} }
  const group = { readme: 'README.md', path: '/games/new/', versions: [version] }
  version.guide = renderManual(root, version, null, '[Map](Map.md) [Downloads](#downloads)')
  const discover = text => {
    group.journal = renderManual(root, group, null, text)
    return previewPages([...catalog.groups, group])
  }
  const linked = discover('[Notes](Notes.md)')
  assert.equal(linked.get('/games/new/guide/more/').doc.title, 'History')
  assert.equal(linked.get('/games/new/first/guide/map/').version, version)
  const removed = discover('[Top](#top)')
  assert.equal(removed.size, linked.size - 2)
  assert(!removed.has('/games/new/guide/more/'))
  assert(removed.has('/games/new/first/guide/map/'))
  assert.throws(() => previewPages([group, group]), /duplicate preview route.*new/)
})

test('page copy distinguishes editions of the same game and uses only recorded facts', () => {
  const library = pageCopy({ groups: [game] })
  assert.equal(library.title, 'Slop Games · Game library')
  assert.match(library.label, /arcade of AI-made games/)
  const comparison = pageCopy({ group: game })
  assert.match(comparison.title, /Gotta Prompt Them All · Compare four versions · Slop Games/)
  assert(comparison.description.includes(game.summary))
  const editions = game.versions.map(version => pageCopy({ group: game, version }))
  for (const field of ['title', 'description'])
    assert.equal(new Set([library, comparison, ...editions].map(page => page[field])).size, editions.length + 2)
  assert.equal(editions[0].title, 'GB Studio · Gotta Prompt Them All · Slop Games')
  assert.equal(editions[1].label, 'Game Boy Color')
  assert.match(editions[2].title, /Astra 6.2 One-shot/)
  assert.match(editions[3].title, /Astra 6.3 Persistent/)
  assert.equal(editions[3].description, game.versions[3].summary)
  const version = { name: 'Ada’s build', platform: 'Web', summary: 'Can A & B win?' }
  const group = { title: 'Cats & "Dogs" <3', versions: [version, game.versions[0]] }
  const copy = pageCopy({ group, version })
  // Leave escaping to the output format. HTML and Pango each escape once.
  assert.equal(copy.title, 'Ada’s build · Cats & "Dogs" <3 · Slop Games')
  assert.equal(copy.description, version.summary)
  assert.equal(copy.label, 'Web')
})

test('a full library card names only the four games whose artwork fits', () => {
  const media = new Map(catalog.media)
  const others = ['Tiles', 'Pinball', 'Pirates', 'Race'].map(title => {
    const path = '/games/' + title.toLowerCase() + '/'
    const preview = path + 'cover.png'
    media.set(title + '.png', preview)
    const version = { ...game.versions[0], path: path + 'gb-studio/', preview }
    return { title, path, versions: [version], journal: { docs: [] }, summary: 'Play ' + title }
  })
  const groups = [game, ...others]
  assert.deepEqual(pageCopy({ groups }), pageCopy({ groups: [game] }))
  const home = resolvePreviews({ groups, media }).get('/')
  assert.deepEqual(home.art.map(shot => shot.source.split('/').at(-1)), ['mission.png', 'Tiles.png', 'Pinball.png', 'Pirates.png'])
  assert.equal(home.alt, 'The gold Slop Games controller with gameplay from Gotta Prompt Them All, Tiles, Pinball, and Pirates.')
})

test('document copy uses plain headings, readable prose and contextual fallbacks', t => {
  const root = mkdtempSync(join(tmpdir(), 'guide-'))
  t.after(() => rmSync(root, { recursive: true, force: true }))
  const manual = { readme: 'README.md', path: '/games/new/', versions: [] }
  const read = (text, name = 'new-tactics.md') => {
    writeFileSync(join(root, name), text)
    return renderManual(root, manual, path => path, '[More](' + name + ')').docs[0]
  }
  writeFileSync(join(root, 'art.png'), '')
  const doc = read([
    '# **Maps** &amp; _routes_', '<!-- private -->', '![skip](art.png)', '~~~sh\n./start\n~~~',
    'Run `python3 -m http.server`.', '[Launch](http://localhost:8080/)', '`./play.command`',
    'Find **Kit** &amp; [Pip](https://example.org) on the\n`A` line. ~~Wrong.~~',
  ].join('\n\n'))
  assert.equal(doc.subject, 'Maps & routes')
  assert.equal(doc.summary, 'Find Kit & Pip on the A line.')
  assert.match(doc.html, /http.server/)
  for (const input of ['', '<!-- note -->', '~~~\nrun\n~~~', 'python3 -m http.server',
    'Run `./start` here.', 'pnpm dev', 'node demo.js']) {
    const copy = pageCopy({ group: game, doc: read(input) })
    assert.match(copy.title, /New tactics · Gotta Prompt Them All/)
    assert.equal(copy.description, 'Read “New tactics” for Gotta Prompt Them All.')
  }
  assert.equal(read('MIT License\n\nCopyright', 'LICENSE').subject, 'MIT license')
  assert.equal(read('Sample', 'NOTICE.txt').subject, 'Credits and notices')
  assert.equal(read('Learn to play.', 'new_tactics.txt').summary, 'Learn to play.')
})

test('each version guide describes its own subject and edition', () => {
  const guides = []
  const records = resolvePreviews(catalog)
  for (const [path, page] of previewPages([game])) if (page.doc && page.version) {
    const copy = records.get(path)
    assert(copy.title.includes(page.version.name))
    assert.doesNotMatch(copy.title, /\.txt|\.md|LICENSE/)
    assert.doesNotMatch(copy.description, /127\.0\.0|localhost|\.command|http.server|`|\]\(/)
    guides.push(copy)
  }
  for (const key of ['title', 'description'])
    assert.equal(new Set(guides.map(copy => copy[key])).size, 8)
  assert.match(guides.find(copy => copy.title.includes('ModRetro')).description, /GB Studio project format/)
  assert.match(guides.find(copy => copy.title.includes('San Faro')).description, /host the Godot build/)
})

test('editorial choices stay local, identify errors by route and leave the manual intact', () => {
  const doc = game.versions[1].guide.docs[0]
  const before = structuredClone(doc)
  const resolve = edit => resolvePreviews(catalog, { [doc.path]: edit }).get(doc.path)
  const alt = 'The player crosses a road in the Prompt District.'
  const record = resolve({ description: 'A new description.', image: 'art/soma.png', alt })
  assert.equal(record.description, 'A new description.')
  assert.equal(record.art[0].source, 'games/' + game.id + '/art/soma.png')
  assert.equal(record.alt, alt)
  assert.equal(resolve({ image: 'site:mascot.svg', alt: 'Gold controller' }).art[0].source, 'src/assets/mascot.svg')
  for (const [edit, reason] of [
    [{ image: 'art/soma.png' }, /alt/], [{ crop: [0, 0, 1, 2] }, /alt/],
    [{ description: '  ' }, /description/], [{ alt: ' ' }, /alt/],
    [{ image: 'art/gone.png', alt }, /missing/],
    ...['../other.png', '/tmp/test.png', 'site:../test.svg', 'https://example.org/a.png', 'catalog.json']
      .map(image => [{ image, alt }, /invalid local preview image/]),
  ]) assert.throws(() => resolve(edit), e => e.message.includes(doc.path) && reason.test(e.message))
  assert.deepEqual(doc, before)
})
