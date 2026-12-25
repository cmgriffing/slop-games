import { defineConfig } from 'astro/config'

export default defineConfig({
  output: 'static',
  publicDir: './.work/site-public',
  trailingSlash: 'always',
  devToolbar: { enabled: false },
})
