import { useMemo, useState } from 'react'
import { Bar, BarChart, CartesianGrid, Legend, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts'
import { useDB } from '@/context/FakeDB'
import PageHeader from '@/components/PageHeader'
import DataTable from '@/components/DataTable'
import { ProposalBadge } from '@/components/StatusBadge'
import { Field, FilterSelect } from '@/components/Field'
import { Input } from '@/components/ui/input'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { ITEM_BY_NO, TRANS_REASONS } from '@/mockData'
import { wasteRecords } from '@/lib/domain'
import { fmtQty, parseDate, round3 } from '@/lib/utils'

const weekOf = (s) => { const d = parseDate(s); const day = (d.getDay() + 6) % 7; d.setDate(d.getDate() - day); return d.toISOString().slice(5, 10) }
const group = (rec, kf) => { const m = {}; rec.forEach((r) => { const k = kf(r); m[k] = round3((m[k] || 0) + r.qty) }); return m }
const C = ['#2563eb', '#d97706']

export default function Waste() {
  const { db } = useDB()
  const all = useMemo(() => wasteRecords(db), [db])
  const [f, setF] = useState({ dept: '', art: '', from: '', to: '' })
  const rec = all.filter((r) => (!f.dept || r.dept === f.dept) && (!f.art || r.art === f.art) && (!f.from || r.date.slice(0, 10) >= f.from) && (!f.to || r.date.slice(0, 10) <= f.to))
  const depts = [...new Set(all.map((r) => r.dept))].sort(), arts = [...new Set(all.map((r) => r.art))].sort()
  const byDept = Object.entries(group(rec, (r) => r.dept)).map(([name, v]) => ({ name, v }))
  const byWeek = Object.entries(group(rec, (r) => weekOf(r.date))).sort().map(([name, v]) => ({ name: 'Tuần ' + name, v }))
  const topItem = Object.entries(group(rec, (r) => r.item)).sort((a, b) => b[1] - a[1]).slice(0, 10).map(([k, v]) => ({ name: k.slice(-6), full: `${k} · ${ITEM_BY_NO[k]?.ITEM_NAME}`, v }))
  const topReason = Object.entries(group(rec, (r) => r.reason)).sort((a, b) => b[1] - a[1]).map(([k, v]) => ({ name: k, full: TRANS_REASONS[k], v }))
  const total = round3(rec.reduce((a, r) => a + r.qty, 0))

  const Chart = ({ title, data, layout, desc }) => (
    <Card><CardHeader><CardTitle>{title}</CardTitle>{desc && <CardDescription>{desc}</CardDescription>}</CardHeader>
      <CardContent><div className="h-60"><ResponsiveContainer>
        <BarChart data={data} layout={layout} margin={{ left: layout ? 10 : 0, right: 10 }}>
          <CartesianGrid strokeDasharray="3 3" stroke="#e2e8f0" horizontal={!layout} vertical={!!layout} />
          {layout ? <><XAxis type="number" tick={{ fontSize: 11 }} /><YAxis type="category" dataKey="name" tick={{ fontSize: 11 }} width={60} interval={0} /></> : <><XAxis dataKey="name" tick={{ fontSize: 11 }} /><YAxis tick={{ fontSize: 11 }} /></>}
          <Tooltip formatter={(v) => fmtQty(v)} labelFormatter={(l, p) => p?.[0]?.payload?.full || l} />
          <Bar dataKey="v" name="Số lượng" fill={C[0]} radius={3} />
        </BarChart></ResponsiveContainer></div></CardContent></Card>
  )
  const cols = [
    { key: 'src', header: 'Nguồn', render: (r) => r.src.includes('đề xuất') ? <ProposalBadge>supplement</ProposalBadge> : <span className="text-xs">PICK_D</span> },
    { key: 'docNo', header: 'Phiếu', mono: true }, { key: 'dept', header: 'DEPT_NO', mono: true }, { key: 'art', header: 'ART', mono: true },
    { key: 'item', header: 'ITEM_NO', render: (r) => <span className="num text-xs">{r.item}<br /><span className="font-sans text-muted-foreground">{ITEM_BY_NO[r.item]?.ITEM_NAME}</span></span> },
    { key: 'qty', header: 'SL', num: true }, { key: 'reason', header: 'TRANS_REASON', mono: true }, { key: 'date', header: 'Ngày', mono: true },
  ]
  return (
    <div>
      <PageHeader title="Báo cáo hao hụt" screen="waste" subtitle="Nguồn: phiếu bổ sung (đề xuất) + dòng WMS_PICK_D có TRANS_REASON khác 0000 (không tính IS_DELETE = X). Nhãn mã lý do chưa xác nhận nghĩa." />
      <div className="mb-3 flex flex-wrap items-end gap-3">
        <FilterSelect label="Xưởng (DEPT_NO)" value={f.dept} onChange={(v) => setF({ ...f, dept: v })} options={depts} />
        <FilterSelect label="ART (COL5)" value={f.art} onChange={(v) => setF({ ...f, art: v })} options={arts} />
        <Field label="Từ ngày" className="w-36"><Input type="date" value={f.from} onChange={(e) => setF({ ...f, from: e.target.value })} /></Field>
        <Field label="Đến ngày" className="w-36"><Input type="date" value={f.to} onChange={(e) => setF({ ...f, to: e.target.value })} /></Field>
        <div className="pb-1 text-sm">Tổng: <b className="num">{fmtQty(total)}</b> · {rec.length} dòng</div>
      </div>
      <div className="grid gap-3 lg:grid-cols-2">
        <Chart title="Theo xưởng (DEPT_NO)" data={byDept} />
        <Chart title="Theo tuần" data={byWeek} desc="Tuần bắt đầu thứ Hai (MM-DD)" />
        <Chart title="Top 10 ITEM_NO" data={topItem} layout="vertical" desc="Hiển thị 6 số cuối ITEM_NO; rê chuột để xem tên." />
        <Chart title="Top TRANS_REASON" data={topReason} layout="vertical" desc="Nhãn mã do tôi đặt, chưa xác nhận nghĩa." />
      </div>
      <div className="mt-4"><DataTable columns={cols} rows={rec} rowKey={(r) => r.src + r.docNo + r.item + r.date} initialSort={{ key: 'date', dir: 'desc' }} /></div>
    </div>
  )
}
