import { cn } from '@/lib/utils'

interface AvatarProps {
  name: string
  className?: string
  size?: 'sm' | 'md' | 'lg'
}

const sizeMap = {
  sm: 'h-8 w-8 text-xs',
  md: 'h-10 w-10 text-sm',
  lg: 'h-12 w-12 text-base',
}

export function Avatar({ name, className, size = 'md' }: AvatarProps) {
  const initials = (name || 'NA')
    .split(' ')
    .map(n => n[0])
    .join('')
    .substring(0, 2)
    .toUpperCase()

  return (
    <div
      className={cn(
        'inline-flex items-center justify-center rounded-full bg-primary text-primary-foreground font-semibold',
        sizeMap[size],
        className
      )}
    >
      {initials}
    </div>
  )
}
