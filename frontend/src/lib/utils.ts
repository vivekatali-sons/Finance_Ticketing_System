import { type ClassValue, clsx } from 'clsx'
import { twMerge } from 'tailwind-merge'

export function cn(...inputs: ClassValue[]) {
  return twMerge(clsx(inputs))
}

// Count whitespace-delimited words. Used to enforce a minimum-detail rule on
// free-text reasons (e.g. a ticket cancellation / task hold must explain why).
export const MIN_REASON_WORDS = 5
export function countWords(s: string | null | undefined): number {
  return (s ?? '').trim().split(/\s+/).filter(Boolean).length
}

// New-system tickets use a 2026-based id range (WorkOrder identity reseeded to
// 2026000000+), so display them as 2026-NNNNNN. Legacy/migrated tickets (id below
// that) keep their plain numeric id. The full numeric id is still used internally.
export function formatTicketId(id: number | string | null | undefined): string {
  if (id == null) return ''
  const n = typeof id === 'string' ? Number(id) : id
  return Number.isFinite(n) && n >= 2026000000
    ? `2026-${String(n - 2026000000).padStart(6, '0')}`
    : String(id)
}
