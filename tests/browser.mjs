import { failures, storage, touch } from './conditions.mjs'
import { sessions } from './sessions.mjs'
import { collection } from './collection.mjs'
import { launch, serve, ids } from './browser-support.mjs'
import { pages, downloads } from './downloads.mjs'
import { enter } from './player.mjs'

const suites = {
  pages,
  collection,
  downloads,
  failures, storage, touch,
  sessions,
  async player(browser, origin) {
    for (const id of ids) {
      const page = await browser.newPage({viewport: {width: 1152, height: 720}})
      try {
        await enter(page, origin, id, {keyboard: true, inspect: true})
        console.log(id + ' launch, layout, fullscreen and manual passed')
      } finally { await page.close() }
    }
  },
}
const selected = process.argv.length > 2 ? process.argv.slice(2) : Object.keys(suites)
const browser = await launch()
try {
  async function run(origin) {
    for (const name of selected) {
      try { await suites[name](browser, origin) }
      catch (error) { console.error('Failed ' + name, error); process.exitCode = 1 }
    }
  }
  if (process.env.DEV_ORIGIN) await run(process.env.DEV_ORIGIN)
  else await serve('dist', run)
} finally { await browser.close() }
