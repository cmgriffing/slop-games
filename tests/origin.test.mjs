import { test } from 'node:test'
import assert from 'node:assert/strict'
import { siteOrigin } from '../src/lib/origin.mjs'

const pages = { CF_PAGES: '1', CF_PAGES_URL: 'https://branch.slop-games.pages.dev/' }

test('use a permanent origin before the Pages deployment, and localhost only when unconfigured', () => {
  assert.equal(siteOrigin({}), 'http://localhost:4321')
  assert.equal(siteOrigin(pages), 'https://branch.slop-games.pages.dev')
  assert.equal(siteOrigin({ CF_PAGES_URL: pages.CF_PAGES_URL }), 'https://branch.slop-games.pages.dev')
  assert.equal(siteOrigin({ ...pages, SITE_URL: 'https://GAMES.example:443/' }), 'https://games.example')
  assert.equal(siteOrigin({ CF_PAGES: '1', SITE_URL: 'https://games.example:8443' }), 'https://games.example:8443')
  assert.throws(() => siteOrigin({ CF_PAGES: '1' }), /CF_PAGES_URL.*SITE_URL/)
})

test('never silently fall back from a broken or nonpublic origin', () => {
  for (const value of ['', ' ', 'not a url', 'https:games.example', 'http://games.example', 'https://user:pass@games.example',
    'https://@games.example', 'https://games.example/path', 'https://games.example/..', 'https://games.example/?',
    'https://games.example/#', 'https://games.example?q', 'https://games.example#tag', 'https://games.example:90000',
    'https://localhost', 'https://play.localhost.', 'https://127.1:8443', 'https://0.0.0.0', 'https://[::1]',
    'https://[::ffff:127.0.0.1]', 'https://192.168.1.1', 'https://[fc00::42]']) {
    assert.throws(() => siteOrigin({ ...pages, SITE_URL: value }), /SITE_URL.*HTTPS/, value)
    assert.throws(() => siteOrigin({ ...pages, CF_PAGES_URL: value }), /CF_PAGES_URL.*HTTPS/, value)
  }
})
