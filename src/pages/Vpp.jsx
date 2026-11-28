import { useMemo, useState } from 'react'
import { Plus } from 'lucide-react'
import { useDB } from '@/context/FakeDB'
import { useToast } from '@/components/Toast'
import PageHeader from '@/components/PageHeader'
import DataTable from '@/components/DataTable'
import SlideOver from '@/components/SlideOver'
import ApprovalTimeline from '@/components/ApprovalTimeline'
import { StatusBadge } from '@/components/StatusBadge'
import { Field, FilterSelect, KV } from '@/components/Field'
import { PrintButton, QR } from '@/components/PrintQR'
import { Button } from '@/components/ui/button'
import { Input, Select, Textarea } from '@/components/ui/input'
import { Badge } from '@/components/ui/badge'
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog'
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table'
import { COST_CENTERS, DEPTS, VPP_ITEMS, VPP_ITEM_TYPES } from '@/mockData'
import { OVERDUE_HOURS, hoursSince } from '@/lib/domain'
import { cn, fmtQty } from '@/lib/utils'

const isOverdue = (m) => m.STATUS === '2' && !m.OA_DATE_FROM && hoursSince(m.OA_DATE_TO) > OVERDUE_HOURS
const approved = (m) => m.OA_STATUS === '3' && !!m.OA_DATE_FROM
const OFFICE_DEPTS = ['003392', '003908', '003756', '003729']
const DEPT_CC = { '003392': 'C400040023', '003908': 'C400040039', '003756': 'C400040035', '003729': 'C400040034' }

export default function Vpp() {
  const dbc = useDB()
  const { db } = dbc
  const [f, setF] = useState({ status: '', oa: '', type: '', overdue: false })
  const [open, setOpen] = useState(null)
  const [create, setCreate] = useState(false)
  const rows = useMemo(() => db.LOG_M.filter((m) => (!f.status || m.STATUS === f.status) && (!f.oa || m.OA_STATUS === f.oa) && (!f.type || m.PICK_TYPE === f.type) && (!f.overdue || isOverdue(m))).map((m) => ({ ...m, _n: db.LOG_D.filter((d) => d.PICK_NO === m.PICK_NO).length })), [db, f])
  const cnt = (s) => db.LOG_M.filter((m) => m.STATUS === s).length
  const cols = [
    { key: 'PICK_NO', header: 'PICK_NO', render: (r) => <span className="num font-medium text-primary">{r.PICK_NO}</span> },
    { key: 'STATUS', header: 'STATUS', render: (r) => <div className="flex items-center gap-1"><StatusBadge type="LOGISTICS" code={r.STATUS} />{isOverdue(r) && <Badge variant="danger">quá hạn &gt; 24h</Badge>}</div> },
    { key: 'DEPT_NAME', header: 'DEPT_NAME', className: 'whitespace-nowrap', render: (r) => <span title={r.DEPT_NO}>{r.DEPT_NAME}</span> },
    { key: 'COSTCENTER_NAME', header: 'Trung tâm chi phí' },
    { key: 'ITEM_TYPE_NO', header: 'ITEM_TYPE', render: (r) => <span title={r.ITEM_TYPE_NAME} className="num text-xs">{r.ITEM_TYPE_NO}</span> },
    { key: 'PICK_TYPE_NAME', header: 'PICK_TYPE' },
    { key: 'INSERT_USER_NAME', header: 'Người lập' },
    { key: 'OA_NO', header: 'OA_NO', mono: true },
    { key: 'OA_STATUS', header: 'OA_STATUS', render: (r) => <StatusBadge type="OA" code={r.OA_STATUS} /> },
    { key: 'OA_DATE_TO', header: 'Gửi OA', mono: true },
    { key: 'OA_DATE_FROM', header: 'OA xong', mono: true },
    { key: 'INSERT_DATE', header: 'INSERT_DATE', mono: true },
  ]
  return (
    <div>
      <PageHeader title="VPP / hậu cần — phiếu T_WMS_LOGISTICS_PICK" screen="vpp" subtitle="Bảng duy nhất có OA. Đã duyệt = OA_STATUS 3 và OA_DATE_FROM có giá trị; chờ duyệt = STATUS 2 và OA_DATE_FROM trống; quá hạn khi chờ > 24h.">
        <Button onClick={() => setCreate(true)}><Plus className="h-4 w-4" />Tạo phiếu VPP</Button>
      </PageHeader>
      <div className="no-print mb-3 flex flex-wrap items-end gap-3">
        <FilterSelect label="STATUS" value={f.status} onChange={(v) => setF({ ...f, status: v })} options={[['1', `1 · Mới (${cnt('1')})`], ['2', `2 · Đã gửi OA (${cnt('2')})`], ['7', `7 · OA xong (${cnt('7')})`], ['99', `99 · Đã kết án (${cnt('99')})`]]} className="w-52" />
        <FilterSelect label="OA_STATUS" value={f.oa} onChange={(v) => setF({ ...f, oa: v })} options={[['3', '3 · OA hoàn thành'], ['4', '4 (OA khác)'], ['5', '5 (OA khác)']]} />
        <FilterSelect label="PICK_TYPE" value={f.type} onChange={(v) => setF({ ...f, type: v })} options={[['1', '1 · Thay thế'], ['2', '2 · Cài đặt mới']]} />
        <label className="flex items-center gap-1.5 pb-2 text-sm"><input type="checkbox" checked={f.overdue} onChange={(e) => setF({ ...f, overdue: e.target.checked })} />Chỉ quá hạn</label>
      </div>
      <DataTable columns={cols} rows={rows} rowKey={(r) => r.PICK_NO} onRowClick={(r) => setOpen(r.PICK_NO)} rowClass={(r) => (isOverdue(r) ? 'bg-red-50/60' : '')} initialSort={{ key: 'INSERT_DATE', dir: 'desc' }} />
      <VppDetail no={open} onClose={() => setOpen(null)} />
      <CreateVpp open={create} onOpenChange={setCreate} />
    </div>
  )
}

function VppDetail({ no, onClose }) {
  const dbc = useDB()
  const { db } = dbc
  const { report } = useToast()
  const m = db.LOG_M.find((x) => x.PICK_NO === no)
  if (!m) return null
  const lines = db.LOG_D.filter((l) => l.PICK_NO === no)
  const lo = db.ISSUE_M.find((i) => i.ISSUE_TYPE === 'LO' && i.SOURCE_NO === no && i.STATUS === '7')
  const wait = m.STATUS === '2' ? hoursSince(m.OA_DATE_TO) : 0
  const steps = [
    { label: 'Lập phiếu (INSERT_DATE)', date: m.INSERT_DATE, user: m.INSERT_USER_NAME, state: 'done' },
    { label: 'Gửi OA (OA_DATE_TO)', date: m.OA_DATE_TO, state: m.OA_DATE_TO ? 'done' : 'current', note: m.OA_NO },
    { label: 'OA xong (OA_DATE_FROM)', date: m.OA_DATE_FROM, state: m.OA_DATE_FROM ? 'done' : m.STATUS === '2' ? 'current' : 'pending', note: m.OA_DATE_FROM ? `OA_STATUS ${m.OA_STATUS}` : m.STATUS === '2' ? `đã chờ ${wait.toFixed(1)}h${wait > 24 ? ' — QUÁ HẠN' : ''}` : '' },
    { label: 'Kho phát (WMS_ISSUE_M · LO · STATUS 7)', date: lo?.REVIEW_DATE, user: lo && `${lo.ISSUE_NO}`, state: lo ? 'done' : m.STATUS === '7' ? 'current' : 'pending' },
    { label: 'Kết án (CLOSE_DATE)', date: m.CLOSE_DATE, state: m.CLOSE_DATE ? 'done' : m.STATUS === '99' ? 'done' : 'pending', note: m.STATUS === '99' && !m.CLOSE_DATE ? 'STATUS 99 nhưng CLOSE_DATE trống (như dữ liệu thật: chỉ ~8 phiếu có)' : '' },
  ]
  return (
    <SlideOver open={!!no} onOpenChange={(o) => !o && onClose()} title={<span className="num">{m.PICK_NO}</span>} description={<span className="flex items-center gap-2"><StatusBadge type="LOGISTICS" code={m.STATUS} /><StatusBadge type="OA" code={m.OA_STATUS} />{approved(m) && <Badge variant="success">Đã duyệt</Badge>}{isOverdue(m) && <Badge variant="danger">Quá hạn</Badge>}</span>}>
      <div className="grid grid-cols-4 gap-3 rounded-md border bg-muted/30 p-3">
        <KV k="DEPT_NO · DEPT_NAME" v={`${m.DEPT_NO} · ${m.DEPT_NAME}`} /><KV k="COSTCENTER" v={`${m.COSTCENTER_NO} · ${m.COSTCENTER_NAME}`} /><KV k="STOC" v={`${m.STOC_NO} · ${m.STOC_NAME}`} /><div className="flex justify-end"><QR value={`LG:${m.PICK_NO}`} size={56} /></div>
        <KV k="ITEM_TYPE" v={`${m.ITEM_TYPE_NO} · ${m.ITEM_TYPE_NAME}`} /><KV k="PICK_TYPE" v={`${m.PICK_TYPE} · ${m.PICK_TYPE_NAME}`} /><KV k="Người lập" v={`${m.INSERT_USER_ID} · ${m.INSERT_USER_NAME}`} /><KV k="PRINT_STATUS" v={m.PRINT_STATUS} />
        <KV k="VIA_OA" v={m.VIA_OA} /><KV k="OA_NO" v={m.OA_NO} mono />
        {['APPROVER_NAME', 'CONTROLLER_NAME', 'MANAGER_NAME', 'CLOSE_USER'].map((k) => <KV key={k} k={k} v={m[k] || '(rỗng — OA không ghi về MES)'} />)}
      </div>
      <h3 className="text-sm font-semibold">Dòng phiếu (T_WMS_LOGISTICS_PICK_D — 8 cột)</h3>
      <Table><TableHeader><TableRow><TableHead>SEQ</TableHead><TableHead>ITEM_NO</TableHead><TableHead>ITEM_NAME</TableHead><TableHead>PR_UNIT</TableHead><TableHead className="text-right">REQ_QTY</TableHead><TableHead className="text-right">FINISH_QTY</TableHead><TableHead>NOTE</TableHead></TableRow></TableHeader>
        <TableBody>{lines.map((l) => <TableRow key={l.PICK_SEQ}><TableCell className="num text-xs">{l.PICK_SEQ}</TableCell><TableCell className="num text-xs">{l.ITEM_NO}</TableCell><TableCell>{l.ITEM_NAME}</TableCell><TableCell>{l.PR_UNIT}</TableCell><TableCell className="num text-right">{fmtQty(l.REQ_QTY)}</TableCell><TableCell className="num text-right">{fmtQty(l.FINISH_QTY)}</TableCell><TableCell>{l.NOTE || '—'}</TableCell></TableRow>)}</TableBody></Table>
      <h3 className="text-sm font-semibold">Tiến trình</h3>
      <ApprovalTimeline steps={steps} />
      <div className="no-print mt-auto flex flex-wrap justify-end gap-2 border-t pt-3">
        <PrintButton />
        {m.STATUS === '1' && <Button onClick={() => report(dbc.sendOA(no), 'Đã gửi OA (STATUS 2)')}>Gửi OA</Button>}
        {m.STATUS === '2' && <Button variant="success" onClick={() => report(dbc.oaDone(no), 'Mô phỏng OA hoàn thành (OA_STATUS 3)')}>Mô phỏng OA xong</Button>}
        {m.STATUS === '7' && !lo && <Button onClick={() => report(dbc.issueLO(no), 'Kho đã phát (OUTH · LO)')}>Kho phát (LO)</Button>}
        {m.STATUS === '7' && lo && <Button variant="outline" onClick={() => report(dbc.closeVpp(no), 'Đã kết án (STATUS 99)')}>Kết án</Button>}
      </div>
    </SlideOver>
  )
}

function CreateVpp({ open, onOpenChange }) {
  const dbc = useDB()
  const { report } = useToast()
  const [dept, setDept] = useState('003392')
  const [it, setIt] = useState('HFA01')
  const [pt, setPt] = useState('1')
  const [remark, setRemark] = useState('')
  const [qty, setQty] = useState({})
  const items = VPP_ITEMS.filter((v) => v.ITEM_TYPE_NO === it)
  const save = () => {
    const lines = items.filter((v) => Number(qty[v.ITEM_NO]) > 0).map((v) => ({ ...v, REQ_QTY: Number(qty[v.ITEM_NO]) }))
    const r = dbc.createVpp({ DEPT_NO: dept, deptName: DEPTS[dept], ccNo: DEPT_CC[dept], ccName: COST_CENTERS[DEPT_CC[dept]], ITEM_TYPE_NO: it, itemTypeName: VPP_ITEM_TYPES[it], PICK_TYPE: pt, lines, remark })
    if (report(r, r.ok ? `Đã tạo ${r.no} (STATUS 1)` : '')) { setQty({}); onOpenChange(false) }
  }
  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="max-w-2xl">
        <DialogHeader><DialogTitle>Tạo phiếu VPP</DialogTitle><DialogDescription>Phiếu mới STATUS 1, VIA_OA N. Sau đó bấm "Gửi OA" để sang STATUS 2.</DialogDescription></DialogHeader>
        <div className="grid grid-cols-3 gap-3">
          <Field label="DEPT_NO"><Select value={dept} onChange={(e) => setDept(e.target.value)}>{OFFICE_DEPTS.map((d) => <option key={d} value={d}>{d} · {DEPTS[d]}</option>)}</Select></Field>
          <Field label="ITEM_TYPE_NO"><Select value={it} onChange={(e) => { setIt(e.target.value); setQty({}) }}>{Object.entries(VPP_ITEM_TYPES).map(([k, v]) => <option key={k} value={k}>{k} · {v}</option>)}</Select></Field>
          <Field label="PICK_TYPE"><Select value={pt} onChange={(e) => setPt(e.target.value)}><option value="1">1 · Thay thế</option><option value="2">2 · Cài đặt mới</option></Select></Field>
        </div>
        <Table><TableHeader><TableRow><TableHead>ITEM_NAME</TableHead><TableHead>PR_UNIT</TableHead><TableHead className="w-28">REQ_QTY</TableHead></TableRow></TableHeader>
          <TableBody>{items.map((v) => <TableRow key={v.ITEM_NO}><TableCell>{v.ITEM_NAME}</TableCell><TableCell>{v.PR_UNIT}</TableCell><TableCell><Input className="num h-8 text-right" type="number" value={qty[v.ITEM_NO] ?? ''} onChange={(e) => setQty({ ...qty, [v.ITEM_NO]: e.target.value })} /></TableCell></TableRow>)}</TableBody></Table>
        <Field label="REMARK"><Textarea value={remark} onChange={(e) => setRemark(e.target.value)} /></Field>
        <DialogFooter><Button variant="outline" onClick={() => onOpenChange(false)}>Hủy</Button><Button onClick={save}>Tạo phiếu</Button></DialogFooter>
      </DialogContent>
    </Dialog>
  )
}
