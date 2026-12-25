import { readdirSync, realpathSync, statSync } from 'node:fs'
import { dirname, join, posix, resolve, sep } from 'node:path'
import { z } from 'zod'
import { readAsset } from '../../scripts/files.mjs'
import { launchBytes, localPath, playerType, slug, verifyRelease } from './release.mjs'

const text = z.string().trim().min(1)
const known = schema => z.preprocess(value =>
  value === null || (typeof value === 'string' && !value.trim()) ? undefined : value,
  schema.optional())
const names = known(z.array(text).transform(items => items.length ? items : undefined))
export const experimentSchema = z.strictObject({
  model: known(text),
  reasoningEffort: known(text),
  executionMode: known(text),
  durationSeconds: known(z.number().nonnegative()),
  tokens: known(z.int().nonnegative()),
  cost: known(z.strictObject({ amount: z.number().nonnegative(), currency: z.string().regex(/^[A-Z]{3}$/) })),
  skills: names,
  tools: names,
  created: known(z.iso.date().refine(date => !date.startsWith('0000'))),
  assessment: known(text),
})

export const versionSchema = z.strictObject({
  id: slug, name: text, platform: text, summary: text, player: playerType,
  width: z.int().positive(), height: z.int().positive(),
  project: localPath, readme: localPath, manual: localPath.optional(),
  artwork: localPath, preview: localPath, manifest: localPath,
  experiment: known(experimentSchema).transform(value => value ?? {}),
})
export const catalogSchema = z.strictObject({
  id: slug, title: text, summary: text, description: text, artwork: localPath,
  versions: z.array(versionSchema).nonempty(),
})

// The game path stays the base for players and journal guides even when
// the only page to open is a single version's player.
export const hasComparison = group => group.versions.length > 1
export const coverPath = group => hasComparison(group) ? group.path : group.versions[0].path

export function facts(experiment) {
  const e = experiment
  return [
    ['Model', e.model], ['Reasoning effort', e.reasoningEffort], ['Execution', e.executionMode],
    ['Duration', e.durationSeconds != null ? e.durationSeconds + ' seconds' : undefined],
    ['Tokens', e.tokens != null ? e.tokens.toLocaleString('en-US') : undefined],
    ['Cost', e.cost ? e.cost.amount + ' ' + e.cost.currency : undefined],
    ['Skills', e.skills?.join(', ')], ['Tools', e.tools?.join(', ')],
    ['Created', e.created], ['Assessment', e.assessment],
  ].filter(([, value]) => value != null && value !== '')
}

export function parseCatalog(input) {
  const result = catalogSchema.safeParse(input)
  if (!result.success) {
    throw new Error(result.error.issues.map(issue => {
      const [field, index] = issue.path
      const version = field === 'versions' ? input.versions?.[index]?.id : undefined
      const owner = [input?.id, version].filter(Boolean).join('/') || 'catalog'
      return owner + ' ' + issue.path.join('.') + ': ' + issue.message
    }).join('\n'))
  }
  const ids = new Set()
  for (const version of result.data.versions) {
    if (ids.has(version.id)) throw new Error('Duplicate version id and URL: ' + result.data.id + '/' + version.id)
    ids.add(version.id)
  }
  return result.data
}

export function requireFile(base, relative, label) {
  const file = join(base, relative)
  if (!statSync(file, { throwIfNoEntry: false })?.isFile() ||
      !realpathSync(file).startsWith(realpathSync(base) + sep)) {
    throw new Error(label + ': missing or invalid path ' + file)
  }
  return file
}

export function versionPaths(dir, version) {
  const { id, project, readme, manual, artwork, preview, manifest } = version
  const root = join(dir, id)
  const file = (field, path) => requireFile(root, path, id + ' ' + field)
  file('project', project)
  file('readme', readme)
  if (dirname(project) !== dirname(readme) || posix.basename(readme) !== 'README.md')
    throw new Error(id + ' readme: expected README.md beside ' + project)
  if (manual) file('manual', manual)
  requireFile(dir, artwork, id + ' artwork')
  requireFile(dir, preview, id + ' preview')
  const releaseRoot = join('releases', posix.basename(dir))
  if (resolve(manifest) !== resolve(releaseRoot, id, 'release.json'))
    throw new Error(id + ' manifest: expected release.json under the matching version')
  requireFile(releaseRoot, id + '/release.json', id + ' manifest')
  return { root, releaseRoot }
}

const json = file => JSON.parse(readAsset(file).toString('utf8'))

export function readCatalogs() {
  const inventory = json('archives/inventory.json').versions
  return readdirSync('games', { withFileTypes: true }).filter(f => f.isDirectory()).map(folder => {
    const dir = join('games', folder.name)
    const group = parseCatalog(json(join(dir, 'catalog.json')))
    if (group.id !== folder.name) throw new Error('Mismatched game id: ' + group.id + ' in ' + dir)
    requireFile(dir, group.artwork, group.id + ' artwork')
    const path = '/games/' + group.id + '/'
    const versions = group.versions.map(version => {
      const { root, releaseRoot } = versionPaths(dir, version)
      const original = inventory.find(source => source.root === root && source.id === version.id)
      if (!original) throw new Error(root + ': missing source revision in archives/inventory.json')
      const expected = { ...version, group: group.id, revision: original.revision }
      const release = verifyRelease(json(version.manifest), expected, releaseRoot)
      return { ...version, release, launchBytes: launchBytes(release), path: path + version.id + '/' }
    })
    return { ...group, path, versions }
  })
}
