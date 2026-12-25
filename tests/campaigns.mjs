import assert from 'node:assert/strict'
import { digest } from '../scripts/files.mjs'
import { group, ids, oneShot, persistent } from './browser-support.mjs'

export const keyFor = id => 'slop-games/' + group + '/' + id

// Drive real keys. Wait for emulated frames rather than assuming a fixed host refresh rate.
function controls(page, frame) {
  const wait = async count => {
    const target = await frame.evaluate(n => emulator.ticks + n * 70224, count)
    await frame.waitForFunction(end => emulator.ticks >= end, target)
  }
  const press = async (button = 'z', frames = 28) => {
    await page.keyboard.press(button, { delay: 55 })
    await wait(frames)
  }
  return { wait, press }
}

// Signatures of the original text tiles only. Ignore animated cursors and sprites.
// A title screen, the other cartridge, or a failed Continue must not count as success.
const expectedText = {
  graduation: [110, 26, '4c978074dbe344a7'], // $24 in the bank
  luz: [0, 8, '44b5e88e11c85f03'], // Luz, $24
  credits: [110, 26, '1b006f6cd823868f'], // budget 180
  byte: [110, 26, '0dede856735512d0'], // Byte / Craft
  'town-saved': [119, 10, 'be63a59f233e3e59'],
  'home-restored': [119, 10, '9249a86bcb951487'],
  'byte-restored': [119, 10, '8a9ec8bc91889ce2'],
}
export async function checkText(frame, label) {
  if (!expectedText[label]) return
  const [top, height, expected] = expectedText[label]
  const bits = await frame.locator('canvas').evaluate((canvas, [top, height]) => {
    const buffer = document.createElement('canvas')
    buffer.width = 160
    buffer.height = 144
    const ctx = buffer.getContext('2d')
    ctx.drawImage(canvas, 0, 0, 160, 144)
    const { data } = ctx.getImageData(6, top, 142, height)
    const mask = []
    for (let i = 1; i < data.length; i += 4) mask.push(data[i] > 128 ? 1 : 0)
    return mask
  }, [top, height])
  assert.equal(digest(Buffer.from(bits)).slice(0, 16), expected, label + ' text changed')
}

export async function moveAndSave(page, frame) {
  const { press } = controls(page, frame)
  const key = keyFor(ids[1])
  const before = await frame.evaluate(k => localStorage.getItem(k), key)
  await press('z', 65)
  await press('ArrowLeft', 45)
  await press('Enter', 50)
  for (let n = 0; n < 3; n++) await press('ArrowDown')
  await press('z', 95)
  await checkText(frame, 'town-saved')
  await frame.waitForFunction(([k, old]) => localStorage.getItem(k) !== old, [key, before], { timeout: 6000 })
}

export async function cartridge(page, frame, id, capture, resume = false) {
  const key = keyFor(id)
  const { wait, press } = controls(page, frame)
  await wait(145)
  if (id === ids[0]) {
    await press('Enter', resume ? 65 : 175)
    if (resume) {
      await press('z', 140)
      return capture('home-restored')
    }
    await capture('graduation')
    await press('z', 145)
    await press('z', 145)
    await press('z', 55)
    await capture('mission')
    await press('ArrowRight')
    await press('ArrowRight')
    await press('z', 70)
    await capture('luz')
    await press('x', 72)
    for (let n = 0; n < 7; n++) await press('ArrowLeft', 12)
    await press('ArrowUp', 90)
    await capture('terminal')
    await press('z', 50)
    await press('z', 80)
    await capture('home-saved')
  } else {
    if (resume) {
      await press('ArrowDown')
      await press('z', 135)
      return capture('byte-restored')
    }
    await press('z', 95)
    await press('z', 110)
    await capture('credits')
    for (let n = 0; n < 4; n++) await press('z', 100)
    await capture('soma')
    await press('Enter', 50)
    await press('z', 55)
    await press('z', 90)
    await capture('byte')
    for (let n = 0; n < 3; n++) await press('z', 75)
    await press('Enter', 55)
    for (let n = 0; n < 3; n++) await press('ArrowDown')
    await capture('save-menu')
    await press('z', 95)
    await capture('town-saved')
  }
  await frame.waitForFunction(k => JSON.parse(localStorage.getItem(k))?.length === 32768, key, { timeout: 4000 })
  assert.equal(await frame.evaluate(() => localStorage.getItem('extram')), null)
}

export async function point(page, frame, x, y, width = 1440, touch = false) {
  const rect = await frame.locator('canvas').boundingBox()
  const coords = [rect.x + rect.width * x / width, rect.y + rect.height * y / 900]
  if (touch) await page.touchscreen.tap(...coords)
  else await page.mouse.click(...coords)
}

export async function saved(frame, id, name) {
  return frame.evaluate(async ({key, name}) => {
    const db = await new Promise((resolve, reject) => {
      const req = indexedDB.open(key)
      req.onsuccess = () => resolve(req.result)
      req.onerror = reject
    })
    try {
      if (!db.objectStoreNames.contains('FILE_DATA')) return null
      const result = await new Promise((resolve, reject) => {
        const req = db.transaction('FILE_DATA').objectStore('FILE_DATA').openCursor()
        req.onsuccess = () => {
          const cursor = req.result
          if (!cursor) resolve(null)
          else if (cursor.key.endsWith('/' + name)) resolve(cursor.value.contents)
          else cursor.continue()
        }
        req.onerror = reject
      })
      return result ? new TextDecoder().decode(result) : null
    } finally { db.close() }
  }, {key: keyFor(id), name})
}

export async function oneShotGame(page, frame, capture, resume = false) {
  await page.waitForTimeout(1800)
  if (resume) {
    await capture('packet-restored')
    assert.equal(JSON.parse(await saved(frame, oneShot, 'checkpoint.json')).last_save, 'Packet Café')
    return
  }
  await capture('mission-district')
  await point(page, frame, 1240, 784)
  await page.waitForTimeout(4800)
  await capture('alba')
  await page.keyboard.press('Escape')
  await page.waitForTimeout(500)
  await point(page, frame, 1103, 475)
  await page.waitForTimeout(5000)
  await capture('packet')
  await point(page, frame, 720, 562)
  await page.waitForTimeout(2200)
  await capture('packet-saved')
  const state = JSON.parse(await saved(frame, oneShot, 'checkpoint.json'))
  assert.equal(state?.last_save, 'Packet Café')
  assert.equal(state.cash, 8.5)
}

export async function persistentGame(page, frame, capture, resume = false) {
  const wait = (screen, text) => frame.waitForFunction(([mode, text]) =>
    document.querySelector('canvas').dataset.screen === mode && document.querySelector('#screen').textContent.includes(text),
    [screen, text], { timeout: 90_000 })
  const press = k => page.keyboard.press(k)
  await wait('title', resume ? 'Continue' : 'New game')
  await press('Enter')
  if (resume) {
    await wait('walk', 'Restored at the internet café')
    await capture('cafe-restored')
    return
  }
  await wait('intro', 'Begin')
  await press('Enter')
  await wait('dialogue', '')
  await press('Escape')
  await wait('walk', '$14.00')
  await press('r')
  await wait('dialogue', 'June')
  await capture('june')
  await press('Escape')
  await wait('offer', 'Take job')
  await press('Escape')
  await wait('walk', '$14.00')
  await press('m')
  await wait('guide', 'Cable car')
  await point(page, frame, 630, 439, 1600)
  await wait('site', 'Internet café')
  await press('Enter')
  await wait('walk', 'Game saved')
  await page.waitForTimeout(1500)
  assert(await saved(frame, persistent, 'marigold.sav'))
  await capture('cafe-saved')
}
