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
import IssueModeToggle from '@/components/IssueModeToggle'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Badge } from '@/components/ui/badge'
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs'
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table'
import { ITEM_BY_NO, ORGS } from '@/mockData'
import { batchOfPo, poRemaining, rollStat, shelfStockOf } from '@/lib/domain'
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
  const key = (p) => `${p.ORDER_NO}|${p.ORDER_SEQ}|${p.PLAN_SEQ}`
  const rows = useMemo(() => db.PO45.filter((p) => p.PLAN_DATE <= limit && (!org || p.ORG_ID === org)).map((p) => ({ ...p, ...poRemaining(db, p), stock: shelfStockOf(db, p) })).filter((p) => !onlyRem || p.remaining > 0), [db, limit, org, onlyRem])
  // SL giao mặc định = min(còn lại, tồn kệ): chỉ là gợi ý, người dùng sửa theo hàng thực xuất
  const qtyOf = (r) => qty[key(r)] ?? Math.min(r.remaining, r.stock.qty)

  const create = () => {
    const picked = rows.filter((r) => sel.has(key(r))).map((r) => ({ po: r, remaining: r.remaining, qty: Number(qtyOf(r)) }))
    if (!picked.length) return toast({ variant: 'error', title: 'Chưa chọn dòng nào' })
    const res = dbc.createDelivery(picked)
    if (report(res, res.ok ? `Đã tạo ${res.made.join(', ')} (ISSUE_TYPE GS · STATUS 1 · CREATE_TYPE B)` : '')) setSel(new Set())
  }

  const cols = [
    { key: 'ORG_ID', header: <span>Xưởng phát<div className="text-[10px] font-normal text-muted-foreground">PO_M.ORG_ID</div></span>, render: (r) => <span className="num">{r.ORG_ID} <span className="text-xs text-muted-foreground">{ORGS[r.ORG_ID]}</span></span> },
    { key: 'IN_ORG_ID', header: <span>Xưởng nhận<div className="text-[10px] font-normal text-muted-foreground">PO_ITEM.ORG_ID</div></span>, render: (r) => <span className="num">{r.IN_ORG_ID} <span className="text-xs text-muted-foreground">{ORGS[r.IN_ORG_ID]}</span></span> },
    { key: 'ORDER_NO', header: 'PO 45 · SEQ', className: 'whitespace-nowrap', render: (r) => <div><span className="num">{r.ORDER_NO} · {r.ORDER_SEQ}</span><div className="text-[10px] text-muted-foreground">PLAN_SEQ {r.PLAN_SEQ}</div></div> },
    { key: 'ITEM_NO', header: 'ITEM_NO', render: (r) => <div><div className="num text-xs">{r.ITEM_NO}</div><div className="text-xs text-muted-foreground">{ITEM_BY_NO[r.ITEM_NO]?.ITEM_NAME}</div></div> },
    { key: 'PR_UNIT', header: 'Đơn vị', mono: true },
    { key: 'SALES_ORDER', header: 'SALES_ORDER', mono: true },
    { key: 'PLAN_DATE', header: <span>Kế hoạch giao<div className="text-[10px] font-normal text-muted-foreground">PLAN_DATE</div></span>, mono: true, className: 'whitespace-nowrap' },
    { key: 'ORD_QTY', header: 'ORD_QTY', num: true },
    { key: 'issued', header: 'OV_QTY đã xuất', num: true },
    { key: 'remaining', header: 'Còn lại', num: true, render: (r) => <b className="num">{fmtQty(r.remaining)}</b> },
    { key: 'stock', header: <span>Tồn kệ<div className="text-[10px] font-normal text-muted-foreground">xưởng phát · gợi ý</div></span>, sortValue: (r) => r.stock.qty, render: (r) => (
      <div className="text-right"><span className={cn('num', r.stock.qty < r.remaining && 'font-semibold text-red-600')}>{fmtQty(r.stock.qty)}</span><div className="num text-[10px] text-muted-foreground">{r.stock.row ? `${r.stock.row.SHELF_NO} · lô ${batchOfPo(r)}` : 'không có kệ'}</div>{r.stock.row && rollStat(db, r.stock.row).n > 0 && <div className="num text-[10px] text-amber-700">{rollStat(db, r.stock.row).n} cuộn · {fmtQty(rollStat(db, r.stock.row).sum)}</div>}</div>
    ) },
    { key: 'q', header: <span>SL xuất thực tế<div className="text-[10px] font-normal text-muted-foreground">sửa theo hàng thực</div></span>, sortable: false, render: (r) => {
      const v = qtyOf(r)
      const bad = Number(v) > r.remaining || Number(v) > r.stock.qty
      return <Input className={cn('num h-8 w-28 text-right', bad && 'border-red-500 bg-red-50')} type="number" step="0.001" value={v} onChange={(e) => setQty((q) => ({ ...q, [key(r)]: e.target.value }))} onClick={(e) => e.stopPropagation()} />
    } },
  ]

  const sapRow = (issueNo) => db.WMS_TO_SAP_LIST.find((x) => x.ISSUE_NO === issueNo)
  const gs = db.ISSUE_M.filter((m) => m.ISSUE_TYPE === 'GS')
  const gcols = [
    { key: 'ISSUE_NO', header: 'ISSUE_NO', render: (r) => <span className="num font-medium text-primary">{r.ISSUE_NO}</span> },
    { key: 'STATUS', header: 'STATUS', render: (r) => <StatusBadge type="ISSUE" code={r.STATUS} /> },
    { key: 'ORG_ID', header: 'Phát → Nhận', render: (r) => <span className="num">{r.ORG_ID} → {r.IN_ORG_ID}</span> },
    { key: 'SOURCE_NO', header: 'PO (SOURCE_NO)', mono: true },
    { key: 'COL4', header: 'Số giao hàng (COL4)', mono: true },
    { key: 'CREATE_TYPE', header: 'CREATE_TYPE', mono: true },
    { key: 'REVIEW_USER', header: <span>Người duyệt / ký xuất<div className="text-[10px] font-normal text-muted-foreground">REVIEW_USER</div></span>, render: (r) => r.REVIEW_USER ? <span className="num text-xs">{r.REVIEW_USER}<br />{r.REVIEW_DATE}</span> : <span className="text-muted-foreground">—</span> },
    { key: 'RECV_USER', header: <span>Bên nhận ký <ProposalBadge>mới</ProposalBadge></span>, render: (r) => r.RECV_USER ? <span className="num text-xs">{r.RECV_USER}<br />{r.RECV_DATE}</span> : <span className="text-muted-foreground">—</span> },
    { key: 'sap', header: <span>Đồng bộ SAP<div className="text-[10px] font-normal text-muted-foreground">WMS_TO_SAP_LIST.IS_SYNC</div></span>, sortValue: (r) => sapRow(r.ISSUE_NO)?.IS_SYNC || '', render: (r) => { const s = sapRow(r.ISSUE_NO); return s ? <StatusBadge type="SYNC" code={s.IS_SYNC} /> : <Badge variant="warning">Chưa có dòng đẩy SAP</Badge> } },
    { key: 'INSERT_DATE', header: 'INSERT_DATE', mono: true },
  ]

  return (
    <div>
      <PageHeader title="Màn 2 · Lĩnh liệu ngoài xưởng & phân xưởng" screen="transfer" subtitle="Gom nhu cầu từ PO 45 (SAP → BDM_PURCHASE_ORDER_*), xưởng phát chọn dòng rồi tạo phiếu giao GS, in giấy xác nhận điện tử có QR; xưởng nhận ký nhận (đề xuất)." />
      <Tabs defaultValue="need">
        <TabsList><TabsTrigger value="need">Gom nhu cầu</TabsTrigger><TabsTrigger value="gs">Phiếu giao hàng (GS) · {gs.length}</TabsTrigger></TabsList>
        <TabsContent value="need" className="space-y-3">
          <div className="flex flex-wrap items-end gap-3">
            <FilterSelect label="Chu kỳ gom" all={null} value={cycle} onChange={setCycle} options={[['daily', 'Hằng ngày'], ['weekly', 'Hằng tuần']]} />
            <FilterSelect label="Xưởng phát (PO_M.ORG_ID)" value={org} onChange={setOrg} options={Object.keys(ORGS).filter((k) => ['4011', '4021', '4002'].includes(k)).map((k) => [k, `${k} ${ORGS[k]}`])} />
            <label className="flex items-center gap-1.5 pb-2 text-sm"><input type="checkbox" checked={onlyRem} onChange={(e) => setOnlyRem(e.target.checked)} />Chỉ dòng còn lại &gt; 0</label>
            <Button className="ml-auto" onClick={create}><Truck className="h-4 w-4" />Tạo phiếu giao ({sel.size})</Button>
          </div>
          <p className="text-xs text-muted-foreground">PLAN_DATE là cột thật của BDM_PURCHASE_ORDER_ITEM ("Kế hoạch giao hàng"); <b>chu kỳ Hằng ngày/Hằng tuần là giả định</b> (hôm nay {todayS}; hằng ngày ≤ hôm nay, hằng tuần ≤ {limit}). Còn lại = ORD_QTY (BDM_PURCHASE_ORDER_D) − Σ OV_QTY của phiếu STATUS '7' (WMS_ISSUE_SALEORDER). Số xuất không được vượt <b>Còn lại</b> ("Do not exceed the maximum number of orders!") và không vượt <b>tồn kệ</b>. Demo tự gợi ý lô/kệ; form thật bắt người dùng chọn lô, kệ, kho phát.</p>
          <DataTable columns={cols} rows={rows} rowKey={key} selectable selected={sel} onSelectedChange={setSel} rowClass={(r) => (Number(qtyOf(r)) > r.remaining || Number(qtyOf(r)) > r.stock.qty ? 'bg-red-50' : '')} />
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
  const sap = db.WMS_TO_SAP_LIST.find((x) => x.ISSUE_NO === no)
  return (
    <SlideOver open={!!no} onOpenChange={(o) => !o && onClose()} title="Giấy xác nhận giao hàng điện tử" description={<span className="flex items-center gap-2"><span className="num">{m.ISSUE_NO}</span><StatusBadge type="ISSUE" code={m.STATUS} /></span>}>
      <div className="flex items-start justify-between gap-4 rounded-md border p-3">
        <div className="grid flex-1 grid-cols-3 gap-3">
          <KV k="Xưởng phát (ORG_ID)" v={`${m.ORG_ID} ${ORGS[m.ORG_ID] || ''}`} /><KV k="Xưởng nhận (IN_ORG_ID)" v={`${m.IN_ORG_ID} ${ORGS[m.IN_ORG_ID] || ''}`} /><KV k="Số giao hàng (COL4)" v={m.COL4} mono />
          <KV k="PO (SOURCE_NO)" v={m.SOURCE_NO} mono /><KV k="Kho phát (STOC_NO)" v={m.STOC_NO} mono /><KV k="Ngày lập" v={m.INSERT_DATE} mono />
        </div>
        <QR value={`GH:${m.COL4}|${m.ISSUE_NO}`} />
      </div>
      <div className="rounded-md border">
        <Table>
          <TableHeader><TableRow><TableHead>SEQ</TableHead><TableHead>ITEM_NO</TableHead><TableHead>BATCH_NO</TableHead><TableHead>LOCATION_CODE</TableHead><TableHead>LABLE_ID</TableHead><TableHead className="text-right">OV_QTY</TableHead><TableHead>Đơn vị</TableHead></TableRow></TableHeader>
          <TableBody>{lines.map((l) => (
            <TableRow key={l.ISSUE_SEQ}><TableCell className="num text-xs">{l.ISSUE_SEQ}</TableCell><TableCell><div className="num text-xs">{l.ITEM_NO}</div><div className="text-xs text-muted-foreground">{ITEM_BY_NO[l.ITEM_NO]?.ITEM_NAME}</div></TableCell><TableCell className="num text-xs">{l.BATCH_NO}</TableCell><TableCell className="num text-xs">{l.LOCATION_CODE}</TableCell><TableCell className="num text-xs">{l.LABLE_ID || <span className="font-sans text-muted-foreground">—</span>}{l.CUT_NOTE && <span className="ml-1 font-sans text-amber-700">✂ {l.CUT_NOTE}</span>}</TableCell><TableCell className="num text-right">{fmtQty(l.OV_QTY)}</TableCell><TableCell className="num text-xs">{l.PR_UNIT}</TableCell></TableRow>))}</TableBody>
        </Table>
      </div>
      <div className="grid grid-cols-2 gap-4">
        <SignBox title="Xưởng phát — duyệt / ký xuất" user={m.REVIEW_USER} date={m.REVIEW_DATE} note="REVIEW_USER / REVIEW_DATE (cột thật, comment: Người duyệt / Ngày duyệt)" />
        <SignBox title="Xưởng nhận — ký nhận" user={m.RECV_USER} date={m.RECV_DATE} note="RECV_USER / RECV_DATE" proposal />
      </div>
      <div className="flex items-center gap-2 text-sm">Đồng bộ SAP (WMS_TO_SAP_LIST): {sap ? <StatusBadge type="SYNC" code={sap.IS_SYNC} /> : <Badge variant="warning">Chưa có dòng đẩy SAP</Badge>}</div>
      {['1', '5'].includes(m.STATUS) && <IssueModeToggle />}
      <div className="no-print mt-auto flex flex-wrap justify-end gap-2 border-t pt-3">
        <PrintButton label="In giấy giao hàng" />
        {m.STATUS === '7' && sap && sap.IS_SYNC !== 'S' && <Button variant="outline" onClick={() => report(dbc.syncSap(no), 'Đã đồng bộ SAP (mô phỏng)')}>Đồng bộ SAP</Button>}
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
