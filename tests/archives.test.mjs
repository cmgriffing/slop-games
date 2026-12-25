import { test } from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { join } from 'node:path'
import { unzipSync } from 'fflate'
import { digest, pointerPrefix } from '../scripts/files.mjs'
import { verifyRelease } from '../src/lib/release.mjs'
import inventory from '../archives/inventory.json' with { type: 'json' }

const group = 'gotta-prompt-them-all'
const root = 'releases/' + group
const get = path => readFileSync(join(root, path))
const readJson = path => JSON.parse(get(path))

for (const version of inventory.versions.filter(v => v.root === 'games/' + group + '/' + v.id)) {
  test(version.id + ' source and standalone downloads match the pinned release', () => {
    const player = version.id.startsWith('godot') ? 'godot' : 'binjgb'
    const release = verifyRelease(readJson(version.id + '/release.json'), { ...version, group, player }, root)
    const zip = kind => unzipSync(get(release.downloads.find(d => d.kind === kind).path))
    const source = zip('source')
    const web = zip('web')
    const folder = version.id === 'modretro' ? 'outputs/' + group + '/' : ''
    const text = data => Buffer.from(data).toString('utf8')
    for (const archive of [source, web]) {
      for (const notice of release.notices) {
        const path = notice.path.slice(version.id.length + 1)
        assert.equal(digest(archive[path]), notice.sha256, path)
      }
      assert(text(archive['CREDITS.txt']).includes(version.revision))
      for (const [path, data] of Object.entries(archive)) {
        assert.doesNotMatch(path, /(^|\/)(?:\.{1,2}|\.godot|__pycache__|save-states|.*\.debug)(?:\/|$)|\.(?:pyc|gbstate\.json|bundle|sav|log|noi|zip)$/)
        assert(!text(data.subarray(0, 100)).startsWith(pointerPrefix))
        if (/\.(txt|md|py|js|json|html|gd|gbsres|c|cfg)$/.test(path))
          assert.doesNotMatch(text(data), /\/(?:Users|Volumes|private\/var|home)\/[\w.-]+\//, path)
      }
    }
    for (const path of ['README.md', 'LICENSE', player === 'godot' ? 'project.godot' : 'project.gbsproj']) {
      assert.equal(digest(source[folder + path]), digest(readFileSync(join(version.root, folder, path))))
    }
    assert(text(web['PLAY.txt']).includes('http.server'))
    assert.equal(digest(web['README.md']), digest(source[folder + 'README.md']))
    for (const asset of release.assets) {
      assert.equal(digest(web[asset.name]), (asset.decoded ?? asset).sha256, asset.name)
    }
    const entry = text(web['index.html'])
    assert(entry.includes('"standalone":true'))
    assert(entry.includes('slop-games/' + group + '/' + version.id))
    if (version.id === 'modretro') {
      assert.equal(digest(web['README.txt']), digest(source[folder + 'README.txt']))
      assert.equal(JSON.parse(text(source[folder + 'playtest-report.json'])).playtest.observedChecks, 24)
    }
    if (player === 'godot') {
      assert(get(release.assets.find(f => f.name === 'index.wasm').path).length < 26_214_400)
      assert.equal(release.downloads.length, 2)
      assert(Buffer.from(web['index.pck']).includes(version.id.includes('oneshot') ? 'data/models.json' : 'game/main'))
    }
  })
}

test('native and browser cartridges match their original roles', () => {
  for (const id of ['gb-studio', 'modretro']) {
    const manifest = readJson(id + '/release.json')
    const native = get(manifest.downloads.find(d => d.kind === 'rom').path)
    const web = get(manifest.assets.find(a => a.name === 'game.gbc').path)
    assert.equal(native.length, 131072)
    if (id === 'gb-studio') {
      assert(native.equals(web))
      assert(native.equals(readFileSync('games/' + group + '/gb-studio/build/GottaPrompt.gbc')))
    } else {
      const project = 'games/' + group + '/modretro/outputs/' + group
      const { nativeRom, playtest } = JSON.parse(readFileSync(project + '/playtest-report.json'))
      assert.equal(nativeRom.sha256, digest(native))
      assert.equal(playtest.romSha256, digest(native))
      assert.equal(playtest.completePlaythrough, true)
      assert.equal(playtest.checks.length, 24)
      assert.equal(playtest.finalVariables.find(v => v.name === 'Cash').value, 769)
      assert(web.equals(readFileSync(project + '/build/web/rom/' + group + '.gbc')))
      assert.equal(web.filter((value, index) => value !== native[index]).length, 6)
    }
  }
})
