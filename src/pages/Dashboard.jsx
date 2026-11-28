import { useMemo } from 'react'
import { Link } from 'react-router-dom'
import { Bar, BarChart, CartesianGrid, Legend, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts'
import { AlertTriangle, CheckCircle2, ClipboardCheck, FilePlus2 } from 'lucide-react'
import { useDB } from '@/context/FakeDB'
import PageHeader from '@/components/PageHeader'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Badge } from '@/components/ui/badge'
import { DOC_LABEL, getPending, hoursSince, isToday } from '@/lib/domain'
import { cn } from '@/lib/utils'

const ROUTE = { PICK: '/pick', ISSUE: '/issue', ADJUST: '/supplement', SUPPLEMENT: '/supplement', LOGISTICS: '/vpp' }

export default function Dashboard() {
  const { db } = useDB()
  const data = useMemo(() => {
    const docs = [
      ...db.PICK_M.map((m) => ({ type: 'PICK', no: m.PICK_NO, date: m.INSERT_DATE, status: m.STATUS })),
      ...db.ISSUE_M.map((m) => ({ type: 'ISSUE', no: m.ISSUE_NO, date: m.INSERT_DATE, status: m.STATUS })),
      ...db.ADJUST_M.map((m) => ({ type: 'ADJUST', no: m.ADJUST_NO, date: m.INSERT_DATE, status: m.STATUS })),
      ...db.SUPP_M.map((m) => ({ type: 'SUPPLEMENT', no: m.SUPPLEMENT_NO, date: m.INSERT_DATE, status: m.STATUS })),
      ...db.LOG_M.map((m) => ({ type: 'LOGISTICS', no: m.PICK_NO, date: m.INSERT_DATE, status: m.STATUS })),
    ]
    const pending = getPending(db)
    const issuedToday = db.ISSUE_M.filter((m) => m.STATUS === '7' && isToday(m.REVIEW_DATE || m.LAST_DATE)).length
    const chart = Object.keys(DOC_LABEL).map((t) => ({ name: DOC_LABEL[t], 'Tổng chứng từ': docs.filter((d) => d.type === t).length, 'Chờ duyệt': pending.filter((p) => p.DOC_TYPE === t).length }))
    return { docs, pending, newToday: docs.filter((d) => isToday(d.date)).length, overdue: pending.filter((p) => p.overdue).length, issuedToday, chart, latest: [...docs].sort((a, b) => b.date.localeCompare(a.date)).slice(0, 10) }
  }, [db])

  const cards = [
    { t: 'Phiếu mới hôm nay', v: data.newToday, icon: FilePlus2, c: 'text-blue-600 bg-blue-50' },
    { t: 'Chờ duyệt', v: data.pending.length, icon: ClipboardCheck, c: 'text-amber-600 bg-amber-50', to: '/approvals' },
    { t: 'Quá hạn (> 24h)', v: data.overdue, icon: AlertTriangle, c: 'text-red-600 bg-red-50', to: '/approvals' },
    { t: 'Đã xuất hôm nay', v: data.issuedToday, icon: CheckCircle2, c: 'text-emerald-600 bg-emerald-50' },
  ]
  return (
    <div>
      <PageHeader title="Dashboard số hóa chứng từ kho" screen="dashboard" subtitle="APH Footwear · dữ liệu mock bám cột Oracle MES00. Mọi thao tác ở các màn hình cập nhật số liệu tại đây." />
      <div className="grid gap-3 md:grid-cols-4">
        {cards.map(({ t, v, icon: Icon, c, to }) => {
          const body = <Card className={cn(to && 'transition-shadow hover:shadow-md')}><CardContent className="flex items-center gap-3 p-4"><div className={cn('rounded-lg p-2.5', c)}><Icon className="h-5 w-5" /></div><div><div className="num text-2xl font-semibold">{v}</div><div className="text-xs text-muted-foreground">{t}</div></div></CardContent></Card>
          return to ? <Link key={t} to={to}>{body}</Link> : <div key={t}>{body}</div>
        })}
      </div>
      <div className="mt-4 grid gap-4 lg:grid-cols-[3fr_2fr]">
        <Card><CardHeader><CardTitle>Chứng từ theo loại</CardTitle></CardHeader><CardContent><div className="h-72"><ResponsiveContainer>
          <BarChart data={data.chart}><CartesianGrid strokeDasharray="3 3" stroke="#e2e8f0" vertical={false} /><XAxis dataKey="name" tick={{ fontSize: 11 }} /><YAxis tick={{ fontSize: 11 }} allowDecimals={false} /><Tooltip /><Legend wrapperStyle={{ fontSize: 12 }} />
            <Bar dataKey="Tổng chứng từ" fill="#2563eb" radius={3} /><Bar dataKey="Chờ duyệt" fill="#d97706" radius={3} /></BarChart></ResponsiveContainer></div></CardContent></Card>
        <Card><CardHeader><CardTitle>10 phiếu mới nhất</CardTitle></CardHeader><CardContent className="space-y-1">
          {data.latest.map((d) => (
            <Link key={d.type + d.no} to={ROUTE[d.type]} className="flex items-center gap-2 rounded px-2 py-1.5 text-sm hover:bg-accent">
              <Badge variant="outline" className="w-28 justify-center text-[10px]">{DOC_LABEL[d.type]}</Badge><span className="num flex-1 text-xs">{d.no}</span>
              <span className="num text-xs text-muted-foreground">{d.date.slice(5)}</span></Link>))}
        </CardContent></Card>
      </div>
    </div>
  )
}
