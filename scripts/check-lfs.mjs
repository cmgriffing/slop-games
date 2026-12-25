import { execFileSync } from 'node:child_process'
import { join } from 'node:path'
import { digest, LFS_LIMIT, pointerPrefix, readAsset } from './files.mjs'

// Check index objects, including partially staged files. A clean filter in the
// working tree alone is no guarantee that the object staged for commit is small.
export function checkIndex(cwd = '.') {
  const git = (args, input) => execFileSync('git', args, { cwd, input, encoding: 'utf8', maxBuffer: 32 << 20 })
  const rows = git(['ls-files', '--stage', '-z']).split('\0').filter(Boolean).map(row => {
    const end = row.indexOf('\t')
    const [, oid, stage] = row.slice(0, end).split(' ')
    if (stage !== '0') throw new Error('Unresolved merge: ' + row.slice(end + 1))
    return { path: row.slice(end + 1), oid }
  })
  if (!rows.length) return
  const sizes = git(['cat-file', '--batch-check=%(objectsize)'], rows.map(r => r.oid + '\n').join('')).trim().split('\n')
  const attrs = git(['check-attr', '--cached', '-z', '--stdin', 'filter'], rows.map(r => r.path + '\0').join('')).split('\0')
  const small = rows.filter((row, index) => {
    const size = Number(sizes[index])
    if (!Number.isSafeInteger(size)) throw new Error('Cannot determine staged size for ' + row.path)
    row.tracked = attrs[index * 3 + 2] === 'lfs'
    if (size > LFS_LIMIT || (row.tracked && size > 1024)) fail(row.path, 'normal Git blob of ' + size + ' bytes')
    return size <= 1024
  })
  if (!small.length) return
  const blobs = execFileSync('git', ['cat-file', '--batch'], {
    cwd, input: small.map(row => row.oid + '\n').join(''), maxBuffer: 32 << 20,
  })
  let offset = 0
  let media
  for (const { path, tracked } of small) {
    const end = blobs.indexOf(10, offset)
    const length = Number(blobs.toString('ascii', offset, end).split(' ')[2])
    const text = blobs.toString('utf8', end + 1, end + 1 + length)
    offset = end + length + 2
    if (!tracked && !text.startsWith(pointerPrefix)) continue
    const match = text.match(/^version https:\/\/git-lfs.github.com\/spec\/v1\noid sha256:([0-9a-f]{64})\nsize (\d+)\n$/)
    if (!match || !tracked) fail(path, 'missing LFS pointer or staged tracking rule')
    const [, hash, size] = match
    media ??= git(['lfs', 'env']).match(/^LocalMediaDir=(.+)$/m)?.[1]
    const object = join(media, hash.slice(0, 2), hash.slice(2, 4), hash)
    for (const file of [object, join(cwd, path)]) {
      let bytes
      try { bytes = readAsset(file) } catch (error) { throw new Error(path + ': ' + error.message) }
      if (bytes.length !== Number(size) || digest(bytes) !== hash) fail(path, 'LFS data mismatch')
    }
  }
}

function fail(path, reason) {
  throw new Error(path + ': ' + reason + '. Run git lfs track --filename "' + path +
    '" and stage .gitattributes and the asset again.')
}

if (import.meta.main) {
  checkIndex()
  console.log('Git index and local LFS objects verified.')
}
