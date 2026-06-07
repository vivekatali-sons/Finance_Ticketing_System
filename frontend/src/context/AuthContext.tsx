import { createContext, useContext, useState, useEffect, type ReactNode } from 'react'
import { apiUrl } from '@/services/api'

interface User {
  userId: number
  username: string
  fullName: string
  email: string
  role: string
  roleId: number
  permissions?: string[]
}

export interface LookupItem {
  id: number
  name: string
  description?: string | null
  isActive: boolean
}

export interface FilterLookups {
  statuses: LookupItem[]
  priorities: LookupItem[]
  categories: LookupItem[]
  technicians: LookupItem[]
}

interface AuthContextType {
  user: User | null
  token: string | null
  isAuthenticated: boolean
  lookups: FilterLookups | null
  hasPermission: (perm: string) => boolean
  login: (token: string, user: User) => void
  logout: () => void
}

const AuthContext = createContext<AuthContextType | undefined>(undefined)

function extractPermissions(token: string): string[] {
  try {
    const payload = JSON.parse(atob(token.split('.')[1]))
    const perms = payload.permission
    if (Array.isArray(perms)) return perms
    if (typeof perms === 'string') return [perms]
    return []
  } catch { return [] }
}

// Hydrate from localStorage synchronously so the very first render has the
// correct isAuthenticated value. Doing this in a useEffect causes a one-frame
// flash where ProtectedRoute thinks the user is logged out, redirects to
// /login, and the post-effect re-render lands on /dashboard — i.e. every
// browser refresh loses the route. Reading at construction time fixes that.
function loadInitial(): { token: string | null; user: User | null } {
  try {
    const savedToken = localStorage.getItem('token')
    const savedUser = localStorage.getItem('user')
    if (!savedToken || !savedUser) return { token: null, user: null }
    const parsed = JSON.parse(savedUser) as User
    if (!parsed.permissions) parsed.permissions = extractPermissions(savedToken)
    return { token: savedToken, user: parsed }
  } catch {
    return { token: null, user: null }
  }
}

export function AuthProvider({ children }: { children: ReactNode }) {
  const initial = loadInitial()
  const [user, setUser] = useState<User | null>(initial.user)
  const [token, setToken] = useState<string | null>(initial.token)
  const [lookups, setLookups] = useState<FilterLookups | null>(null)

  // Fetch master filter lookups (statuses / priorities / categories / technicians)
  // once after login. Backed by GET /api/lookup/all (single roundtrip, returns
  // master rows from the SPs). Frontend dropdowns read from this so they
  // never derive options from the visible page.
  useEffect(() => {
    if (!token) { setLookups(null); return }
    fetch(apiUrl('/lookup/all'), { headers: { Authorization: `Bearer ${token}` } })
      .then(r => r.json())
      .then(json => { if (json?.data) setLookups(json.data as FilterLookups) })
      .catch(() => { /* keep previous lookups; dropdowns will fall back */ })
  }, [token])

  const login = (newToken: string, newUser: User) => {
    if (!newUser.userId || newUser.userId === 0) {
      try {
        const payload = JSON.parse(atob(newToken.split('.')[1]))
        const uid = payload['http://schemas.xmlsoap.org/ws/2005/05/identity/claims/nameidentifier']
        if (uid) newUser.userId = Number(uid)
      } catch { /* ignore */ }
    }
    if (!newUser.permissions || newUser.permissions.length === 0) {
      newUser.permissions = extractPermissions(newToken)
    }
    setToken(newToken)
    setUser(newUser)
    localStorage.setItem('token', newToken)
    localStorage.setItem('user', JSON.stringify(newUser))
  }

  const logout = () => {
    setToken(null)
    setUser(null)
    setLookups(null)
    localStorage.removeItem('token')
    localStorage.removeItem('user')
  }

  const hasPermission = (perm: string) => {
    if (!user) return false
    if (user.role === 'Admin') return true
    return user.permissions?.includes(perm) ?? false
  }

  return (
    <AuthContext.Provider value={{ user, token, isAuthenticated: !!token, lookups, hasPermission, login, logout }}>
      {children}
    </AuthContext.Provider>
  )
}

export function useAuth() {
  const ctx = useContext(AuthContext)
  if (!ctx) throw new Error('useAuth must be used within AuthProvider')
  return ctx
}
