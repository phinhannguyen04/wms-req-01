import { Fragment, useMemo, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { ArrowLeft, ArrowRight, Check, TriangleAlert } from 'lucide-react'
import { useDB } from '@/context/FakeDB'
import { useToast } from '@/components/Toast'
import PageHeader from '@/components/PageHeader'
import { ProposalBadge } from '@/components/StatusBadge'
import { Field } from '@/components/Field'
import { Button } from '@/components/ui/button'
import { Input, Select, Textarea } from '@/components/ui/input'
import { Checkbox } from '@/components/ui/checkbox'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table'
import { COST_CENTERS, ITEM_BY_NO, PROD_DEPTS, SALES_ORDERS, SO_TEST, STOCS, TRANS_REASONS, TRANS_TYPES, checkB9 } from '@/mockData'
import { buildBomRows } from '@/lib/domain'
import { cn, fmtQty, round3 } from '@/lib/utils'

const STEPS = ['Nhập SO', 'Vật liệu BOM', 'Thông tin phiếu']

export default function PickNew() {
  const dbc = useDB()
  const { report, toast } = useToast()
  const nav = useNavigate()
  const [step, setStep] = useState(0)
  const [soInput, setSoInput] = useState('1000131338')
  const [so, setSo] = useState(null)
  const [sel, setSel] = useState(new Set())
  const [qty, setQty] = useState({})
  const [h, setH] = useState({ STOC_NO: '1000', DEPT_NO: PROD_DEPTS[0], COST_CENTER: 'C400040023', REQ_DATE: new Date().toISOString().slice(0, 10), TRANS_TYPE: '261', TRANS_REASON: '0000', REMARK: '' })

  const soObj = SALES_ORDERS.find((s) => s.SALES_ORDER === so)
  const bom = useMemo(() => (so ? buildBomRows(dbc.db, so) : []), [dbc.db, so])

  const lookup = () => {
    const found = SALES_ORDERS.find((s) => s.SALES_ORDER === soInput.trim())
    if (!found) return toast({ variant: 'error', title: 'Không tìm thấy SO', description: 'SO phải gồm 10 số bắt đầu 10 và có trong dữ liệu mock — chọn từ danh sách bên dưới.' })
    setSo(found.SALES_ORDER)
    const rows = buildBomRows(dbc.db, found.SALES_ORDER)
    setSel(new Set(rows.map((r) => r.key)))
    setQty(Object.fromEntries(rows.map((r) => [r.key, String(r.hint)])))
    setH((x) => ({ ...x, STOC_NO: rows[0]?.STOC_NO || x.STOC_NO }))
    setStep(1)
  }

  // kiểm tra từng dòng đã chọn
  const stockUsed = {}
  const check = bom.map((r) => {
    const q = Number(qty[r.key] || 0)
    const picked = sel.has(r.key)
    if (picked) stockUsed[r.ITEM_NO] = (stockUsed[r.ITEM_NO] || 0) + q
    return { r, q, picked }
  }).map((c) => {
    const red = c.picked ? checkB9({ itemNo: c.r.ITEM_NO, sumFinish: c.r.FINISH_QTY, sumReq: c.r.REQ_QTY, itemQty: c.q, overQty: c.r.OVER_QTY }) : null
    const yellow = c.picked && !red && stockUsed[c.r.ITEM_NO] > c.r.STOC_QTY
    return { ...c, red, yellow }
  })
  const chosen = check.filter((c) => c.picked)
  const hasRed = chosen.some((c) => c.red)

  const submit = (send) => {
    if (!chosen.length) return toast({ variant: 'error', title: 'Chưa chọn dòng nào' })
    if (hasRed) return toast({ variant: 'error', title: 'Có dòng vi phạm quy tắc B9', description: chosen.find((c) => c.red).red })
    if (chosen.some((c) => !(c.q > 0))) return toast({ variant: 'error', title: 'Số lượng phải > 0' })
    const res = dbc.createPick({
      header: { ...h, SO: so },
      submit: send,
      lines: chosen.map(({ r, q }) => ({ PRODUCTION_ORDER: r.PRODUCTION_ORDER, ITEM_NO: r.ITEM_NO, REQ_QTY: q, ALLOW_QTY: r.ALLOW_QTY, COL3: r.SO, COL4: r.SIZE, COL5: r.ART, FINISH_QTY: r.FINISH_QTY, REQ_QTY_BOM: r.REQ_QTY })),
    })
    if (report(res, send ? `Đã gửi duyệt phiếu ${res.no} (STATUS 5)` : `Đã lưu nháp ${res.no} (STATUS 1)`)) nav('/pick')
  }

  return (
    <div>
      <PageHeader title="Tạo yêu cầu lĩnh liệu nội bộ" screen="pick" badge={<ProposalBadge />} subtitle="Xưởng tự tạo thay phiếu giấy. MES hiện không có form tạo WMS_PICK_M — toàn bộ luồng này là đề xuất." />
      <ol className="mb-4 flex gap-2">
        {STEPS.map((s, i) => (
          <li key={s} className={cn('flex items-center gap-2 rounded-full border px-3 py-1 text-sm', i === step ? 'border-primary bg-primary text-primary-foreground' : i < step ? 'border-emerald-300 bg-emerald-50 text-emerald-800' : 'text-muted-foreground')}>
            <span className="flex h-5 w-5 items-center justify-center rounded-full bg-white/30 text-xs">{i < step ? <Check className="h-3 w-3" /> : i + 1}</span>{s}
          </li>))}
      </ol>

      {step === 0 && (
        <Card className="max-w-3xl"><CardHeader><CardTitle>Bước 1 — Nhập Sales Order (10xxxxxxxx)</CardTitle></CardHeader>
          <CardContent className="space-y-3">
            <div className="flex items-end gap-2"><Field label="SO" className="w-60"><Input className="num" value={soInput} onChange={(e) => setSoInput(e.target.value)} /></Field><Button onClick={lookup}>Tra cứu <ArrowRight className="h-4 w-4" /></Button></div>
            <div className="text-xs text-muted-foreground">Chọn nhanh SO có trong mock:</div>
            <div className="grid grid-cols-2 gap-2">
              {SALES_ORDERS.map((s) => (
                <button key={s.SALES_ORDER} onClick={() => setSoInput(s.SALES_ORDER)} className={cn('rounded-md border p-2 text-left text-sm hover:bg-accent', soInput === s.SALES_ORDER && 'border-primary')}>
                  <div className="num font-medium">{s.SALES_ORDER} <span className="text-xs text-muted-foreground">· ART {s.ART}</span></div>
                  <div className="num text-xs text-muted-foreground">Lệnh chính {s.UDF01} · {s.ORDERS.length} lệnh con</div>
                  {SO_TEST[s.SALES_ORDER] && <div className="mt-1 text-xs text-amber-700">⚑ Ca kiểm thử: {SO_TEST[s.SALES_ORDER]}</div>}
                </button>))}
            </div>
          </CardContent></Card>
      )}

      {step === 1 && soObj && (
        <div className="space-y-3">
          <Card><CardContent className="grid grid-cols-4 gap-3 p-4 text-sm">
            <div><div className="text-[11px] text-muted-foreground">SO (COL3)</div><div className="num">{soObj.SALES_ORDER}</div></div>
            <div><div className="text-[11px] text-muted-foreground">Lệnh chính (MES010M.UDF01)</div><div className="num">{soObj.UDF01}</div></div>
            <div><div className="text-[11px] text-muted-foreground">ART (COL5)</div><div className="num">{soObj.ART}</div></div>
            <div><div className="text-[11px] text-muted-foreground">Lệnh con (PRODUCTION_ORDER) · size (COL4)</div><div className="num text-xs">{soObj.ORDERS.map((o) => `${o.PRODUCTION_ORDER} (${o.SIZE})`).join(' · ')}</div></div>
          </CardContent></Card>
          <div className="flex flex-wrap gap-3 text-xs"><span className="inline-flex items-center gap-1"><i className="h-3 w-3 rounded bg-red-100 ring-1 ring-red-400" />Đỏ: vi phạm B9</span><span className="inline-flex items-center gap-1"><i className="h-3 w-3 rounded bg-amber-100 ring-1 ring-amber-400" />Vàng: qty &gt; STOC_QTY</span><span className="text-muted-foreground">Số lượng điền sẵn = còn lại theo định mức; SO có ca kiểm thử điền sẵn số dư để thấy lỗi.</span></div>
          <div className="rounded-lg border bg-card">
            <Table>
              <TableHeader><TableRow><TableHead className="w-8" />
                <TableHead>PRODUCTION_ORDER · size</TableHead><TableHead>ITEM_NO</TableHead><TableHead className="text-right">REQ_QTY</TableHead><TableHead className="text-right">ALLOW_QTY</TableHead><TableHead className="text-right">FINISH_QTY đã lĩnh</TableHead><TableHead className="text-right">over_qty</TableHead>
                <TableHead>Tồn (kho · BATCH)</TableHead><TableHead className="text-right">STOC_QTY</TableHead><TableHead className="w-32">Số lượng lĩnh</TableHead></TableRow></TableHeader>
              <TableBody>
                {check.map(({ r, picked, red, yellow }) => (
                  <Fragment key={r.key}>
                    <TableRow className={cn(red && 'bg-red-50', yellow && 'bg-amber-50')}>
                      <TableCell><Checkbox checked={picked} onCheckedChange={(v) => setSel((s) => { const n = new Set(s); v ? n.add(r.key) : n.delete(r.key); return n })} /></TableCell>
                      <TableCell className="num text-xs">{r.PRODUCTION_ORDER} · {r.SIZE}</TableCell>
                      <TableCell><div className="num text-xs">{r.ITEM_NO}</div><div className="text-xs text-muted-foreground">{ITEM_BY_NO[r.ITEM_NO]?.ITEM_NAME}</div></TableCell>
                      <TableCell className="num text-right">{fmtQty(r.REQ_QTY)}</TableCell><TableCell className="num text-right">{fmtQty(r.ALLOW_QTY)}</TableCell>
                      <TableCell className="num text-right">{fmtQty(r.FINISH_QTY)}</TableCell><TableCell className="num text-right">{fmtQty(r.OVER_QTY)}</TableCell>
                      <TableCell className="num text-xs">{r.STOC_NO} · {r.BATCH_NO}</TableCell><TableCell className="num text-right">{fmtQty(r.STOC_QTY)}</TableCell>
                      <TableCell><Input className="num h-8 text-right" type="number" step="0.001" value={qty[r.key] ?? ''} onChange={(e) => setQty((q) => ({ ...q, [r.key]: e.target.value }))} /></TableCell>
                    </TableRow>
                    {(red || yellow) && (
                      <TableRow className={red ? 'bg-red-50' : 'bg-amber-50'}><TableCell /><TableCell colSpan={9} className={cn('py-1 text-xs font-medium', red ? 'text-red-700' : 'text-amber-800')}>
                        <TriangleAlert className="mr-1 inline h-3.5 w-3.5" />{red || `Cảnh báo: tổng số lượng lĩnh của ${r.ITEM_NO} (${fmtQty(round3(stockUsed[r.ITEM_NO]))}) lớn hơn tồn sổ sách STOC_QTY (${fmtQty(r.STOC_QTY)}).`}</TableCell></TableRow>)}
                  </Fragment>
                ))}
              </TableBody>
            </Table>
          </div>
          <div className="flex justify-between"><Button variant="outline" onClick={() => setStep(0)}><ArrowLeft className="h-4 w-4" />Đổi SO</Button>
            <Button onClick={() => setStep(2)} disabled={!chosen.length}>Tiếp: thông tin phiếu <ArrowRight className="h-4 w-4" /></Button></div>
          {hasRed && <p className="text-right text-xs text-red-700">Còn dòng đỏ — bỏ chọn hoặc sửa số lượng trước khi gửi.</p>}
        </div>
      )}

      {step === 2 && (
        <Card className="max-w-3xl"><CardHeader><CardTitle>Bước 3 — Thông tin phiếu ({chosen.length} dòng)</CardTitle></CardHeader>
          <CardContent className="space-y-3">
            <div className="grid grid-cols-3 gap-3">
              <Field label="STOC_NO"><Select value={h.STOC_NO} onChange={(e) => setH({ ...h, STOC_NO: e.target.value })}>{Object.entries(STOCS).map(([k, v]) => <option key={k} value={k}>{k} · {v}</option>)}</Select></Field>
              <Field label="DEPT_NO"><Select value={h.DEPT_NO} onChange={(e) => setH({ ...h, DEPT_NO: e.target.value })}>{PROD_DEPTS.map((d) => <option key={d}>{d}</option>)}</Select></Field>
              <Field label="COST_CENTER"><Select value={h.COST_CENTER} onChange={(e) => setH({ ...h, COST_CENTER: e.target.value })}>{Object.entries(COST_CENTERS).map(([k, v]) => <option key={k} value={k}>{k} · {v}</option>)}</Select></Field>
              <Field label="REQ_DATE"><Input type="date" value={h.REQ_DATE} onChange={(e) => setH({ ...h, REQ_DATE: e.target.value })} /></Field>
              <Field label="TRANS_TYPE"><Select value={h.TRANS_TYPE} onChange={(e) => setH({ ...h, TRANS_TYPE: e.target.value })}>{TRANS_TYPES.map((t) => <option key={t}>{t}</option>)}</Select></Field>
              <Field label="TRANS_REASON"><Select value={h.TRANS_REASON} onChange={(e) => setH({ ...h, TRANS_REASON: e.target.value })}>{Object.entries(TRANS_REASONS).map(([k, v]) => <option key={k} value={k}>{k} · {v}</option>)}</Select></Field>
            </div>
            <Field label="REMARK"><Textarea value={h.REMARK} onChange={(e) => setH({ ...h, REMARK: e.target.value })} /></Field>
            <p className="text-xs text-muted-foreground">Gửi duyệt → STATUS <b>5</b> (chờ duyệt) → sau duyệt STATUS <b>7</b> → xuất hiện trong hàng chờ của kho (form Lãnh liệu xuất kho).</p>
            <div className="flex justify-between"><Button variant="outline" onClick={() => setStep(1)}><ArrowLeft className="h-4 w-4" />Quay lại</Button>
              <div className="flex gap-2"><Button variant="outline" onClick={() => submit(false)}>Lưu nháp (STATUS 1)</Button><Button onClick={() => submit(true)}>Gửi duyệt (STATUS 5)</Button></div></div>
          </CardContent></Card>
      )}
    </div>
  )
}
