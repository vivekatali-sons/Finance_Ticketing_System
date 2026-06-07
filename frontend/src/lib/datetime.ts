// Centralized datetime formatting. Backend SPs use SQL Server's GETDATE()
// which returns server-local time — and the prod box is in Asia/Dubai (GST).
// So a no-timezone-marker value like "2026-04-29T10:19:00" is already UAE
// local. JS `new Date(...)` would otherwise parse it as the BROWSER's local
// time, which drifts when a viewer sits outside UAE. Every value is force-
// parsed as +04:00 below so display is correct in any browser timezone.
//
// If the SPs ever migrate to SYSUTCDATETIME() (UTC), switch this to '+00:00'
// or 'Z'. The rest of the pipeline keeps working.

const DEFAULT_TIMEZONE = 'Asia/Dubai'
const DEFAULT_LOCALE = 'en-GB'

function toUtcDate(value: string | Date | null | undefined): Date | null {
  if (!value) return null
  if (value instanceof Date) return value
  const hasTzMarker = /Z$|[+-]\d{2}:?\d{2}$/.test(value)
  // No marker → backend value is server-local (UAE). Treat as +04:00.
  return new Date(hasTzMarker ? value : value + '+04:00')
}

export function formatDate(value: string | Date | null | undefined,
                           opts?: { timeZone?: string; locale?: string }): string {
  const d = toUtcDate(value)
  if (!d || isNaN(d.getTime())) return ''
  return d.toLocaleDateString(opts?.locale ?? DEFAULT_LOCALE, {
    day: '2-digit', month: 'short', year: 'numeric',
    timeZone: opts?.timeZone ?? DEFAULT_TIMEZONE,
  })
}

// Default formatter for ticket detail / history / on-hold timestamps:
// "29 Apr 2026, 10:07 am" in Asia/Dubai.
export function formatDateTime(value: string | Date | null | undefined,
                               opts?: { timeZone?: string; locale?: string }): string {
  const d = toUtcDate(value)
  if (!d || isNaN(d.getTime())) return ''
  return d.toLocaleString(opts?.locale ?? DEFAULT_LOCALE, {
    day: '2-digit', month: 'short', year: 'numeric',
    hour: '2-digit', minute: '2-digit', hour12: true,
    timeZone: opts?.timeZone ?? DEFAULT_TIMEZONE,
  })
}

export function formatTime(value: string | Date | null | undefined,
                           opts?: { timeZone?: string; locale?: string }): string {
  const d = toUtcDate(value)
  if (!d || isNaN(d.getTime())) return ''
  return d.toLocaleTimeString(opts?.locale ?? DEFAULT_LOCALE, {
    hour: '2-digit', minute: '2-digit', hour12: true,
    timeZone: opts?.timeZone ?? DEFAULT_TIMEZONE,
  })
}

// Live duration helper — minutes between start and end (or now if open).
// Used by the On-Hold table when an entry has no holdEndTime yet.
export function durationMinutes(start: string | Date | null | undefined,
                                end: string | Date | null | undefined): number | null {
  const a = toUtcDate(start)
  const b = end ? toUtcDate(end) : new Date()
  if (!a || !b || isNaN(a.getTime()) || isNaN(b.getTime())) return null
  return Math.max(0, Math.floor((b.getTime() - a.getTime()) / 60000))
}
