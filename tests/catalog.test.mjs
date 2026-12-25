import { test } from 'node:test'
import assert from 'node:assert/strict'
import { facts, parseCatalog, versionPaths } from '../src/lib/catalog.mjs'
import original from '../games/gotta-prompt-them-all/catalog.json' with { type: 'json' }

const withVersion = props => parseCatalog({ ...original, versions: [{ ...original.versions[0], ...props }] }).versions[0]
const details = experiment => facts(withVersion({ experiment }).experiment)

test('unknown experiment values disappear and recorded zeros survive', () => {
  const fields = ['model', 'reasoningEffort', 'executionMode', 'durationSeconds', 'tokens',
    'cost', 'skills', 'tools', 'created', 'assessment']
  for (const blank of [undefined, null, '', '  ']) {
    assert.deepEqual(details(blank), [])
    assert.deepEqual(details(Object.fromEntries(fields.map(name => [name, blank]))), [])
  }
  assert.deepEqual(details({ skills: [], tools: [], durationSeconds: 0, tokens: 0, cost: { amount: 0, currency: 'USD' } }),
    [['Duration', '0 seconds'], ['Tokens', '0'], ['Cost', '0 USD']])
  assert.equal(details({ model: 'A', reasoningEffort: 'high', executionMode: 'one-shot', durationSeconds: 9.2,
    tokens: 2500, cost: { amount: 0.12, currency: 'USD' }, skills: ['One'], tools: ['Two'],
    created: '2024-02-29', assessment: 'Loved the characters.' }).length, fields.length)
})

test('invalid measurements, lists, required fields and dates point to a version and field', () => {
  for (const [name, values] of Object.entries({
    durationSeconds: [-1, '3', Infinity], tokens: [-1, 0.25, '1'], model: [42],
    reasoningEffort: [false], assessment: [{}], executionMode: [1],
    created: ['2023-02-29', '2024-02-30', '2024-02', 'not a date'],
    skills: [[''], 'a'], tools: [[3], 'tool'],
    cost: [-12, { amount: -1, currency: 'EUR' }, { amount: 0 }, { amount: 1, currency: '$' }],
  })) for (const value of values) {
    assert.throws(() => details({ [name]: value }), new RegExp('gb-studio.*' + name))
  }
  for (const [name, bad] of Object.entries({
    width: 0, height: 1.1, player: 'remote', readme: '', project: '../project.godot', manifest: null, artwork: ' ',
  })) assert.throws(() => withVersion({ [name]: bad }), new RegExp('gb-studio.*' + name))
})

test('duplicate URLs, missing files, and swapped manifests fail early', () => {
  const version = original.versions[0]
  assert.throws(() => parseCatalog({ ...original, versions: [] }), /gotta-prompt-them-all versions/)
  assert.throws(() => parseCatalog({ ...original, versions: [version, version] }), /Duplicate.*gotta-prompt-them-all\/gb-studio/)
  for (const field of ['project', 'readme', 'artwork', 'preview', 'manual', 'manifest'])
    assert.throws(() => versionPaths('games/' + original.id, { ...version, [field]: 'missing' }),
      new RegExp('gb-studio ' + field))
})
