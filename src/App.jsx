import { Route, Routes } from 'react-router-dom'
import Layout from '@/components/Layout'
import Dashboard from '@/pages/Dashboard'
import Approvals from '@/pages/Approvals'
import PickInternal from '@/pages/PickInternal'
import PickNew from '@/pages/PickNew'
import Transfer from '@/pages/Transfer'
import Supplement from '@/pages/Supplement'
import IssueOut from '@/pages/IssueOut'
import Vpp from '@/pages/Vpp'
import Waste from '@/pages/Waste'

export default function App() {
  return (
    <Routes>
      <Route element={<Layout />}>
        <Route index element={<Dashboard />} />
        <Route path="approvals" element={<Approvals />} />
        <Route path="pick" element={<PickInternal />} />
        <Route path="pick/new" element={<PickNew />} />
        <Route path="transfer" element={<Transfer />} />
        <Route path="supplement" element={<Supplement />} />
        <Route path="issue" element={<IssueOut />} />
        <Route path="vpp" element={<Vpp />} />
        <Route path="waste" element={<Waste />} />
      </Route>
    </Routes>
  )
}
