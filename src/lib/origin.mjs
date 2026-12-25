import { BlockList, isIP } from 'node:net'

export const localOrigin = 'http://localhost:4321'

const local = new BlockList()
for (const [network, bits] of [['0.0.0.0', 8], ['10.0.0.0', 8], ['127.0.0.0', 8],
  ['169.254.0.0', 16], ['172.16.0.0', 12], ['192.168.0.0', 16]]) local.addSubnet(network, bits)
local.addAddress('::', 'ipv6')
local.addAddress('::1', 'ipv6')
local.addSubnet('fc00::', 7, 'ipv6')
local.addSubnet('fe80::', 10, 'ipv6')

function publicHost(hostname) {
  const host = hostname.replace(/^\[|\]$|\.$/g, '')
  const family = isIP(host)
  if (family) return !local.check(host, family === 6 ? 'ipv6' : 'ipv4')
  return host.includes('.') && !/\.(localhost|local)$/.test(host) &&
    host.split('.').every(label => /^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$/.test(label))
}

export function siteOrigin(env = process.env) {
  const key = env.SITE_URL !== undefined ? 'SITE_URL' : 'CF_PAGES_URL'
  const value = env[key]
  if (value === undefined && !env.CF_PAGES) return localOrigin
  // Check the raw value as well. URL normalizes dot segments and empty
  // credentials, and its search/hash getters hide empty ? and # suffixes.
  if (/^https:\/\/[^/?#@\\\s]+\/?$/i.test(value) && URL.canParse(value)) {
    const url = new URL(value)
    if (publicHost(url.hostname)) return url.origin
  }
  throw new Error('Set ' + key + ' to a public HTTPS origin such as https://games.example without credentials, paths, queries or fragments.' +
    (key === 'CF_PAGES_URL' ? ' Set SITE_URL to use a permanent origin on Cloudflare Pages.' : ''))
}
