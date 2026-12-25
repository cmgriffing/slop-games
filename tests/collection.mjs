import assert from 'node:assert/strict'
import { existsSync, readFileSync } from 'node:fs'
import { resolve } from 'node:path'
import { buildStatic, serve } from './browser-support.mjs'
import { cartridge, checkText, keyFor } from './campaigns.mjs'
import { addVersion, first, puzzle, second, withCollection } from './collection-fixture.mjs'
import { pages } from './downloads.mjs'
import { playing } from './player.mjs'
import { digest } from '../scripts/files.mjs'
import { launchBytes } from '../src/lib/release.mjs'

const base = '/games/' + puzzle + '/'
const bookmark = base + first + '/'
const key = 'slop-games/' + puzzle + '/'

async function play(page, id, resume = false) {
  await page.locator('#play-game').press('Enter')
  const frame = await playing(page)
  assert.equal(await frame.evaluate(() => GameFrame.key), key + id)
  assert.equal(await frame.evaluate(() => !!GameFrame.loadCartridge()), resume)
  await page.keyboard.press('F2')
  await page.waitForFunction(() => document.activeElement.id === 'manual' && scrollY > 0)
  await page.locator('#resume').press('Enter')
  await page.waitForFunction(() => document.activeElement.tagName === 'IFRAME' && scrollY === 0)
  assert.equal(page.frames()[1], frame)
  await cartridge(page, frame, first, label => checkText(frame, label), resume, key + id)
}

async function checkNotes(page, origin, path) {
  await page.locator('.journal a', { hasText: 'Second panel' }).click()
  assert.equal(page.url(), origin + path + '#journal-switches-1')
  await page.locator('.journal a', { hasText: 'Wiring' }).click()
  await page.waitForURL(origin + base + 'guide/notes-wiring/#plan')
  await page.locator('.back-link').click()
  await page.waitForURL(origin + path + '#journal')
}

export async function collection(browser) {
  const output = resolve('.work/browser')
  await withCollection(async () => {
    buildStatic()
    assert(!existsSync('dist' + base + 'index.html'))
    const release = JSON.parse(readFileSync('releases/' + puzzle + '/' + first + '/release.json'))
    await serve('dist', async origin => {
      await pages(browser, origin)
      const page = await browser.newPage()
      const save = id => page.evaluate(k => localStorage.getItem(k), key + id)
      const cover = page.getByRole('link', { name: 'Switchboard', exact: true })
      async function checkManual() {
        assert.match(await page.locator('#manual .prose').innerText(), /Switchboard manual/)
        await page.locator('#manual a', { hasText: 'Hints' }).click()
        await page.waitForURL(origin + bookmark + 'guide/docs-hints/#corners')
        await page.locator('.back-link').click()
        await page.waitForURL(origin + bookmark + '#manual')
        for (const file of release.downloads) {
          const link = await page.locator('#download-' + file.kind).getAttribute('href')
          const response = await page.request.get(origin + link)
          assert.equal(digest(await response.body()), file.sha256)
        }
      }
      try {
        await page.goto(origin + '/')
        await page.screenshot({ path: output + '/collection.png', fullPage: true })
        await cover.press('Enter')
        await page.waitForURL(origin + bookmark)
        assert.doesNotMatch(await page.locator('main').innerText(), /Original circuit|All versions|Other versions|Compare/)
        assert.equal(await page.locator('.siblings, .count, .edition').count(), 0)
        assert.equal(await page.locator('#player ~ #journal ~ #manual').count(), 1)
        assert.deepEqual(await page.locator('.facts dd').allInnerTexts(), ['0 seconds', '0', '0 USD'])
        assert.match(await page.locator('#downloads > p').first().innerText(), /Switchboard/)
        assert((await page.locator('.estimate').innerText()).includes(Math.ceil(launchBytes(release) / 1000) + ' KB'))
        await page.screenshot({ path: output + '/standalone.png', fullPage: true })
        await checkNotes(page, origin, bookmark)
        await checkManual()
        await page.locator('#resume').click()
        await play(page, first)
        await page.goto(origin + '/')
        const checkpoint = await save(first)
        assert(checkpoint)
        assert.equal(await page.evaluate(k => localStorage.getItem(k), keyFor(first)), null)

        // Rebuild in place without changing the browser profile, host or port.
        addVersion(second)
        buildStatic()
        await pages(browser, origin)
        await page.reload()
        await cover.press('Enter')
        await page.waitForURL(origin + base)
        assert.equal(await page.locator('.experiments > li').count(), 2)
        assert.deepEqual(await page.locator('.facts dd').allInnerTexts(), ['0 seconds', '0', '0 USD'])
        await checkNotes(page, origin, base)
        await page.goto(origin + bookmark)
        assert.equal(await page.locator('#journal, .facts').count(), 0)
        await checkManual()
        await page.locator('#resume').click()
        await play(page, first, true)
        await page.locator('.siblings .card').click()
        await page.waitForURL(origin + base + second + '/')
        assert.equal(await save(second), null)
        await play(page, second)
        assert(await save(second))
        assert.equal(await save(first), checkpoint)
        assert.equal(await page.evaluate(k => localStorage.getItem(k), keyFor(first)), null)
        console.log('Standalone bookmark, guides, downloads and independent saves survived adding a version')
      } finally { await page.close() }
    })
  })
}
