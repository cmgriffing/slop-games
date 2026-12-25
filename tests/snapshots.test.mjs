import { test } from 'node:test'
import assert from 'node:assert/strict'
import { chmodSync, copyFileSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { tmpdir } from 'node:os'
import { verifyTree } from '../scripts/snapshots.mjs'
import inventory from '../archives/inventory.json' with { type: 'json' }

test('snapshot check finds omissions, edited assets and lost launcher permissions', t => {
  const project = inventory.versions.find(v => v.root === 'games/gotta-prompt-them-all/godot-astra-6-3-persistent')
  const root = mkdtempSync(join(tmpdir(), 'damage-'))
  t.after(() => rmSync(root, { recursive: true, force: true }))
  const launcher = project.files.find(f => f.path === 'play.command')
  const file = join(root, launcher.path)
  const check = () => verifyTree({ ...project, root, files: [launcher] })
  assert.throws(check, /Missing file godot-astra-6-3-persistent\/play.command/)
  copyFileSync(join(project.root, launcher.path), file)
  check()
  chmodSync(file, 0o644)
  assert.throws(check, /Executable mode changed godot-astra-6-3-persistent\/play.command/)
  chmodSync(file, 0o755)
  writeFileSync(file, 'corruption')
  assert.throws(check, /Content changed godot-astra-6-3-persistent\/play.command/)
})
