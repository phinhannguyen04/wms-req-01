import { useMemo, useState } from 'react'
import { Truck } from 'lucide-react'
import { useDB } from '@/context/FakeDB'
import { useToast } from '@/components/Toast'
import PageHeader from '@/components/PageHeader'
import DataTable from '@/components/DataTable'
import SlideOver from '@/components/SlideOver'
import { StatusBadge, ProposalBadge } from '@/components/StatusBadge'
import { FilterSelect, KV } from '@/components/Field'
import { PrintButton, QR } from '@/components/PrintQR'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Badge } from '@/components/ui/badge'
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs'
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table'
import { ITEM_BY_NO, ORGS } from '@/mockData'
import { poRemaining } from '@/lib/domain'
import { cn, fmtQty } from '@/lib/utils'

export default function Transfer() {
  const dbc = useDB()
  const { db } = dbc
  const { report, toast } = useToast()
  const [cycle, setCycle] = useState('daily')
  const [org, setOrg] = useState('')
  const [onlyRem, setOnlyRem] = useState(true)
  const [sel, setSel] = useState(new Set())
  const [qty, setQty] = useState({})
  const [openNo, setOpenNo] = useState(null)

  const todayS = new Date().toISOString().slice(0, 10)
  const limit = new Date(Date.now() + (cycle === 'daily' ? 0 : 6) * 86400e3).toISOString().slice(0, 10)
  const key = (p) => `${p.ORDER_NO}|${p.ORDER_SEQ}`
  const rows = useMemo(() => db.PO45.filter((p) => p.NEED_DATE <= limit && (!org || p.ORG_ID === org)).map((p) => ({ ...p, ...poRemaining(db, p) })).filter((p) => !onlyRem || p.remaining > 0), [db, limit, org, onlyRem])

  const create = () => {
    const picked = rows.filter((r) => sel.has(key(r))).map((r) => ({ po: r, remaining: r.remaining, qty: Number(qty[key(r)] ?? r.remaining) }))
    if (!picked.length) return toast({ variant: 'error', title: 'Chưa chọn dòng nào' })
    const res = dbc.createDelivery(picked)
    if (report(res, res.ok ? `Đã tạo ${res.made.join(', ')} (ISSUE_TYPE GS · STATUS 1 · CREATE_TYPE B)` : '')) setSel(new Set())
  }

  const cols = [
    { key: 'ORG_ID', header: 'ORG_ID phát', render: (r) => <span className="num">{r.ORG_ID} <span className="text-xs text-muted-foreground">{ORGS[r.ORG_ID]}</span></span> },
    { key: 'IN_ORG_ID', header: 'IN_ORG_ID nhận', render: (r) => <span className="num">{r.IN_ORG_ID} <span className="text-xs text-muted-foreground">{ORGS[r.IN_ORG_ID]}</span></span> },
    { key: 'ORDER_NO', header: 'PO 45 · SEQ', render: (r) => <span className="num">{r.ORDER_NO} · {r.ORDER_SEQ}</span> },
    { key: 'ITEM_NO', header: 'ITEM_NO', render: (r) => <div><div className="num text-xs">{r.ITEM_NO}</div><div className="text-xs text-muted-foreground">{ITEM_BY_NO[r.ITEM_NO]?.ITEM_NAME}</div></div> },
    { key: 'SALES_ORDER', header: 'SALES_ORDER', mono: true },
    { key: 'NEED_DATE', header: 'Ngày cần*', mono: true, className: 'whitespace-nowrap' },
    { key: 'ORD_QTY', header: 'ORD_QTY', num: true },
    { key: 'issued', header: 'OV_QTY đã xuất', num: true },
    { key: 'remaining', header: 'Còn lại', num: true, render: (r) => <b className="num">{fmtQty(r.remaining)}</b> },
    { key: 'q', header: 'Số lượng giao', sortable: false, render: (r) => {
      const v = qty[key(r)] ?? r.remaining
      return <Input className={cn('num h-8 w-28 text-right', Number(v) > r.remaining && 'border-red-500 bg-red-50')} type="number" step="0.001" value={v} onChange={(e) => setQty((q) => ({ ...q, [key(r)]: e.target.value }))} onClick={(e) => e.stopPropagation()} />
    } },
  ]

  const gs = db.ISSUE_M.filter((m) => m.ISSUE_TYPE === 'GS')
  const gcols = [
    { key: 'ISSUE_NO', header: 'ISSUE_NO', render: (r) => <span className="num font-medium text-primary">{r.ISSUE_NO}</span> },
    { key: 'STATUS', header: 'STATUS', render: (r) => <StatusBadge type="ISSUE" code={r.STATUS} /> },
    { key: 'ORG_ID', header: 'Phát → Nhận', render: (r) => <span className="num">{r.ORG_ID} → {r.IN_ORG_ID}</span> },
    { key: 'SOURCE_NO', header: 'PO (SOURCE_NO)', mono: true },
    { key: 'COL4', header: 'Số giao hàng (COL4)', mono: true },
    { key: 'CREATE_TYPE', header: 'CREATE_TYPE', mono: true },
    { key: 'REVIEW_USER', header: 'Bên phát ký', render: (r) => r.REVIEW_USER ? <span className="num text-xs">{r.REVIEW_USER}<br />{r.REVIEW_DATE}</span> : <span className="text-muted-foreground">—</span> },
    { key: 'RECV_USER', header: <span>Bên nhận ký <ProposalBadge>mới</ProposalBadge></span>, render: (r) => r.RECV_USER ? <span className="num text-xs">{r.RECV_USER}<br />{r.RECV_DATE}</span> : <span className="text-muted-foreground">—</span> },
    { key: 'sap', header: 'Đồng bộ SAP', sortValue: (r) => r.VOUCHER_NO, render: (r) => { const s = db.WMS_TO_SAP_LIST.find((x) => x.ISSUE_NO === r.ISSUE_NO); return r.VOUCHER_NO ? <span className="num text-xs">{r.VOUCHER_NO} <StatusBadge type="SYNC" code={s?.IS_SYNC || 'S'} /></span> : <Badge variant="warning">Chưa lên SAP</Badge> } },
    { key: 'INSERT_DATE', header: 'INSERT_DATE', mono: true },
  ]

  return (
    <div>
      <PageHeader title="Màn 2 · Lĩnh liệu ngoài xưởng & phân xưởng" screen="transfer" subtitle="Chuyển giao qua PO 45 intra-company; xưởng phát tạo phiếu giao GS, in giấy xác nhận điện tử có QR và ký nhận hai bên." />
      <Tabs defaultValue="need">
        <TabsList><TabsTrigger value="need">Gom nhu cầu</TabsTrigger><TabsTrigger value="gs">Phiếu giao hàng (GS) · {gs.length}</TabsTrigger></TabsList>
        <TabsContent value="need" className="space-y-3">
          <div className="flex flex-wrap items-end gap-3">
            <FilterSelect label="Chu kỳ gom" all={null} value={cycle} onChange={setCycle} options={[['daily', 'Hằng ngày'], ['weekly', 'Hằng tuần']]} />
            <FilterSelect label="Xưởng phát (ORG_ID)" value={org} onChange={setOrg} options={Object.keys(ORGS).filter((k) => ['4011', '4021', '4002'].includes(k)).map((k) => [k, `${k} ${ORGS[k]}`])} />
            <label className="flex items-center gap-1.5 pb-2 text-sm"><input type="checkbox" checked={onlyRem} onChange={(e) => setOnlyRem(e.target.checked)} />Chỉ dòng còn lại &gt; 0</label>
            <Button className="ml-auto" onClick={create}><Truck className="h-4 w-4" />Tạo phiếu giao ({sel.size})</Button>
          </div>
          <p className="text-xs text-muted-foreground">* Ngày cần là giả định để mô phỏng chu kỳ (hôm nay {todayS}; hằng ngày ≤ hôm nay, hằng tuần ≤ {limit}). Còn lại = ORD_QTY − Σ OV_QTY của phiếu STATUS '7' (WMS_ISSUE_SALEORDER). Vượt còn lại → "Do not exceed the maximum number of orders!".</p>
          <DataTable columns={cols} rows={rows} rowKey={key} selectable selected={sel} onSelectedChange={setSel} rowClass={(r) => (Number(qty[key(r)] ?? r.remaining) > r.remaining ? 'bg-red-50' : '')} />
        </TabsContent>
        <TabsContent value="gs"><DataTable columns={gcols} rows={gs} rowKey={(r) => r.ISSUE_NO} onRowClick={(r) => setOpenNo(r.ISSUE_NO)} initialSort={{ key: 'INSERT_DATE', dir: 'desc' }} /></TabsContent>
      </Tabs>
      <Delivery no={openNo} onClose={() => setOpenNo(null)} />
    </div>
  )
}

function Delivery({ no, onClose }) {
  const dbc = useDB()
  const { db } = dbc
  const { report } = useToast()
  const m = db.ISSUE_M.find((x) => x.ISSUE_NO === no)
  if (!m) return null
  const lines = db.ISSUE_D.filter((l) => l.ISSUE_NO === no)
  return (
    <SlideOver open={!!no} onOpenChange={(o) => !o && onClose()} title="Giấy xác nhận giao hàng điện tử" description={<span className="flex items-center gap-2"><span className="num">{m.ISSUE_NO}</span><StatusBadge type="ISSUE" code={m.STATUS} /></span>}>
      <div className="flex items-start justify-between gap-4 rounded-md border p-3">
        <div className="grid flex-1 grid-cols-3 gap-3">
          <KV k="Xưởng phát (ORG_ID)" v={`${m.ORG_ID} ${ORGS[m.ORG_ID] || ''}`} /><KV k="Xưởng nhận (IN_ORG_ID)" v={`${m.IN_ORG_ID} ${ORGS[m.IN_ORG_ID] || ''}`} /><KV k="Số giao hàng (COL4)" v={m.COL4} mono />
          <KV k="PO (SOURCE_NO)" v={m.SOURCE_NO} mono /><KV k="STOC_NO" v={m.STOC_NO} mono /><KV k="Ngày lập" v={m.INSERT_DATE} mono />
        </div>
        <QR value={`GH:${m.COL4}|${m.ISSUE_NO}`} />
      </div>
      <div className="rounded-md border">
        <Table>
          <TableHeader><TableRow><TableHead>SEQ</TableHead><TableHead>ITEM_NO</TableHead><TableHead>BATCH_NO</TableHead><TableHead>LOCATION_CODE</TableHead><TableHead className="text-right">OV_QTY</TableHead></TableRow></TableHeader>
          <TableBody>{lines.map((l) => (
            <TableRow key={l.ISSUE_SEQ}><TableCell className="num text-xs">{l.ISSUE_SEQ}</TableCell><TableCell><div className="num text-xs">{l.ITEM_NO}</div><div className="text-xs text-muted-foreground">{ITEM_BY_NO[l.ITEM_NO]?.ITEM_NAME}</div></TableCell><TableCell className="num text-xs">{l.BATCH_NO}</TableCell><TableCell className="num text-xs">{l.LOCATION_CODE}</TableCell><TableCell className="num text-right">{fmtQty(l.OV_QTY)}</TableCell></TableRow>))}</TableBody>
        </Table>
      </div>
      <div className="grid grid-cols-2 gap-4">
        <SignBox title="Xưởng phát — ký xuất" user={m.REVIEW_USER} date={m.REVIEW_DATE} note="REVIEW_USER / REVIEW_DATE (thật)" />
        <SignBox title="Xưởng nhận — ký nhận" user={m.RECV_USER} date={m.RECV_DATE} note="RECV_USER / RECV_DATE" proposal />
      </div>
      <div className="flex items-center gap-2 text-sm">Đồng bộ SAP: {m.VOUCHER_NO ? <><span className="num">{m.VOUCHER_NO}</span><StatusBadge type="SYNC" code={db.WMS_TO_SAP_LIST.find((x) => x.ISSUE_NO === no)?.IS_SYNC || 'S'} /></> : <Badge variant="warning">VOUCHER_NO rỗng — chưa lên SAP</Badge>}</div>
      <div className="no-print mt-auto flex flex-wrap justify-end gap-2 border-t pt-3">
        <PrintButton label="In giấy giao hàng" />
        {m.STATUS === '7' && !m.VOUCHER_NO && <Button variant="outline" onClick={() => report(dbc.syncSap(no), 'Đã đồng bộ SAP (mô phỏng)')}>Đồng bộ SAP</Button>}
        {['1', '5'].includes(m.STATUS) && <Button onClick={() => report(dbc.signSender(no), 'Xưởng phát đã ký — phiếu STATUS 7, trừ tồn')}>Xưởng phát ký xuất</Button>}
        {m.STATUS === '7' && !m.RECV_USER && <Button variant="success" onClick={() => report(dbc.signReceiver(no), 'Xưởng nhận đã ký')}>Xưởng nhận ký nhận</Button>}
      </div>
    </SlideOver>
  )
}

const SignBox = ({ title, user, date, note, proposal }) => (
  <div className="rounded-md border p-3">
    <div className="flex items-center justify-between text-sm font-medium">{title}{proposal && <ProposalBadge />}</div>
    <div className="my-3 flex h-14 items-center justify-center rounded border border-dashed text-sm">{user ? <div className="text-center"><div className="num font-semibold text-emerald-700">✓ {user}</div><div className="num text-xs text-muted-foreground">{date}</div></div> : <span className="text-muted-foreground">Chưa ký</span>}</div>
    <div className="text-[11px] text-muted-foreground">{note}</div>
  </div>
)
