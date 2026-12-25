import assert from 'node:assert/strict'
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { basename, dirname, join } from 'node:path'
import { tmpdir } from 'node:os'
import { unzipSync } from 'fflate'
import sharp from 'sharp'
import { digest } from '../scripts/files.mjs'
import { library } from '../scripts/library.mjs'
import { resolvePreviews } from '../scripts/previews.mjs'
import { group, ids, serve } from './browser-support.mjs'
import { versionPath } from './player.mjs'

async function preventPayloads(page, origin, failures) {
  await page.route('**/*', route => {
    const url = new URL(route.request().url())
    if (url.origin !== origin || /^\/(play|og)\//.test(url.pathname)) {
      failures.push('Unexpected request ' + url)
      return route.abort()
    }
    return route.continue()
  })
}

async function checkCrawler(browser, origin, records) {
  const page = await browser.newPage({ javaScriptEnabled: false })
  const failures = []
  const seen = new Set()
  try {
    await preventPayloads(page, origin, failures)
    for (const [path, record] of records) {
      const response = await page.goto(origin + path)
      assert.equal(response.status(), 200, path)
      const head = page.locator('head')
      const meta = property => head.locator('meta[property="' + property + '"]').getAttribute('content')
      const canonical = new URL(await head.locator('link[rel="canonical"]').getAttribute('href'))
      assert.equal(canonical.href, new URL(path, canonical.origin).href, path)
      assert.equal(await meta('og:url'), canonical.href, path)
      assert.equal(await page.title(), record.title, path)
      assert.equal(await meta('og:description'), record.description, path)
      assert.equal(await meta('og:image:alt'), record.alt, path)
      const image = new URL(await meta('og:image'))
      assert.equal(image.origin, canonical.origin, path)
      assert(image.pathname.startsWith('/og/') && !seen.has(image.pathname), path)
      seen.add(image.pathname)
      // The HTML may name the permanent domain. Fetch only from this server,
      // and do not follow a redirect off the local origin.
      const file = await page.request.get(origin + image.pathname, { maxRedirects: 0 })
      assert.equal(file.status(), 200, image.pathname)
      assert.equal(file.headers()['content-type'].split(';')[0], 'image/png', path)
      const { info } = await sharp(await file.body()).raw().toBuffer({ resolveWithObject: true })
      assert.equal(String(info.width), await meta('og:image:width'), path)
      assert.equal(String(info.height), await meta('og:image:height'), path)
    }
    assert.deepEqual(failures, [])
    console.log('Checked ' + seen.size + ' previews with JavaScript disabled and no game requests')
  } finally { await page.close() }
}

export async function pages(browser, origin) {
  const catalog = library()
  const { groups } = catalog
  const records = resolvePreviews(catalog)
  await checkCrawler(browser, origin, records)
  const routes = new Set(records.keys())
  const assets = new Set()
  const anchors = []
  const idsAt = new Map()
  const page = await browser.newPage()
  const failures = []
  page.on('pageerror', error => failures.push(error.message))
  page.on('response', r => { if (r.status() >= 400) failures.push(r.url()) })
  try {
    await preventPayloads(page, origin, failures)
    for (const route of routes) {
      const response = await page.goto(origin + route)
      assert.equal(response.status(), 200, route)
      const result = await page.evaluate(async () => {
        await Promise.all(Array.from(document.images, img => {
          img.loading = 'eager'
          return img.decode()
        }))
        return {
          ids: Array.from(document.querySelectorAll('[id]'), e => e.id),
          links: Array.from(document.links, a => a.href),
          overflow: document.documentElement.scrollWidth > document.documentElement.clientWidth,
          headings: document.querySelectorAll('h1').length,
        }
      })
      assert.equal(result.overflow, false, route)
      assert.equal(new Set(result.ids).size, result.ids.length, route + ' duplicate ids')
      assert.equal(result.headings, 1, route + ' page title')
      idsAt.set(route, result.ids)
      for (const link of result.links) {
        const url = new URL(link)
        assert(!['localhost', '127.0.0.1', '[::1]'].includes(url.hostname) || url.origin === origin, link)
        if (url.origin !== origin) continue
        if (url.hash) anchors.push([url.pathname, decodeURIComponent(url.hash.slice(1))])
        if (!routes.has(url.pathname)) assets.add(url.pathname)
      }
      const game = groups.find(g => g.path === route)
      if (game) {
        assert.equal(await page.locator('.experiments > li').count(), game.versions.length)
        assert.equal(await page.locator('.journal').count(), game.journal.html ? 1 : 0)
        if (game.journal.html) assert.equal(await page.locator('.journal ~ #versions').count(), 1)
      }
      if (ids.some(id => route === versionPath(id))) {
        assert.equal(await page.locator('.return-group').getAttribute('href'), '/games/' + group + '/')
        assert.deepEqual((await page.locator('.siblings .card').evaluateAll(items => items.map(a => a.pathname))).sort(),
          ids.map(versionPath).filter(path => path !== route).sort())
        assert(await page.locator('#manual .prose').first().innerText())
      }
      if (route === '/') {
        await page.locator('[data-about]').click()
        await page.locator('dialog[open]').waitFor()
        await page.keyboard.press('Escape')
        assert.equal(await page.locator('dialog[open]').count(), 0)
      }
    }
    for (const [path, id] of anchors) assert(idsAt.get(path)?.includes(id), path + '#' + id)
    for (const game of groups) for (const version of game.versions) {
      for (const notice of version.release.notices) {
        const path = '/play/' + game.id + '/' + notice.path
        assert(assets.delete(path), 'Missing public notice link ' + path)
        const response = await page.request.get(origin + path)
        assert(response.ok(), path + ': ' + response.status())
        assert.equal(digest(await response.body()), notice.sha256, path)
      }
    }
    for (const path of assets) {
      const response = await page.request.head(origin + path)
      assert(response.ok(), path + ': ' + response.status())
    }
    assert.deepEqual(failures, [])
    console.log('Checked ' + routes.size + ' routes, all local links, anchors and artwork')
  } finally { await page.close() }
}

async function standalone(browser, data, id) {
  const temp = mkdtempSync(join(tmpdir(), 'slop-web-'))
  try {
    for (const [name, contents] of Object.entries(unzipSync(data))) {
      assert(!name.startsWith('/') && !name.split('/').includes('..') && !name.includes('\\'))
      const file = join(temp, name)
      mkdirSync(dirname(file), { recursive: true })
      writeFileSync(file, contents)
    }
    await serve(temp, async origin => {
      const page = await browser.newPage()
      try {
        const errors = []
        page.on('pageerror', e => errors.push(e.message))
        page.on('response', r => {
          if (new URL(r.url()).origin !== origin || r.status() >= 400) errors.push(r.url() + ' ' + r.status())
        })
        await page.goto(origin + '/')
        await page.locator('canvas[data-ready=true],#startup button:visible').first().waitFor({ timeout: 100_000 })
        assert.equal(await page.locator('canvas[data-ready=true]').count(), 1, await page.locator('#startup').textContent())
        assert.equal(await page.evaluate(() => GameFrame.key), 'slop-games/' + group + '/' + id)
        if (!id.startsWith('godot')) await page.waitForFunction(() => emulator.ticks > 70224 * 90)
        assert.deepEqual(errors, [])
      } finally { await page.close() }
    })
  } finally { rmSync(temp, { force: true, recursive: true }) }
}

export async function downloads(browser, origin) {
  const page = await browser.newPage()
  try {
    for (const id of ids) {
      await page.goto(origin + versionPath(id))
      const release = JSON.parse(readFileSync('releases/' + group + '/' + id + '/release.json'))
      assert.equal(await page.locator('#downloads > .download').count(), release.downloads.length)
      for (const file of release.downloads) {
        const control = page.locator('#download-' + file.kind)
        assert.match(await control.innerText(), /(GBC|ZIP) · [0-9.]+ (MB|KB)/)
        const [download] = await Promise.all([
          page.waitForEvent('download', { timeout: 30_000 }),
          control.click(),
        ])
        assert.equal(await download.failure(), null)
        assert.equal(download.suggestedFilename(), basename(file.path))
        const bytes = readFileSync(await download.path())
        assert.equal(bytes.length, file.bytes)
        assert.equal(digest(bytes), file.sha256)
        if (file.kind === 'web') await standalone(browser, bytes, id)
        await download.delete()
      }
      console.log(id + ' downloads and extracted standalone player passed')
    }
  } finally { await page.close() }
}
