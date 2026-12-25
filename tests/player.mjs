import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { group } from './browser-support.mjs'
import { partsFor } from '../src/lib/transfer.mjs'

export const catalog = JSON.parse(readFileSync('games/' + group + '/catalog.json'))
export const versionPath = id => '/games/' + group + '/' + id + '/'
const measure = (actual, expected, message) => assert(Math.abs(actual - expected) <= 1,
  message + ' measured ' + actual + 'px, expected ' + expected + 'px')

export async function enter(page, origin, id, { keyboard = false, inspect = false } = {}) {
  const release = JSON.parse(readFileSync('releases/' + group + '/' + id + '/release.json'))
  const paths = new Map([release.entry, ...release.assets].map(file => [file.path, file.bytes]))
  const expected = [...paths].flatMap(([path, bytes]) =>
    partsFor('/play/' + group + '/' + path, bytes).map(part => part.path))
  const total = [...paths.values()].reduce((a, b) => a + b)
  const requests = []
  const track = request => {
    const path = new URL(request.url()).pathname
    if (path.startsWith('/play/')) requests.push(path)
  }
  page.on('request', track)
  try {
    const result = await page.goto(origin + versionPath(id))
    assert.equal(result.status(), 200)
    await page.waitForFunction(() => document.fonts.status === 'loaded' && document.querySelector('.poster img').naturalWidth)
    const poster = await page.evaluate(() => {
      const fits = selector => {
        const rect = document.querySelector(selector).getBoundingClientRect()
        return rect.width > 0 && rect.top >= 0 && rect.bottom <= innerHeight + 1
      }
      return {
        visible: ['#play-game', '.estimate', '.poster img'].every(fits),
        total: Number(document.querySelector('#player').dataset.total),
        warning: document.querySelector('.estimate').innerText,
      }
    })
    assert(poster.visible, id + ' artwork, size and play button must be visible')
    assert.equal(poster.total, total)
    assert(poster.warning.includes(total >= 1_000_000 ? (total / 1_000_000).toFixed(1) + ' MB' : Math.ceil(total / 1000) + ' KB'))
    assert.deepEqual(requests, [], 'unexpected cold request')
    assert.equal(page.frames().length, 1)
    await page.evaluate(() => {
      window.stages = []
      const meter = document.querySelector('#loading progress')
      new MutationObserver(() => {
        const label = document.querySelector('#loading [role="status"]').textContent
        window.stages.push({ label, value: meter.position, max: meter.max })
      }).observe(meter.parentNode, { attributes: true, childList: true, subtree: true })
    })
    if (keyboard) await page.locator('#play-game').press('Enter')
    else await page.locator('#play-game').click()
    // A second activation while the frame is still loading must be harmless.
    await page.locator('#play-game').evaluate(button => button.dispatchEvent(new MouseEvent('click')))
    const frame = await playing(page)
    assert.equal(page.frames().length, 2)
    await focused(page, frame)
    const stages = await page.evaluate(() => window.stages)
    const transfers = stages.filter(s => s.label.startsWith('Downloading'))
    assert(transfers.length && transfers.every((s, i) => s.max === total &&
      s.value >= (transfers[i - 1]?.value ?? 0) && s.value <= 1), JSON.stringify(transfers.slice(-4)))
    assert(stages.some(s => s.label.startsWith('Starting game') && s.value === -1))
    if (inspect) await layout(page, frame, id)
    assert.deepEqual(requests.sort(), expected.sort(), id + ' launch files and request counts')
    return frame
  } finally {
    page.off('request', track)
  }
}

export async function playing(page) {
  const state = page.locator('#player:is([data-state=playing],[data-state=error])')
  await state.waitFor({ timeout: 100_000 })
  assert.equal(await state.getAttribute('data-state'), 'playing', await page.locator('#failure').innerText())
  const frame = page.frames()[1]
  await frame.locator('canvas[data-ready=true]').waitFor()
  return frame
}

async function focused(page, frame) {
  await page.waitForFunction(() => document.activeElement.tagName === 'IFRAME', null, { timeout: 5000 })
  assert.equal(await frame.evaluate(() => document.activeElement.tagName), 'CANVAS')
  assert.equal(await page.evaluate(() => scrollY), 0)
}

async function layout(page, frame, id) {
  const version = catalog.versions.find(v => v.id === id)
  const start = await frame.evaluate(() => performance.timeOrigin)
  const original = page.viewportSize()
  const dimensions = async () => {
    await frame.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(() => resolve()))))
    const screen = await page.locator('#player').boundingBox()
    const viewport = await page.evaluate(() => [document.documentElement.clientWidth, innerHeight])
    measure(screen.width, viewport[0], 'viewport width')
    measure(screen.height, viewport[1], 'viewport height')
    const scale = Math.min(screen.width / version.width, screen.height / version.height)
    for (const box of [await page.locator('iframe').boundingBox(), await frame.locator('canvas').boundingBox()]) {
      measure(box.width, version.width * scale, id + ' width')
      measure(box.height, version.height * scale, id + ' height')
      measure(box.x + box.width / 2, screen.width / 2, id + ' center x')
      measure(box.y + box.height / 2, screen.height / 2, id + ' center y')
    }
    if (version.player === 'binjgb') {
      assert.equal(await frame.locator('canvas').evaluate(e => getComputedStyle(e).imageRendering), 'pixelated')
    }
  }
  for (const [width, height] of [[1920, 1080], [900, 1180], [2480, 860]]) {
    await page.setViewportSize({ width, height })
    await dimensions()
  }
  await page.setViewportSize(original)
  await dimensions()
  for (const fullscreen of [true, false]) {
    await page.locator('.reveal').press('Enter')
    await page.locator('#fullscreen').press('Enter')
    await page.waitForFunction(target => !!document.fullscreenElement === target, fullscreen, { timeout: 6000 })
    await dimensions()
    await focused(page, frame)
  }
  for (const key of ['F2', 'Shift+Escape']) {
    await page.keyboard.press(key)
    await page.waitForFunction(() => document.activeElement.id === 'manual' && scrollY > 0, null, { timeout: 5000 })
    const at = await page.evaluate(() => scrollY)
    await page.keyboard.press('PageDown')
    await page.waitForFunction(start => scrollY > start, at, { timeout: 4000 })
    if (key === 'F2') await page.locator('#resume').press('Enter')
    else await page.keyboard.press('F2')
    await focused(page, frame)
  }
  assert.equal(await frame.evaluate(() => performance.timeOrigin), start)
  assert.equal(page.frames()[1], frame)
}
