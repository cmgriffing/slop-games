import { resolve } from 'node:path'
import sharp from 'sharp'
import { imageWidth, imageHeight } from '../../src/lib/share.mjs'
import { readAsset } from '../files.mjs'

// On macOS Pango's Core Text backend ignores fontfile. Use the same local
// TrueType files and Fontconfig backend on each build host.
process.env.PANGOCAIRO_BACKEND = 'fc'
process.env.FONTCONFIG_FILE = resolve('scripts/cards/fonts.conf')
const fonts = resolve('games/gotta-prompt-them-all/godot-astra-6-3-persistent/assets/fonts')
const faces = {
  display: ['Dela Gothic One', 'DelaGothicOne.ttf'],
  body: ['Outfit SemiBold', 'Outfit.ttf'],
  mono: ['JetBrains Mono Bold', 'JetBrainsMono.ttf'],
}
export const ink = '#101116', paper = '#fffaf0', gold = '#ffcf51'
export const at = (input, x = 0, y = 0) => ({ input, left: Math.round(x), top: Math.round(y) })
export const svg = (body, width = imageWidth, height = imageHeight) =>
  Buffer.from('<svg xmlns="http://www.w3.org/2000/svg" width="' + width + '" height="' + height + '">' + body + '</svg>')

export function canvas(layers, background = ink) {
  const create = { width: imageWidth, height: imageHeight, channels: 3, background }
  return sharp({ create }).composite(layers).removeAlpha().png().toBuffer()
}

export function mascot(width) {
  return sharp(readAsset('src/assets/mascot.svg')).resize(width, null, { kernel: 'nearest' }).png().toBuffer()
}

// Measure the ink bounds, including descenders. Shrink in steps so a wrapped
// heading can keep a large type size when a word moves up to the previous line.
export async function lettering(value, width, height, size, { face = 'display', color = paper, wrap = false, align = 'left' } = {}) {
  const [family, file] = faces[face]
  const escaped = value.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;')
  while (size >= 10) {
    const spacing = Math.round(size * (face === 'display' ? -0.32 : -0.15))
    const tracking = Math.round(size * (face === 'mono' ? 55 : -20))
    const text = '<span foreground="' + color + '" letter_spacing="' + tracking + '">' + escaped + '</span>'
    const result = await sharp({ text: {
      text, font: family + ' ' + size, fontfile: resolve(fonts, file), rgba: true, dpi: 72, spacing, align,
      width: wrap ? width : undefined, wrap: size > 24 ? 'word' : 'word-char',
    } }).png().toBuffer({ resolveWithObject: true })
    if (result.info.width <= width && result.info.height <= height)
      return { input: result.data, width: result.info.width, height: result.info.height }
    size = Math.floor(size * 0.94)
  }
  throw new Error('Use shorter preview text to fit the card: ' + value)
}

export async function picture({ source, crop, pixel }, width, height) {
  const image = sharp(readAsset(source), source.endsWith('.svg') ? { density: 288 } : {})
  if (crop) {
    const [left, top, width, height] = crop
    image.extract({ left, top, width, height })
  }
  if (!pixel) return image.resize(width, height, { fit: 'cover' }).png().toBuffer()

  // The catalog may supply a pre-enlarged capture. Choose a whole multiple of
  // the native resolution and crop the result without interpolating any pixels.
  const native = pixel === true ? await image.metadata() : pixel
  const factor = Math.ceil(Math.max(width / native.width, height / native.height))
  const w = factor * native.width, h = factor * native.height
  return image.resize(w, h, { kernel: 'nearest' }).extract({
    left: Math.floor((w - width) / 2), top: Math.floor((h - height) / 2), width, height,
  }).png().toBuffer()
}
