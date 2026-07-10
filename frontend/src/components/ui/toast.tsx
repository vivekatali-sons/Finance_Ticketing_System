import { useState, useCallback, useEffect, createContext, useContext, type ReactNode } from 'react'
import { CheckCircle2, AlertCircle, Info, X } from 'lucide-react'

type ToastType = 'success' | 'error' | 'info'

interface Toast {
  id: number
  message: string
  type: ToastType
}

interface ToastContextType {
  toast: {
    success: (message: string) => void
    error: (message: string) => void
    info: (message: string) => void
  }
}

const ToastContext = createContext<ToastContextType | undefined>(undefined)

let idCounter = 0

// Imperative bridge: lets non-component code (e.g. the file-download helper in
// services/api.ts, which can't call the useToast hook) raise a standard toast.
// The live ToastProvider registers its handler here on mount.
type NotifyFn = (message: string, type: ToastType) => void
let externalNotify: NotifyFn | null = null
export function notifyToast(message: string, type: ToastType = 'info') {
  externalNotify?.(message, type)
}

export function ToastProvider({ children }: { children: ReactNode }) {
  const [toasts, setToasts] = useState<Toast[]>([])

  const addToast = useCallback((message: string, type: ToastType) => {
    const id = ++idCounter
    setToasts(prev => [...prev, { id, message, type }])
    setTimeout(() => setToasts(prev => prev.filter(t => t.id !== id)), 3500)
  }, [])

  const remove = useCallback((id: number) => {
    setToasts(prev => prev.filter(t => t.id !== id))
  }, [])

  // Wire the imperative bridge so services (download helper) can toast too.
  useEffect(() => {
    externalNotify = (msg, type) => addToast(msg, type)
    return () => { externalNotify = null }
  }, [addToast])

  const toast = {
    success: (msg: string) => addToast(msg, 'success'),
    error: (msg: string) => addToast(msg, 'error'),
    info: (msg: string) => addToast(msg, 'info'),
  }

  const icons: Record<ToastType, typeof CheckCircle2> = {
    success: CheckCircle2,
    error: AlertCircle,
    info: Info,
  }

  const colors: Record<ToastType, { bg: string; border: string; text: string; icon: string }> = {
    success: { bg: 'bg-card', border: 'border-emerald-500/40', text: 'text-foreground', icon: '#22C55E' },
    error: { bg: 'bg-card', border: 'border-red-500/40', text: 'text-foreground', icon: '#EF4444' },
    info: { bg: 'bg-card', border: 'border-blue-500/40', text: 'text-foreground', icon: '#3B82F6' },
  }

  return (
    <ToastContext.Provider value={{ toast }}>
      {children}
      <div className="fixed top-4 right-4 z-[100] flex flex-col gap-2 pointer-events-none">
        {toasts.map(t => {
          const Icon = icons[t.type]
          const c = colors[t.type]
          return (
            <div
              key={t.id}
              className={`pointer-events-auto flex items-center gap-3 rounded-lg border-l-4 ${c.bg} ${c.border} px-4 py-3 shadow-2xl animate-fade-in-up min-w-[320px] max-w-[420px]`}
              style={{ boxShadow: '0 8px 30px rgba(0,0,0,0.2)' }}
            >
              <Icon className="h-4 w-4 shrink-0" style={{ color: c.icon }} />
              <span className={`text-[13px] font-medium ${c.text} flex-1`}>{t.message}</span>
              <button onClick={() => remove(t.id)} className="text-muted-foreground/50 hover:text-foreground cursor-pointer shrink-0">
                <X className="h-3.5 w-3.5" />
              </button>
            </div>
          )
        })}
      </div>
    </ToastContext.Provider>
  )
}

export function useToast() {
  const ctx = useContext(ToastContext)
  if (!ctx) throw new Error('useToast must be used within ToastProvider')
  return ctx.toast
}
