import type { CollectionEntry } from 'astro:content'
export type Group = CollectionEntry<'games'>['data']
export type Version = Group['versions'][number]

export function size(bytes: number) {
  return bytes >= 1_000_000 ? (bytes / 1_000_000).toFixed(1) + ' MB' : Math.ceil(bytes / 1000) + ' KB'
}
export function title(version: Version) {
  const mode = version.experiment.executionMode
  return version.name + (mode ? ' · ' + mode : '')
}

export function releaseUrl(group: Group, path: string) {
  return '/play/' + group.id + '/' + path
}
