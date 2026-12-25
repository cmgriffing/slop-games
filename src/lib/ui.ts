import type { CollectionEntry } from 'astro:content'
import { hasComparison } from './catalog.mjs'
export type Group = CollectionEntry<'games'>['data']
export type Version = Group['versions'][number]

export function size(bytes: number) {
  return bytes >= 1_000_000 ? (bytes / 1_000_000).toFixed(1) + ' MB' : Math.ceil(bytes / 1000) + ' KB'
}
export function title(group: Group, version: Version) {
  if (!hasComparison(group)) return group.title
  const mode = version.experiment.executionMode
  return version.name + (mode ? ' · ' + mode : '')
}

export function playerBack(group: Group) {
  return hasComparison(group)
    ? { href: group.path, label: 'All versions' }
    : { href: '/', label: 'Game library' }
}

export function releaseUrl(group: Group, path: string) {
  return '/play/' + group.id + '/' + path
}
