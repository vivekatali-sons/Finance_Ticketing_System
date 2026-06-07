import { useEffect, useRef, useState } from 'react'
import { useNavigate, useSearchParams } from 'react-router'
import { Loader2, AlertCircle } from 'lucide-react'
import { useAuth } from '@/context/AuthContext'
import { api } from '@/services/api'

interface TokenLoginResponse {
  token: string
  username: string
  fullName: string
  email: string
  role: string
  permissions?: string[]
  ticketScope?: string
}

export function AuthCallbackPage() {
  const [searchParams] = useSearchParams()
  const navigate = useNavigate()
  const { login } = useAuth()
  const [error, setError] = useState<string | null>(null)
  const fired = useRef(false)

  useEffect(() => {
    if (fired.current) return
    fired.current = true

    const token = searchParams.get('token')
    if (!token) {
      setError('No authentication token provided')
      return
    }

    api.post<TokenLoginResponse>('/auth/token-login', { token })
      .then((res: any) => {
        const d = res.data || res
        if (d?.token) {
          login(d.token, {
            userId: 0,
            username: d.username,
            fullName: d.fullName,
            email: d.email,
            role: d.role,
            roleId: 0,
          })
          navigate('/dashboard', { replace: true })
        } else {
          setError(res?.message || 'Invalid session. Please sign in again from the Intranet portal.')
        }
      })
      .catch((e) => {
        setError(e instanceof Error ? e.message : 'Authentication failed')
      })
  }, [searchParams, login, navigate])

  return (
    <div className="min-h-screen flex items-center justify-center bg-background">
      <div className="text-center max-w-md px-6">
        {error ? (
          <>
            <div className="inline-flex items-center justify-center h-14 w-14 rounded-full bg-destructive/10 mb-4">
              <AlertCircle className="h-7 w-7 text-destructive" />
            </div>
            <h2 className="text-lg font-semibold text-foreground">Sign in failed</h2>
            <p className="text-sm text-muted-foreground mt-2">{error}</p>
            <button
              onClick={() => navigate('/login', { replace: true })}
              className="mt-5 text-sm text-info hover:underline cursor-pointer"
            >
              Return to login
            </button>
          </>
        ) : (
          <>
            <Loader2 className="h-8 w-8 animate-spin mx-auto text-muted-foreground mb-3" />
            <p className="text-sm text-muted-foreground">Signing you in...</p>
          </>
        )}
      </div>
    </div>
  )
}
