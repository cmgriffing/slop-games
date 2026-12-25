// Also embedded in prepared frames, so the site and the games request the same parts.
export const PAGES_LIMIT = 25 * 1024 * 1024

export function partsFor(path, bytes, limit = PAGES_LIMIT) {
  if (bytes <= limit) return [{ path, bytes }]
  return Array.from({ length: Math.ceil(bytes / limit) }, (_, index) => ({
    path: path + '.part' + String(index + 1).padStart(3, '0'),
    bytes: Math.min(bytes - index * limit, limit),
  }))
}

export async function verifyBytes(bytes, expected) {
  // Web Crypto needs HTTPS or loopback. On an insecure LAN still enforce lengths.
  if (bytes.length !== expected.bytes) throw new Error('Incomplete transfer of ' + expected.path)
  if (globalThis.crypto?.subtle) {
    const sum = new Uint8Array(await crypto.subtle.digest('SHA-256', bytes))
    const hex = Array.from(sum, n => n.toString(16).padStart(2, '0')).join('')
    if (hex !== expected.sha256) throw new Error('Integrity check failed for ' + expected.path)
  }
  return bytes
}

export async function receive(file, progress, signal, limit = PAGES_LIMIT) {
  if (file.bytes > limit && !globalThis.crypto?.subtle)
    throw new Error('Use HTTPS or localhost to verify split downloads.')
  const bytes = new Uint8Array(file.bytes)
  let offset = 0
  for (const part of partsFor(file.path, file.bytes, limit)) {
    const response = await fetch(part.path, { signal })
    if (!response.ok) throw new Error('Request failed (' + response.status + ') for ' + part.path)
    const end = offset + part.bytes
    const add = chunk => {
      if (offset + chunk.length > end) throw new Error('Unexpected data for ' + part.path)
      bytes.set(chunk, offset)
      offset += chunk.length
      progress(chunk.length)
    }
    const reader = response.body?.getReader()
    if (reader) {
      while (true) {
        const { value, done } = await reader.read()
        if (done) break
        add(value)
      }
    } else {
      progress(null)
      add(new Uint8Array(await response.arrayBuffer()))
    }
    if (offset !== end) throw new Error('Incomplete transfer of ' + part.path)
  }
  return verifyBytes(bytes, file)
}
