import { lstatSync, readdirSync, readFileSync, unlinkSync } from 'node:fs'
import { basename, extname, join, relative } from 'node:path'
import sharp from 'sharp'
import { readCatalogs, requireFile } from '../src/lib/catalog.mjs'
import { renderManual } from '../src/lib/manuals.mjs'
import { previewIndex } from '../src/lib/share.mjs'
import { imagePath, resolvePreviews } from './previews.mjs'
import { readAsset, digest } from './files.mjs'
import { publishReleases, writeSiteFile } from './distribution.mjs'

const fonts = ['@fontsource/dela-gothic-one', '@fontsource-variable/outfit', '@fontsource-variable/jetbrains-mono']

export function isLibraryInput(path) {
  const file = relative('.', path).replaceAll('\\', '/')
  if (file === 'src/previews.json') return true
  if (!file.startsWith('games/') && !file.startsWith('src/assets/')) return false
  return /\/(?:catalog\.json|LICENSE)$|\.(?:md|txt|png|jpe?g|svg|webp|gif|ttf)$/i.test(file)
}

export function library() {
  const media = new Map()
  function image(file) {
    if (!media.has(file)) {
      const bytes = readAsset(file)
      const extension = bytes.length > 100_000 ? '.webp' : extname(file)
      const filename = basename(file, extname(file)) + '-' + digest(bytes).slice(0, 10) + extension
      media.set(file, '/art/' + filename)
    }
    return media.get(file)
  }
  const groups = readCatalogs().map(group => {
    const root = 'games/' + group.id
    const readme = 'README.md'
    let journal = { html: '', docs: [], plainText: '' }
    if (lstatSync(join(root, readme), { throwIfNoEntry: false })) {
      requireFile(root, readme, group.id + ' journal')
      journal = renderManual(root, { ...group, readme }, image)
    }
    return {
      ...group, journal, artwork: image(join(root, group.artwork)),
      versions: group.versions.map(version => ({
        ...version, artwork: image(join(root, version.artwork)), preview: image(join(root, version.preview)),
        guide: renderManual(join(root, version.id), version, image),
      })),
    }
  })
  return { groups, media }
}

export async function publish(catalog, work = '.work') {
  const { groups, media } = catalog
  const publicRoot = join(work, 'site-public')
  const previews = resolvePreviews(catalog)
  // Keep the existing player files available during a documentation refresh.
  const allowed = publishReleases(groups, publicRoot)
  for (const [source, url] of media) {
    allowed.add(url.slice(1))
    const data = extname(url) === '.webp'
      ? await sharp(source).resize({ width: 1800, withoutEnlargement: true }).webp({ quality: 90 }).toBuffer()
      : readAsset(source)
    writeSiteFile(join(publicRoot, url), data)
  }
  const licenses = fonts.map(name => readFileSync(join('node_modules', name, 'LICENSE'), 'utf8'))
  writeSiteFile(join(publicRoot, 'fonts.txt'), Buffer.from(licenses.join('\n\n')))
  allowed.add('fonts.txt')

  // Publish all new bytes before changing the index or retiring any old URL.
  const { renderCard } = await import('./cards/templates.mjs')
  const index = {}
  for (const [path, record] of previews) {
    const { title, description, alt } = record
    try {
      const bytes = await renderCard(record)
      const image = imagePath(path, bytes)
      writeSiteFile(join(publicRoot, image), bytes)
      allowed.add(image.slice(1))
      index[path] = { title, description, alt, image }
    } catch (error) {
      throw new Error(path + ': cannot render preview: ' + error.message, { cause: error })
    }
  }
  writeSiteFile(previewIndex(work), Buffer.from(JSON.stringify(index, null, 2)))

  for (const entry of readdirSync(publicRoot, { recursive: true, withFileTypes: true })) {
    if (entry.isDirectory()) continue
    const file = join(entry.parentPath, entry.name)
    if (!allowed.has(relative(publicRoot, file).replaceAll('\\', '/'))) unlinkSync(file)
  }
}
