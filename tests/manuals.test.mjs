import { test } from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { unzipSync } from 'fflate'
import { library } from '../scripts/library.mjs'
import { renderManual } from '../src/lib/manuals.mjs'

const group = library().groups.find(g => g.id === 'gotta-prompt-them-all')
const root = 'games/' + group.id
const journal = text => renderManual(root, { ...group, readme: 'README.md' }, path => path, text).html

test('the journal omits empty headings, keeps owner text and can link to a version', () => {
  const stub = '## Original prompt\n\n<!-- reserved -->\n\n## Experiment notes\n'
  assert.equal(journal(stub), '')
  const partial = journal(stub + 'A **test** note.')
  assert.doesNotMatch(partial, /Original prompt/)
  assert.match(partial, /A <strong>test<\/strong> note\./)
  const both = journal('## Original prompt\n\n> A & B.\n\n## Experiment notes\n\n[Read](gb-studio/README.md)')
  assert.match(both, /Original prompt[\s\S]*A &amp; B\.[\s\S]*Experiment notes/)
  assert(both.includes('href="' + group.path + 'gb-studio/#manual"'))
  assert.throws(() => journal('[Bad](../secret.md)'), /broken relative link/)
})

test('every rebuild reads the selected manual from disk', t => {
  const dir = mkdtempSync(join(tmpdir(), 'manual-'))
  t.after(() => rmSync(dir, { recursive: true, force: true }))
  const readme = 'README.md'
  const render = () => renderManual(dir, { release: {}, readme, path: '/demo/' }, () => {}).html
  writeFileSync(join(dir, readme), '# Original')
  assert.match(render(), /<h2 id="original">Original/)
  writeFileSync(join(dir, readme), '# Revised\n\n[Local](http://localhost:8000/)')
  assert.match(render(), /<h2 id="revised">Revised/)
  assert.doesNotMatch(render(), /href="http:\/\/localhost/)
  assert.match(render(), /Local example/)
})

test('embedded headings leave player anchors intact and guides have a single page title', t => {
  const dir = mkdtempSync(join(tmpdir(), 'headings-'))
  t.after(() => rmSync(dir, { recursive: true, force: true }))
  writeFileSync(join(dir, 'Notes.md'), '## Setup\n\nA detail.')
  writeFileSync(join(dir, 'More.md'), '# One\n\n# Two')
  const manual = { release: {}, readme: 'README.md', path: '/games/example/first/' }
  const { html, docs } = renderManual(dir, manual, null,
    '# Manual\n\n## Downloads\n\n[Files](#downloads) [Notes](Notes.md) [More](More.md)')
  assert.match(html, /<h2 id="manual-1">Manual/)
  assert.match(html, /<h3 id="downloads-1">Downloads/)
  assert.match(html, /href="#downloads"/)
  for (const doc of docs) assert.equal(doc.html.match(/<h1[ >]/g).length, 1)
})

test('manual source links point inside the corresponding downloadable ZIP', () => {
  for (const version of group.versions) {
    const { guide, release } = version
    const file = release.downloads.find(item => item.kind === 'source')
    const entries = Object.keys(unzipSync(readFileSync(join('releases', group.id, file.path))))
    for (const { html } of [guide, ...guide.docs]) {
      for (const [, path] of html.matchAll(/<small>Source ZIP · (.*?)(?: \(summary\))?<\/small>/g)) {
        assert(entries.some(entry => entry === path || entry.startsWith(path + '/')), file.path + ': ' + path)
      }
    }
    if (version.id === 'modretro') {
      assert.equal(guide.plainText, readFileSync(join(root, version.id, version.manual), 'utf8'))
      assert.match(guide.html, /#cartridge-manual/)
    }
  }
})
