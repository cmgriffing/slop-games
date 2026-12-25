import { test } from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { readFileSync, unlinkSync, writeFileSync } from 'node:fs'
import { unzipSync } from 'fflate'
import { library } from '../scripts/library.mjs'
import { resolvePreviews } from '../scripts/previews.mjs'
import { coverPath, hasComparison, readCatalogs } from '../src/lib/catalog.mjs'
import { addVersion, first, gameRoot, journal, puzzle, second, withCollection } from './collection-fixture.mjs'

test('one cover per game, with stable player paths as a second version arrives', () => withCollection(() => {
  const groups = readCatalogs()
  assert.equal(groups.length, 2)
  const original = groups.find(game => game.id === 'gotta-prompt-them-all')
  const standalone = groups.find(game => game.id === puzzle)
  assert.equal(original.versions.length, 4)
  assert.equal(standalone.versions.length, 1)
  assert(hasComparison(original))
  assert(!hasComparison(standalone))
  assert.equal(coverPath(original), '/games/gotta-prompt-them-all/')
  assert.equal(coverPath(standalone), '/games/switchboard/gb-studio/')
  assert.equal(standalone.versions[0].id, original.versions[0].id)
  assert.notEqual(standalone.versions[0].path, original.versions[0].path)
  addVersion(second)
  const updated = readCatalogs().find(game => game.id === puzzle)
  assert(hasComparison(updated))
  assert.equal(coverPath(updated), '/games/switchboard/')
  assert.deepEqual(updated.versions.map(v => v.id), [first, second])
  assert.deepEqual(updated.versions[0], standalone.versions[0])
}))

test('journals can be absent or partial, but supplied paths and project files must be valid', () => withCollection(() => {
  const read = () => library().groups.find(g => g.id === puzzle)
  const notes = gameRoot + '/README.md'
  const manual = gameRoot + '/' + first + '/README.md'
  const release = 'releases/' + puzzle + '/' + first + '/release.json'
  const empty = { html: '', docs: [], plainText: '' }
  unlinkSync(notes)
  assert.deepEqual(read().journal, empty)
  for (const text of ['', '<!-- reserved -->\n# Prompt\n\n## Notes\n']) {
    writeFileSync(notes, text)
    assert.deepEqual(read().journal, empty)
  }
  writeFileSync(notes, '## Original prompt\n\n## Notes\n\nOnly notes.')
  const partial = read().journal
  assert.match(partial.html, /Only notes/)
  assert.doesNotMatch(partial.html, /Original prompt/)
  writeFileSync(notes, journal)
  const full = read().journal
  assert.match(full.html, /Original prompt[\s\S]*Try the corner/)
  assert.equal(full.docs.length, 1)
  writeFileSync(notes, '[Bad](missing.md)')
  assert.throws(read, /switchboard README.md: broken relative link missing.md/)
  unlinkSync(notes)
  writeFileSync(manual, '![Bad](missing.png)')
  assert.throws(read, /gb-studio README.md: broken relative link missing.png/)
  unlinkSync(manual)
  assert.throws(read, /gb-studio readme: missing/)
  writeFileSync(manual, '# Manual')
  const manifest = JSON.parse(readFileSync(release))
  writeFileSync(release, JSON.stringify({ ...manifest, group: 'gotta-prompt-them-all' }))
  assert.throws(read, /gb-studio: group mismatch/)
}))

test('the original release tool only selects sources from its own game', () => withCollection(() => {
  addVersion(second)
  const before = readCatalogs().find(g => g.id === puzzle)
  const help = execFileSync('python3', ['scripts/release.py', '--help'], { encoding: 'utf8' })
  assert.doesNotMatch(help, /remix/)
  execFileSync('python3', ['scripts/release.py', first])
  const groups = readCatalogs()
  assert.deepEqual(groups.find(g => g.id === puzzle), before)
  for (const game of groups) {
    const version = game.versions.find(v => v.id === first)
    const { entry, downloads } = version.release
    const root = 'releases/' + game.id + '/'
    const player = readFileSync(root + entry.path, 'utf8')
    assert(player.includes('"key":"slop-games/' + game.id + '/' + first + '"'))
    const source = unzipSync(readFileSync(root + downloads.find(d => d.kind === 'source').path))
    assert(Buffer.from(source['README.md']).equals(readFileSync('games/' + game.id + '/' + first + '/README.md')))
    assert(Buffer.from(source['CREDITS.txt']).toString().includes(version.release.revision))
  }
}))

test('the player owns standalone notes and previews until a comparison is needed', () => withCollection(() => {
  const catalog = library()
  const game = catalog.groups.find(g => g.id === puzzle)
  const [version] = game.versions
  const { journal } = game
  const [notes] = journal.docs
  const [hints] = version.guide.docs
  assert.equal(notes.path, game.path + 'guide/notes-wiring/')
  assert.equal(hints.path, version.path + 'guide/docs-hints/')
  assert.match(journal.html, /<h2 id="journal-original-prompt">/)
  assert.match(journal.html, /id="journal-switches"/)
  assert.match(journal.html, /href="#journal-switches-1"/)
  assert.match(journal.html, /id="journal-switches-1"/)
  assert.match(version.guide.html, /id="switches"/)
  assert.match(version.guide.html, /href="#switches"/)
  assert(journal.html.includes('href="' + version.path + '#switches"'))
  assert(journal.html.includes('src="' + catalog.media.get(gameRoot + '/board.png') + '"'))
  assert(version.guide.html.includes('src="' + catalog.media.get(gameRoot + '/' + first + '/tile.png') + '"'))
  assert(notes.html.includes('href="' + version.path + '#journal"'))
  assert(notes.html.includes('href="' + version.path + '#journal-switches-1"'))
  assert(hints.html.includes('href="' + version.path + '#switches"'))
  const records = resolvePreviews(catalog)
  assert(!records.has(game.path))
  const player = records.get(version.path)
  assert.equal(player.heading, game.title)
  assert(player.description.includes(game.summary))
  assert.match(player.alt, /Play in your browser.*Switchboard/)
  for (const { path } of [version, notes, hints]) {
    const record = records.get(path)
    assert(record.title.includes(game.title))
    assert.doesNotMatch(JSON.stringify(record), /Compare|Original circuit/)
  }
  const home = records.get('/')
  assert.deepEqual(home.art.map(shot => shot.source.split('/').at(-1)), ['mission.png', 'board.png', 'soma.png', 'packet.png'])
  assert.equal(home.alt, 'The gold Slop Games controller with gameplay from Gotta Prompt Them All and Switchboard.')
  addVersion(second)
  const changed = library()
  const after = resolvePreviews(changed)
  assert.match(after.get(game.path).label, /Compare two versions/)
  assert.match(after.get(version.path).title, /Original circuit/)
  assert.match(after.get(hints.path).title, /Original circuit/)
  const [moved] = changed.groups.find(g => g.id === puzzle).journal.docs
  assert.equal(moved.path, notes.path)
  assert(moved.html.includes('href="' + game.path + '#journal-switches-1"'))
  assert(moved.html.includes('href="' + game.path + '#journal"'))
  assert.deepEqual(after.get('/'), home)
}))
