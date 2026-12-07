import { useMemo, useState } from 'react'
import { Check, X } from 'lucide-react'
import { useDB } from '@/context/FakeDB'
import { useToast } from '@/components/Toast'
import PageHeader from '@/components/PageHeader'
import DataTable from '@/components/DataTable'
import { ProposalBadge } from '@/components/StatusBadge'
import { Field } from '@/components/Field'
import { Button } from '@/components/ui/button'
import { Textarea } from '@/components/ui/input'
import { Badge } from '@/components/ui/badge'
import { Tabs, TabsList, TabsTrigger } from '@/components/ui/tabs'
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog'
import { DOC_LABEL, getPending } from '@/lib/domain'
import { cn } from '@/lib/utils'

const TABS = [['ALL', 'Tất cả'], ['ISSUE', 'Phiếu xuất'], ['ADJUST', 'Điều chỉnh tồn'], ['SUPPLEMENT', 'Bổ sung'], ['LOGISTICS', 'VPP (OA)']]
const key = (r) => `${r.DOC_TYPE}|${r.DOC_NO}`

export default function Approvals() {
  const dbc = useDB()
  const { db } = dbc
  const { toast } = useToast()
  const [tab, setTab] = useState('ALL')
  const [sel, setSel] = useState(new Set())
  const [rej, setRej] = useState(false)
  const [note, setNote] = useState('')
  const all = useMemo(() => getPending(db), [db])
  const rows = tab === 'ALL' ? all : all.filter((p) => p.DOC_TYPE === tab)
  const chosen = all.filter((p) => sel.has(key(p)))
  const cnt = (t) => (t === 'ALL' ? all.length : all.filter((p) => p.DOC_TYPE === t).length)

  const approve = (list) => {
    let okN = 0; const errs = []
    list.forEach((p) => { const r = dbc.approveDoc(p.DOC_TYPE, p.DOC_NO); r.ok ? okN++ : errs.push(`${p.DOC_NO}: ${r.error}`) })
    if (okN) toast({ title: `Đã duyệt ${okN} phiếu` })
    if (errs.length) toast({ variant: 'error', title: `${errs.length} phiếu không duyệt được`, description: errs[0] })
    setSel(new Set())
  }
  const reject = () => {
    if (!note.trim()) return toast({ variant: 'error', title: 'Từ chối bắt buộc ghi chú' })
    let okN = 0; const errs = []
    chosen.forEach((p) => { const r = dbc.rejectDoc(p.DOC_TYPE, p.DOC_NO, note); r.ok ? okN++ : errs.push(r.error) })
    if (okN) toast({ title: `Đã từ chối ${okN} phiếu`, description: note })
    if (errs.length) toast({ variant: 'error', title: `${errs.length} phiếu VPP bị bỏ qua`, description: errs[0] })
    setSel(new Set()); setNote(''); setRej(false)
  }

  const cols = [
    { key: 'DOC_TYPE', header: 'Loại', render: (r) => <Badge variant="outline">{DOC_LABEL[r.DOC_TYPE]}</Badge> },
    { key: 'DOC_NO', header: 'Số phiếu', render: (r) => <span className="num font-medium">{r.DOC_NO}</span> },
    { key: 'info', header: 'Nội dung' },
    { key: 'user', header: 'Người gửi', mono: true },
    { key: 'date', header: 'Gửi lúc', mono: true },
    { key: 'waitH', header: 'Chờ (giờ)', num: true, render: (r) => <span className={cn('num', r.overdue && 'font-semibold text-red-600')}>{r.waitH.toFixed(1)}{r.overdue && ' ⚠'}</span> },
    { key: 'levels', header: 'Cấp duyệt', render: (r) => <span className={cn('text-xs', r.over && 'font-semibold text-red-600')}>{r.DOC_TYPE === 'LOGISTICS' ? 'OA' : `${r.done}/${r.levels}${r.over ? ' (vượt ngưỡng)' : ''}`}</span> },
    { key: 'act', header: '', sortable: false, render: (r) => <Button size="sm" variant="outline" onClick={() => approve([r])}><Check className="h-3.5 w-3.5" />{r.DOC_TYPE === 'LOGISTICS' ? 'OA xong (mô phỏng)' : 'Duyệt'}</Button> },
  ]
  return (
    <div>
      <PageHeader title="Hàng chờ duyệt" screen="approvals" subtitle="Gộp 4 loại chứng từ (phiếu lãnh do SAP duyệt nên không nằm ở đây). Phiếu không có OA ghi vào WMS_APPROVAL_LOG (đề xuất); phiếu VPP dùng OA_* thật." badge={<ProposalBadge>WMS_APPROVAL_LOG</ProposalBadge>} />
      <Tabs value={tab} onValueChange={(v) => { setTab(v); setSel(new Set()) }}>
        <TabsList>{TABS.map(([v, l]) => <TabsTrigger key={v} value={v}>{l} <span className="rounded-full bg-black/10 px-1.5 text-[11px]">{cnt(v)}</span></TabsTrigger>)}</TabsList>
      </Tabs>
      <div className="mt-3">
        <DataTable columns={cols} rows={rows} rowKey={key} selectable selected={sel} onSelectedChange={setSel} rowClass={(r) => (r.overdue ? 'bg-red-50/60' : '')} initialSort={{ key: 'date', dir: 'asc' }} empty="Không có phiếu chờ duyệt 🎉"
          toolbar={<div className="flex gap-2"><Button size="sm" disabled={!chosen.length} onClick={() => approve(chosen)}><Check className="h-3.5 w-3.5" />Duyệt hàng loạt ({chosen.length})</Button><Button size="sm" variant="destructive" disabled={!chosen.length} onClick={() => setRej(true)}><X className="h-3.5 w-3.5" />Từ chối</Button></div>} />
      </div>
      <Dialog open={rej} onOpenChange={setRej}>
        <DialogContent><DialogHeader><DialogTitle>Từ chối {chosen.length} phiếu</DialogTitle><DialogDescription>Bắt buộc ghi chú lý do. Phiếu VPP do OA quyết định nên sẽ bị bỏ qua.</DialogDescription></DialogHeader>
          <Field label="Ghi chú *"><Textarea value={note} onChange={(e) => setNote(e.target.value)} autoFocus /></Field>
          <DialogFooter><Button variant="outline" onClick={() => setRej(false)}>Hủy</Button><Button variant="destructive" onClick={reject}>Xác nhận từ chối</Button></DialogFooter></DialogContent>
      </Dialog>
    </div>
  )
}
