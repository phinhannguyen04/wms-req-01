import { Database } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle, DialogTrigger } from '@/components/ui/dialog'
import { ProposalBadge, RealBadge } from '@/components/StatusBadge'
import { SOURCES } from '@/sources'

export default function SourceDialog({ screen }) {
  const s = SOURCES[screen]
  return (
    <Dialog>
      <DialogTrigger asChild><Button variant="outline" size="sm" className="no-print"><Database className="h-3.5 w-3.5" />Nguồn dữ liệu</Button></DialogTrigger>
      <DialogContent className="max-w-3xl">
        <DialogHeader>
          <DialogTitle>Nguồn dữ liệu — {s.title}</DialogTitle>
          <DialogDescription>Bảng Oracle MES00, form WMS tương ứng; nhãn từng trường: <RealBadge /> hoặc <ProposalBadge />. Dữ liệu trên màn hình là mock trong bộ nhớ.</DialogDescription>
        </DialogHeader>
        <div className="space-y-4">
          {s.tables.map((t) => (
            <div key={t.name} className="rounded-md border p-3">
              <div className="flex flex-wrap items-center gap-2">
                <span className="font-mono text-sm font-semibold">{t.name}</span>
                {t.proposal ? <ProposalBadge /> : <RealBadge />}
                <span className="text-xs text-muted-foreground">Form: {t.form}</span>
              </div>
              <div className="mt-2 flex flex-wrap gap-1">
                {t.fields.map((f) => {
                  const prop = f.startsWith('+')
                  return <span key={f} className={`rounded border px-1.5 py-0.5 font-mono text-[11px] ${prop ? 'border-fuchsia-300 bg-fuchsia-50 text-fuchsia-800' : 'border-emerald-200 bg-emerald-50 text-emerald-900'}`} title={prop ? 'ĐỀ XUẤT MỚI' : t.proposal ? 'ĐỀ XUẤT MỚI' : 'THẬT'}>{prop ? f.slice(1) : f}</span>
                })}
              </div>
              {t.note && <p className="mt-2 text-xs text-muted-foreground">{t.note}</p>}
            </div>
          ))}
        </div>
      </DialogContent>
    </Dialog>
  )
}
