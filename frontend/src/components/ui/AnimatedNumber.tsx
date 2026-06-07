import { useCountUp } from '@/hooks/useCountUp'

interface AnimatedNumberProps {
  value: number | undefined | null
  decimals?: number      // 0 → integer; 1 → "78.5"; etc.
  duration?: number      // ms; default 800
  format?: (n: number) => string
  suffix?: string        // e.g. "%"
  prefix?: string
  className?: string
}

// Single source of truth for every "number on the dashboard" — runs the
// count-up animation via useCountUp and formats with thousand separators by
// default. Use `format` to override (e.g. for currency or compact notation).
export function AnimatedNumber({
  value, decimals = 0, duration = 800, format, suffix, prefix, className,
}: AnimatedNumberProps) {
  const target = typeof value === 'number' && Number.isFinite(value) ? value : 0
  const animated = useCountUp(target, duration, decimals)
  const formatted = format
    ? format(animated)
    : animated.toLocaleString('en-US', { minimumFractionDigits: decimals, maximumFractionDigits: decimals })
  return <span className={className}>{prefix}{formatted}{suffix}</span>
}
