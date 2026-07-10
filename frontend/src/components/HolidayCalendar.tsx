import { useState } from 'react'
import { ChevronLeft, ChevronRight, Plus, X } from 'lucide-react'
import { cn } from '@/lib/utils'

interface Holiday { holidayId: number; holidayDate: string; description: string }

const DOW = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
const MONTHS = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December']
const iso = (d: Date) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`

// Month calendar for the Holidays tab: weekends (days not in workDays) are shaded,
// holidays are marked, clicking a working day adds a holiday, clicking a holiday removes it.
export function HolidayCalendar({ holidays, workDays, onAddDate, onRemoveHoliday, isDark }: {
  holidays: Holiday[]
  workDays: string[]
  onAddDate: (isoDate: string) => void
  onRemoveHoliday: (h: Holiday) => void
  isDark: boolean
}) {
  const today = new Date()
  const [view, setView] = useState(new Date(today.getFullYear(), today.getMonth(), 1))
  const year = view.getFullYear(), month = view.getMonth()
  const todayIso = iso(today)

  const holidayMap = new Map(holidays.map(h => [h.holidayDate.slice(0, 10), h]))
  const startOffset = new Date(year, month, 1).getDay() // 0 = Sunday
  const gridStart = new Date(year, month, 1 - startOffset)
  const cells = Array.from({ length: 42 }, (_, i) => {
    const d = new Date(gridStart); d.setDate(gridStart.getDate() + i); return d
  })
  // drop a trailing all-next-month week if not needed (keeps it 5 rows when it fits)
  const rows = cells[35].getMonth() === month ? 6 : 5
  const visible = cells.slice(0, rows * 7)

  const border = isDark ? 'rgba(255,255,255,0.08)' : '#E2E8F0'
  const weekendBg = isDark ? 'rgba(255,255,255,0.03)' : '#F1F5F9'

  const move = (delta: number) => setView(new Date(year, month + delta, 1))

  return (
    <div className="rounded-xl border bg-card overflow-hidden" style={{ borderColor: border, boxShadow: '0 1px 2px rgba(0,0,0,0.04), 0 3px 10px rgba(0,0,0,0.05)' }}>
      {/* Header: month nav + legend */}
      <div className="flex items-center justify-between px-4 py-3 border-b" style={{ borderColor: border }}>
        <div className="flex items-center gap-1">
          <button onClick={() => move(-1)} className="rounded-md p-1.5 text-muted-foreground hover:bg-accent/20 hover:text-foreground transition-colors cursor-pointer"><ChevronLeft className="h-4 w-4" /></button>
          <span className="text-[14px] font-semibold text-foreground w-[150px] text-center tabular-nums">{MONTHS[month]} {year}</span>
          <button onClick={() => move(1)} className="rounded-md p-1.5 text-muted-foreground hover:bg-accent/20 hover:text-foreground transition-colors cursor-pointer"><ChevronRight className="h-4 w-4" /></button>
          <button onClick={() => setView(new Date(today.getFullYear(), today.getMonth(), 1))} className="ml-2 rounded-md px-2 py-1 text-[11px] font-medium text-muted-foreground hover:bg-accent/20 hover:text-foreground transition-colors cursor-pointer">Today</button>
        </div>
        <div className="flex items-center gap-3 text-[11px] text-muted-foreground">
          <span className="flex items-center gap-1.5"><span className="h-2.5 w-2.5 rounded-sm" style={{ background: weekendBg, border: `1px solid ${border}` }} /> Weekend</span>
          <span className="flex items-center gap-1.5"><span className="h-2.5 w-2.5 rounded-sm bg-warning/30 border border-warning/50" /> Holiday</span>
          <span className="hidden sm:flex items-center gap-1.5"><span className="h-2.5 w-2.5 rounded-sm border-2 border-info" /> Today</span>
        </div>
      </div>

      {/* Weekday header */}
      <div className="grid grid-cols-7">
        {DOW.map(d => {
          const weekend = !workDays.includes(d)
          return (
            <div key={d} className={cn('py-2 text-center text-[11px] font-semibold uppercase tracking-wider', weekend ? 'text-muted-foreground/60' : 'text-muted-foreground')}
              style={{ background: weekend ? weekendBg : 'transparent', borderBottom: `1px solid ${border}` }}>{d}</div>
          )
        })}
      </div>

      {/* Day grid */}
      <div className="grid grid-cols-7">
        {visible.map((d, i) => {
          const dayIso = iso(d)
          const inMonth = d.getMonth() === month
          const weekend = !workDays.includes(DOW[d.getDay()])
          const holiday = holidayMap.get(dayIso)
          const isToday = dayIso === todayIso
          const clickable = inMonth && !weekend
          return (
            <div key={i}
              onClick={() => { if (!inMonth) return; holiday ? onRemoveHoliday(holiday) : (!weekend && onAddDate(dayIso)) }}
              className={cn('group/cell relative min-h-[78px] p-1.5 border-r border-b transition-colors',
                inMonth ? '' : 'opacity-35',
                holiday ? 'bg-warning/15 cursor-pointer' : weekend ? '' : (inMonth ? 'cursor-pointer hover:bg-accent/15' : ''),
              )}
              style={{ borderColor: border, background: holiday ? undefined : (weekend ? weekendBg : undefined) }}>
              <div className="flex items-center justify-between">
                <span className={cn('inline-flex items-center justify-center text-[12px] tabular-nums', isToday ? 'h-5 w-5 rounded-full bg-info text-white font-semibold' : weekend ? 'text-muted-foreground/70' : 'text-foreground font-medium')}>{d.getDate()}</span>
                {holiday && <X className="h-3 w-3 text-warning opacity-0 group-hover/cell:opacity-100 transition-opacity" />}
              </div>
              {holiday ? (
                <p className="mt-1 text-[10.5px] leading-tight text-warning font-medium line-clamp-2">{holiday.description || 'Holiday'}</p>
              ) : clickable ? (
                <div className="absolute inset-x-0 bottom-1 flex justify-center opacity-0 group-hover/cell:opacity-100 transition-opacity">
                  <span className="inline-flex items-center gap-0.5 text-[10px] text-info"><Plus className="h-3 w-3" /> Add</span>
                </div>
              ) : null}
            </div>
          )
        })}
      </div>
      <div className="px-4 py-2.5 text-[11px] text-muted-foreground border-t" style={{ borderColor: border }}>
        Click a working day to add a holiday; click a holiday to remove it. Shaded columns are non-working (weekend) days.
      </div>
    </div>
  )
}
