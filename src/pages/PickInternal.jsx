import { useMemo, useState } from 'react'
import { Link } from 'react-router-dom'
import { Plus } from 'lucide-react'
import { useDB } from '@/context/FakeDB'
import { useToast } from '@/components/Toast'
import PageHeader from '@/components/PageHeader'
import DataTable from '@/components/DataTable'
import SlideOver from '@/components/SlideOver'
import ApprovalTimeline from '@/components/ApprovalTimeline'
import { StatusBadge, ProposalBadge } from '@/components/StatusBadge'
import { FilterSelect, Field, KV } from '@/components/Field'
import { PrintButton, QR } from '@/components/PrintQR'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Badge } from '@/components/ui/badge'
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table'
import { DEPTS, INTERFACES, PICK_TYPES, STOCS, COST_CENTERS, ITEM_BY_NO, overQtyOf } from '@/mockData'
import { logsOf, pickLines } from '@/lib/domain'
import { fmtQty, round3 } from '@/lib/utils'

export default function PickInternal() {
  const { db } = useDB()
  const [f, setF] = useState({ type: '', status: '', iface: '', dept: '', from: '', to: '' })
  const [sel, setSel] = useState(null)
  const set = (k) => (v) => setF((x) => ({ ...x, [k]: v }))

  const rows = useMemo(() => db.PICK_M.filter((m) =>
    (!f.type || m.PICK_TYPE === f.type) && (!f.status || m.STATUS === f.status) &&
    (!f.iface || (f.iface === '__INT' ? m.INTERFACE_NO === '' : m.INTERFACE_NO === f.iface)) && (!f.dept || m.DEPT_NO === f.dept) &&
    (!f.from || m.INSERT_DATE.slice(0, 10) >= f.from) && (!f.to || m.INSERT_DATE.slice(0, 10) <= f.to)
  ).map((m) => ({ ...m, _lines: db.PICK_D.filter((d) => d.PICK_NO === m.PICK_NO && d.IS_DELETE !== 'X').length })), [db, f])

  const cols = [
    { key: 'PICK_NO', header: 'PICK_NO', mono: true, render: (r) => <span className="num font-medium text-primary">{r.PICK_NO}{r._INTERNAL && <span className="ml-1"><ProposalBadge>nội bộ</ProposalBadge></span>}</span> },
    { key: 'PICK_TYPE', header: 'PICK_TYPE', render: (r) => <span title={PICK_TYPES[r.PICK_TYPE]}>{r.PICK_TYPE} · {PICK_TYPES[r.PICK_TYPE]}</span> },
    { key: 'STATUS', header: 'STATUS', render: (r) => <StatusBadge type="PICK" code={r.STATUS} /> },
    { key: 'INTERFACE_NO', header: 'INTERFACE_NO', mono: true, render: (r) => r.INTERFACE_NO || <span className="text-xs text-fuchsia-700">(nội bộ)</span> },
    { key: 'ORG_ID', header: 'ORG_ID', mono: true },
    { key: 'STOC_NO', header: 'STOC_NO', mono: true },
    { key: 'DEPT_NO', header: 'DEPT_NO', mono: true },
    { key: 'COST_CENTER', header: 'COST_CENTER', mono: true },
    { key: 'TRANS_TYPE', header: 'TRANS_TYPE', mono: true },
    { key: 'REQ_DATE', header: 'REQ_DATE', mono: true, render: (r) => r.REQ_DATE.slice(0, 10) },
    { key: 'INSERT_USER', header: 'INSERT_USER', mono: true },
    { key: '_lines', header: 'Số dòng', num: true },
    { key: 'INSERT_DATE', header: 'INSERT_DATE', mono: true },
  ]

  return (
    <div>
      <PageHeader title="Màn 1 · Lĩnh liệu nội bộ xưởng" screen="pick" subtitle="Phiếu WMS_PICK_M do SAP đẩy xuống (INTERFACE_NO MM036*) cùng phiếu xưởng tự tạo thay giấy (ĐỀ XUẤT MỚI)."
        badge={<ProposalBadge>luồng tạo = đề xuất</ProposalBadge>}>
        <Button asChild><Link to="/pick/new"><Plus className="h-4 w-4" />Tạo yêu cầu lĩnh liệu</Link></Button>
      </PageHeader>
      <div className="no-print mb-3 flex flex-wrap items-end gap-3">
        <FilterSelect label="PICK_TYPE" value={f.type} onChange={set('type')} options={Object.entries(PICK_TYPES).slice(0, 3).map(([k, v]) => [k, `${k} · ${v}`])} />
        <FilterSelect label="STATUS" value={f.status} onChange={set('status')} options={[['1', '1 · Mới/nháp'], ['5', '5 · Chờ duyệt'], ['7', '7 · Hiệu lực']]} />
        <FilterSelect label="INTERFACE_NO" value={f.iface} onChange={set('iface')} options={[...INTERFACES, ['__INT', '(nội bộ — đề xuất)']]} />
        <FilterSelect label="DEPT_NO" value={f.dept} onChange={set('dept')} options={Object.keys(DEPTS).slice(0, 6)} />
        <Field label="Từ ngày" className="w-36"><Input type="date" value={f.from} onChange={(e) => set('from')(e.target.value)} /></Field>
        <Field label="Đến ngày" className="w-36"><Input type="date" value={f.to} onChange={(e) => set('to')(e.target.value)} /></Field>
      </div>
      <DataTable columns={cols} rows={rows} rowKey={(r) => r.PICK_NO} onRowClick={(r) => setSel(r.PICK_NO)} initialSort={{ key: 'INSERT_DATE', dir: 'desc' }} />
      <PickDetail pickNo={sel} onClose={() => setSel(null)} />
    </div>
  )
}

function PickDetail({ pickNo, onClose }) {
  const dbc = useDB()
  const { db } = dbc
  const { report } = useToast()
  const [showDel, setShowDel] = useState(false)
  const [qty, setQty] = useState({})
  const m = db.PICK_M.find((x) => x.PICK_NO === pickNo)
  if (!m) return <SlideOver open={false} onOpenChange={onClose} title="" />
  const lines = pickLines(db, pickNo, showDel)
  const act = pickLines(db, pickNo)
  const issues = db.ISSUE_M.filter((i) => i.SOURCE_NO === pickNo)
  const logs = logsOf(db, pickNo)
  const sub = logs.find((l) => l.ACTION === 'SUBMIT'), app = logs.find((l) => l.ACTION === 'APPROVE'), rej = logs.filter((l) => l.ACTION === 'REJECT').pop()
  const aIssue = issues.find((i) => i.STATUS === '7')
  const steps = m._INTERNAL
    ? [
        { label: 'Lập yêu cầu', date: m.INSERT_DATE, user: m.INSERT_USER, state: 'done', proposal: true },
        { label: 'Gửi duyệt', date: sub?.ACTION_DATE, user: sub?.ACTION_USER, state: sub ? 'done' : 'pending', proposal: true },
        { label: rej && !app ? 'Bị từ chối' : 'Duyệt', date: app?.ACTION_DATE, user: app?.ACTION_USER, note: rej?.NOTE, state: app ? 'done' : rej ? 'reject' : m.STATUS === '5' ? 'current' : 'pending', proposal: true },
        { label: 'Kho phát liệu (OUTH)', date: aIssue?.REVIEW_DATE, user: aIssue?.REVIEW_USER, state: aIssue ? 'done' : m.STATUS === '7' ? 'current' : 'pending' },
      ]
    : [
        { label: `SAP đẩy xuống (${m.INTERFACE_NO})`, date: m.INSERT_DATE, user: m.INSERT_USER, state: 'done' },
        { label: 'Duyệt', state: 'skip', note: 'phiếu SAP không qua duyệt trong MES' },
        { label: 'Kho phát liệu (OUTH)', date: aIssue?.REVIEW_DATE, user: aIssue?.REVIEW_USER, state: aIssue ? 'done' : 'pending' },
      ]

  const canIssue = m.STATUS === '7'
  const remainOf = (d) => Math.max(0, round3(d.REQ_QTY - d.FINISH_QTY))
  const qtyOf = (d) => qty[d.PICK_SEQ] ?? String(remainOf(d)) // mặc định = phần còn lại, kho chỉ sửa khi phát thiếu
  const totalRemain = act.reduce((a, d) => a + remainOf(d), 0)
  const doIssue = () => {
    const q = Object.fromEntries(act.map((d) => [d.PICK_SEQ, qtyOf(d)]))
    const r = dbc.issueFromPick(pickNo, q)
    if (report(r, r.ok ? `Đã phát liệu — ${r.no}` : '')) setQty({})
  }
  const cfg = db.STORAGE_CFG

  return (
    <SlideOver open={!!pickNo} onOpenChange={(o) => !o && onClose()} title={<span className="num">{m.PICK_NO}</span>}
      description={<span className="flex items-center gap-2"><StatusBadge type="PICK" code={m.STATUS} />{m._INTERNAL ? <ProposalBadge>phiếu nội bộ</ProposalBadge> : <span>{m.INTERFACE_NO}</span>}</span>}>
      <div className="grid grid-cols-4 gap-3 rounded-md border bg-muted/30 p-3">
        <KV k="PICK_TYPE" v={`${m.PICK_TYPE} · ${PICK_TYPES[m.PICK_TYPE]}`} /><KV k="STOC_NO" v={`${m.STOC_NO} ${STOCS[m.STOC_NO] ? '· ' + STOCS[m.STOC_NO] : ''}`} />
        <KV k="DEPT_NO" v={m.DEPT_NO} mono /><KV k="COST_CENTER" v={`${m.COST_CENTER} · ${COST_CENTERS[m.COST_CENTER]}`} />
        <KV k="TRANS_TYPE" v={m.TRANS_TYPE} mono /><KV k="REQ_DATE" v={m.REQ_DATE.slice(0, 10)} mono /><KV k="INSERT_USER" v={m.INSERT_USER} mono /><KV k="INSERT_DATE" v={m.INSERT_DATE} mono />
        <KV k="ORDER_NO" v={m.ORDER_NO} mono /><KV k="VEND_NO" v={m.VEND_NO} mono /><KV k="REMARK" v={m.REMARK} />
        <div className="flex items-start justify-end"><QR value={`PICK:${m.PICK_NO}`} size={64} /></div>
      </div>
      {m._ALLOW0 && <div className="rounded border border-sky-200 bg-sky-50 p-2 text-xs text-sky-900">Ca kiểm thử: có dòng <b>ALLOW_QTY = 0</b>. Theo quy tắc B9 vẫn phát được khi sumFinish + qty ≤ sumReq + over_qty.</div>}

      <div className="flex items-center justify-between">
        <h3 className="text-sm font-semibold">Dòng phiếu (WMS_PICK_D)</h3>
        <label className="no-print flex items-center gap-1.5 text-xs"><input type="checkbox" checked={showDel} onChange={(e) => setShowDel(e.target.checked)} />Hiện dòng IS_DELETE = X</label>
      </div>
      <div className="rounded-md border">
        <Table>
          <TableHeader><TableRow>
            <TableHead>SEQ</TableHead><TableHead>ITEM_NO</TableHead><TableHead className="text-right">REQ</TableHead><TableHead className="text-right">ALLOW</TableHead><TableHead className="text-right">FINISH</TableHead>
            <TableHead>SO / size / ART</TableHead><TableHead>PRODUCTION_ORDER</TableHead><TableHead>TRANS_REASON</TableHead>{canIssue && <TableHead className="no-print">Phát (B9)</TableHead>}
          </TableRow></TableHeader>
          <TableBody>
            {lines.map((d) => {
              const del = d.IS_DELETE === 'X'
              const sf = act.filter((x) => x.ITEM_NO === d.ITEM_NO).reduce((a, x) => a + x.FINISH_QTY, 0)
              const sr = act.filter((x) => x.ITEM_NO === d.ITEM_NO).reduce((a, x) => a + x.REQ_QTY, 0)
              const over = overQtyOf(cfg, d.ITEM_NO)
              return (
                <TableRow key={d.PICK_SEQ} className={del ? 'bg-red-50/60 text-muted-foreground line-through' : ''}>
                  <TableCell className="num text-xs">{d.PICK_SEQ}</TableCell>
                  <TableCell><div className="num text-xs">{d.ITEM_NO}</div><div className="text-xs text-muted-foreground no-underline">{ITEM_BY_NO[d.ITEM_NO]?.ITEM_NAME}</div></TableCell>
                  <TableCell className="num text-right">{fmtQty(d.REQ_QTY)}</TableCell>
                  <TableCell className="num text-right">{fmtQty(d.ALLOW_QTY)}</TableCell>
                  <TableCell className="num text-right">{fmtQty(d.FINISH_QTY)}</TableCell>
                  <TableCell className="num text-xs">{d.COL3} / {d.COL4} / {d.COL5}</TableCell>
                  <TableCell className="num text-xs">{d.PRODUCTION_ORDER}</TableCell>
                  <TableCell className="num text-xs">{d.TRANS_REASON}</TableCell>
                  {canIssue && <TableCell className="no-print">{!del && (
                    <div className="flex items-center gap-1">
                      <Input className="num h-7 w-20 text-right" type="number" step="0.001" value={qtyOf(d)} onChange={(e) => setQty((q) => ({ ...q, [d.PICK_SEQ]: e.target.value }))} />
                      <span className="text-[10px] text-muted-foreground" title="sumFinish / sumReq / over_qty">Σ{fmtQty(sf)}/{fmtQty(sr)}+{fmtQty(over)}</span>
                    </div>)}</TableCell>}
                </TableRow>
              )
            })}
          </TableBody>
        </Table>
      </div>
      {canIssue && <div className="no-print flex items-center justify-between rounded-md border border-dashed p-2 text-xs text-muted-foreground">
        <span>Số lượng điền sẵn = phần còn lại (REQ − FINISH). Kho chỉ sửa khi phát thiếu. B9: lỗi nếu sumFinish ≥ sumReq hoặc sumFinish + qty &gt; sumReq + over_qty (theo PICK_NO + ITEM_NO, bỏ IS_DELETE=X).</span>
        <Button size="sm" onClick={doIssue} disabled={totalRemain <= 0}>{totalRemain > 0 ? 'Phát đủ phần còn lại' : 'Đã phát đủ'}</Button></div>}

      <h3 className="text-sm font-semibold">Phiếu xuất liên quan (WMS_ISSUE_M.SOURCE_NO = PICK_NO)</h3>
      {issues.length === 0 ? <div className="text-sm text-muted-foreground">Chưa có phiếu OUTH.</div> : (
        <div className="space-y-1">{issues.map((i) => (
          <div key={i.ISSUE_NO} className="flex items-center gap-3 rounded border px-3 py-1.5 text-sm"><span className="num font-medium">{i.ISSUE_NO}</span><Badge variant="outline">{i.ISSUE_TYPE}</Badge><StatusBadge type="ISSUE" code={i.STATUS} /><span className="num text-xs text-muted-foreground">{i.INSERT_DATE}</span><span className="num ml-auto text-xs">{i.VOUCHER_NO || 'chưa có VOUCHER_NO'}</span></div>
        ))}</div>)}

      <h3 className="text-sm font-semibold">Tiến trình</h3>
      <ApprovalTimeline steps={steps} />
      <div className="no-print mt-auto flex flex-wrap justify-end gap-2 border-t pt-3">
        <PrintButton />
        {m.STATUS === '1' && <Button onClick={() => report(dbc.submitDoc('PICK', pickNo), 'Đã gửi duyệt (STATUS 5)')}>Gửi duyệt</Button>}
        {m.STATUS === '5' && <Button variant="success" onClick={() => report(dbc.approveDoc('PICK', pickNo), 'Đã duyệt — phiếu STATUS 7 vào hàng chờ kho')}>Duyệt</Button>}
      </div>
    </SlideOver>
  )
}
