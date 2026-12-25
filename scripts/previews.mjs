import { join } from 'node:path'
import { z } from 'zod'
import { hasComparison, requireFile } from '../src/lib/catalog.mjs'
import { localPath } from '../src/lib/release.mjs'
import { siteName } from '../src/lib/share.mjs'
import { digest, readAsset } from './files.mjs'

export function imagePath(path, bytes) {
  const name = path === '/' ? 'library' : path.split('/').at(-2).replace(/[^a-z0-9-]/gi, '-').slice(0, 64)
  return '/og/' + name + '-' + digest(path).slice(0, 10) + '-' + digest(bytes).slice(0, 16) + '.png'
}

// Documents have already been discovered recursively by renderManual. Only
// include page owners here, never in-page links or embedded player files.
export function previewPages(groups) {
  const pages = new Map([['/', { groups }]])
  function add(path, page) {
    if (!/^\/([^/?#]+\/)+$/.test(path) || pages.has(path))
      throw new Error('Invalid or duplicate preview route: ' + path)
    pages.set(path, page)
  }
  for (const group of groups) {
    if (hasComparison(group)) add(group.path, { group })
    for (const doc of group.journal.docs) add(doc.path, { group, doc })
    for (const version of group.versions) {
      add(version.path, { group, version })
      for (const doc of version.guide.docs) add(doc.path, { group, version, doc })
    }
  }
  return pages
}

const count = n => ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten'][n] ?? String(n)
const edition = version => [version.name, version.experiment?.executionMode].filter(Boolean).join(' ')

export function pageCopy({ groups, group, version, doc }, edit = {}) {
  if (groups) {
    return {
      title: siteName + ' · Game library',
      description: 'Explore a collection of games made with AI. Play in your browser, read the original manuals, and download the source to tinker.',
      heading: siteName,
      label: 'An arcade of AI-made games',
    }
  }
  const compare = hasComparison(group)
  if (doc) {
    const parent = version && compare ? edition(version) : group.title
    const subject = edit.heading ?? doc.subject
    const context = version && compare ? group.title + ' (' + parent + ')' : parent
    return {
      title: [subject, context, siteName].join(' · '),
      description: doc.summary ? subject + ' for ' + context + '. ' + doc.summary
        : 'Read “' + subject + '” for ' + context + '.',
      heading: subject, parent,
      label: version ? 'Game guide' : 'Journal',
    }
  }
  if (version && !compare) return {
    title: [group.title, siteName].join(' · '),
    description: 'Play ' + group.title + ' in your browser. ' + group.summary,
    heading: group.title, label: version.platform,
    action: 'Play in your browser',
  }
  if (version) return {
    title: [edition(version), group.title, siteName].join(' · '),
    description: version.summary,
    heading: version.name,
    label: [version.platform, version.experiment?.executionMode].filter(Boolean).join(' · '),
    parent: group.title,
    action: 'Play in your browser',
  }
  const label = 'Compare ' + count(group.versions.length) + ' versions'
  return {
    title: [group.title, label, siteName].join(' · '),
    description: label + ' of ' + group.title + '. ' + group.summary,
    heading: group.title, label,
  }
}

const text = z.string().trim().min(1)
const override = z.strictObject({
  heading: text.optional(), label: text.optional(), description: text.optional(),
  image: text.optional(), alt: text.optional(),
  crop: z.tuple([z.int().nonnegative(), z.int().nonnegative(), z.int().positive(), z.int().positive()]).optional(),
  style: z.enum(['pixel', 'browser', 'diagram', 'poster', 'credits', 'panorama', 'stamp']).optional(),
}).refine(edit => (!edit.image && !edit.crop) || edit.alt, 'An image or crop requires descriptive alt text')

function parseEdit(path, page, input) {
  const result = override.safeParse(input)
  if (!result.success) throw new Error(path + ': ' + result.error.issues.map(i => i.path + ' ' + i.message).join(', '))
  const edit = result.data
  if (edit.style && !page.doc) throw new Error(path + ': style is only available on guides')
  if (edit.style === 'credits' && (edit.image || edit.crop || !edit.alt))
    throw new Error(path + ': the type specimen requires alt text and uses no image')
  if (edit.crop && !edit.image && !page.doc && !page.version)
    throw new Error(path + ': provide an image to crop in place of the montage')
  if (edit.image) {
    const site = edit.image.startsWith('site:')
    const file = site ? edit.image.slice(5) : edit.image
    if ((!site && !page.group) || !localPath.safeParse(file).success || !/\.(png|jpe?g|webp|svg|gif)$/i.test(file))
      throw new Error(path + ': invalid local preview image ' + edit.image)
    edit.image = requireFile(site ? 'src/assets' : join('games', page.group.id), file, path)
  }
  return edit
}

export function resolvePreviews({ groups, media }, edits = JSON.parse(readAsset('src/previews.json'))) {
  const pages = previewPages(groups)
  // An override never creates a route. A removed guide disappears even if its
  // editorial entry remains. Resolve image URLs back to the uncompressed inputs.
  const originals = new Map(Array.from(media, ([file, url]) => [url, file]))
  const options = new Map()
  for (const [path, page] of pages)
    options.set(path, parseEdit(path, page, Object.hasOwn(edits, path) ? edits[path] : {}))

  function capture(version) {
    const { image, crop } = options.get(version.path)
    const pixel = version.player === 'binjgb' && !crop ? { width: version.width, height: version.height } : undefined
    return { source: image ?? originals.get(version.preview), crop, pixel }
  }
  // Give each game one turn per pass, skipping already-used captures.
  function montage(group) {
    const games = group ? [group] : groups
    const samples = new Map()
    while (samples.size < 4) {
      const before = samples.size
      for (const game of games) {
        const item = game.versions.find(v => !samples.has(capture(v).source))
        if (!item) continue
        const shot = capture(item)
        samples.set(shot.source, { ...shot, name: group ? edition(item) : game.title })
        if (samples.size === 4) break
      }
      if (samples.size === before) break
    }
    return [...samples.values()]
  }
  const records = new Map()
  for (const [path, page] of pages) {
    const { group, version, doc } = page
    const { image, crop, alt, style, ...copy } = options.get(path)
    const record = { ...pageCopy(page, copy), ...copy }
    let art, fallback
    if (doc) {
      const picture = doc.illustration
      const parent = version ? capture(version) : { source: originals.get(group.artwork) }
      art = [image || picture ? { source: image ?? originals.get(picture.src), crop }
        : { ...parent, crop: crop ?? parent.crop }]
      if (style === 'pixel') art[0].pixel = true
      const caption = picture?.alt ?? (version ? options.get(version.path).alt : undefined)
      fallback = caption ? record.heading + ' for ' + record.parent + '. ' + caption
        : record.heading + ' beside ' + (version ? 'gameplay from ' : 'the cover art for ') + record.parent + '.'
    } else if (version) {
      art = [capture(version)]
      fallback = (hasComparison(group) ? edition(version) + ' gameplay' : 'Gameplay') + ' from ' + group.title + '.'
    } else {
      art = image ? [{ source: image, crop }] : montage(group)
      if (!alt) fallback = (group ? group.title : 'The gold Slop Games controller') + ' with gameplay from ' +
        new Intl.ListFormat('en').format(new Set(art.map(shot => shot.name))) + '.'
    }
    const template = page.groups ? 'library' : doc ? 'guide' : 'game'
    const scene = alt ?? fallback
    const imageAlt = record.action ? '“' + record.action + '” — ' + scene : scene
    records.set(path, { ...record, template, style, art, alt: imageAlt })
  }
  return records
}
