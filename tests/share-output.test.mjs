import { test } from 'node:test'
import assert from 'node:assert/strict'
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { tmpdir } from 'node:os'
import sharp from 'sharp'
import { verifyHeads, verifyImages } from '../scripts/check-previews.mjs'
import { checkOutput } from '../scripts/distribution.mjs'
import { imagePath } from '../scripts/previews.mjs'

const origin = 'https://arcade.example'
const records = new Map([
  ['/first/', { title: 'A & B', description: 'A game.', alt: 'A red bird.', image: '/og/first.png' }],
  ['/second/', { title: 'C < D', description: 'A guide.', alt: 'A blue bird.', image: '/og/second.png' }],
])
const escape = text => text.replaceAll('&', '&amp;').replaceAll('<', '&lt;')

function page(path) {
  const record = records.get(path)
  const title = escape(record.title)
  const { description, alt } = record
  const image = origin + record.image
  return `<!doctype html><html><head>
    <title>${title}</title>
    <meta name="description" content="${description}">
    <link rel="canonical" href="${origin}${path}">
    <meta property="og:title" content="${title}">
    <meta property="og:description" content="${description}">
    <meta property="og:type" content="website">
    <meta content="Slop Games" property="og:site_name">
    <meta property="og:url" content="${origin}${path}">
    <meta property="og:image" content="${image}">
    <meta property="og:image:width" content="1200">
    <meta property="og:image:height" content="630">
    <meta property="og:image:type" content="image/png">
    <meta property="og:image:alt" content="${alt}">
    <meta name="twitter:card" content="summary_large_image">
    <meta name="twitter:title" content="${title}">
    <meta name="twitter:description" content="${description}">
    <meta name="twitter:image" content="${image}">
    <meta name="twitter:image:alt" content="${alt}">
    <!-- <title>Comment</title> -->
    <script>const tag = '<meta property="og:type" content="website">'</script>
  </head><body><meta property="og:type" content="website"></body></html>`
}

function scratch(t) {
  const root = mkdtempSync(join(tmpdir(), 'slop-output-'))
  t.after(() => rmSync(root, { recursive: true, force: true }))
  return root
}

test('static head verification decodes entities and reports missing pages and every missing or repeated tag', t => {
  const root = scratch(t)
  const verify = () => verifyHeads(root, records, origin)
  for (const path of records.keys()) {
    mkdirSync(join(root, path))
    writeFileSync(join(root, path, 'index.html'), page(path))
  }
  assert.deepEqual(verify(), new Set(['first/index.html', 'second/index.html']))
  const file = join(root, 'second/index.html')
  const html = page('/second/')
  const tags = html.split('<!--')[0].match(/<title>.*?<\/title>|<(?:link|meta) [^>]+>/g)
  assert.equal(tags.length, 18)
  for (const tag of tags) {
    const key = tag.match(/(?:rel|name|property)="(.*?)"/)?.[1] ?? 'title'
    for (const replace of ['', tag + tag]) {
      writeFileSync(file, html.replace(tag, replace))
      assert.throws(verify, error => error.message.includes('/second/') && error.message.includes('nonempty ' + key))
    }
  }
  rmSync(file)
  assert.throws(verify, /second\/: cannot read page head/)
})

test('page checks catch stale comparison links and duplicate or missing document anchors', t => {
  const root = scratch(t)
  const write = (path, body) => {
    mkdirSync(join(root, path), { recursive: true })
    writeFileSync(join(root, path, 'index.html'), page(path).replace('</body>', body + '</body>'))
  }
  write('/first/', '<a href="/second/#journal-caf%C3%A9">Notes</a>')
  write('/second/', '<h2 id="journal-café">Café</h2>')
  verifyHeads(root, records, origin)
  write('/second/', '<a href="/removed/">Gone</a><h2 id="manual"></h2><div id="manual"></div>')
  assert.throws(() => verifyHeads(root, records, origin), error =>
    error.message.includes('/second/: duplicate id #manual') &&
    error.message.includes('/first/: broken page link /second/#journal-caf%C3%A9') &&
    error.message.includes('/second/: broken page link /removed/'))
})

test('wrong URLs, blank or conflicting fields, preloads and normalized duplicates fail with their owners', t => {
  const root = scratch(t)
  for (const path of records.keys()) mkdirSync(join(root, path))
  writeFileSync(join(root, 'first/index.html'), page('/first/'))
  for (const [before, after, message] of [
    ['content="A guide."', 'content="  "', /second\/: .*nonempty description/],
    ['C &lt; D</title>', 'A   &amp;\n B</title>', /Duplicate title: \/first\/ and \/second\//],
    ['A guide.', ' A   game. ', /Duplicate description: \/first\/ and \/second\//],
    ['website', 'article', /second\/: og:type/],
    ['Slop Games', 'Other', /second\/: og:site_name/],
    ['summary_large_image', 'summary', /second\/: twitter:card/],
    ['twitter:title" content="C &lt; D', 'twitter:title" content="Wrong', /second\/: twitter:title/],
    ['twitter:image:alt" content="A blue', 'twitter:image:alt" content="A red', /second\/: twitter:image:alt/],
    [origin, 'http://localhost:4321', /second\/: canonical/],
    ['/second/', '/second/?q', /second\/: canonical/],
    ['/second/', '/second/#manual', /second\/: canonical/],
    ['/second/', '/first/', /Duplicate canonical: \/first\/ and \/second\//],
    ['/second/', '/second', /second\/: canonical/],
    ['og:url" content="' + origin, 'og:url" content="https://other.example', /second\/: og:url/],
    ['/og/second.png', '/og/first.png', /Duplicate og:image: \/first\/ and \/second\//],
    ['1200', '800', /second\/: og:image:width/],
    ['image/png', 'image/jpeg', /second\/: og:image:type/],
    ['</head>', '<link rel="preload" href="/og/second.png"></head>', /second\/: unexpected preload/],
  ]) {
    writeFileSync(join(root, 'second/index.html'), page('/second/').replace(before, after))
    assert.throws(() => verifyHeads(root, records, origin), message, before)
  }
})

const canvas = (background, width = 1200, height = 630) =>
  sharp({ create: { width, height, channels: 3, background } })

test('previews are route-bound PNGs and the output allowlist includes only their exact files', async t => {
  const root = scratch(t)
  mkdirSync(join(root, 'og'))
  const first = await canvas('red').png().toBuffer()
  const second = await canvas('blue').png().toBuffer()
  const a = imagePath('/first/', first), b = imagePath('/second/', second)
  const images = new Map([['/first/', { image: a }], ['/second/', { image: b }]])
  const verify = () => verifyImages(root, images)
  const write = (path, bytes) => writeFileSync(join(root, path), bytes)
  write(a, first)
  await assert.rejects(verify(), e => e.message.includes('/second/ (' + b) && e.message.includes('ENOENT'))
  write(b, second)
  const allowed = await verify()
  assert.equal(checkOutput(root, allowed).count, 2)
  write('og/obsolete.png', second)
  assert.throws(() => checkOutput(root, allowed), /Unlisted site file: og\/obsolete.png/)
  write(a, second)
  write(b, first)
  await assert.rejects(verify(), /first\/ .*digest\n\/second\/ .*digest/)
  write(a, first)
  const reencoded = await sharp(first).ensureAlpha().png({ compressionLevel: 0 }).toBuffer()
  assert(!first.equals(reencoded))
  write(b, reencoded)
  await assert.rejects(verify(), /second\/ .*digest/)
  const duplicate = imagePath('/second/', reencoded)
  write(duplicate, reencoded)
  images.get('/second/').image = duplicate
  await assert.rejects(verify(), e => e.message.includes('Duplicate preview pixels') &&
    e.message.includes('/first/ (' + a) && e.message.includes('/second/ (' + duplicate))
})

test('bad filenames, corrupt payloads, other formats and wrong dimensions identify the preview and page', async t => {
  const root = scratch(t)
  mkdirSync(join(root, 'og'))
  const route = '/broken/'
  const verify = image => verifyImages(root, new Map([[route, { image }]]))
  await assert.rejects(verify('/og/../private.png'), /invalid preview path/)
  const png = await canvas('red').png().toBuffer()
  for (const [bytes, reason] of [
    [Buffer.from('unreadable'), /decode/], [png.subarray(0, 150), /decode/],
    [await canvas('red').jpeg().toBuffer(), /got jpeg/],
    [await canvas('red', 1199).png().toBuffer(), /1199×630/],
    [await canvas('red', 1200, 629).png().toBuffer(), /1200×629/],
  ]) {
    const image = imagePath(route, bytes)
    writeFileSync(join(root, image), bytes)
    await assert.rejects(verify(image), e => e.message.includes(route + ' (' + image) && reason.test(e.message))
  }
})
