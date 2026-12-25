import { existsSync, mkdirSync, readdirSync, readFileSync, statSync, writeFileSync } from 'node:fs'
import { dirname, join, relative } from 'node:path'
import { partsFor, PAGES_LIMIT } from '../src/lib/transfer.mjs'
import { releaseFiles } from '../src/lib/release.mjs'
import { digest, readAsset } from './files.mjs'

export function writeSiteFile(file, bytes) {
  if (existsSync(file) && readFileSync(file).equals(bytes)) return
  mkdirSync(dirname(file), { recursive: true })
  writeFileSync(file, bytes)
}

export function publishFile(target, path, data, limit = PAGES_LIMIT) {
  let offset = 0
  const parts = partsFor(path, data.length, limit)
  for (const part of parts) {
    const file = join(target, part.path)
    writeSiteFile(file, data.subarray(offset, offset + part.bytes))
    offset += part.bytes
  }
  return parts.map(part => part.path)
}

export function publishReleases(groups, target) {
  const written = new Set()
  const output = new Set()
  for (const group of groups) for (const version of group.versions) {
    for (const file of releaseFiles(version.release)) {
      const path = 'play/' + group.id + '/' + file.path
      if (written.has(path)) continue
      const parts = publishFile(target, path, readAsset(join('releases', group.id, file.path)))
      for (const part of parts) output.add(part)
      written.add(path)
    }
  }
  return output
}

export function verifyPublished(groups, target) {
  const paths = new Set()
  for (const group of groups) for (const version of group.versions) {
    for (const file of releaseFiles(version.release)) {
      const path = 'play/' + group.id + '/' + file.path
      const chunks = partsFor(path, file.bytes).map(part => {
        paths.add(part.path)
        const bytes = readAsset(join(target, part.path))
        if (bytes.length !== part.bytes) throw new Error('Wrong part length: ' + part.path)
        return bytes
      })
      if (digest(Buffer.concat(chunks)) !== file.sha256) throw new Error('Published digest mismatch: ' + path)
    }
  }
  return paths
}

const privateFile = /(^|\/)(?:archives|\.git|\.godot|__pycache__|save-states|.*\.gbc\.debug)(?:\/|$)|\.(?:bundle|sav|ram|pyc|gbstate\.json|log|noi|map)$/i
const privatePath = /\/(?:Users|Volumes|private\/(?:tmp|var)|home)\/[\w.-]+\/|[A-Z]:\\Users\\/i

export function checkOutput(root, allowed) {
  const missing = new Set(allowed)
  let count = 0
  let largest = { bytes: 0, path: '' }
  for (const entry of readdirSync(root, { recursive: true, withFileTypes: true })) {
    if (entry.isDirectory()) continue
    const file = join(entry.parentPath, entry.name)
    const path = relative(root, file).replaceAll('\\', '/')
    if (!entry.isFile() || privateFile.test(path)) throw new Error('Private or unsafe output: ' + path)
    const bytes = statSync(file).size
    if (bytes > PAGES_LIMIT) throw new Error(path + ' exceeds 25 MiB (' + bytes + ' bytes)')
    if (bytes > largest.bytes) largest = { bytes, path }
    if (allowed && !allowed.has(path) && !/^_astro\/[^/]+\.(?:js|css|woff2?|ttf|webp|png|svg|jpg)$/.test(path))
      throw new Error('Unlisted site file: ' + path)
    const data = readAsset(file)
    if (/\.(?:html|js|css|json|txt|md)$/i.test(path) && privatePath.test(data.toString('utf8')))
      throw new Error('Private path in ' + path)
    missing.delete(path)
    count++
  }
  if (missing.size) throw new Error('Missing site output: ' + [...missing].join(', '))
  return { count, largest }
}
