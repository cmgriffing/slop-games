import { join } from 'node:path'
import sharp from 'sharp'
import { imageHeight, imageWidth, readPreviewIndex } from '../src/lib/share.mjs'

// Keep the editions side by side, followed by the supporting documents.
const cards = Object.entries(readPreviewIndex())
  .sort(([a], [b]) => Number(a.includes('/guide/')) - Number(b.includes('/guide/')))
  .map(([, card]) => card)
const columns = Math.min(2, cards.length)
const width = imageWidth / 3, height = imageHeight / 3, gap = 16
const layers = []
for (const [index, card] of cards.entries()) {
  const file = join('.work/site-public', card.image)
  const input = await sharp(file).resize(width, height).png().toBuffer()
  layers.push({ input, left: gap + index % columns * (width + gap), top: gap + Math.floor(index / columns) * (height + gap) })
  console.log(card.title + '\n  ' + card.alt + '\n  ' + file)
}
const create = {
  width: columns * (width + gap) + gap, height: Math.ceil(cards.length / columns) * (height + gap) + gap,
  channels: 3, background: '#363840',
}
await sharp({ create }).composite(layers).png().toFile('.work/preview-sheet.png')
console.log('Review ' + cards.length + ' cards together at .work/preview-sheet.png')
