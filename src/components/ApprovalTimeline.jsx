import { Check, Circle, Clock, Minus } from 'lucide-react'
import { cn } from '@/lib/utils'

/** steps: [{label, date, user, state: 'done'|'current'|'pending'|'skip', note, proposal}] */
export default function ApprovalTimeline({ steps }) {
  return (
    <ol className="flex flex-col gap-0">
      {steps.map((s, i) => (
        <li key={i} className="relative flex gap-3 pb-4 last:pb-0">
          {i < steps.length - 1 && <span className={cn('absolute left-[11px] top-6 h-[calc(100%-1.5rem)] w-px', s.state === 'done' ? 'bg-emerald-400' : 'bg-border')} />}
          <span className={cn('z-10 mt-0.5 flex h-6 w-6 shrink-0 items-center justify-center rounded-full border',
            s.state === 'done' && 'border-emerald-500 bg-emerald-500 text-white', s.state === 'current' && 'border-amber-500 bg-amber-50 text-amber-600',
            s.state === 'pending' && 'bg-card text-muted-foreground', s.state === 'skip' && 'border-dashed bg-card text-muted-foreground', s.state === 'reject' && 'border-red-500 bg-red-50 text-red-600')}>
            {s.state === 'done' ? <Check className="h-3.5 w-3.5" /> : s.state === 'current' ? <Clock className="h-3.5 w-3.5" /> : s.state === 'skip' ? <Minus className="h-3.5 w-3.5" /> : <Circle className="h-2.5 w-2.5" />}
          </span>
          <div className="min-w-0 text-sm">
            <div className="font-medium">{s.label}{s.proposal && <span className="ml-2 rounded bg-fuchsia-50 px-1 text-[10px] font-semibold text-fuchsia-700">ĐỀ XUẤT</span>}</div>
            <div className="text-xs text-muted-foreground">
              {s.date ? <span className="num">{s.date}</span> : <span>{s.state === 'skip' ? 'Không có dữ liệu' : 'Chưa thực hiện'}</span>}
              {s.user && <span> · {s.user}</span>}{s.note && <span> · {s.note}</span>}
            </div>
          </div>
        </li>
      ))}
    </ol>
  )
}
