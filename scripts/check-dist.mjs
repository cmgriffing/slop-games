import { library } from './library.mjs'
import { checkOutput, verifyPublished } from './distribution.mjs'
import { readPreviewIndex } from '../src/lib/share.mjs'
import { localOrigin, siteOrigin } from '../src/lib/origin.mjs'
import { resolvePreviews } from './previews.mjs'
import { verifyHeads, verifyImages } from './check-previews.mjs'

const origin = siteOrigin()
if (origin === localOrigin) console.warn('Local build only. Set SITE_URL to a public HTTPS origin before publishing.')
const catalog = library()
const records = resolvePreviews(catalog)
const index = readPreviewIndex()
for (const [path, record] of records) {
  if (!index[path]?.image) throw new Error(path + ': missing generated image in the preview index')
  record.image = index[path].image
}
const files = verifyPublished(catalog.groups, 'dist')
files.add('fonts.txt')
for (const url of catalog.media.values()) files.add(url.slice(1))
for (const file of verifyHeads('dist', records, origin)) files.add(file)
for (const file of await verifyImages('dist', records)) files.add(file)
const { count, largest } = checkOutput('dist', files)
console.log('Checked ' + count + ' static files, ' + records.size + ' share previews and all release digests. Largest file: ' +
  largest.path + ' (' + largest.bytes + ' bytes).')
