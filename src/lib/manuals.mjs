import { statSync } from 'node:fs'
import { posix } from 'node:path'
import { Marked, Renderer } from 'marked'
import { readAsset } from '../../scripts/files.mjs'
import { requireFile } from './catalog.mjs'

const escape = value => value.replaceAll('&', '&amp;').replaceAll('<', '&lt;')
  .replaceAll('>', '&gt;').replaceAll('"', '&quot;')
const anchor = text => text.toLowerCase().replace(/[^\p{Letter}\p{Number} -]/gu, '').trim().replaceAll(/\s+/g, '-')
const read = file => readAsset(file).toString('utf8')

// Treat README links like paths on disk. Keep only reachable supporting documents,
// and keep source code, launcher files and private test metadata out of the site.
export function renderManual(root, version, media, override) {
  const queue = new Map()
  const docs = []
  const base = version.path
  const main = version.readme
  const journal = !version.release

  function render(path, content) {
    const renderer = new Renderer()
    const ids = new Map()
    function local(href) {
      const [part, fragment] = href.split('#')
      const target = posix.normalize(posix.join(posix.dirname(path), decodeURIComponent(part)))
      if (target.startsWith('../') || target === '..' || !statSync(posix.join(root, target), { throwIfNoEntry: false }))
        throw new Error(version.id + ' ' + path + ': broken relative link ' + href)
      return { target, hash: fragment ? '#' + encodeURIComponent(decodeURIComponent(fragment)) : '' }
    }
    function image(target) {
      if (!/\.(?:png|jpe?g|webp|gif)$/i.test(target)) throw new Error('Unsupported manual image ' + target)
      return media(requireFile(root, target, version.id + ' ' + path))
    }
    renderer.html = ({ text }) => escape(text)
    renderer.heading = function ({ tokens, depth, text }) {
      const name = anchor(text)
      const count = ids.get(name) ?? 0
      ids.set(name, count + 1)
      const id = count ? name + '-' + count : name
      const level = Math.min(6, depth + Number(!journal && path === main))
      return '<h' + level + ' id="' + id + '">' + this.parser.parseInline(tokens) + '</h' + level + '>\n'
    }
    renderer.table = function (token) {
      return '<div class="table-wrap" tabindex="0" role="region" aria-label="Scrollable table">' +
        Renderer.prototype.table.call(this, token) + '</div>'
    }
    renderer.image = function ({ href, text }) {
      const src = image(local(href).target)
      return '<img src="' + escape(src) + '" alt="' + escape(text) + '" loading="lazy" decoding="async">'
    }
    renderer.link = function ({ href, tokens }) {
      const label = this.parser.parseInline(tokens)
      const link = url => '<a href="' + escape(url) + '">' + label + '</a>'
      if (/^https?:/i.test(href)) {
        const url = new URL(href)
        if (['localhost', '127.0.0.1', '[::1]'].includes(url.hostname))
          return label + ' <code class="example">Local example · ' + escape(href) + '</code>'
        return link(href)
      }
      if (/^(?:#|mailto:)/i.test(href)) return link(href)
      const { target, hash } = local(href)
      if (target === main) return link(base + (hash || (journal ? '' : '#manual')))
      if (journal) {
        const game = version.versions.find(v => target === v.id || target === v.id + '/' + v.readme)
        if (game) return link(game.path + (hash || (target === game.id ? '' : '#manual')))
      }
      if (target === version.manual) return link(base + '#cartridge-manual')
      if (/\.(?:png|jpe?g|webp|gif)$/i.test(target)) return link(image(target))
      if (/\.(?:md|txt)$/i.test(target) || posix.basename(target) === 'LICENSE') {
        const slug = anchor(target.replace(/\.(?:md|txt)$/i, '').replaceAll('/', '-'))
        const url = base + 'guide/' + slug + '/'
        queue.set(target, { slug, path: url })
        return link(url + hash)
      }
      if (journal) throw new Error('Link the journal to a version README or supporting document: ' + target)
      return '<a class="source-link" href="' + base + '#download-source">' + label +
        ' <small>Source ZIP · ' + escape(target) + (target.endsWith('playtest-report.json') ? ' (summary)' : '') + '</small></a>'
    }
    const md = new Marked({ renderer, gfm: true })
    const tokens = md.lexer(content.replace(/<!--[\s\S]*?-->/g, '').trim())
    if (journal && path === main) {
      // Allow the owner to leave headings for future entries without showing stubs.
      for (let i = tokens.length - 1; i >= 0; i--) {
        if (tokens[i].type !== 'heading') continue
        const next = tokens.slice(i + 1).find(token => token.type !== 'space')
        if (!next || (next.type === 'heading' && next.depth <= tokens[i].depth)) tokens.splice(i, 1)
      }
    }
    return md.parser(tokens)
  }

  const html = render(main, override ?? read(posix.join(root, main)))
  for (const [path, doc] of queue) {
    requireFile(root, path, version.id + ' documentation')
    const content = read(posix.join(root, path))
    const title = content.match(/^# (.*)$/m)?.[1] || posix.basename(path)
    docs.push({ ...doc, title, html: path.endsWith('.md') ? render(path, content)
      : '<h1>' + escape(title) + '</h1><pre class="plain">' + escape(content) + '</pre>' })
  }
  return { html, docs, plainText: version.manual ? read(posix.join(root, version.manual)) : '' }
}
