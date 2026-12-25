import { createHash } from 'node:crypto'
import { readFileSync } from 'node:fs'

export const LFS_LIMIT = 50_000_000
export const pointerPrefix = 'version https://git-lfs.github.com/spec/v1'
export const digest = bytes => createHash('sha256').update(bytes).digest('hex')

export function readAsset(path) {
  const bytes = readFileSync(path)
  if (bytes.subarray(0, pointerPrefix.length).toString() === pointerPrefix)
    throw new Error(path + ' is an unresolved Git LFS pointer. Run git lfs pull.')
  return bytes
}
