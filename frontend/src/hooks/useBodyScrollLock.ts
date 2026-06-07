import { useEffect } from 'react'

// Locks body scroll while a modal/dialog is open. Without this, scrolling
// inside an open modal bubbles up to the page underneath, which makes
// scrollbar position jump on close and lets users accidentally scroll the
// background. Also restores the original scrollbar gutter so the page
// doesn't reflow when the scrollbar disappears.
//
// Multiple simultaneous locks are reference-counted via __scrollLockCount,
// so nested modals don't unlock the body when only one of them closes.
export function useBodyScrollLock(active: boolean) {
  useEffect(() => {
    if (!active) return
    const body = document.body
    const w = window as Window & { __scrollLockCount?: number; __scrollLockPrev?: { overflow: string; paddingRight: string } }

    if (!w.__scrollLockCount) {
      const scrollbarWidth = window.innerWidth - document.documentElement.clientWidth
      w.__scrollLockPrev = { overflow: body.style.overflow, paddingRight: body.style.paddingRight }
      body.style.overflow = 'hidden'
      if (scrollbarWidth > 0) body.style.paddingRight = `${scrollbarWidth}px`
    }
    w.__scrollLockCount = (w.__scrollLockCount ?? 0) + 1

    return () => {
      w.__scrollLockCount = Math.max(0, (w.__scrollLockCount ?? 1) - 1)
      if (w.__scrollLockCount === 0 && w.__scrollLockPrev) {
        body.style.overflow = w.__scrollLockPrev.overflow
        body.style.paddingRight = w.__scrollLockPrev.paddingRight
        w.__scrollLockPrev = undefined
      }
    }
  }, [active])
}
