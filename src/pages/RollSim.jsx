import { useMemo, useState } from 'react'
import { AlertTriangle, CheckCircle2, RotateCcw, Scissors } from 'lucide-react'
import PageHeader from '@/components/PageHeader'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { Input, Select } from '@/components/ui/input'
import { Field } from '@/components/Field'
import { ProposalBadge } from '@/components/StatusBadge'
import { fmtQty } from '@/lib/utils'
import { SIM_ITEM, SIM_TRANSCONFIG, oldRemain, rollSum, seedLots, simulateIssue } from '@/lib/rollSim'

const PRESETS = [
  { id: 'A', label: 'A · Lĩnh 650 YD (vượt lô S01)', transType: '261', qty: 650 },
  { id: 'B', label: 'B · Lĩnh 380 YD (cuộn bị cắt dở)', transType: '261', qty: 380 },
  { id: 'C', label: 'C · Lĩnh 1100 YD (tồn chỉ 1055)', transType: '261', qty: 1100 },
  { id: 'D', label: 'D · Lĩnh 100 YD, mã 301 (đang tắt)', transType: '301', qty: 100 },
]
const MODES = [
  { mode: 'LOT', title: 'Hiện tại — FIFO theo lô', desc: 'Trừ tồn ở mức lô + vị trí, không biết cuộn nào bị lấy; LABLE_ID để trống.' },
  { mode: 'ROLL', title: 'Sau khi quản lý theo cuộn', desc: 'Trong từng lô: phần nhãn cũ trước, rồi cuộn theo LABLE_ID; ghi LABLE_ID lên dòng xuất.' },
]

function StockTable({ lots, caption }) {
  return (
    <div className="overflow-x-auto">
      <table className="w-full text-xs">
        <caption className="mb-1 text-left text-[11px] text-muted-foreground">{caption}</caption>
        <thead><tr className="border-b text-left text-muted-foreground">
          <th className="py-1 pr-2">Lô</th><th className="pr-2">Kệ</th><th className="pr-2">Ngày nhận đầu</th>
          <th className="pr-2 text-right">Tồn lô</th><th className="pr-2 text-right">Σ cuộn</th><th className="pr-2 text-right">Nhãn cũ còn lại</th><th>Cuộn</th>
        </tr></thead>
        <tbody>
          {lots.map((l) => {
            const old = oldRemain(l)
            return (
              <tr key={l.batch + l.shelf} className="border-b align-top last:border-0">
                <td className="num py-1 pr-2 font-medium">{l.batch}</td><td className="num pr-2">{l.shelf}</td><td className="num pr-2">{l.firstDate}</td>
                <td className="num pr-2 text-right">{fmtQty(l.stoc)}</td><td className="num pr-2 text-right">{fmtQty(rollSum(l))}</td>
                <td className={`num pr-2 text-right ${old < 0 ? 'rounded bg-red-100 font-semibold text-red-700' : ''}`}>{fmtQty(old)}{old < 0 && ' ⚠ lệch'}</td>
                <td>{l.rolls.length === 0 ? <span className="text-muted-foreground">—</span> : l.rolls.map((r) => (
                  <div key={r.id} className="num whitespace-nowrap">{r.id.replace('SIM-', '')}: {fmtQty(r.remain)}{r.status === 'ISSUED' && <span className="ml-1 text-slate-500">(đã phát)</span>}{r.zone === 'CUT' && <Scissors className="ml-1 inline h-3 w-3 text-amber-600" />}</div>
                ))}</td>
              </tr>
            )
          })}
        </tbody>
      </table>
    </div>
  )
}

function Result({ m, res, before }) {
  const broken = res.after.filter((l) => oldRemain(l) < 0).length
  return (
    <Card className={res.ok ? '' : 'border-red-300'}>
      <CardHeader className="pb-2">
        <CardTitle className="flex flex-wrap items-center gap-2 text-base">{m.title}
          {res.ok ? <Badge variant="success"><CheckCircle2 className="mr-1 h-3 w-3" />Phát được</Badge> : <Badge variant="danger"><AlertTriangle className="mr-1 h-3 w-3" />Không phát — rollback</Badge>}
          {res.ok && broken > 0 && <Badge variant="danger">Sổ lệch {broken} lô</Badge>}
          {res.ok && broken === 0 && <Badge variant="success">Sổ khớp</Badge>}
        </CardTitle>
        <CardDescription>{m.desc}</CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        {res.error && <div className="rounded-md border border-red-200 bg-red-50 p-2 text-sm text-red-700">{res.error}{res.lines.length > 0 && ' — các dòng dưới chỉ là phần đã tính dở, không được ghi.'}</div>}
        {res.lines.length > 0 && (
          <table className={`w-full text-xs ${res.ok ? '' : 'opacity-50'}`}>
            <caption className="mb-1 text-left text-[11px] text-muted-foreground">WMS_ISSUE_D sẽ sinh ra</caption>
            <thead><tr className="border-b text-left text-muted-foreground"><th className="py-1">#</th><th>BATCH_NO</th><th>LOCATION_CODE</th><th className="text-right">OV_QTY</th><th className="pl-3">LABLE_ID</th></tr></thead>
            <tbody>{res.lines.map((l) => (
              <tr key={l.seq} className="border-b last:border-0">
                <td className="py-1">{l.seq}</td><td className="num">{l.batch}</td><td className="num">{l.shelf}</td><td className="num text-right">{fmtQty(l.qty)}</td>
                <td className="num pl-3">{l.lable ? l.lable.replace('SIM-', '') : <span className="font-sans text-muted-foreground">(trống — nhãn cũ / theo lô)</span>}
                  {l.note && <span className="ml-2 font-sans text-amber-700">✂ {l.note}</span>}</td>
              </tr>))}</tbody>
          </table>
        )}
        <StockTable lots={res.after} caption={res.ok ? 'Tồn sau khi phát' : 'Tồn sau rollback (giữ nguyên)'} />
        {res.ok && broken > 0 && <p className="text-xs text-red-700">Tồn lô bị trừ nhưng không trừ cuộn nào, nên Σ cuộn lớn hơn tồn lô. Câu SQL đối chiếu hằng ngày sẽ báo dòng này.</p>}
        {res.ok && res.lines.some((l) => l.note) && <p className="text-xs text-amber-700">Có cuộn chỉ lấy một phần: cần tác vụ cắt (giai đoạn sau) — phần demo này chỉ trừ REMAIN_QTY và đánh dấu khu cắt.</p>}
      </CardContent>
    </Card>
  )
}

export default function RollSim() {
  const [lots, setLots] = useState(seedLots)
  const [req, setReq] = useState({ transType: '261', qty: 650 })
  const [preset, setPreset] = useState('A')
  const [log, setLog] = useState([])
  const results = useMemo(() => MODES.map((m) => simulateIssue(lots, req, m.mode)), [lots, req])
  const total = lots.reduce((a, l) => a + l.stoc, 0)

  const apply = (i) => {
    const res = results[i]
    if (!res.ok) return
    setLots(res.after)
    setLog((x) => [`Đã phát ${fmtQty(req.qty)} YD bằng "${MODES[i].title}"${res.after.some((l) => oldRemain(l) < 0) ? ' → sổ lệch' : ''}`, ...x])
  }
  const reset = () => { setLots(seedLots()); setLog([]) }

  return (
    <div className="space-y-4">
      <PageHeader title="Mô phỏng phát liệu theo lô / theo cuộn" screen="rollsim" badge={<ProposalBadge />}
        subtitle={`Mã liệu ${SIM_ITEM.ITEM_NO} (${SIM_ITEM.PR_UNIT}), kho 4001. Chạy cùng một yêu cầu lĩnh qua hai cơ chế để so sánh. Dữ liệu cuộn là giả lập, không ghi vào kho của các màn khác.`}>
        <Button variant="outline" size="sm" onClick={reset}><RotateCcw className="h-3.5 w-3.5" />Đặt lại tồn mô phỏng</Button>
      </PageHeader>

      <Card>
        <CardContent className="space-y-3 pt-4">
          <div className="flex flex-wrap items-end gap-3">
            <Field label="Kịch bản mẫu" className="w-72">
              <Select value={preset} onChange={(e) => { setPreset(e.target.value); const p = PRESETS.find((x) => x.id === e.target.value); if (p) setReq({ transType: p.transType, qty: p.qty }) }}>
                <option value="">Tự nhập…</option>{PRESETS.map((p) => <option key={p.id} value={p.id}>{p.label}</option>)}
              </Select>
            </Field>
            <Field label="TRANS_TYPE (từ phiếu lĩnh)" className="w-44">
              <Select value={req.transType} onChange={(e) => { setPreset(''); setReq({ ...req, transType: e.target.value }) }}>
                {SIM_TRANSCONFIG.map((c) => <option key={c.CODE_NO} value={c.CODE_NO}>{c.CODE_NO}{c.IS_OPEN === 'N' ? ' (tắt)' : ''}</option>)}
              </Select>
            </Field>
            <Field label="Số cần lĩnh (YD)" className="w-36"><Input type="number" min="0" value={req.qty} onChange={(e) => { setPreset(''); setReq({ ...req, qty: e.target.value }) }} /></Field>
            <div className="pb-1 text-sm">Tồn hiện có: <b className="num">{fmtQty(total)}</b> YD</div>
          </div>
          <StockTable lots={lots} caption="Tồn mô phỏng trước khi phát (WMS_STOC_LOCATION + WMS_STOC_LABEL)" />
        </CardContent>
      </Card>

      <div className="grid gap-3 xl:grid-cols-2">
        {MODES.map((m, i) => (
          <div key={m.mode} className="space-y-2">
            <Result m={m} res={results[i]} />
            <Button size="sm" variant="outline" disabled={!results[i].ok} onClick={() => apply(i)}>Phát thật bằng cơ chế này (cập nhật tồn mô phỏng)</Button>
          </div>
        ))}
      </div>

      {log.length > 0 && (
        <Card><CardHeader className="pb-2"><CardTitle className="text-base">Nhật ký thao tác</CardTitle></CardHeader>
          <CardContent><ul className="list-disc space-y-0.5 pl-5 text-sm">{log.map((x, i) => <li key={i}>{x}</li>)}</ul></CardContent></Card>
      )}
    </div>
  )
}
