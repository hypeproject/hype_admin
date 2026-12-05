import { atom } from 'jotai'

export type AdminSession = {
  rank: { name: string; label: string }
  permissions: string[]
  limits: { banMaxDuration: number }
  capabilities: Record<string, boolean>
  counts: { openReports: number; watchdogUnread: number }
}

export const sessionAtom = atom<AdminSession | null>(null)

/**
 * Matches a node against the wildcard grammar the server uses: `*` grants
 * everything, `a.*` grants `a.b` but never `a` itself.
 */
export const hasPermission = (permissions: string[], node: string): boolean =>
  permissions.some(
    (entry) =>
      entry === '*' ||
      entry === node ||
      (entry.endsWith('.*') && node.startsWith(entry.slice(0, -1)))
  )

const asRecord = (value: unknown): Record<string, unknown> | null =>
  typeof value === 'object' && value !== null && !Array.isArray(value)
    ? (value as Record<string, unknown>)
    : null

const asStringArray = (value: unknown): string[] | null =>
  Array.isArray(value) && value.every((entry) => typeof entry === 'string') ? value : null

/** The server omits the session field until it sends one, so null is a live state here, not an error. */
export const toAdminSession = (value: unknown): AdminSession | null => {
  const source = asRecord(value)
  if (!source) return null

  const rank = asRecord(source.rank)
  const limits = asRecord(source.limits)
  const counts = asRecord(source.counts)
  const permissions = asStringArray(source.permissions)

  if (!rank || !limits || !counts || !permissions) return null
  if (typeof rank.name !== 'string' || typeof rank.label !== 'string') return null
  if (typeof limits.banMaxDuration !== 'number') return null
  if (typeof counts.openReports !== 'number' || typeof counts.watchdogUnread !== 'number') return null

  const capabilities: Record<string, boolean> = {}

  for (const [key, entry] of Object.entries(asRecord(source.capabilities) ?? {})) {
    if (typeof entry === 'boolean') capabilities[key] = entry
  }

  return {
    rank: { name: rank.name, label: rank.label },
    permissions,
    limits: { banMaxDuration: limits.banMaxDuration },
    capabilities,
    counts: { openReports: counts.openReports, watchdogUnread: counts.watchdogUnread },
  }
}
