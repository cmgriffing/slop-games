import { test } from 'node:test'
import { strict as assert } from 'node:assert'
import { execFileSync } from 'node:child_process'
import { mkdtempSync, rmSync, truncateSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { tmpdir } from 'node:os'
import { checkIndex } from '../scripts/check-lfs.mjs'
import { readAsset, pointerPrefix } from '../scripts/files.mjs'

test('Git size policy checks the index, tracked pointer and local LFS object', t => {
  const cwd = mkdtempSync(join(tmpdir(), 'slop-lfs-'))
  t.after(() => rmSync(cwd, { recursive: true, force: true }))
  const git = (...args) => execFileSync('git', args, { cwd, encoding: 'utf8' })
  git('init', '-q', '--object-format=sha256')
  git('lfs', 'install', '--local', '--skip-repo')
  const name = 'large asset'
  const file = join(cwd, name)
  writeFileSync(file, '')
  truncateSync(file, 50_000_000)
  git('add', name)
  checkIndex(cwd)
  truncateSync(file, 50_000_001)
  git('add', name)
  assert.throws(() => checkIndex(cwd), /large asset.*50000001.*git lfs track --filename/)
  git('lfs', 'track', '--filename', name)
  git('add', '--renormalize', name)
  assert.throws(() => checkIndex(cwd), /staged tracking rule/)
  git('add', '.gitattributes')
  assert.match(git('lfs', 'ls-files'), /large asset/)
  checkIndex(cwd)
  writeFileSync(file, pointerPrefix + '\n')
  assert.throws(() => readAsset(file), /large asset.*unresolved Git LFS/)
  assert.throws(() => checkIndex(cwd), /unresolved Git LFS/)
})
