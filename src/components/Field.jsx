import { Label } from '@/components/ui/label'
import { Select } from '@/components/ui/input'
import { cn } from '@/lib/utils'

export const Field = ({ label, children, className }) => (
  <div className={cn('space-y-1', className)}><Label>{label}</Label>{children}</div>
)

/** options: array of string | [value,label] */
export function FilterSelect({ label, value, onChange, options, all = 'Tất cả', className }) {
  return (
    <Field label={label} className={cn('w-40', className)}>
      <Select value={value} onChange={(e) => onChange(e.target.value)}>
        {all !== null && <option value="">{all}</option>}
        {options.map((o) => { const [v, l] = Array.isArray(o) ? o : [o, o]; return <option key={v} value={v}>{l}</option> })}
      </Select>
    </Field>
  )
}

export const KV = ({ k, v, mono }) => (
  <div className="min-w-0"><div className="text-[11px] text-muted-foreground">{k}</div><div className={cn('break-words text-sm', mono && 'num')}>{v === '' || v == null ? <span className="text-muted-foreground">—</span> : v}</div></div>
)
