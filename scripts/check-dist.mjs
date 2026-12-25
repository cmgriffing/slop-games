import { library } from './library.mjs'
import { checkOutput, verifyPublished } from './distribution.mjs'

const { groups, media } = library()
const files = verifyPublished(groups, 'dist')
files.add('index.html')
files.add('fonts.txt')
for (const url of media.values()) files.add(url.slice(1))
for (const group of groups) {
  for (const entry of [group, ...group.versions]) {
    files.add(entry.path.slice(1) + 'index.html')
    for (const doc of (entry.guide ?? entry.journal).docs) files.add(doc.path.slice(1) + 'index.html')
  }
}
const { count, largest } = checkOutput('dist', files)
console.log('Checked ' + count + ' static files and all release digests. Largest file: ' +
  largest.path + ' (' + largest.bytes + ' bytes).')
