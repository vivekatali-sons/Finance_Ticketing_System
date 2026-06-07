import { useState } from 'react'
import { useNavigate } from 'react-router'
import { Eye, EyeOff, Loader2, AlertCircle, Lock } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { ThemeToggle } from '@/components/ThemeToggle'
import { useAuth } from '@/context/AuthContext'
import { api } from '@/services/api'

import { getConfig } from '@/config'

interface LoginResponse {
  success: boolean
  message: string
  data: {
    token: string
    username: string
    fullName: string
    email: string
    role: string
    permissions: string[]
    ticketScope: string
  }
}


export function LoginPage({ mode = 'portal' }: { mode?: 'portal' | 'admin' }) {
  const [username, setUsername] = useState('')
  const [password, setPassword] = useState('')
  const [showPassword, setShowPassword] = useState(false)
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState('')
  const { login } = useAuth()
  const navigate = useNavigate()

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()
    setError('')
    setLoading(true)
    try {
      const res = await api.post<LoginResponse>('/auth/password-login', { username, password })
      if (res.data) {
        login(res.data.token, { userId: 0, username: res.data.username, fullName: res.data.fullName, email: res.data.email, role: res.data.role, roleId: 0 })
        navigate('/dashboard')
      }
    } catch {
      setError('Unable to sign in. Please check your credentials.')
    } finally {
      setLoading(false)
    }
  }

  return (
    <div className="min-h-screen flex animate-fade-in-up">
      {/* Left - Brand Panel */}
      <div className="hidden lg:flex lg:w-[45%] relative items-center justify-center p-16 overflow-hidden"
        style={{
          background: 'linear-gradient(135deg, #0F2B5B 0%, #091828 50%, #0B1220 100%)',
        }}
      >
        {/* Subtle noise texture overlay */}
        <div className="absolute inset-0 opacity-[0.03]" style={{
          backgroundImage: `url("data:image/svg+xml,%3Csvg viewBox='0 0 256 256' xmlns='http://www.w3.org/2000/svg'%3E%3Cfilter id='noiseFilter'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='0.65' numOctaves='3' stitchTiles='stitch'/%3E%3C/filter%3E%3Crect width='100%25' height='100%25' filter='url(%23noiseFilter)'/%3E%3C/svg%3E")`,
        }} />

        {/* Ambient glow */}
        <div className="absolute top-[40%] left-1/2 -translate-x-1/2 -translate-y-1/2 w-64 h-64 rounded-full opacity-[0.06]"
          style={{ background: 'radial-gradient(circle, #009639 0%, transparent 70%)' }}
        />

        {/* Content - pushed slightly above center */}
        <div className="relative z-10 flex flex-col items-center justify-center h-full px-8" style={{ paddingBottom: '10vh' }}>
          {/* Logo icon */}
          <div className="inline-flex items-center justify-center h-14 w-14 rounded-xl mb-8"
            style={{
              background: 'linear-gradient(135deg, rgba(0,150,57,0.12) 0%, rgba(0,150,57,0.04) 100%)',
              border: '1px solid rgba(0,150,57,0.15)',
            }}
          >
            <img src="/logo-icon.svg" alt="Ali & Sons" className="h-7 w-7" style={{ filter: 'brightness(0) saturate(100%) invert(30%) sepia(95%) saturate(1500%) hue-rotate(120deg) brightness(95%)' }} />
          </div>

          {/* Logo text */}
          <img src="/logo-text.svg" alt="Ali & Sons" className="h-5 mb-2" style={{ filter: 'brightness(0) invert(1)' }} />

          {/* Subtitle */}
          <p className="text-[11px] font-medium uppercase tracking-[0.25em]" style={{ color: 'rgba(255,255,255,0.7)' }}>
            Ticketing System
          </p>

          {/* Divider */}
          <div className="w-8 h-px mt-8 mb-6" style={{ background: 'rgba(255,255,255,0.1)' }} />

          {/* Description */}
          <p className="text-[13px] text-center max-w-[240px] leading-relaxed" style={{ color: 'rgba(249,250,251,0.3)' }}>
            Streamline your support workflow with intelligent ticket management and SLA tracking.
          </p>
        </div>

        {/* Bottom copyright */}
        <p className="absolute bottom-6 left-0 right-0 text-center text-[10px]" style={{ color: 'rgba(249,250,251,0.15)' }}>
          &copy; {new Date().getFullYear()} Ali & Sons Group
        </p>
      </div>

      {/* Right - Login Form */}
      <div className="flex w-full lg:w-[55%] items-center justify-center p-5 sm:p-8 bg-background relative">
        {/* Theme toggle - top right */}
        <div className="absolute top-6 right-6 z-10">
          <ThemeToggle />
        </div>

        <div className="w-full max-w-sm opacity-0 animate-fade-in-up animate-delay-200" style={{ animationFillMode: 'forwards' }}>
          {/* Mobile logo */}
          <div className="lg:hidden flex flex-col items-center mb-8 gap-3">
            <img src="/logo-icon.svg" alt="Ali & Sons" className="h-8 w-8 text-foreground" style={{ filter: 'var(--logo-filter, none)' }} />
            <img src="/logo-text.svg" alt="Ali & Sons" className="h-5" style={{ filter: 'var(--logo-filter, none)' }} />
          </div>

          {mode === 'admin' ? (<>
          {/* Admin Login - Username/Password */}
          <div className="space-y-2 mb-8">
            <h2 className="text-xl font-semibold text-foreground tracking-tight">
              Admin Sign In
            </h2>
            <p className="text-sm text-muted-foreground leading-relaxed">
              Enter your credentials to continue
            </p>
          </div>

          <form onSubmit={handleSubmit} className="space-y-5">
            {error && (
              <div className="flex items-center gap-2.5 rounded-lg px-3.5 py-3 text-sm"
                style={{
                  background: 'rgba(239,68,68,0.06)',
                  border: '1px solid rgba(239,68,68,0.12)',
                  color: 'var(--color-destructive)',
                }}
              >
                <AlertCircle className="h-4 w-4 shrink-0" />
                <span>{error}</span>
              </div>
            )}

            <div className="space-y-1.5">
              <label htmlFor="username" className="text-[13px] font-medium text-foreground">
                Email
              </label>
              <Input
                id="username"
                type="text"
                placeholder="you@ali-sons.com"
                value={username}
                onChange={e => setUsername(e.target.value)}
                required
                autoFocus
                autoComplete="username"
              />
            </div>

            <div className="space-y-1.5">
              <label htmlFor="password" className="text-[13px] font-medium text-foreground">
                Password
              </label>
              <div className="relative">
                <Input
                  id="password"
                  type={showPassword ? 'text' : 'password'}
                  placeholder="Enter your password"
                  value={password}
                  onChange={e => setPassword(e.target.value)}
                  required
                  autoComplete="current-password"
                  className="pr-10"
                />
                <button
                  type="button"
                  onClick={() => setShowPassword(!showPassword)}
                  className="absolute right-3 top-1/2 -translate-y-1/2 text-muted-foreground/50 hover:text-muted-foreground transition-colors duration-150 cursor-pointer"
                  tabIndex={-1}
                >
                  {showPassword ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
                </button>
              </div>
            </div>

            <Button
              type="submit"
              className="w-full font-medium transition-all duration-200 hover:scale-[1.01] active:scale-[0.99]"
              style={{
                background: 'linear-gradient(135deg, #B8962E 0%, #C8A84E 50%, #D4AF5A 100%)',
                color: '#0C1524',
                boxShadow: loading ? 'none' : '0 4px 20px rgba(200,168,78,0.25)',
              }}
              disabled={loading}
            >
              {loading && <Loader2 className="h-4 w-4 animate-spin" />}
              {loading ? 'Signing in...' : 'Sign in'}
            </Button>
          </form>

          <div className="flex items-center justify-center gap-1.5 mt-5">
            <Lock className="h-3 w-3 text-muted-foreground/40" />
            <span className="text-[11px] text-muted-foreground/40">Admin Access</span>
          </div>

          </>) : (<>
          {/* Portal Login - SSO redirect */}
          <div className="space-y-2 mb-8">
            <h2 className="text-xl font-semibold text-foreground tracking-tight">
              Sign in to your account
            </h2>
            <p className="text-sm text-muted-foreground leading-relaxed">
              Use your Ali & Sons enterprise account to continue
            </p>
          </div>

          {error && (
            <div className="flex items-center gap-2.5 rounded-lg px-3.5 py-3 text-sm mb-5"
              style={{ background: 'rgba(239,68,68,0.06)', border: '1px solid rgba(239,68,68,0.12)', color: 'var(--color-destructive)' }}>
              <AlertCircle className="h-4 w-4 shrink-0" />
              <span>{error}</span>
            </div>
          )}

          <Button
            className="w-full font-medium transition-all duration-200 hover:scale-[1.01] active:scale-[0.99] h-11"
            style={{
              background: 'linear-gradient(135deg, #0F2B5B 0%, #1E4D8C 100%)',
              color: '#FFFFFF',
              boxShadow: '0 4px 20px rgba(15,43,91,0.3)',
            }}
            onClick={() => {
              window.location.href = getConfig().portalUrl
            }}
          >
            Sign in with Enterprise Portal
          </Button>

          <div className="flex items-center justify-center gap-1.5 mt-8">
            <Lock className="h-3 w-3 text-muted-foreground/40" />
            <span className="text-[11px] text-muted-foreground/40">Secure Enterprise Access</span>
          </div>
          </>)}
        </div>
      </div>
    </div>
  )
}
