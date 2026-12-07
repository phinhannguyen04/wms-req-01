import { useDB } from '@/context/FakeDB'
import { ISSUE_MODES } from '@/lib/domain'
import { cn } from '@/lib/utils'

/** Chọn cách phát liệu — dùng chung cho phát nội bộ, giao liên xưởng và phiếu xuất. Giá trị nằm trong FakeDB nên đồng bộ giữa các màn. */
export default function IssueModeToggle({ className }) {
  const { issueMode, setIssueMode } = useDB()
  return (
    <div className={cn('no-print flex flex-wrap items-center gap-2 text-xs', className)}>
      <span className="text-muted-foreground">Cách phát liệu:</span>
      {Object.entries(ISSUE_MODES).map(([k, label]) => (
        <button key={k} type="button" onClick={() => setIssueMode(k)}
          className={cn('rounded-md border px-2 py-1', issueMode === k ? 'border-primary bg-primary text-primary-foreground' : 'bg-background hover:bg-muted')}>{label}</button>
      ))}
    </div>
  )
}
