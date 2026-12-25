import { isDeepStrictEqual } from "node:util"
import { readFileSync } from 'node:fs'
import { basename, join } from 'node:path'
import { gunzipSync } from 'node:zlib'
import { z } from 'zod'
import { digest, readAsset } from '../../scripts/files.mjs'
import { PAGES_LIMIT } from './transfer.mjs'

export const slug = z.string().regex(/^[a-z0-9]+(?:-[a-z0-9]+)*$/)
export const localPath = z.string().regex(/^(?!.*(?:^|\/)\.{1,2}(?:\/|$))[a-zA-Z0-9_][a-zA-Z0-9._/-]*$/)
export const playerType = z.enum(['binjgb', 'godot'])
const file = z.strictObject({
  path: localPath, bytes: z.int().positive(), sha256: z.string().regex(/^[a-f0-9]{64}$/),
})
export const releaseSchema = z.strictObject({
  group: slug, id: slug, revision: z.string().regex(/^(?:[a-f0-9]{40}|[a-f0-9]{64})$/),
  player: playerType, runtime: z.string().trim().min(1),
  compatibility: z.array(z.string().trim().min(1)).nonempty(),
  entry: file,
  assets: z.array(file.extend({ name: localPath, decoded: file.optional() })).nonempty(),
  notices: z.array(file).nonempty(),
  downloads: z.array(file.extend({ kind: z.enum(['source', 'web', 'rom', 'desktop']) })).nonempty(),
})

export function launchBytes(release) {
  const distinct = new Map([release.entry, ...release.assets].map(f => [f.path, f.bytes]))
  return [...distinct.values()].reduce((sum, bytes) => sum + bytes, 0)
}

export const releaseFiles = release => [
  release.entry, ...release.assets, ...release.notices, ...release.downloads,
]

function expect(ok, message) {
  if (!ok) throw new Error(message)
}

function matchFile(file, bytes) {
  expect(bytes.length === file.bytes, file.path + ' size mismatch')
  expect(digest(bytes) === file.sha256, file.path + ' SHA-256 mismatch')
}

export function verifyRelease(raw, version, root) {
  const { id, group, player, revision } = version
  try {
    const release = releaseSchema.parse(raw)
    for (const [key, value] of Object.entries({ id, group, player, revision })) {
      expect(release[key] === value, key + ' mismatch in release manifest')
    }
    const prefix = id + '/'
    expect(release.entry.path === prefix + 'index.html' && release.entry.bytes <= PAGES_LIMIT,
      'invalid release entry point')
    const names = player === 'godot'
      ? ['index.js', 'index.wasm', 'index.pck', 'index.audio.worklet.js', 'index.audio.position.worklet.js']
      : ['cartridge.js', 'binjgb.js', 'binjgb.wasm', 'game.gbc']
    const kinds = player === 'binjgb' ? ['source', 'web', 'rom'] : ['source', 'web']
    const requiredNotices = ['CREDITS.txt', 'Licenses/LICENSE.txt', player === 'godot' ? 'Licenses/Godot.txt' : 'Licenses/Binjgb.txt']
    for (const name of names) expect(release.assets.some(f => f.name === name), 'missing launch asset ' + name)
    for (const name of requiredNotices) expect(release.notices.some(f => f.path === prefix + name), 'missing notice ' + name)
    for (const kind of kinds) expect(release.downloads.some(f => f.kind === kind), 'missing ' + kind + ' download')
    for (const item of release.downloads) {
      expect(item.path.startsWith(prefix + id + '-') && item.path.endsWith(item.kind === 'rom' ? '.gbc' : '.zip'),
        'wrong download filename ' + item.path)
    }
    const seen = new Set()
    for (const item of releaseFiles(release)) {
      const shared = 'name' in item && item.path.startsWith('shared/' + item.sha256.slice(0, 16) + '/')
      expect(shared || item.path.startsWith(prefix), 'foreign path ' + item.path)
      expect(!seen.has(item.path), 'duplicate file ' + item.path)
      seen.add(item.path)
      const data = readAsset(join(root, item.path))
      matchFile(item, data)
      if ('name' in item) {
        expect(basename(item.path) === item.name + (item.decoded ? '.gz.bin' : ''), 'wrong runtime path ' + item.path)
        if (item.decoded) matchFile(item.decoded, gunzipSync(data))
      }
    }
    const html = readFileSync(join(root, release.entry.path), 'utf8')
    const embedded = JSON.parse(html.match(/<script id="release" type="application\/json">(.*?)<\/script>/)?.[1] || '{}')
    expect(!embedded.standalone, 'standalone shell used on the site')
    expect(embedded.key === 'slop-games/' + group + '/' + id && embedded.player === player, 'wrong player or save key')
    const assets = release.assets.map(f => ({ ...f, path: '../' + f.path }))
    expect(isDeepStrictEqual(embedded.assets, assets), 'entry point references stale launch assets')
    return release
  } catch (error) {
    throw new Error(group + '/' + id + ': ' + error.message, { cause: error })
  }
}
