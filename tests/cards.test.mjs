import { test } from 'node:test'
import assert from 'node:assert/strict'
import { existsSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import sharp from 'sharp'
import { at, canvas, lettering, mascot, picture } from '../scripts/cards/draw.mjs'
import { renderCard } from '../scripts/cards/templates.mjs'
import { digest } from '../scripts/files.mjs'
import { library, publish } from '../scripts/library.mjs'
import { imagePath, resolvePreviews } from '../scripts/previews.mjs'
import { readPreviewIndex } from '../src/lib/share.mjs'

const catalog = library()
const group = catalog.groups.find(group => group.id === 'gotta-prompt-them-all')
const previews = resolvePreviews(catalog)
const pixels = source => sharp(source).removeAlpha().raw().toBuffer()

async function checkPng(image) {
  const meta = await sharp(image).metadata()
  assert.equal(meta.format, 'png')
  assert.equal(meta.width, 1200)
  assert.equal(meta.height, 630)
  assert.equal(meta.hasAlpha, false)
}

test('card typography fits long headings and treats markup as literal text', async () => {
  const text = await lettering('A very long name for the old town & the new <arcade>', 460, 240, 90, { wrap: true })
  assert(text.height > 90 && text.height <= 240)
  assert(text.width > 280 && text.width <= 460)
  const literal = await lettering('<b>Play</b>', 500, 60, 40)
  const plain = await lettering('Play', 500, 60, 40)
  assert(literal.width > 2 * plain.width)
  const brand = await mascot(96)
  const meta = await sharp(brand).metadata()
  assert.deepEqual([meta.width, meta.height], [96, 78])
  await checkPng(await canvas([at(text.input, 60, 120), at(brand, 1020, 60)]))
})

test('cartridge art keeps the whole capture and scales in native pixel blocks', async () => {
  for (const version of group.versions.filter(v => v.player === 'binjgb')) {
    const [shot] = previews.get(version.path).art
    const large = await picture(shot, 480, 432)
    assert((await pixels(large)).equals(await pixels(shot.source)))
    const small = await picture(shot, 320, 288)
    const native = await picture(shot, 160, 144)
    const expected = await sharp(native).resize(320, 288, { kernel: 'nearest' }).removeAlpha().raw().toBuffer()
    assert((await pixels(small)).equals(expected))
  }
})

test('only playable versions show the browser invitation and include it in the image alt text', async () => {
  const players = new Set(catalog.groups.flatMap(game => game.versions.map(version => version.path)))
  const action = 'Play in your browser'
  for (const [path, record] of previews) {
    assert.equal(record.action, players.has(path) ? action : undefined, path)
    assert.equal(record.alt.includes(action), players.has(path), path)
  }
  const player = previews.get(group.versions[0].path)
  const original = await renderCard(player)
  const changed = await renderCard({ ...player, action: 'Play now' })
  assert(!(await pixels(original)).equals(await pixels(changed)))
})

test('the library and games use the catalog captures, including small and large groups', async () => {
  for (const [path, record] of previews) if (record.template !== 'guide') {
    await checkPng(await renderCard(record))
    if (path === '/' || path === group.path) assert.equal(record.art.length, 4)
  }
  const art = previews.get(group.path).art
  assert.deepEqual(art.map(shot => shot.source.split('/').at(-1)), ['mission.png', 'soma.png', 'packet.png', 'hill.png'])
  const extra = { ...group.versions[0], name: 'Extra', path: group.path + 'extra/' }
  for (const n of [1, 2, 3, 5]) {
    const versions = n === 5 ? [extra, ...group.versions] : group.versions.slice(0, n)
    const records = resolvePreviews({ ...catalog, groups: [{ ...group, versions }] })
    if (n === 1) {
      assert(!records.has(group.path))
      const player = records.get(versions[0].path)
      assert.equal(player.heading, group.title)
      assert.equal(player.parent, undefined)
      assert.equal(player.action, 'Play in your browser')
      assert.equal(records.get('/').art.length, 1)
      const withoutInvite = await renderCard({ ...player, action: 'Play now' })
      const card = await renderCard(player)
      await checkPng(card)
      assert(!(await pixels(card)).equals(await pixels(withoutInvite)))
      continue
    }
    const comparison = records.get(group.path)
    assert.equal(comparison.art.length, Math.min(n, 4))
    assert.equal(records.get('/').art.length, comparison.art.length)
    if (n === 5) {
      assert.match(comparison.label, /five versions/)
      assert.equal(records.get('/').label, previews.get('/').label)
      assert.deepEqual(comparison.art.map(shot => shot.source), art.map(shot => shot.source))
    }
    await checkPng(await renderCard(comparison))
  }
})

test('each guide has its own artwork and a new journal guide can use the cover', async () => {
  const digests = new Set()
  for (const [path, record] of previews) if (group.versions.some(v => path.startsWith(v.path + 'guide/'))) {
    assert(record.parent && record.alt && record.heading, path)
    if (path.endsWith('/assets-art/')) assert.match(record.art[0].source, /maps\/mission\.jpg$/)
    if (path.endsWith('/docs-art/')) assert.match(record.art[0].source, /art\/homeward\.png$/)
    const image = await renderCard(record)
    await checkPng(image)
    digests.add(digest(await pixels(image)))
  }
  assert.equal(digests.size, 8)
  const path = group.path + 'guide/notes/'
  const doc = { path, subject: 'Editor’s notes', summary: 'How we compared the games.' }
  const journal = { docs: [doc] }
  const records = resolvePreviews({ ...catalog, groups: [{ ...group, journal }] })
  const guide = records.get(path)
  assert.equal(guide.parent, group.title)
  assert.match(guide.alt, /Editor’s notes/)
  assert.equal(catalog.media.get(guide.art[0].source), group.artwork)
  await checkPng(await renderCard(guide))
})

test('publisher keeps a private index, updates only changed cards and cleans retired files', async t => {
  const work = mkdtempSync(join(tmpdir(), 'preview-publish-'))
  t.after(() => rmSync(work, { recursive: true, force: true }))
  const root = join(work, 'site-public')
  const version = structuredClone(group.versions[0])
  const doc = { path: version.path + 'guide/controls/', subject: 'Controls' }
  version.guide.docs.push(doc)
  const media = new Map([...catalog.media].filter(([, url]) => url === version.preview))
  const sample = { groups: [{ ...group, journal: { docs: [] }, versions: [version] }], media }
  async function refresh() {
    await publish(sample, work)
    const index = readPreviewIndex(work)
    assert(!existsSync(join(root, 'previews.json')))
    assert.doesNotMatch(JSON.stringify(index), /mission\.png|src\/assets/)
    assert.deepEqual(readdirSync(join(root, 'og')).sort(), Object.values(index).map(r => r.image.slice(4)).sort())
    for (const [path, { image }] of Object.entries(index)) {
      assert(image.startsWith('/og/'))
      assert.equal(imagePath(path, readFileSync(join(root, image))), image)
    }
    return index
  }
  const first = await refresh()
  writeFileSync(join(root, 'og', 'stale.png'), '')
  assert.deepEqual(await refresh(), first)
  doc.subject = 'Game controls'
  const second = await refresh()
  assert.notEqual(first[doc.path].image, second[doc.path].image)
  assert(!Object.hasOwn(first, group.path))
  for (const path of ['/', version.path]) assert.deepEqual(first[path], second[path])
  version.guide.docs.pop()
  const third = await refresh()
  assert(!third[doc.path])
  assert(!existsSync(join(root, second[doc.path].image)))
})
