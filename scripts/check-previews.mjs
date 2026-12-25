import { join } from 'node:path'
import { parse } from 'parse5'
import sharp from 'sharp'
import { imageHeight, imageWidth, siteName } from '../src/lib/share.mjs'
import { digest, readAsset } from './files.mjs'
import { imagePath } from './previews.mjs'

function readHead(document) {
  // Parse exactly what a static crawler can see. Meta-looking text in scripts,
  // comments, templates and the body must not satisfy a missing field.
  const head = document.childNodes.find(node => node.tagName === 'html').childNodes.find(node => node.tagName === 'head')
  const fields = new Map()
  function add(key, value) {
    if (!fields.has(key)) fields.set(key, [])
    fields.get(key).push(value ?? '')
  }
  for (const node of head.childNodes) {
    if (!node.tagName) continue
    const attrs = Object.fromEntries(node.attrs.map(a => [a.name, a.value]))
    if (node.tagName === 'title') add('title', node.childNodes.map(n => n.value).join(''))
    if (node.tagName === 'meta') {
      if (attrs.name === 'description' || attrs.name?.startsWith('twitter:')) add(attrs.name, attrs.content)
      if (attrs.property?.startsWith('og:')) add(attrs.property, attrs.content)
    }
    if (node.tagName === 'link') {
      const rel = attrs.rel?.toLowerCase().split(/\s+/)
      if (rel?.includes('canonical')) add('canonical', attrs.href)
      if (rel?.includes('preload') && /\/(og|play)\//.test(attrs.href)) add('preload', attrs.href)
    }
  }
  return fields
}

// Index the rendered pages while checking their heads. Only the final HTML
// knows which section owns a fragment after journals and manuals are combined.
function pageLinks(document, path, errors) {
  const ids = new Set()
  const links = []
  function visit(node) {
    for (const { name, value } of node.attrs ?? []) {
      if (name === 'id') {
        if (ids.has(value)) errors.push(path + ': duplicate id #' + value)
        ids.add(value)
      }
      if (node.tagName === 'a' && name === 'href' && /^[#/]/.test(value)) links.push(value)
    }
    for (const child of node.childNodes ?? []) visit(child)
  }
  visit(document)
  return { ids, links }
}

function unique(seen, value, owner, field, errors) {
  if (seen.has(value)) errors.push('Duplicate ' + field + ': ' + seen.get(value) + ' and ' + owner)
  else seen.set(value, owner)
}

export function verifyHeads(root, records, origin) {
  const errors = []
  const pages = new Map()
  const seen = new Map(['title', 'description', 'canonical', 'og:image'].map(key => [key, new Map()]))
  const files = new Set()
  for (const [path, { title, description, image, alt }] of records) {
    const file = path.slice(1) + 'index.html'
    files.add(file)
    let fields
    try {
      const document = parse(readAsset(join(root, file)).toString('utf8'))
      fields = readHead(document)
      pages.set(path, pageLinks(document, path, errors))
    } catch (error) {
      errors.push(path + ': cannot read page head: ' + error.message)
      continue
    }
    if (fields.has('preload')) errors.push(path + ': unexpected preload of ' + fields.get('preload'))
    const canonical = new URL(path, origin).href
    const url = new URL(image, origin).href
    const expected = {
      title, description, canonical,
      'og:title': title, 'og:description': description, 'og:type': 'website', 'og:site_name': siteName,
      'og:url': canonical, 'og:image': url, 'og:image:type': 'image/png', 'og:image:alt': alt,
      'og:image:width': String(imageWidth), 'og:image:height': String(imageHeight),
      'twitter:card': 'summary_large_image', 'twitter:title': title, 'twitter:description': description,
      'twitter:image': url, 'twitter:image:alt': alt,
    }
    for (const [key, value] of Object.entries(expected)) {
      const actual = fields.get(key) ?? []
      if (actual.length !== 1 || !actual[0].trim()) {
        errors.push(path + ': expected one nonempty ' + key + ', found ' + actual.length)
        continue
      }
      if (actual[0] !== value) errors.push(path + ': ' + key + ' expected "' + value + '", got "' + actual[0] + '"')
      if (seen.has(key)) unique(seen.get(key), actual[0].trim().replace(/\s+/g, ' '), path, key, errors)
    }
  }
  for (const [path, { links }] of pages) for (const href of links) {
    const url = new URL(href, new URL(path, origin))
    if (url.origin !== origin || !url.pathname.endsWith('/')) continue
    const target = pages.get(decodeURI(url.pathname))
    if (!target || (url.hash && !target.ids.has(decodeURIComponent(url.hash.slice(1)))))
      errors.push(path + ': broken page link ' + href)
  }
  if (errors.length) throw new Error(errors.join('\n'))
  return files
}

export async function verifyImages(root, records) {
  const errors = []
  const files = new Set()
  const pixels = new Map()
  for (const [path, { image }] of records) {
    const owner = path + ' (' + image + ')'
    if (!/^\/og\/[a-z0-9-]+\.png$/i.test(image)) {
      errors.push(owner + ': invalid preview path')
      continue
    }
    files.add(image.slice(1))
    try {
      const bytes = readAsset(join(root, image))
      if (imagePath(path, bytes) !== image) errors.push(owner + ': wrong route or PNG digest')
      const png = sharp(bytes)
      const { format, width, height, pages } = await png.metadata()
      if (format !== 'png' || width !== imageWidth || height !== imageHeight || pages > 1) {
        errors.push(owner + ': expected one ' + imageWidth + '×' + imageHeight + ' PNG, got ' + format + ' ' + width + '×' + height)
        continue
      }
      // Decode through the last row. Normalize to RGBA to catch identical
      // pictures with different compression, palettes or opaque alpha channels.
      const data = await png.toColourspace('srgb').ensureAlpha().raw().toBuffer()
      unique(pixels, digest(data), owner, 'preview pixels', errors)
    } catch (error) {
      errors.push(owner + ': cannot read or decode preview: ' + error.message)
    }
  }
  if (errors.length) throw new Error(errors.join('\n'))
  return files
}
