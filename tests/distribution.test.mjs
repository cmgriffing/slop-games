import { test } from 'node:test'
import assert from 'node:assert/strict'
import { mkdtempSync, readFileSync, rmSync, truncateSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { tmpdir } from 'node:os'
import { checkOutput, publishFile } from '../scripts/distribution.mjs'
import { digest } from '../scripts/files.mjs'
import { launchBytes, verifyRelease } from '../src/lib/release.mjs'
import { PAGES_LIMIT, partsFor, receive } from '../src/lib/transfer.mjs'

const root = 'releases/gotta-prompt-them-all'
const mod = JSON.parse(readFileSync(root + '/modretro/release.json', 'utf8'))

function scratch(t) {
  const dir = mkdtempSync(join(tmpdir(), 'slop-check-'))
  t.after(() => rmSync(dir, { recursive: true, force: true }))
  return dir
}

test('manifest is bound to this version, local assets, notices, and actual bytes', t => {
  verifyRelease(mod, mod, root)
  assert.throws(() => verifyRelease(mod, mod, scratch(t)), /modretro.*ENOENT/)
  for (const [mutate, error] of [
    [m => m.revision = '0'.repeat(40), /revision mismatch/],
    [m => m.entry.path = 'modretro/other.html', /entry point/],
    [m => m.assets[0].bytes++, /game.gbc size mismatch/],
    [m => m.downloads[0].sha256 = 'f'.repeat(64), /source.zip SHA-256 mismatch/],
    [m => m.assets.shift(), /missing launch asset/],
    [m => m.notices.pop(), /missing notice/],
    [m => m.downloads.pop(), /missing rom/],
    [m => m.assets[0].path = 'modretro/../other.gbc', /path/],
  ]) {
    const changed = structuredClone(mod)
    mutate(changed)
    assert.throws(() => verifyRelease(changed, mod, root), error)
  }
  assert.equal(launchBytes(mod), launchBytes({ ...mod, assets: mod.assets.concat(mod.assets) }))
})

test('Pages accepts the exact cap, rejects excess bytes and private output', t => {
  const dir = scratch(t)
  const file = join(dir, 'payload')
  writeFileSync(file, '')
  truncateSync(file, PAGES_LIMIT)
  assert.equal(checkOutput(dir).largest.bytes, 26_214_400)
  truncateSync(file, PAGES_LIMIT + 1)
  assert.throws(() => checkOutput(dir), /payload exceeds 25 MiB/)
  truncateSync(file, 0)
  assert.throws(() => checkOutput(dir, new Set(['payload', 'index.html'])), /Missing site output: index.html/)
  writeFileSync(join(dir, 'manual.html'), '/Users/example/project')
  assert.throws(() => checkOutput(dir), /Private path.*manual.html/)
  writeFileSync(join(dir, 'manual.html'), '')
  writeFileSync(join(dir, 'recovery.bundle'), '')
  assert.throws(() => checkOutput(dir), /recovery.bundle/)
})

test('real-sized ordered parts reconstruct exact bytes and reject damaged data', async t => {
  const dir = scratch(t)
  const fixture = Buffer.alloc(PAGES_LIMIT + 17, 119)
  fixture.fill(37, PAGES_LIMIT)
  publishFile(dir, 'large.zip', fixture)
  const file = { path: 'large.zip', bytes: fixture.length, sha256: digest(fixture) }
  assert.deepEqual(partsFor(file.path, file.bytes).map(p => p.bytes), [PAGES_LIMIT, 17])
  t.mock.method(globalThis, 'fetch', async path => new Response(readFileSync(join(dir, path))))
  let loaded = 0
  const data = await receive(file, n => { loaded += n })
  assert.equal(loaded, file.bytes)
  assert(Buffer.from(data).equals(fixture))
  // An extracted web archive has complete files even above the hosting cap.
  writeFileSync(join(dir, file.path), fixture)
  const whole = await receive(file, () => {}, undefined, Infinity)
  assert(Buffer.from(whole).equals(fixture))
  writeFileSync(join(dir, 'large.zip.part002'), Buffer.alloc(17))
  await assert.rejects(receive(file, () => {}), /Integrity check failed/)
})
