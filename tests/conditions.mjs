import assert from 'node:assert/strict'
import { ids, persistent, oneShot } from './browser-support.mjs'
import { enter, playing, versionPath } from './player.mjs'
import { point, checkText } from './campaigns.mjs'

export async function failures(browser, origin) {
  const page = await browser.newPage()
  page.setDefaultTimeout(12_000)
  try {
    const url = origin + versionPath(ids[0])
    await page.goto(url)
    const started = await page.evaluate(() => performance.timeOrigin)
    const play = page.locator('#play-game')
    for (const file of ['index.html', 'game.gbc']) {
      await page.route('**/gb-studio/' + file, route => route.fulfill({ status: 503, contentType: 'text/plain', body: 'Test outage' }), { times: 1 })
      await play.click()
      await page.locator('#player[data-state=error]').waitFor()
      assert.equal(page.frames().length, 1)
      assert.match(await play.innerText(), /Try again/)
      assert(await page.locator('#failure').innerText())
      await page.keyboard.press('F2')
      await page.waitForFunction(() => document.activeElement.id === 'manual')
      assert(await page.locator('#download-source').isVisible())
      await page.locator('#resume').click()
    }
    await play.click()
    await playing(page)
    assert.equal(started, await page.evaluate(() => performance.timeOrigin))
    // Simulate a nonstreaming response and keep the manual open during launch.
    await page.addInitScript(() => {
      if (window === parent) return
      const fetch = window.fetch
      window.fetch = async (...args) => {
        const res = await fetch(...args)
        Object.defineProperty(res, 'body', { value: null })
        return res
      }
    })
    await page.goto(url)
    await page.evaluate(() => {
      window.sawUnmeasured = false
      window.addEventListener('message', ({data}) => {
        if (data.channel === 'slop-games' && data.type === 'progress' && !data.total) {
          window.sawUnmeasured ||= document.querySelector('#loading progress').position === -1
        }
      })
    })
    await page.evaluate(() => {
      document.querySelector('#play-game').click()
      document.querySelector('[data-manual]').click()
    })
    await playing(page)
    assert(await page.evaluate(() => window.sawUnmeasured))
    assert.equal(await page.evaluate(() => document.activeElement.id), 'manual')
    await page.locator('#resume').click()
    assert.equal(await page.evaluate(() => scrollY), 0)
    await page.addInitScript(() => {
      const original = HTMLCanvasElement.prototype.getContext
      HTMLCanvasElement.prototype.getContext = function (kind, ...args) {
        return kind === 'webgl2' ? null : original.call(this, kind, ...args)
      }
    })
    for (const id of [oneShot, persistent]) {
      await page.goto(origin + versionPath(id))
      await play.click()
      await page.locator('#player[data-state=error]').waitFor()
      assert.match(await page.locator('#failure').innerText(), /WebGL 2/)
      assert(await play.isEnabled())
    }
    console.log('Frame and ROM failures, retry, indeterminate progress and blocked WebGL passed')
  } finally { await page.close() }
}

export async function storage(browser, origin) {
  const page = await browser.newPage({viewport: {width: 1024, height: 640}})
  try {
    await page.addInitScript(() => {
      function unavailable() { throw new DOMException('Storage disabled for test', 'SecurityError') }
      IDBFactory.prototype.open = unavailable
      Object.defineProperty(window, 'localStorage', { get: unavailable })
    })
    for (const id of ids) {
      await enter(page, origin, id)
      await page.locator('#temporary').waitFor({ timeout: 5000 })
    }
    console.log('All four games started with storage denied and warned about temporary saves')
  } finally { await page.close() }
}

export async function touch(browser, origin) {
  const page = await browser.newPage({hasTouch: true, viewport: {width: 390, height: 844}})
  try {
    for (const id of ids.slice(0, 2)) {
      const frame = await enter(page, origin, id)
      for (const name of ['dpad', 'start', 'select', 'a', 'b']) {
        assert(await frame.locator('#controller_' + name).isVisible(), name + ' missing')
      }
      const wait = async count => {
        const target = await frame.evaluate(n => emulator.ticks + n * 70224, count)
        await frame.waitForFunction(n => emulator.ticks >= n, target)
      }
      await wait(145)
      // Send a touch long enough to span an emulated input poll.
      const client = await page.context().newCDPSession(page)
      const tap = async name => {
        const b = await frame.locator('#controller_' + name).boundingBox()
        const touchPoints = [{x: b.x + b.width / 2, y: b.y + b.height / 2}]
        await client.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints })
        await page.waitForTimeout(85)
        await client.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] })
      }
      if (id === ids[0]) {
        await tap('start')
        await wait(175)
        await checkText(frame, 'graduation')
      } else {
        await tap('a')
        await wait(95)
        await tap('a')
        await wait(110)
        await checkText(frame, 'credits')
      }
      await client.detach()
    }
    await page.setViewportSize({width: 844, height: 390})
    const frame = await enter(page, origin, persistent)
    await frame.locator('canvas[data-screen=title]').waitFor()
    await point(page, frame, 265, 616, 1600, true)
    await frame.locator('canvas[data-screen=intro]').waitFor({ timeout: 60_000 })
    await point(page, frame, 937, 739, 1600, true)
    await frame.locator('canvas[data-screen=dialogue]').waitFor()
    console.log('Both handheld control overlays and persistent touch input passed')
  } finally { await page.close() }
}
