import { getConfig } from '@/config'
import { notifyToast } from '@/components/ui/toast'

const getApiBase = () => getConfig().apiBaseUrl

async function request<T>(url: string, options: RequestInit = {}): Promise<T> {
  const token = localStorage.getItem('token')
  const isFormData = options.body instanceof FormData

  const headers: Record<string, string> = {
    ...(isFormData ? {} : { 'Content-Type': 'application/json' }),
    ...(token ? { Authorization: `Bearer ${token}` } : {}),
    ...(options.headers as Record<string, string> || {}),
  }

  let res: Response
  try {
    res = await fetch(`${getApiBase()}${url}`, { ...options, headers })
  } catch {
    throw new Error('Unable to connect to the server. Please try again.')
  }

  

  if (res.status === 401) {
    localStorage.removeItem('token')
    localStorage.removeItem('user')
    window.location.href = '/login'
    throw new Error('Session expired. Please sign in again.')
  }

  let data: T
  try {
    data = await res.json()
  } catch {
    throw new Error('Something went wrong. Please try again.')
  }

  if (!res.ok) {
    // The middleware already strips sensitive details and only sends safe,
    // controlled messages — 5xx is "An internal server error occurred", 4xx
    // is an app-defined message (validation, SP business rule, etc.). We
    // surface whichever was returned; per-call-site catches add operation
    // context (e.g. toast "Failed to save SLA: <message>").
    const d = data as Record<string, string>
    const msg = d?.message || d?.error || `Request failed (${res.status})`
    throw new Error(msg)
  }

  return data
}

function prepareBody(body: unknown): BodyInit | undefined {
  if (body instanceof FormData) return body
  return JSON.stringify(body)
}

// Production runs behind IIS, which has the WebDAV module enabled by default
// and blocks PUT / PATCH / DELETE preflights with 405 Method Not Allowed —
// even when the action permission is otherwise granted. Rather than fight
// the host config across every deploy, every mutating call goes over POST
// (or GET for reads). The PUT/PATCH aliases are intentionally removed so
// no caller can accidentally reintroduce the issue.
export const api = {
  get: <T>(url: string) => request<T>(url),
  post: <T>(url: string, body: unknown) => request<T>(url, { method: 'POST', body: prepareBody(body) }),
  postForm: <T>(url: string, body: FormData) => request<T>(url, { method: 'POST', body }),
}

/** Build full API URL from a path like /dashboard/summary */
export function apiUrl(path: string): string {
  return `${getApiBase()}${path}`
}

// Authenticated file download. Plain <a href> can't send the JWT Bearer
// header, so the backend returns 401. We fetch with credentials, read the
// body as a blob, and trigger a download programmatically.
export async function downloadAuthenticated(path: string, filename: string): Promise<void> {
  const token = localStorage.getItem('token')

  let res: Response
  try {
    res = await fetch(`${getApiBase()}${path}`, {
      headers: token ? { Authorization: `Bearer ${token}` } : {},
    })
  } catch {
    notifyToast(`Couldn't reach the server to download "${filename}". Check your connection and try again.`, 'error')
    return
  }

  if (res.status === 401) {
    localStorage.removeItem('token'); localStorage.removeItem('user')
    window.location.href = '/login'
    return
  }

  // Surface a standard, debuggable message rather than silently doing nothing.
  // 404 here almost always means the file isn't in any configured attachment
  // root yet — fixable by pointing a root at it via usp_FinanceAttachment_SetRoot
  // (no redeploy), not a code change.
  if (!res.ok) {
    notifyToast(
      res.status === 404
        ? `"${filename}" was not found on the server (404). The file may not be in the attachments folder yet.`
        : `Download failed for "${filename}" (HTTP ${res.status}). Please try again or contact support.`,
      'error',
    )
    return
  }

  const blob = await res.blob()
  if (blob.size === 0) {
    notifyToast(`"${filename}" came back empty (0 bytes). The file may be missing on the server.`, 'error')
    return
  }

  const url = URL.createObjectURL(blob)
  const a = document.createElement('a')
  a.href = url; a.download = filename
  document.body.appendChild(a); a.click()
  a.remove(); URL.revokeObjectURL(url)
}
