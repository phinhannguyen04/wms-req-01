import { useMemo, useState } from 'react'
import { useDB } from '@/context/FakeDB'
import { useToast } from '@/components/Toast'
import PageHeader from '@/components/PageHeader'
import DataTable from '@/components/DataTable'
import SlideOver from '@/components/SlideOver'
import ApprovalTimeline from '@/components/ApprovalTimeline'
import { StatusBadge, ProposalBadge } from '@/components/StatusBadge'
import { FilterSelect, Field, KV } from '@/components/Field'
import { PrintButton, QR } from '@/components/PrintQR'
import IssueModeToggle from '@/components/IssueModeToggle'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Badge } from '@/components/ui/badge'
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table'
import { DEPTS, INTERFACES, PICK_TYPES, STOCS, COST_CENTERS, ITEM_BY_NO, overQtyOf } from '@/mockData'
import { logsOf, pickLines, rollStat } from '@/lib/domain'
import { fmtQty, round3 } from '@/lib/utils'

const remainOfPick = (db, no) => db.PICK_D.filter((d) => d.PICK_NO === no && d.IS_DELETE !== 'X').reduce((a, d) => a + Math.max(0, round3(d.REQ_QTY - d.FINISH_QTY)), 0)

export default function PickInternal() {
  const { db } = useDB()
  const [f, setF] = useState({ so: '', open: false, type: '', status: '', iface: '', dept: '', from: '', to: '' })
  const [sel, setSel] = useState(null)
  const set = (k) => (v) => setF((x) => ({ ...x, [k]: v }))

  const soOf = useMemo(() => {
    const o = {}
    db.PICK_D.forEach((d) => { if (d.IS_DELETE !== 'X' && d.COL3) (o[d.PICK_NO] ||= new Set()).add(d.COL3) })
    return o
  }, [db.PICK_D])
  const rows = useMemo(() => db.PICK_M.filter((m) =>
    (!f.so || [...(soOf[m.PICK_NO] || [])].some((s) => s.includes(f.so))) &&
    (!f.open || remainOfPick(db, m.PICK_NO) > 0) && (!f.type || m.PICK_TYPE === f.type) && (!f.status || m.STATUS === f.status) &&
    (!f.iface || m.INTERFACE_NO === f.iface) && (!f.dept || m.DEPT_NO === f.dept) &&
    (!f.from || m.INSERT_DATE.slice(0, 10) >= f.from) && (!f.to || m.INSERT_DATE.slice(0, 10) <= f.to)
  ).map((m) => ({ ...m, _lines: db.PICK_D.filter((d) => d.PICK_NO === m.PICK_NO && d.IS_DELETE !== 'X').length, _so: [...(soOf[m.PICK_NO] || [])].join(', '), _remain: remainOfPick(db, m.PICK_NO) })), [db, f, soOf])

  const cols = [
    { key: 'PICK_NO', header: 'PICK_NO', mono: true, render: (r) => <span className="num font-medium text-primary">{r.PICK_NO}</span> },
    { key: '_so', header: 'SO (COL3)', render: (r) => <span className="num text-xs">{r._so.length > 24 ? r._so.slice(0, 24) + '…' : r._so || '—'}</span> },
    { key: 'PICK_TYPE', header: 'PICK_TYPE', render: (r) => <span title={PICK_TYPES[r.PICK_TYPE]}>{r.PICK_TYPE} · {PICK_TYPES[r.PICK_TYPE]}</span> },
    { key: 'STATUS', header: 'STATUS', render: (r) => <StatusBadge type="PICK" code={r.STATUS} /> },
    { key: 'INTERFACE_NO', header: 'INTERFACE_NO', mono: true, },
    { key: 'ORG_ID', header: 'ORG_ID', mono: true },
    { key: 'STOC_NO', header: 'STOC_NO', mono: true },
    { key: 'DEPT_NO', header: 'DEPT_NO', mono: true },
    { key: 'COST_CENTER', header: 'COST_CENTER', mono: true },
    { key: 'TRANS_TYPE', header: 'TRANS_TYPE', mono: true },
    { key: 'REQ_DATE', header: 'REQ_DATE', mono: true, render: (r) => r.REQ_DATE.slice(0, 10) },
    { key: 'INSERT_USER', header: 'INSERT_USER', mono: true },
    { key: '_lines', header: 'Số dòng', num: true },
    { key: '_remain', header: 'Còn cần phát', num: true, render: (r) => <span className="num">{fmtQty(r._remain)}</span> },
    { key: 'INSERT_DATE', header: 'INSERT_DATE', mono: true },
  ]

  return (
    <div>
      <PageHeader title="Màn 1 · Lĩnh liệu nội bộ xưởng" screen="pick" subtitle="Nhu cầu lãnh liệu theo SO được lập và duyệt trên SAP, rồi đồng bộ xuống WMS_PICK_M/D (STATUS 7). WMS không tạo, không sửa số lượng cần lãnh — chỉ tra cứu theo SO và phát liệu theo phiếu."
        badge={<Badge variant="outline">nguồn: SAP (ZMM033)</Badge>} />
      <div className="no-print mb-3 flex flex-wrap items-end gap-3">
        <Field label="SO (WMS_PICK_D.COL3)" className="w-44"><Input placeholder="vd 1000131338" value={f.so} onChange={(e) => set('so')(e.target.value.trim())} /></Field>
        <label className="flex items-center gap-1.5 pb-2 text-sm"><input type="checkbox" checked={f.open} onChange={(e) => set('open')(e.target.checked)} />Chỉ phiếu còn cần phát</label>
        <FilterSelect label="PICK_TYPE" value={f.type} onChange={set('type')} options={Object.entries(PICK_TYPES).slice(0, 3).map(([k, v]) => [k, `${k} · ${v}`])} />
        <FilterSelect label="STATUS" value={f.status} onChange={set('status')} options={[['7', '7 · Hiệu lực (SAP đẩy xuống)']]} />
        <FilterSelect label="INTERFACE_NO" value={f.iface} onChange={set('iface')} options={INTERFACES} />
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
  const aIssue = issues.find((i) => i.STATUS === '7')
  const steps = [
    { label: 'SAP lập nhu cầu theo SO / lệnh sản xuất', date: m.INSERT_DATE, user: m.INSERT_USER, state: 'done' },
    { label: 'Duyệt trên SAP', state: 'skip', note: 'duyệt ngoài WMS; phiếu về WMS đã ở STATUS 7' },
    { label: `Đồng bộ xuống WMS (${m.INTERFACE_NO})`, date: m.INSERT_DATE, state: 'done' },
    { label: 'Kho phát liệu (OUTH)', date: aIssue?.REVIEW_DATE, user: aIssue?.REVIEW_USER, state: aIssue ? 'done' : 'current' },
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
      description={<span className="flex items-center gap-2"><StatusBadge type="PICK" code={m.STATUS} /><span>{m.INTERFACE_NO}</span><Badge variant="outline">từ SAP</Badge></span>}>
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
            <TableHead>SO / size / ART</TableHead><TableHead>PRODUCTION_ORDER</TableHead><TableHead>TRANS_REASON</TableHead><TableHead className="text-right">Tồn kho</TableHead>{canIssue && <TableHead className="no-print">Phát (B9)</TableHead>}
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
                  <TableCell className="num text-right text-xs">{(() => { const rs = db.STOC_LOCATION.filter((r) => r.ORG_ID === m.ORG_ID && r.ITEM_NO === d.ITEM_NO); const tot = round3(rs.reduce((a, r) => a + r.STOC_QTY, 0)); const lot = rs.find((r) => r.BATCH_NO === d.COL3); return <span className={tot < remainOf(d) ? 'font-semibold text-red-600' : ''} title={lot ? `lô ${lot.BATCH_NO} · kệ ${lot.SHELF_NO}: ${fmtQty(lot.STOC_QTY)}${rollStat(db, lot).n ? ` · ${rollStat(db, lot).n} cuộn` : ''}` : 'không có lô trùng SO'}>{fmtQty(tot)}</span> })()}</TableCell>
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
      {canIssue && <IssueModeToggle />}
      {canIssue && <div className="no-print flex items-center justify-between rounded-md border border-dashed p-2 text-xs text-muted-foreground">
        <span>Số lượng điền sẵn = phần còn lại (REQ − FINISH). Kho chỉ sửa khi phát thiếu. B9: lỗi nếu sumFinish ≥ sumReq hoặc sumFinish + qty &gt; sumReq + over_qty (theo PICK_NO + ITEM_NO, bỏ IS_DELETE=X).</span>
        <Button size="sm" onClick={doIssue} disabled={totalRemain <= 0}>{totalRemain > 0 ? 'Phát đủ phần còn lại' : 'Đã phát đủ'}</Button></div>}

      <h3 className="text-sm font-semibold">Phiếu xuất liên quan (WMS_ISSUE_M.SOURCE_NO = PICK_NO)</h3>
      {issues.length === 0 ? <div className="text-sm text-muted-foreground">Chưa có phiếu OUTH.</div> : (
        <div className="space-y-1">{issues.map((i) => (
          <div key={i.ISSUE_NO} className="flex items-center gap-3 rounded border px-3 py-1.5 text-sm"><span className="num font-medium">{i.ISSUE_NO}</span><Badge variant="outline">{i.ISSUE_TYPE}</Badge><StatusBadge type="ISSUE" code={i.STATUS} /><span className="num text-xs text-muted-foreground">{i.INSERT_DATE}</span><span className="num ml-auto text-xs">{i.VOUCHER_NO || 'chưa có VOUCHER_NO'}</span>{db.ISSUE_D.some((l) => l.ISSUE_NO === i.ISSUE_NO && l.LABLE_ID) && <Badge variant="success">theo cuộn</Badge>}</div>
        ))}</div>)}

      <h3 className="text-sm font-semibold">Tiến trình</h3>
      <ApprovalTimeline steps={steps} />
      <div className="no-print mt-auto flex flex-wrap justify-end gap-2 border-t pt-3">
        <PrintButton />
      </div>
    </SlideOver>
  )
}
