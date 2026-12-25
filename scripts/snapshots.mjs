import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { lstatSync, mkdtempSync, readFileSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join, resolve } from 'node:path'

const digest = data => createHash('sha256').update(data).digest('hex')
export const git = (cwd, ...args) => execFileSync('git', args, { cwd, encoding: 'utf8' }).trimEnd()

// Read objects directly so filters, local edits and the checked-out branch can't affect provenance.
export function inventory(cwd, revision) {
  const entries = git(cwd, 'ls-tree', '-rz', revision).split('\0').filter(Boolean).map(line => {
    const [head, path] = line.split('\t')
    const [mode, type, oid] = head.split(' ')
    assert(type === 'blob' && ['100644', '100755'].includes(mode), 'Unsupported entry ' + path)
    return { path, mode, oid }
  })
  const batch = execFileSync('git', ['cat-file', '--batch'], {
    cwd, input: entries.map(e => e.oid + '\n').join(''), maxBuffer: 128 * 1024 * 1024,
  })
  let offset = 0
  return entries.map(({ path, mode, oid }) => {
    const end = batch.indexOf(10, offset)
    const [id, type, length] = batch.toString('ascii', offset, end).split(' ')
    assert(id === oid && type === 'blob', 'Invalid object ' + path)
    offset = end + 1 + Number(length) + 1
    return { path, mode, sha256: digest(batch.subarray(end + 1, offset - 1)) }
  })
}

export function verifyTree({ id, root, files }) {
  for (const { path, mode, sha256 } of files) {
    const file = join(root, path)
    const label = id + '/' + path
    const stat = lstatSync(file, { throwIfNoEntry: false })
    assert(stat?.isFile(), 'Missing file ' + label)
    assert.equal(stat.mode & 0o100 ? '100755' : '100644', mode, 'Executable mode changed ' + label)
    assert.equal(digest(readFileSync(file)), sha256, 'Content changed ' + label)
  }
}

export function verifyBundles({ repositories, versions }) {
  for (const { name, format, refs, bundle, sha256 } of repositories) {
    const dir = mkdtempSync(join(tmpdir(), 'slop-restore-'))
    try {
      assert.equal(digest(readFileSync(bundle)), sha256, 'Wrong bundle digest ' + bundle)
      git(dir, 'init', '--quiet', '--bare', '--object-format=' + format)
      git(dir, 'bundle', 'verify', resolve(bundle))
      git(dir, 'fetch', '--quiet', '--no-write-fetch-head', resolve(bundle), '+refs/*:refs/*')
      assert.equal(git(dir, 'show-ref'), refs.join('\n'), name + ' refs changed')
      git(dir, 'fsck', '--full', '--no-dangling')
      for (const v of versions.filter(v => v.repository === name)) {
        assert.equal(git(dir, 'rev-parse', v.ref), v.revision, v.id + ' revision mismatch')
        assert.deepEqual(inventory(dir, v.revision), v.files, v.id + ' restored tree mismatch')
        console.log('Restored', v.id, v.revision, v.files.length, 'files')
      }
    } finally {
      rmSync(dir, { recursive: true, force: true })
    }
  }
}

if (import.meta.main) {
  const record = JSON.parse(readFileSync('archives/inventory.json', 'utf8'))
  if (process.argv.includes('--restore')) verifyBundles(record)
  else for (const version of record.versions) {
    verifyTree(version)
    console.log('Matched', version.id, version.files.length, 'files')
  }
}
