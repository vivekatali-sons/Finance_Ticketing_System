import { Moon, Sun } from 'lucide-react'
import { useTheme } from '@/context/ThemeContext'

export function ThemeToggle() {
  const { resolvedTheme, setTheme } = useTheme()
  const isDark = resolvedTheme === 'dark'

  return (
    <button
      onClick={() => setTheme(isDark ? 'light' : 'dark')}
      className="relative inline-flex h-7 w-12 items-center rounded-full border border-border bg-muted transition-colors duration-200 hover:bg-accent cursor-pointer"
      title={isDark ? 'Switch to light mode' : 'Switch to dark mode'}
    >
      <span
        className="inline-flex h-5 w-5 items-center justify-center rounded-full bg-background shadow-sm transition-transform duration-200"
        style={{ transform: isDark ? 'translateX(22px)' : 'translateX(3px)' }}
      >
        {isDark
          ? <Moon className="h-3 w-3 text-foreground" />
          : <Sun className="h-3 w-3 text-foreground" />
        }
      </span>
    </button>
  )
}
