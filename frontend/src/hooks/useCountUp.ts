import { useEffect, useRef, useState } from 'react'

// Animates a numeric value from its previous render to the new target. On first
// mount the start value is 0 (so the dashboard does a count-up on load); on
// subsequent updates it animates from the last shown value (so re-fetches feel
// continuous, not jarring).
//
// duration: ms total (default 800).
// decimals: how many decimal places to keep during the animation (default 0 —
//           rounds to whole integers, matching most KPI displays).
//
// Easing: easeOutQuart — fast at the start, settles smoothly. Feels lively
// without being twitchy.
export function useCountUp(target: number, duration = 800, decimals = 0): number {
  const [value, setValue] = useState(0)
  const fromRef = useRef(0)
  const rafRef = useRef<number | null>(null)

  useEffect(() => {
    const start = fromRef.current
    const end = Number.isFinite(target) ? target : 0
    if (start === end) { setValue(end); return }

    const startedAt = performance.now()
    const factor = Math.pow(10, decimals)

    const tick = (now: number) => {
      const elapsed = now - startedAt
      const t = Math.min(1, elapsed / duration)
      const eased = 1 - Math.pow(1 - t, 4) // easeOutQuart
      const current = Math.round((start + (end - start) * eased) * factor) / factor
      setValue(current)
      if (t < 1) {
        rafRef.current = requestAnimationFrame(tick)
      } else {
        fromRef.current = end
        rafRef.current = null
      }
    }

    rafRef.current = requestAnimationFrame(tick)
    return () => {
      if (rafRef.current !== null) cancelAnimationFrame(rafRef.current)
      // Stop where we are so the next animation starts from the visible value,
      // not from 0 — avoids the "jump back to zero" glitch on rapid re-renders.
      fromRef.current = value
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [target, duration, decimals])

  return value
}
