import { NavLink, Outlet } from 'react-router-dom'
import { BarChart3, ClipboardCheck, FilePlus2, LayoutDashboard, PackageMinus, PackageSearch, Pencil, RefreshCcw, Scissors, Truck, Warehouse } from 'lucide-react'
import { DEMO_USERS, useDB } from '@/context/FakeDB'
import { getPending } from '@/lib/domain'
import { Button } from '@/components/ui/button'
import { cn } from '@/lib/utils'

const NAV = [
  { to: '/', label: 'Dashboard', icon: LayoutDashboard },
  { to: '/approvals', label: 'Hàng chờ duyệt', icon: ClipboardCheck, badge: true },
  { to: '/pick', label: '1 · Lĩnh liệu nội bộ', icon: PackageSearch },
  { to: '/transfer', label: '2 · Giao liệu liên xưởng', icon: Truck },
  { to: '/supplement', label: '3 · Bất thường & bổ sung', icon: FilePlus2 },
  { to: '/issue', label: '4 · Phiếu xuất hàng', icon: PackageMinus },
  { to: '/vpp', label: 'VPP / hậu cần (OA)', icon: Pencil },
  { to: '/waste', label: 'Báo cáo hao hụt', icon: BarChart3 },
  { to: '/rollsim', label: 'Mô phỏng phát theo cuộn', icon: Scissors },
]

export default function Layout() {
  const { db, resetAll, user, setUser, separation, setSeparation } = useDB()
  const pending = getPending(db).length
  return (
    <div className="flex min-h-screen">
      <aside className="no-print sticky top-0 flex h-screen w-60 shrink-0 flex-col border-r bg-card">
        <div className="flex items-center gap-2 border-b px-4 py-4">
          <Warehouse className="h-6 w-6 text-primary" />
          <div><div className="text-sm font-semibold leading-tight">APH · WMS số hóa</div><div className="text-[11px] text-muted-foreground">Demo — dữ liệu mock</div></div>
        </div>
        <nav className="flex-1 space-y-0.5 overflow-auto p-2">
          {NAV.map(({ to, label, icon: Icon, badge }) => (
            <NavLink key={to} to={to} end={to === '/'} className={({ isActive }) => cn('flex items-center gap-2 rounded-md px-3 py-2 text-sm', isActive ? 'bg-primary text-primary-foreground' : 'hover:bg-accent')}>
              <Icon className="h-4 w-4" /><span className="flex-1">{label}</span>
              {badge && pending > 0 && <span className="rounded-full bg-amber-500 px-1.5 text-[11px] font-semibold text-white">{pending}</span>}
            </NavLink>
          ))}
        </nav>
        <div className="space-y-2 border-t p-3 text-xs text-muted-foreground">
          <div className="space-y-1">
            <div>Đăng nhập với vai trò (demo)</div>
            <select className="h-8 w-full rounded-md border border-input bg-card px-1 text-xs text-foreground" value={user} onChange={(e) => setUser(e.target.value)}>
              {DEMO_USERS.map((u) => <option key={u.id} value={u.id}>{u.id} · {u.role}</option>)}
            </select>
            <label className="flex items-start gap-1.5 leading-tight"><input type="checkbox" className="mt-0.5" checked={separation} onChange={(e) => setSeparation(e.target.checked)} />Bắt buộc tách người lập / duyệt / phát (giả định)</label>
          </div>
          <Button variant="outline" size="sm" className="w-full" onClick={() => { if (confirm('Đặt lại toàn bộ dữ liệu mock?')) resetAll() }}><RefreshCcw className="h-3.5 w-3.5" />Đặt lại dữ liệu</Button>
        </div>
      </aside>
      <main className="min-w-0 flex-1 p-6"><Outlet /></main>
    </div>
  )
}
