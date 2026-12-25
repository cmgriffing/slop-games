import { statSync } from 'node:fs'
import { posix } from 'node:path'
import { decodeHTML } from 'entities'
import { Marked, Renderer } from 'marked'
import { readAsset } from '../../scripts/files.mjs'
import { coverPath, requireFile } from './catalog.mjs'

const escape = value => value.replaceAll('&', '&amp;').replaceAll('<', '&lt;')
  .replaceAll('>', '&gt;').replaceAll('"', '&quot;')
const anchor = text => text.toLowerCase().replace(/[^\p{Letter}\p{Number} -]/gu, '').trim().replaceAll(/\s+/g, '-')
const read = file => readAsset(file).toString('utf8')

function plain(tokens) {
  return tokens.map(token => {
    if (['image', 'html', 'del'].includes(token.type)) return ''
    if (token.type === 'br') return ' '
    if (token.tokens) return plain(token.tokens)
    return token.type === 'text' ? decodeHTML(token.text) : token.text
  }).join('')
}

const clean = token => plain(token.tokens).replace(/\s+/g, ' ').trim()
const localServer = /localhost|127\.0\.0\.1|\[::1\]|\.command\b|http\.server/i
const command = /(?:^|\s)(?:\.\/|(?:python3?|node|godot)\s+(?:[./-]|\S+\.(?:m?js|py))|(?:npm|pnpm|npx|yarn)\s+\S+)/i

// Use the same tokens as the manual, without copying HTML or shell examples
// into the page description. Leave the visible source heading untouched.
function documentCopy(path, content, tokens) {
  const name = posix.basename(path).replace(/\.(?:md|txt)$/i, '')
  if (/^licen[sc]e$/i.test(name))
    return { subject: /^MIT License\s*$/im.test(content) ? 'MIT license' : 'Project license' }
  if (/^notices?$/i.test(name)) return { subject: 'Credits and notices' }
  const heading = tokens.find(token => token.type === 'heading' && token.depth === 1)
    ?? tokens.find(token => token.type === 'heading')
  const words = name.replace(/[-_]+/g, ' ').toLowerCase()
  const subject = (heading && clean(heading)) || words.charAt(0).toUpperCase() + words.slice(1)
  for (const token of tokens) {
    if (token.type !== 'paragraph' || localServer.test(token.raw) ||
        token.tokens.every(t => ['image', 'codespan', 'link', 'br'].includes(t.type) || !t.text?.trim())) continue
    const text = clean(token)
    if (!/\p{Letter}/u.test(text) || command.test(text) || text === subject) continue
    const summary = text.length > 160 ? text.slice(0, 157).replace(/\s+\S*$/, '') + '…' : text
    return { subject, summary }
  }
  return { subject }
}

// Treat README links like paths on disk. Keep only reachable supporting documents,
// and keep source code, launcher files and private test metadata out of the site.
export function renderManual(root, version, media, override) {
  const queue = new Map()
  const docs = []
  const base = version.path
  const main = version.readme
  const journal = !version.release
  const mainFragment = hash => journal ? '#journal-' + hash.slice(1) : hash

  function render(path, content, doc) {
    const renderer = new Renderer()
    // Keep page anchors usable even for a project titled “Manual” or a
    // README with its own “Downloads” section.
    const ids = new Set(journal && !doc ? [] : ['main'])
    if (!doc && !journal) {
      for (const id of ['player', 'manual', 'journal', 'downloads', 'cartridge-manual']) ids.add(id)
    }
    let hasTitle = false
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
      const name = anchor(text) || 'section'
      let id = name
      for (let n = 1; ids.has(id); n++) id = name + '-' + n
      ids.add(id)
      if (journal && path === main) id = 'journal-' + id
      const level = doc
        ? Math.max(hasTitle ? 2 : 1, depth)
        : Math.min(6, Math.max(2, depth + headingOffset))
      if (level === 1) hasTitle = true
      return '<h' + level + ' id="' + id + '">' + this.parser.parseInline(tokens) + '</h' + level + '>\n'
    }
    renderer.table = function (token) {
      return '<div class="table-wrap" tabindex="0" role="region" aria-label="Scrollable table">' +
        Renderer.prototype.table.call(this, token) + '</div>'
    }
    renderer.image = function ({ href, text }) {
      const src = image(local(href).target)
      if (doc && text.trim()) doc.illustration ??= { src, alt: text.trim() }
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
      if (href.startsWith('#')) return link(path === main ? mainFragment(href) : href)
      if (/^mailto:/i.test(href)) return link(href)
      const { target, hash } = local(href)
      if (target === main) {
        const page = journal ? coverPath(version) : base
        return link(page + (hash ? mainFragment(hash) : journal ? '#journal' : '#manual'))
      }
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
    if (doc) Object.assign(doc, documentCopy(path, content, tokens))
    if (journal && path === main) {
      // Allow the owner to leave headings for future entries without showing stubs.
      for (let i = tokens.length - 1; i >= 0; i--) {
        if (tokens[i].type !== 'heading') continue
        const next = tokens.slice(i + 1).find(token => token.type !== 'space')
        if (!next || (next.type === 'heading' && next.depth <= tokens[i].depth)) tokens.splice(i, 1)
      }
    }
    // A journal and a README can share the player's h1. Supporting documents
    // have a page of their own, even when the source has no top-level heading.
    const headingOffset = Number(tokens.some(token => token.type === 'heading' && token.depth === 1))
    const html = md.parser(tokens)
    return doc && !hasTitle ? '<h1>' + escape(doc.subject) + '</h1>\n' + html : html
  }

  const html = render(main, override ?? read(posix.join(root, main)))
  for (const [path, doc] of queue) {
    requireFile(root, path, version.id + ' documentation')
    const content = read(posix.join(root, path))
    const title = content.match(/^# (.*)$/m)?.[1] || posix.basename(path)
    const markdown = /\.md$/i.test(path)
    const html = markdown ? render(path, content, doc)
      : '<h1>' + escape(title) + '</h1><pre class="plain">' + escape(content) + '</pre>'
    if (!markdown) Object.assign(doc, documentCopy(path, content, new Marked().lexer(content)))
    docs.push({ ...doc, title, html })
  }
  return { html, docs, plainText: version.manual ? read(posix.join(root, version.manual)) : '' }
}
