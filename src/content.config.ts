import { defineCollection } from 'astro:content'
import { z } from 'astro/zod'
import { catalogSchema, versionSchema } from './lib/catalog.mjs'
import { releaseSchema } from './lib/release.mjs'
import { library, publish } from '../scripts/library.mjs'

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
    async load({ store, parseData, watcher }) {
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
      watcher?.on('change', async path => {
        if (/[/\\]games[/\\].*(?:catalog\.json|\.md|\.txt)$/.test(path)) await refresh()
      })
    },
  },
})

export const collections = { games }
