import { useMemo, useState } from 'react'
import { Check, Plus } from 'lucide-react'
import { useDB } from '@/context/FakeDB'
import { useToast } from '@/components/Toast'
import PageHeader from '@/components/PageHeader'
import DataTable from '@/components/DataTable'
import SlideOver from '@/components/SlideOver'
import { StatusBadge, ProposalBadge } from '@/components/StatusBadge'
import { Field, FilterSelect, KV } from '@/components/Field'
import { PrintButton, QR } from '@/components/PrintQR'
import IssueModeToggle from '@/components/IssueModeToggle'
import { Button } from '@/components/ui/button'
import { Input, Select, Textarea } from '@/components/ui/input'
import { Badge } from '@/components/ui/badge'
import { Checkbox } from '@/components/ui/checkbox'
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog'
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table'
import { ISSUE_TYPES, ITEM_BY_NO, STOCS } from '@/mockData'
import { issueApproved, logsOf } from '@/lib/domain'
import { cn, fmtQty } from '@/lib/utils'

const DRAFT_TYPES = ['E', 'F', 'B', 'C']

export default function IssueOut() {
  const dbc = useDB()
  const { db } = dbc
  const { report } = useToast()
  const [f, setF] = useState({ type: '', status: '', noVoucher: false })
  const [open, setOpen] = useState(null)
  const [draft, setDraft] = useState(false)
  const rows = useMemo(() => db.ISSUE_M.filter((m) => (!f.type || m.ISSUE_TYPE === f.type) && (!f.status || m.STATUS === f.status) && (!f.noVoucher || (m.STATUS === '7' && !m.VOUCHER_NO))), [db, f])

  const cols = [
    { key: 'ISSUE_NO', header: 'ISSUE_NO', render: (r) => <span className="num font-medium text-primary">{r.ISSUE_NO}</span> },
    { key: 'ISSUE_TYPE', header: 'ISSUE_TYPE', render: (r) => <span title={ISSUE_TYPES[r.ISSUE_TYPE]}><Badge variant="outline">{r.ISSUE_TYPE}</Badge></span> },
    { key: 'STATUS', header: 'STATUS', render: (r) => <StatusBadge type="ISSUE" code={r.STATUS} /> },
    { key: 'SOURCE_NO', header: 'SOURCE_NO', mono: true },
    { key: 'VOUCHER_NO', header: 'VOUCHER_NO', render: (r) => r.VOUCHER_NO ? <span className="num text-xs">{r.VOUCHER_NO}</span> : r.STATUS === '7' ? <Badge variant="warning">chưa có</Badge> : <span className="text-muted-foreground">—</span> },
    { key: 'REVIEW_USER', header: 'REVIEW_USER', mono: true },
    { key: 'REVIEW_DATE', header: 'REVIEW_DATE', mono: true },
    { key: 'INSERT_DATE', header: 'INSERT_DATE', mono: true },
    { key: 'IN_ORG_ID', header: 'IN_ORG_ID', mono: true },
    { key: 'act', header: '', sortable: false, render: (r) => (
      <Button size="sm" variant="outline" onClick={(e) => { e.stopPropagation(); report(dbc.validIssue(r.ISSUE_NO), r.STATUS === '1' ? 'Đã gửi duyệt (STATUS 5)' : 'Đã duyệt — sinh tác vụ soạn hàng') }}>Hợp lệ</Button>) },
  ]

  return (
    <div>
      <PageHeader title="Màn 4 · Phiếu xuất hàng (trả hàng & hủy)" screen="issue" subtitle="Nháp từ tồn kho → gửi duyệt → tác vụ soạn hàng → xuất (trừ tồn ngay). Trả NCC = ISSUE_TYPE E, Claim = F, xuất khác = B/C. Phiếu hủy: chưa xác nhận mã ISSUE_TYPE nên chưa mô phỏng.">
        <Button onClick={() => setDraft(true)}><Plus className="h-4 w-4" />Tạo nháp từ tồn kho</Button>
      </PageHeader>
      <div className="no-print mb-3 flex flex-wrap items-end gap-3">
        <FilterSelect label="ISSUE_TYPE" value={f.type} onChange={(v) => setF({ ...f, type: v })} options={Object.entries(ISSUE_TYPES).map(([k, v]) => [k, `${k} · ${v}`])} className="w-60" />
        <FilterSelect label="STATUS" value={f.status} onChange={(v) => setF({ ...f, status: v })} options={[['1', '1 · Mới'], ['2', '2 (chưa rõ nghĩa)'], ['5', '5 · Chờ duyệt/chờ SAP'], ['7', '7 · Hiệu lực'], ['9', '9 (chưa rõ nghĩa)']]} />
        <label className="flex items-center gap-1.5 pb-2 text-sm"><input type="checkbox" checked={f.noVoucher} onChange={(e) => setF({ ...f, noVoucher: e.target.checked })} />STATUS 7 chưa có VOUCHER_NO</label>
      </div>
      <DataTable columns={cols} rows={rows} rowKey={(r) => r.ISSUE_NO} onRowClick={(r) => setOpen(r.ISSUE_NO)} initialSort={{ key: 'INSERT_DATE', dir: 'desc' }} />
      <IssueDetail no={open} onClose={() => setOpen(null)} />
      <DraftDialog open={draft} onOpenChange={setDraft} />
    </div>
  )
}

function Stepper({ step }) {
  const S = ['Nháp từ tồn kho', 'Gửi duyệt', 'Duyệt → tác vụ soạn', 'Đã soạn → Xuất']
  return (
    <ol className="no-print flex gap-1">
      {S.map((s, i) => (
        <li key={s} className={cn('flex flex-1 items-center gap-2 rounded-md border px-2 py-1.5 text-xs', i + 1 < step ? 'border-emerald-300 bg-emerald-50 text-emerald-800' : i + 1 === step ? 'border-primary bg-primary/5 font-semibold' : 'text-muted-foreground')}>
          <span className={cn('flex h-5 w-5 shrink-0 items-center justify-center rounded-full text-[11px]', i + 1 < step ? 'bg-emerald-500 text-white' : i + 1 === step ? 'bg-primary text-white' : 'bg-muted')}>{i + 1 < step ? <Check className="h-3 w-3" /> : i + 1}</span>{s}
        </li>))}
    </ol>
  )
}

function IssueDetail({ no, onClose }) {
  const dbc = useDB()
  const { db } = dbc
  const { report } = useToast()
  const [picked, setPicked] = useState(new Set())
  const m = db.ISSUE_M.find((x) => x.ISSUE_NO === no)
  if (!m) return null
  const lines = db.ISSUE_D.filter((l) => l.ISSUE_NO === no)
  const approved = issueApproved(db, no)
  const step = m.STATUS === '1' ? 2 : m.STATUS === '5' ? (approved ? 4 : 3) : m.STATUS === '7' ? 5 : 0 // bước hiện tại
  const trace = db.issueTrace[no]
  const sap = db.WMS_TO_SAP_LIST.find((x) => x.ISSUE_NO === no)
  const logs = logsOf(db, no)
  const allPicked = lines.length > 0 && lines.every((l) => picked.has(l.ISSUE_SEQ))
  return (
    <SlideOver open={!!no} onOpenChange={(o) => !o && onClose()} title={<span className="num">{m.ISSUE_NO}</span>} description={<span className="flex items-center gap-2"><Badge variant="outline">{m.ISSUE_TYPE}</Badge>{ISSUE_TYPES[m.ISSUE_TYPE]}<StatusBadge type="ISSUE" code={m.STATUS} /></span>}>
      {step > 0 ? <Stepper step={step} /> : <div className="rounded border border-dashed p-2 text-xs text-muted-foreground">STATUS {m.STATUS} chưa xác nhận nghĩa — không vẽ stepper, chỉ để lọc/xem.</div>}
      <div className="grid grid-cols-4 gap-3 rounded-md border bg-muted/30 p-3">
        <KV k="STOC_NO" v={`${m.STOC_NO} ${STOCS[m.STOC_NO] ? '· ' + STOCS[m.STOC_NO] : ''}`} /><KV k="SOURCE_NO" v={m.SOURCE_NO} mono /><KV k="CREATE_TYPE" v={{ A: 'A · quét', B: 'B · thủ công', C: 'C · hệ thống ghi sổ' }[m.CREATE_TYPE]} /><KV k="IN_ORG_ID" v={m.IN_ORG_ID} mono />
        <KV k="REVIEW_USER" v={m.REVIEW_USER} mono /><KV k="REVIEW_DATE" v={m.REVIEW_DATE} mono /><KV k="VOUCHER_NO" v={m.VOUCHER_NO} mono /><div className="flex justify-end"><QR value={`ISSUE:${m.ISSUE_NO}`} size={56} /></div>
        <KV k="REMARK" v={m.REMARK} /><KV k="INSERT_DATE" v={m.INSERT_DATE} mono /><KV k="DEPT_NO" v={m.DEPT_NO} mono /><KV k="TRANS_TYPE" v={m.TRANS_TYPE} mono />
      </div>

      <h3 className="text-sm font-semibold">{step >= 4 && step !== 5 ? 'Tác vụ soạn hàng (WMS_ISSUE_D)' : 'Dòng phiếu (WMS_ISSUE_D)'}</h3>
      <Table>
        <TableHeader><TableRow>{step === 4 && <TableHead className="w-8 no-print">Đã soạn</TableHead>}<TableHead>SEQ</TableHead><TableHead>ITEM_NO</TableHead><TableHead>BATCH_NO</TableHead><TableHead>LOCATION_CODE</TableHead><TableHead>LABLE_ID</TableHead><TableHead className="text-right">OV_QTY</TableHead></TableRow></TableHeader>
        <TableBody>{lines.map((l) => (
          <TableRow key={l.ISSUE_SEQ}>
            {step === 4 && <TableCell className="no-print"><Checkbox checked={picked.has(l.ISSUE_SEQ)} onCheckedChange={(v) => setPicked((s) => { const n = new Set(s); v ? n.add(l.ISSUE_SEQ) : n.delete(l.ISSUE_SEQ); return n })} /></TableCell>}
            <TableCell className="num text-xs">{l.ISSUE_SEQ}</TableCell><TableCell><div className="num text-xs">{l.ITEM_NO}</div><div className="text-xs text-muted-foreground">{ITEM_BY_NO[l.ITEM_NO]?.ITEM_NAME}</div></TableCell>
            <TableCell className="num text-xs">{l.BATCH_NO}</TableCell><TableCell className="num text-xs">{l.LOCATION_CODE}</TableCell><TableCell className="num text-xs">{l.LABLE_ID || <span className="font-sans text-muted-foreground">—</span>}{l.CUT_NOTE && <span className="ml-1 font-sans text-amber-700">✂ {l.CUT_NOTE}</span>}</TableCell><TableCell className="num text-right">{fmtQty(l.OV_QTY)}</TableCell>
          </TableRow>))}</TableBody>
      </Table>

      {trace && (
        <div><h3 className="mb-1 text-sm font-semibold">Tồn kho trước / sau khi xuất (WMS_STOC_LOCATION.STOC_QTY)</h3>
          <Table><TableHeader><TableRow><TableHead>ITEM_NO</TableHead><TableHead>BATCH · SHELF</TableHead><TableHead className="text-right">Trước</TableHead><TableHead className="text-right">Xuất</TableHead><TableHead className="text-right">Sau</TableHead><TableHead>Sổ cuộn</TableHead></TableRow></TableHeader>
            <TableBody>{trace.map((t, i) => <TableRow key={i}><TableCell className="num text-xs">{t.ITEM_NO}</TableCell><TableCell className="num text-xs">{t.BATCH_NO} · {t.SHELF_NO}</TableCell><TableCell className="num text-right">{t.before == null ? '—' : fmtQty(t.before)}</TableCell><TableCell className="num text-right text-red-600">−{fmtQty(t.qty)}</TableCell><TableCell className="num text-right font-semibold">{t.after == null ? '—' : fmtQty(t.after)}</TableCell><TableCell className="text-xs">{!t.hasRolls ? <span className="text-muted-foreground">lô chưa chia cuộn</span> : t.oldAfter < 0 ? <span className="rounded bg-red-100 px-1 font-semibold text-red-700">LỆCH: nhãn cũ {fmtQty(t.oldAfter)} (phát theo lô nhưng lô đã có cuộn)</span> : <span className="text-emerald-700">khớp · nhãn cũ còn {fmtQty(t.oldAfter)}</span>}</TableCell></TableRow>)}</TableBody></Table></div>)}

      {logs.length > 0 && <div><h3 className="mb-1 text-sm font-semibold">Nhật ký duyệt <ProposalBadge>WMS_APPROVAL_LOG</ProposalBadge></h3>{logs.map((l, i) => <div key={i} className="num text-xs text-muted-foreground">{l.ACTION_DATE} · {l.ACTION} · {l.ACTION_USER}{l.NOTE && ` · ${l.NOTE}`}</div>)}</div>}
      {m.STATUS === '7' && <div className="flex items-center gap-2 text-sm">Đồng bộ SAP: {m.VOUCHER_NO ? <><span className="num">{m.VOUCHER_NO}</span><StatusBadge type="SYNC" code={sap?.IS_SYNC || 'S'} /></> : <Badge variant="warning">VOUCHER_NO rỗng — chưa lên SAP</Badge>}</div>}

      {step === 4 && <IssueModeToggle />}
      <div className="no-print mt-auto flex flex-wrap justify-end gap-2 border-t pt-3">
        <PrintButton />
        {step === 2 && <Button onClick={() => report(dbc.validIssue(no), 'Đã gửi duyệt (STATUS 5)')}>Hợp lệ → gửi duyệt</Button>}
        {step === 3 && <Button variant="success" onClick={() => report(dbc.validIssue(no), 'Đã duyệt — sinh tác vụ soạn hàng')}>Duyệt</Button>}
        {step === 4 && <Button disabled={!allPicked} onClick={() => report(dbc.executeIssue(no), 'Đã xuất — STATUS 7, STOC_QTY đã trừ')}>Đã soạn → Xuất</Button>}
        {m.STATUS === '7' && !m.VOUCHER_NO && <Button variant="outline" onClick={() => report(dbc.syncSap(no), 'Đã đồng bộ SAP (mô phỏng)')}>Đồng bộ SAP</Button>}
        {!['1', '5'].includes(m.STATUS) && <Button variant="ghost" onClick={() => report(dbc.validIssue(no))}>Thử “Hợp lệ”</Button>}
      </div>
    </SlideOver>
  )
}

function DraftDialog({ open, onOpenChange }) {
  const dbc = useDB()
  const { report, toast } = useToast()
  const [type, setType] = useState('E')
  const [stoc, setStoc] = useState('1000')
  const [remark, setRemark] = useState('')
  const [qty, setQty] = useState({})
  const stock = dbc.db.STOC_LOCATION.filter((r) => r.ORG_ID === '4001' && r.STOC_NO === stoc && !/^10\d{8}$/.test(r.BATCH_NO)).slice(0, 12)
  const keyOf = (r) => `${r.ITEM_NO}|${r.BATCH_NO}|${r.SHELF_NO}`
  const submit = () => {
    const lines = stock.filter((r) => Number(qty[keyOf(r)]) > 0).map((r) => ({ ...r, qty: Number(qty[keyOf(r)]) }))
    const res = dbc.createIssueDraft({ ISSUE_TYPE: type, STOC_NO: stoc, remark, lines })
    if (report(res, res.ok ? `Đã tạo nháp ${res.no} (STATUS 1)` : '')) { setQty({}); onOpenChange(false) }
  }
  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="max-w-3xl">
        <DialogHeader><DialogTitle>Tạo nháp phiếu xuất từ tồn kho</DialogTitle><DialogDescription>Hệ thống lấy dòng từ WMS_STOC_LOCATION; nhập số lượng ≤ STOC_QTY. Phiếu sinh ra STATUS 1, CREATE_TYPE B.</DialogDescription></DialogHeader>
        <div className="flex gap-3">
          <Field label="ISSUE_TYPE" className="w-64"><Select value={type} onChange={(e) => setType(e.target.value)}>{DRAFT_TYPES.map((t) => <option key={t} value={t}>{t} · {ISSUE_TYPES[t]}</option>)}</Select></Field>
          <Field label="STOC_NO" className="w-48"><Select value={stoc} onChange={(e) => { setStoc(e.target.value); setQty({}) }}>{['1000', '1002', '1007', '1010', '1011', '2008', '2009'].map((s) => <option key={s} value={s}>{s} · {STOCS[s]}</option>)}</Select></Field>
          <Field label="REMARK" className="flex-1"><Input value={remark} onChange={(e) => setRemark(e.target.value)} /></Field>
        </div>
        <Table>
          <TableHeader><TableRow><TableHead>ITEM_NO</TableHead><TableHead>BATCH_NO</TableHead><TableHead>SHELF_NO</TableHead><TableHead className="text-right">STOC_QTY</TableHead><TableHead className="w-28">Xuất</TableHead></TableRow></TableHeader>
          <TableBody>{stock.length === 0 && <TableRow><TableCell colSpan={5} className="text-center text-muted-foreground">Kho này chưa có tồn batch thường</TableCell></TableRow>}
            {stock.map((r) => { const v = Number(qty[keyOf(r)] || 0); return (
              <TableRow key={keyOf(r)}><TableCell><div className="num text-xs">{r.ITEM_NO}</div><div className="text-xs text-muted-foreground">{ITEM_BY_NO[r.ITEM_NO]?.ITEM_NAME}</div></TableCell><TableCell className="num text-xs">{r.BATCH_NO}</TableCell><TableCell className="num text-xs">{r.SHELF_NO}</TableCell><TableCell className="num text-right">{fmtQty(r.STOC_QTY)}</TableCell>
                <TableCell><Input className={cn('num h-8 text-right', v > r.STOC_QTY && 'border-red-500 bg-red-50')} type="number" step="0.001" value={qty[keyOf(r)] ?? ''} onChange={(e) => setQty({ ...qty, [keyOf(r)]: e.target.value })} /></TableCell></TableRow>) })}</TableBody>
        </Table>
        <DialogFooter><Button variant="outline" onClick={() => onOpenChange(false)}>Hủy</Button><Button onClick={submit}>Tạo nháp</Button></DialogFooter>
      </DialogContent>
    </Dialog>
  )
}
