import { readFileSync } from 'node:fs'
import { join } from 'node:path'

export const siteName = 'Slop Games'
export const imageWidth = 1200
export const imageHeight = 630

export const previewIndex = (work = '.work') => join(work, 'previews.json')
export const readPreviewIndex = work => JSON.parse(readFileSync(previewIndex(work), 'utf8'))
