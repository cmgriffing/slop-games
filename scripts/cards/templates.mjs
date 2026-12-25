import sharp from 'sharp'
import { siteName } from '../../src/lib/share.mjs'
import { at, canvas, gold, ink, lettering, mascot, paper, picture, svg } from './draw.mjs'

const dots = `<pattern id="dots" width="22" height="22" patternUnits="userSpaceOnUse">
  <circle cx="11" cy="11" r="2" fill="#42434b"/></pattern>`
const star = (x, y, size, color = gold) => `<path transform="translate(${x} ${y}) scale(${size})"
  d="M-1-5H1V-2H2V-1H5V1H2V2H1V5H-1V2H-2V1H-5V-1H-2V-2H-1Z" fill="${color}"/>`

async function brand() {
  const name = await lettering(siteName, 260, 38, 29)
  return [at(await mascot(64), 58, 51), at(name.input, 134, 77 - name.height / 2)]
}

// Gameplay prints peek in from the four corners, clear of the central wordmark.
async function libraryCard({ art, heading, label }) {
  const layers = [at(svg(`${dots}<rect width="1200" height="630" fill="url(#dots)"/>
    <ellipse cx="600" cy="318" rx="440" ry="305" fill="${ink}"/>
    ${star(355, 143, 6)}${star(409, 239, 3, paper)}${star(815, 111, 3, paper)}${star(861, 213, 6)}`))]
  const positions = [[-45, 24, -12], [937, 24, 12], [-87, 395, 12], [979, 395, -12]]
  for (const [i, shot] of art.entries()) {
    const [x, y, angle] = positions[i]
    const print = await sharp(await picture(shot, 248, 192))
      .extend({ top: 7, bottom: 7, left: 7, right: 7, background: paper }).png().toBuffer()
    const input = await sharp(print).rotate(angle, { background: 'transparent' }).png().toBuffer()
    layers.push(at(input, x, y))
  }
  const title = await lettering(heading, 752, 130, 115)
  const line = await lettering(label, 705, 57, 48, { face: 'body', color: gold })
  layers.push(at(await mascot(288), 456, 53), at(title.input, (1200 - title.width) / 2, 380 - title.height / 2),
    at(line.input, (1200 - line.width) / 2, 509 - line.height / 2))
  return canvas(layers)
}

async function montage(art) {
  const layers = [at(svg(`${dots}<rect x="546" width="654" height="630" fill="url(#dots)"/>`))]
  for (const [i, shot] of art.entries()) {
    const wide = art.length < 3 || (art.length === 3 && i === 2)
    const w = wide ? 556 : 272, h = art.length === 1 ? 500 : 244
    const x = 580 + (wide ? 0 : i % 2 * 284), y = 65 + (art.length < 3 ? i : Math.floor(i / 2)) * 256
    layers.push(at(await picture(shot, w, h), x, y))
  }
  return layers
}

async function gameCard({ art, heading, label, parent, action }) {
  const layers = await brand()
  const shot = art[0]
  if (!action) layers.push(...await montage(art))
  else if (shot.pixel) {
    layers.push(at(svg(`${dots}<rect x="591" width="609" height="630" fill="url(#dots)"/>
      <path fill="${gold}" d="M658 105h500v454H658z"/>
      <path fill="${ink}" stroke="${paper}" stroke-width="4" d="M638 85h508v460H638z"/>`)),
      at(await picture(shot, 480, 432), 652, 99))
  } else {
    layers.push(at(await picture(shot, 590, 630), 610, 0),
      at(svg(`<rect x="602" width="8" height="630" fill="${gold}"/>`)))
  }

  const width = action ? (shot.pixel ? 525 : 506) : 470
  const title = await lettering(heading, width, parent ? 168 : 295, parent ? 96 : 101, { wrap: !parent || heading.length > 13 })
  const line = await lettering(label.toUpperCase(), width, 40, 30, { face: 'mono', color: gold })
  // Keep wrapped edition headings above the game name and play invitation.
  const height = line.height + 34 + title.height
  const top = parent ? Math.min(288 - height / 2, 370 - height) : (action ? 310 : 370) - height / 2
  layers.push(at(line.input, 64, top), at(title.input, 60, top + line.height + 34))
  if (parent) {
    const name = await lettering(parent, width, 82, 39, { face: 'body', wrap: true })
    layers.push(at(name.input, 62, 399))
  }
  if (action) {
    const invite = await lettering(action, width - 44, 46, 38, { face: 'body', color: gold })
    layers.push(
      at(svg(`<path fill="${gold}" d="M64 503h5v3h5v3h5v3h5v3h5v6h-5v3h-5v3h-5v3h-5v3h-5z"/>`)),
      at(invite.input, 105, 519 - invite.height / 2))
  }
  return canvas(layers)
}

async function diagram(shot) {
  const layers = [at(svg(`${dots}<rect x="600" width="600" height="630" fill="url(#dots)"/>
    <path d="M900 205V411 M765 458V411h270V458" fill="none" stroke="${gold}" stroke-width="5"/>`)),
    at(await picture(shot, 190, 190), 805, 67)]
  for (const [name, center, y] of [['main.gd', 900, 298], ['city.gd', 765, 458], ['hud.gd', 1035, 458]]) {
    const label = await lettering(name, 193, 50, 35, { face: 'mono' })
    const box = svg(`<rect x="2" y="2" width="220" height="80" rx="13" stroke="#72efd3" stroke-width="4" fill="#162645"/>`, 224, 84)
    layers.push(at(box, center - 112, y), at(label.input, center - label.width / 2, y + 42 - label.height / 2))
  }
  return layers
}

async function credits() {
  const layers = []
  const faces = [['Dela Gothic One', 'display', paper], ['Outfit', 'body', gold], ['JetBrains Mono', 'mono', '#72efd3']]
  for (const [i, [name, face, color]] of faces.entries()) {
    const text = await lettering(name, 466, 86, 95, { face, color: ink })
    const strip = await sharp({ create: { width: 650, height: 145, channels: 3, background: color } })
      .composite([at(text.input, 34, (145 - text.height) / 2)]).png().toBuffer()
    layers.push(at(await sharp(strip).rotate(-6, { background: 'transparent' }).png().toBuffer(), 632 + i * 16, 70 + i * 159))
  }
  return layers
}

async function guideArt(style, shot) {
  switch (style) {
    case 'diagram': return diagram(shot)
    case 'credits': return credits()
    case 'pixel':
      return [at(await picture(shot, 480, 432), 653, 98), at(svg(`
        <g transform="translate(791 218) scale(6)" fill="#081b23" shape-rendering="crispEdges">
          <path d="M2 0H23V2H25V4H27V6H29V8H31V10H33V39H31V41H2V39H0V2H2Z"/>
          <path fill="#def6ca" d="M2 2H21V12H31V39H2Z"/>
          <path d="M6 8H16V11H6Z M6 16H27V19H6Z M6 23H27V26H6Z M6 30H20V33H6Z"/>
        </g>`))]
    case 'browser':
      return [at(svg(`${dots}<rect x="590" width="610" height="630" fill="url(#dots)"/>
        <rect x="616" y="105" width="532" height="420" rx="22" fill="${paper}"/>
        <circle cx="650" cy="137" r="9" fill="#e56250"/><circle cx="682" cy="137" r="9" fill="#f3b229"/>
        <circle cx="714" cy="137" r="9" fill="#36a98c"/><rect x="752" y="128" width="363" height="18" rx="9" fill="#ddd9d3"/>`)),
        at(await picture(shot, 504, 339), 630, 168)]
    case 'poster':
      return [at(await picture(shot, 1200, 630)), at(svg(`<linearGradient id="shade">
        <stop stop-color="#070f25" stop-opacity=".97"/><stop offset=".42" stop-color="#081027" stop-opacity=".83"/>
        <stop offset=".67" stop-color="#081027" stop-opacity="0"/></linearGradient>
        <rect width="1200" height="630" fill="url(#shade)"/>`))]
    case 'stamp': {
      const circle = svg('<circle cx="225" cy="225" r="225" fill="white"/>', 450, 450)
      const seal = await sharp(await picture(shot, 450, 450)).composite([{ input: circle, blend: 'dest-in' }]).png().toBuffer()
      return [at(svg(`<circle cx="888" cy="315" r="245" fill="${paper}" stroke="${gold}" stroke-width="15"
        stroke-dasharray="13 11"/>${star(660, 115, 5)}${star(1118, 509, 4, paper)}`)), at(seal, 663, 90)]
    }
    default: return [at(await picture(shot, 590, 630), 610, 0)]
  }
}

async function guideTitle(heading, style) {
  if (style !== 'pixel')
    return lettering(heading, 510, 250, style === 'browser' ? 72 : 86, { wrap: true })
  const small = await lettering(heading.toUpperCase(), 85, 40, 18, { face: 'mono', wrap: true })
  const width = small.width * 6, height = small.height * 6
  const mask = await sharp(small.input).extractChannel('alpha').threshold(110).png().toBuffer()
  const input = await sharp({ create: { width, height, channels: 3, background: paper } })
    .joinChannel(await sharp(mask).resize(width, height, { kernel: 'nearest' }).png().toBuffer()).png().toBuffer()
  return { input, width, height }
}

async function guideCard({ heading, label, parent, art, style }) {
  const layers = await brand()
  const category = await lettering(label.toUpperCase(), 510, 40, 27, { face: 'mono', color: gold })
  const edition = await lettering(parent, 510, 62, 38, { face: 'body' })
  if (style === 'panorama') {
    const title = await lettering(heading, 1080, 118, 80, { wrap: true })
    layers.push(at(edition.input, 1136 - edition.width, 76 - edition.height / 2),
      at(category.input, 64, 148), at(title.input, 60, 242 - title.height / 2),
      at(await picture(art[0], 1200, 316), 0, 314))
  } else {
    const title = await guideTitle(heading, style)
    const top = 310 - (title.height + category.height + 30) / 2
    layers.unshift(...await guideArt(style, art[0]))
    layers.push(at(category.input, 63, top), at(title.input, 60, top + category.height + 30),
      at(edition.input, 62, 534 - edition.height / 2))
  }
  return canvas(layers)
}

export async function renderCard(record) {
  if (record.template === 'library') return libraryCard(record)
  if (record.template === 'guide') return guideCard(record)
  return gameCard(record)
}
