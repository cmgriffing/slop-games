import { defineCollection } from 'astro:content'
import { z } from 'astro/zod'
import { catalogSchema, versionSchema } from './lib/catalog.mjs'
import { releaseSchema } from './lib/release.mjs'
import { isLibraryInput, library, publish } from '../scripts/library.mjs'

const manual = z.object({
  html: z.string(), plainText: z.string(),
  docs: z.array(z.object({ slug: z.string(), title: z.string(), path: z.string(), html: z.string() })),
})
const game = catalogSchema.extend({
  path: z.string(), artwork: z.string(), journal: manual,
  versions: z.array(versionSchema.extend({
    path: z.string(), artwork: z.string(), preview: z.string(), guide: manual,
    release: releaseSchema, launchBytes: z.int().positive(),
  })),
})

const games = defineCollection({
  schema: game,
  loader: {
    name: 'game-catalog',
    async load({ store, parseData, watcher, logger }) {
      async function refresh() {
        const catalog = library()
        await publish(catalog)
        store.clear()
        for (const group of catalog.groups) {
          const id = group.id
          store.set({ id, data: await parseData({ id, data: group }) })
        }
      }
      await refresh()
      // Coalesce editor saves and serialize publishes so one cleanup cannot
      // remove another refresh's new images or interrupt a game in progress.
      let pending = Promise.resolve()
      let timer: ReturnType<typeof setTimeout>
      watcher?.on('all', (event, path) => {
        if (!['change', 'add', 'unlink'].includes(event) || !isLibraryInput(path)) return
        clearTimeout(timer)
        timer = setTimeout(() => {
          pending = pending.then(refresh).catch(error => logger.error(String(error)))
        }, 80)
      })
    },
  },
})

export const collections = { games }
