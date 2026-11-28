import { Badge } from '@/components/ui/badge'

const MAPS = {
  PICK: { 1: ['Mới / nháp', 'neutral'], 5: ['Chờ duyệt (đề xuất)', 'warning'], 7: ['Hiệu lực', 'success'] },
  ISSUE: { 1: ['Mới', 'neutral'], 5: ['Chờ duyệt / chờ SAP', 'warning'], 7: ['Hiệu lực', 'success'] },
  ADJUST: { 1: ['Mới', 'neutral'], 7: ['Hiệu lực', 'success'] },
  SUPPLEMENT: { 1: ['Nháp / từ chối', 'neutral'], 5: ['Chờ duyệt', 'warning'], 7: ['Đã duyệt', 'success'] },
  LOGISTICS: { 1: ['Mới (chưa gửi OA)', 'neutral'], 2: ['Đã gửi OA', 'warning'], 7: ['OA xong — chưa kết án', 'info'], 99: ['Đã kết án', 'success'] },
  OA: { 3: ['OA hoàn thành', 'success'] },
  SYNC: { N: ['Chưa đồng bộ', 'warning'], S: ['Đã đồng bộ', 'success'], X: ['Lỗi đồng bộ', 'danger'] },
}
const TITLES = { ISSUE: { 2: 'Chưa xác nhận nghĩa STATUS 2', 9: 'Chưa xác nhận nghĩa STATUS 9', 5: 'Thực tế: kẹt khóa chờ SAP. Luồng đề xuất: chờ duyệt' } }

/** Mã chưa rõ nghĩa → hiển thị nguyên mã. */
export function StatusBadge({ type, code }) {
  const c = String(code ?? '')
  if (c === '' && type === 'OA') return <span className="text-muted-foreground">—</span>
  let m = MAPS[type]?.[c]
  if (type === 'OA' && !m && (c === '4' || c === '5')) m = [`OA khác (${c})`, 'neutral']
  const title = TITLES[type]?.[c]
  if (!m) return <Badge variant="outline" title={title || 'Mã chưa xác nhận nghĩa'}>{c || '—'}</Badge>
  return <Badge variant={m[1]} title={title}>{m[0]}</Badge>
}

export const ProposalBadge = ({ children = 'ĐỀ XUẤT MỚI' }) => <Badge variant="proposal" className="text-[10px] uppercase tracking-wide">{children}</Badge>
export const RealBadge = ({ children = 'THẬT' }) => <Badge variant="success" className="text-[10px] uppercase tracking-wide">{children}</Badge>
