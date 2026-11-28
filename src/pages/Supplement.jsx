import { useMemo, useState } from 'react'
import { TriangleAlert } from 'lucide-react'
import { useDB } from '@/context/FakeDB'
import { useToast } from '@/components/Toast'
import PageHeader from '@/components/PageHeader'
import DataTable from '@/components/DataTable'
import SlideOver from '@/components/SlideOver'
import ApprovalTimeline from '@/components/ApprovalTimeline'
import { StatusBadge, ProposalBadge } from '@/components/StatusBadge'
import { Field, FilterSelect, KV } from '@/components/Field'
import { Button } from '@/components/ui/button'
import { Input, Select, Textarea } from '@/components/ui/input'
import { Badge } from '@/components/ui/badge'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs'
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table'
import { ITEM_BY_NO, PROD_DEPTS, SALES_ORDERS, TRANS_REASONS, poInfo } from '@/mockData'
import { logsOf, requiredLevels, supplementRatio } from '@/lib/domain'
import { cn, fmtQty } from '@/lib/utils'

const ALL_PO = SALES_ORDERS.flatMap((s) => s.ORDERS.map((o) => o.PRODUCTION_ORDER))

export default function Supplement() {
  const dbc = useDB()
  const { db } = dbc
  const { report } = useToast()
  const [f, setF] = useState({ po: '', dept: '', reason: '0007', stoc: '1000', remark: '', item: '', qty: '' })
  const [lines, setLines] = useState([])
  const [open, setOpen] = useState(null)
  const [adj, setAdj] = useState(null)
  const [af, setAf] = useState({ type: '', status: '' })
  const info = f.po ? poInfo(f.po) : null
  const extra = lines.reduce((a, l) => a + l.QTY, 0)
  const cur = f.po ? supplementRatio(dbc.db, f.po, extra) : null
  const over = cur && cur.ratio > db.threshold

  const addLine = () => {
    if (!f.item || !(Number(f.qty) > 0)) return
    setLines((l) => [...l, { ITEM_NO: f.item, QTY: Number(f.qty), COL3: info.so.SALES_ORDER, COL4: info.order.SIZE, COL5: info.so.ART }])
    setF((x) => ({ ...x, item: '', qty: '' }))
  }
  const save = () => {
    const r = dbc.createSupplement({ PRODUCTION_ORDER: f.po, DEPT_NO: f.dept, TRANS_REASON: f.reason, STOC_NO: f.stoc, remark: f.remark, lines })
    if (report(r, r.ok ? `Đã lưu ${r.no} và gửi duyệt${over ? ' (vượt ngưỡng: 2 cấp duyệt)' : ''}` : '')) { setLines([]); setF((x) => ({ ...x, po: '', dept: '' })) }
  }

  const rows = db.SUPP_M.map((m) => {
    const d = db.SUPP_D.filter((x) => x.SUPPLEMENT_NO === m.SUPPLEMENT_NO)
    const r = supplementRatio(db, m.PRODUCTION_ORDER)
    return { ...m, _qty: d.reduce((a, x) => a + x.QTY, 0), _items: d.length, _ratio: r.ratio, _over: r.ratio > db.threshold }
  })
  const cols = [
    { key: 'SUPPLEMENT_NO', header: 'SUPPLEMENT_NO', render: (r) => <span className="num font-medium text-primary">{r.SUPPLEMENT_NO}</span> },
    { key: 'STATUS', header: 'STATUS', render: (r) => <StatusBadge type="SUPPLEMENT" code={r.STATUS} /> },
    { key: 'PRODUCTION_ORDER', header: 'PRODUCTION_ORDER', mono: true },
    { key: 'DEPT_NO', header: 'DEPT_NO', mono: true },
    { key: 'TRANS_REASON', header: 'TRANS_REASON', mono: true },
    { key: '_qty', header: 'Tổng SL', num: true },
    { key: '_ratio', header: 'Lũy kế lệnh / REQ', render: (r) => <span className={cn('num text-xs font-semibold', r._over ? 'text-red-600' : 'text-emerald-700')}>{r._ratio.toFixed(2)}%{r._over && ' ⚠ 2 cấp'}</span> },
    { key: 'INSERT_USER', header: 'INSERT_USER', mono: true },
    { key: 'INSERT_DATE', header: 'INSERT_DATE', mono: true },
  ]

  const arows = db.ADJUST_M.filter((m) => (!af.type || m.TYPE === af.type) && (!af.status || m.STATUS === af.status)).map((m) => {
    const d = db.ADJUST_D.filter((x) => x.ADJUST_NO === m.ADJUST_NO)
    return { ...m, _d: d, _first: d[0] }
  })
  const acols = [
    { key: 'ADJUST_NO', header: 'ADJUST_NO', render: (r) => <span className="num font-medium text-primary">{r.ADJUST_NO}</span> },
    { key: 'TYPE', header: 'TYPE', render: (r) => <Badge variant="outline" title={{ B: 'Chuyển batch', I: 'Thay thế vật liệu', S: 'Thay thế vị trí' }[r.TYPE]}>{r.TYPE} · {{ B: 'Chuyển batch', I: 'Thay thế VL', S: 'Đổi vị trí' }[r.TYPE]}</Badge> },
    { key: 'STATUS', header: 'STATUS', render: (r) => <StatusBadge type="ADJUST" code={r.STATUS} /> },
    { key: 'STOC_NO', header: 'STOC_NO', mono: true },
    { key: 'item', header: 'ITEM_NO1 → ITEM_NO2', sortable: false, render: (r) => <span className="num text-xs">{r._first?.ITEM_NO1} → {r._first?.ITEM_NO2}{r._d.length > 1 && ` (+${r._d.length - 1})`}</span> },
    { key: 'batch', header: 'BATCH_NO1 → BATCH_NO2', sortable: false, render: (r) => <span className="num text-xs">{r._first?.BATCH_NO1} → {r._first?.BATCH_NO2}</span> },
    { key: 'q', header: 'ADJUST_QTY', num: true, sortValue: (r) => r._first?.ADJUST_QTY, render: (r) => fmtQty(r._first?.ADJUST_QTY) },
    { key: 'VOUCHER_NO', header: 'VOUCHER_NO', mono: true },
    { key: 'INSERT_DATE', header: 'INSERT_DATE', mono: true },
  ]
  const sOpen = db.SUPP_M.find((m) => m.SUPPLEMENT_NO === open)
  const aOpen = db.ADJUST_M.find((m) => m.ADJUST_NO === adj)

  return (
    <div>
      <PageHeader title="Màn 3 · Phiếu bất thường & bổ sung" screen="supplement" badge={<ProposalBadge />} subtitle="DB hiện không có bảng phiếu bổ sung hao hụt: form dưới đây vẽ theo bảng đề xuất WMS_SUPPLEMENT_M/D. Danh sách điều chỉnh tồn (ADBH) là dữ liệu thật." />
      <Tabs defaultValue="supp">
        <TabsList><TabsTrigger value="supp">Phiếu bổ sung (đề xuất)</TabsTrigger><TabsTrigger value="adj">Điều chỉnh tồn ADBH (thật)</TabsTrigger></TabsList>
        <TabsContent value="supp" className="space-y-4">
          <div className="grid gap-4 lg:grid-cols-[minmax(0,5fr)_minmax(0,4fr)]">
            <Card>
              <CardHeader><CardTitle>Lập phiếu bổ sung <ProposalBadge /></CardTitle><CardDescription>Bắt buộc PRODUCTION_ORDER và DEPT_NO mới cho lưu.</CardDescription></CardHeader>
              <CardContent className="space-y-3">
                <div className="grid grid-cols-2 gap-3">
                  <Field label="PRODUCTION_ORDER (lệnh gốc) *"><Select value={f.po} onChange={(e) => { setF({ ...f, po: e.target.value, item: '' }); setLines([]) }}><option value="">— chọn lệnh —</option>{ALL_PO.map((p) => <option key={p}>{p}</option>)}</Select></Field>
                  <Field label="DEPT_NO (đơn vị chịu trách nhiệm) *"><Select value={f.dept} onChange={(e) => setF({ ...f, dept: e.target.value })}><option value="">— chọn —</option>{PROD_DEPTS.map((d) => <option key={d}>{d}</option>)}</Select></Field>
                  <Field label="TRANS_REASON"><Select value={f.reason} onChange={(e) => setF({ ...f, reason: e.target.value })}>{Object.entries(TRANS_REASONS).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</Select></Field>
                  <Field label="STOC_NO"><Select value={f.stoc} onChange={(e) => setF({ ...f, stoc: e.target.value })}>{['1000', '1002', '1007', '1010'].map((s) => <option key={s}>{s}</option>)}</Select></Field>
                </div>
                <p className="text-[11px] text-amber-700">Nhãn mã TRANS_REASON do tôi đặt — nghĩa các mã ngoài 0000 chưa xác nhận.</p>
                {info && <div className="num rounded border bg-muted/30 px-3 py-1.5 text-xs">COL3 SO {info.so.SALES_ORDER} · COL4 size {info.order.SIZE} · COL5 ART {info.so.ART}</div>}
                <div className="flex items-end gap-2">
                  <Field label="ITEM_NO" className="flex-1"><Select value={f.item} disabled={!info} onChange={(e) => setF({ ...f, item: e.target.value })}><option value="">— vật liệu trong BOM của lệnh —</option>{info?.order.BOM.map((b) => <option key={b.ITEM_NO} value={b.ITEM_NO}>{b.ITEM_NO} · {ITEM_BY_NO[b.ITEM_NO]?.ITEM_NAME}</option>)}</Select></Field>
                  <Field label="Số lượng" className="w-28"><Input className="num text-right" type="number" step="0.001" value={f.qty} onChange={(e) => setF({ ...f, qty: e.target.value })} /></Field>
                  <Button variant="outline" onClick={addLine} disabled={!info}>Thêm</Button>
                </div>
                {lines.length > 0 && <div className="rounded border">{lines.map((l, i) => <div key={i} className="flex items-center gap-3 border-b px-3 py-1.5 text-sm last:border-0"><span className="num text-xs">{l.ITEM_NO}</span><span className="flex-1 text-xs text-muted-foreground">{ITEM_BY_NO[l.ITEM_NO]?.ITEM_NAME}</span><span className="num">{fmtQty(l.QTY)}</span><button className="text-xs text-red-600" onClick={() => setLines(lines.filter((_, k) => k !== i))}>xóa</button></div>)}</div>}
                <Field label="REMARK"><Textarea value={f.remark} onChange={(e) => setF({ ...f, remark: e.target.value })} /></Field>
                <div className="flex justify-end"><Button onClick={save}>Lưu & gửi duyệt</Button></div>
              </CardContent>
            </Card>
            <Card>
              <CardHeader><CardTitle>Thanh ngưỡng bổ sung</CardTitle><CardDescription>Tổng bổ sung lũy kế của lệnh / tổng REQ_QTY của lệnh.</CardDescription></CardHeader>
              <CardContent className="space-y-3">
                <div className="flex items-end gap-2"><Field label="Ngưỡng (%)" className="w-28"><Input className="num text-right" type="number" step="0.1" value={db.threshold} onChange={(e) => dbc.setThreshold(e.target.value)} /></Field><Badge variant="warning">giá trị giả định (mặc định 3%)</Badge></div>
                {cur ? (
                  <>
                    <div className="relative h-5 overflow-hidden rounded bg-muted">
                      <div className={cn('h-full', over ? 'bg-red-500' : 'bg-emerald-500')} style={{ width: `${Math.min(100, (cur.ratio / (db.threshold * 2 || 1)) * 100)}%` }} />
                      <div className="absolute inset-y-0 w-0.5 bg-foreground" style={{ left: '50%' }} title="ngưỡng" />
                    </div>
                    <div className="flex justify-between text-xs"><span>0%</span><span className="font-medium">ngưỡng {db.threshold}%</span><span>{db.threshold * 2}%</span></div>
                    <div className={cn('rounded-md border p-3 text-sm', over ? 'border-red-300 bg-red-50 text-red-800' : 'bg-muted/30')}>
                      <div className="num text-lg font-semibold">{cur.ratio.toFixed(2)}%</div>
                      <div className="num text-xs">Σ bổ sung {fmtQty(cur.sum)} / REQ lệnh {fmtQty(cur.req)} (đã gồm {fmtQty(extra)} đang nhập)</div>
                      {over && <div className="mt-1 flex items-center gap-1 text-xs font-medium"><TriangleAlert className="h-3.5 w-3.5" />Vượt ngưỡng — thêm 1 cấp duyệt (tổng 2 cấp).</div>}
                    </div>
                  </>) : <p className="text-sm text-muted-foreground">Chọn PRODUCTION_ORDER để xem ngưỡng.</p>}
              </CardContent>
            </Card>
          </div>
          <DataTable columns={cols} rows={rows} rowKey={(r) => r.SUPPLEMENT_NO} onRowClick={(r) => setOpen(r.SUPPLEMENT_NO)} rowClass={(r) => (r._over && r.STATUS !== '1' ? 'bg-red-50/60' : '')} initialSort={{ key: 'INSERT_DATE', dir: 'desc' }} />
        </TabsContent>
        <TabsContent value="adj" className="space-y-3">
          <div className="flex items-end gap-3">
            <FilterSelect label="TYPE" value={af.type} onChange={(v) => setAf({ ...af, type: v })} options={[['I', 'I · Thay thế vật liệu'], ['B', 'B · Chuyển batch'], ['S', 'S · Thay thế vị trí']]} className="w-52" />
            <FilterSelect label="STATUS" value={af.status} onChange={(v) => setAf({ ...af, status: v })} options={[['1', '1 · Mới'], ['7', '7 · Hiệu lực']]} />
            <p className="pb-2 text-xs text-muted-foreground">Tỷ lệ thật 60 ngày: TYPE I 4.458 · TYPE B 155 · STATUS 7 chiếm 98,6%. ADBH ≠ phiếu bổ sung hao hụt.</p>
          </div>
          <DataTable columns={acols} rows={arows} rowKey={(r) => r.ADJUST_NO} onRowClick={(r) => setAdj(r.ADJUST_NO)} initialSort={{ key: 'INSERT_DATE', dir: 'desc' }} />
        </TabsContent>
      </Tabs>

      <SlideOver open={!!sOpen} onOpenChange={(o) => !o && setOpen(null)} title={<span className="num">{sOpen?.SUPPLEMENT_NO}</span>} description={sOpen && <ProposalBadge>WMS_SUPPLEMENT_M</ProposalBadge>}>
        {sOpen && (() => {
          const lg = logsOf(db, sOpen.SUPPLEMENT_NO); const need = requiredLevels(db, 'SUPPLEMENT', sOpen)
          const steps = [{ label: 'Lập & gửi duyệt', date: lg.find((l) => l.ACTION === 'SUBMIT')?.ACTION_DATE, user: sOpen.INSERT_USER, state: 'done', proposal: true },
            ...Array.from({ length: need }, (_, i) => { const a = lg.filter((l) => l.ACTION === 'APPROVE')[i]; return { label: `Duyệt cấp ${i + 1}${need === 2 && i === 1 ? ' (thêm do vượt ngưỡng)' : ''}`, date: a?.ACTION_DATE, user: a?.ACTION_USER, state: a ? 'done' : sOpen.STATUS === '5' && lg.filter((l) => l.ACTION === 'APPROVE').length === i ? 'current' : 'pending', proposal: true } })]
          return (<>
            <div className="grid grid-cols-3 gap-3 rounded-md border bg-muted/30 p-3"><KV k="PRODUCTION_ORDER" v={sOpen.PRODUCTION_ORDER} mono /><KV k="DEPT_NO" v={sOpen.DEPT_NO} mono /><KV k="TRANS_REASON" v={TRANS_REASONS[sOpen.TRANS_REASON]} /><KV k="STATUS" v={<StatusBadge type="SUPPLEMENT" code={sOpen.STATUS} />} /><KV k="INSERT_USER" v={sOpen.INSERT_USER} mono /><KV k="INSERT_DATE" v={sOpen.INSERT_DATE} mono /></div>
            <Table><TableHeader><TableRow><TableHead>ITEM_NO</TableHead><TableHead className="text-right">QTY</TableHead><TableHead>COL3 · COL4 · COL5</TableHead></TableRow></TableHeader><TableBody>
              {db.SUPP_D.filter((d) => d.SUPPLEMENT_NO === sOpen.SUPPLEMENT_NO).map((d) => <TableRow key={d.SUPPLEMENT_SEQ}><TableCell><div className="num text-xs">{d.ITEM_NO}</div><div className="text-xs text-muted-foreground">{ITEM_BY_NO[d.ITEM_NO]?.ITEM_NAME}</div></TableCell><TableCell className="num text-right">{fmtQty(d.QTY)}</TableCell><TableCell className="num text-xs">{d.COL3} · {d.COL4} · {d.COL5}</TableCell></TableRow>)}</TableBody></Table>
            <ApprovalTimeline steps={steps} />
          </>)
        })()}
      </SlideOver>
      <SlideOver open={!!aOpen} onOpenChange={(o) => !o && setAdj(null)} title={<span className="num">{aOpen?.ADJUST_NO}</span>} description={aOpen && <span>TYPE {aOpen.TYPE} · kho {aOpen.STOC_NO} · TRANS_TYPE {aOpen.TRANS_TYPE}</span>}>
        {aOpen && <>
          <div className="grid grid-cols-3 gap-3 rounded-md border bg-muted/30 p-3"><KV k="STATUS" v={<StatusBadge type="ADJUST" code={aOpen.STATUS} />} /><KV k="NOTE" v={aOpen.NOTE} /><KV k="VOUCHER_NO" v={aOpen.VOUCHER_NO} mono /><KV k="INSERT_USER" v={aOpen.INSERT_USER} mono /><KV k="INSERT_DATE" v={aOpen.INSERT_DATE} mono /><KV k="LAST_DATE" v={aOpen.LAST_DATE} mono /></div>
          <Table><TableHeader><TableRow><TableHead>SEQ</TableHead><TableHead>ITEM_NO1 → ITEM_NO2</TableHead><TableHead>BATCH_NO1 → BATCH_NO2</TableHead><TableHead>SHELF_NO1 → SHELF_NO2</TableHead><TableHead className="text-right">ADJUST_QTY</TableHead></TableRow></TableHeader><TableBody>
            {db.ADJUST_D.filter((d) => d.ADJUST_NO === aOpen.ADJUST_NO).map((d) => <TableRow key={d.ADJUST_SEQ}><TableCell className="num text-xs">{d.ADJUST_SEQ}</TableCell><TableCell className="num text-xs">{d.ITEM_NO1} → {d.ITEM_NO2}</TableCell><TableCell className="num text-xs">{d.BATCH_NO1} → {d.BATCH_NO2}</TableCell><TableCell className="num text-xs">{d.SHELF_NO1} → {d.SHELF_NO2}</TableCell><TableCell className="num text-right">{fmtQty(d.ADJUST_QTY)}</TableCell></TableRow>)}</TableBody></Table>
        </>}
      </SlideOver>
    </div>
  )
}
