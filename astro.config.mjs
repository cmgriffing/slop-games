import { defineConfig } from 'astro/config'
import { siteOrigin } from './src/lib/origin.mjs'

export default defineConfig({
  site: siteOrigin(),
  output: 'static',
  publicDir: './.work/site-public',
  trailingSlash: 'always',
  devToolbar: { enabled: false },
})
