import { type InputHTMLAttributes, forwardRef } from 'react'
import { cn } from '@/lib/utils'

const Input = forwardRef<HTMLInputElement, InputHTMLAttributes<HTMLInputElement>>(
  ({ className, type, ...props }, ref) => {
    return (
      <input
        type={type}
        className={cn(
          'flex h-11 w-full rounded-lg border border-input bg-card px-3.5 py-2 text-sm transition-all duration-200',
          'placeholder:text-muted-foreground/50',
          'focus-visible:outline-none focus-visible:border-gold focus-visible:ring-[3px] focus-visible:ring-gold/20',
          'disabled:cursor-not-allowed disabled:opacity-50',
          'hover:border-muted-foreground/30',
          'shadow-[inset_0_1px_2px_rgba(0,0,0,0.04)]',
          className
        )}
        ref={ref}
        {...props}
      />
    )
  }
)
Input.displayName = 'Input'

export { Input }
