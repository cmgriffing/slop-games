import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { mkdirSync } from 'node:fs'
import { ids, oneShot, persistent } from './browser-support.mjs'
import { cartridge, checkText, keyFor, moveAndSave, oneShotGame, persistentGame, saved } from './campaigns.mjs'
import { enter } from './player.mjs'
import { digest } from '../scripts/files.mjs'

async function fingerprints(page) {
  const stores = await page.evaluate(async () => (await indexedDB.databases()).map(db => db.name))
  for (const id of [oneShot, persistent]) assert(stores.includes(keyFor(id)), 'Missing database ' + id)
  const saves = [
    ...await page.evaluate(keys => keys.map(key => localStorage.getItem(key)), ids.slice(0, 2).map(keyFor)),
    await saved(page, oneShot, 'checkpoint.json'),
    await saved(page, persistent, 'marigold.sav'),
  ]
  assert(saves.every(Boolean))
  const hashes = saves.map(digest)
  assert.equal(new Set(hashes).size, ids.length)
  return hashes
}

export async function sessions(browser, origin) {
  if (process.env.DEV_ORIGIN) throw new Error('Use the static server for the same-origin rebuild test.')
  const page = await browser.newPage()
  const output = '.work/browser/'
  mkdirSync(output, { recursive: true })
  const errors = []
  page.on('pageerror', e => errors.push(e.message))
  async function play(id, stage) {
    const resume = stage !== 'new'
    await page.setViewportSize(id.startsWith('godot') ? {width: 1152, height: 720} : {width: 480, height: 432})
    const frame = await enter(page, origin, id)
    async function capture(name) {
      await frame.locator('canvas').screenshot({path: output + stage + '-' + name + '.png'})
      await checkText(frame, name)
    }
    if (id === oneShot) await oneShotGame(page, frame, capture, resume)
    else if (id === persistent) await persistentGame(page, frame, capture, resume)
    else await cartridge(page, frame, id, capture, resume)
    assert.equal(await page.evaluate(() => scrollY), 0, 'Gameplay keys moved the page')
    assert.deepEqual(errors, [])
    console.log(stage, id, 'passed')
    return frame
  }
  try {
    for (const id of ids) await play(id, 'new')
    await page.goto(origin + '/')
    const first = await fingerprints(page)
    for (const id of [ids[0], oneShot, persistent]) await play(id, 'reopen')
    const mod = await play(ids[1], 'reopen')
    await moveAndSave(page, mod)
    await mod.locator('canvas').screenshot({path: output + 'updated-town.png'})
    await page.goto(origin + '/')
    const updated = await fingerprints(page)
    assert.notEqual(updated[1], first[1], 'Moving and saving did not change ModRetro')
    assert.deepEqual(updated, first.with(1, updated[1]), 'Saving ModRetro changed another game')
    // Keep the same browser origin and profile as we replace the static output.
    execFileSync(process.execPath, ['node_modules/astro/bin/astro.mjs', 'build'], {stdio: ['ignore', 'ignore', 'inherit']})
    execFileSync(process.execPath, ['scripts/check-dist.mjs'], {stdio: 'inherit'})
    for (const id of ids) await play(id, 'rebuilt')
    await page.goto(origin + '/')
    assert.deepEqual(await fingerprints(page), updated)
    console.log('All four independent checkpoints survived a rebuild')
  } catch (error) {
    await page.screenshot({path: output + 'failure.png'})
    throw error
  } finally { await page.close() }
}
