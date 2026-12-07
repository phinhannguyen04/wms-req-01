// Giả lập phát liệu: cơ chế hiện tại (theo lô) so với sau khi quản lý theo cuộn.
// Hàm thuần, không đụng FakeDB. Quy tắc giống package PKG_ISSUE_SIM trong mock-issue-sim.sql.
import { round3 } from '@/lib/utils'

export const SIM_ITEM = { ITEM_NO: '4040100777', ITEM_NAME: 'Vải mẫu mô phỏng', PR_UNIT: 'YD' }

/** T_WMS_TRANSCONFIG (CODE_NO, TCODE_NO, IS_OPEN). 301/309 tắt như tài liệu. */
export const SIM_TRANSCONFIG = [
  { CODE_NO: '261', TCODE_NO: '262', IS_OPEN: 'Y' },
  { CODE_NO: '541', TCODE_NO: '542', IS_OPEN: 'Y' },
  { CODE_NO: '201', TCODE_NO: '202', IS_OPEN: 'Y' },
  { CODE_NO: '301', TCODE_NO: '', IS_OPEN: 'N' },
  { CODE_NO: '309', TCODE_NO: '', IS_OPEN: 'N' },
]

const ROLL_COUNTED = ['AVAILABLE', 'LOCKED', 'BLOCKED']

/** Dữ liệu mẫu: lô + vị trí (WMS_STOC_LOCATION) kèm cuộn (WMS_STOC_LABEL). Cùng kịch bản với Oracle. */
export const seedLots = () => [
  { batch: 'S01', shelf: 'A-05-01', stoc: 500, lock: 0, firstDate: '2026-11-01', rolls: [
    { id: 'SIM-S01-R1', remain: 120, type: 'RELABEL', status: 'AVAILABLE', zone: '' },
    { id: 'SIM-S01-R2', remain: 80, type: 'RELABEL', status: 'AVAILABLE', zone: '' }] },
  { batch: 'S02', shelf: 'A-05-02', stoc: 400, lock: 0, firstDate: '2026-11-10', rolls: [] },
  { batch: 'S03', shelf: 'B-05-01', stoc: 155, lock: 0, firstDate: '2026-12-01', rolls: [
    { id: 'SIM-S03-R1', remain: 50, type: 'SCM', status: 'AVAILABLE', zone: '' },
    { id: 'SIM-S03-R2', remain: 60, type: 'SCM', status: 'AVAILABLE', zone: '' },
    { id: 'SIM-S03-R3', remain: 45, type: 'SCM', status: 'AVAILABLE', zone: '' }] },
]

export const rollSum = (lot) => round3(lot.rolls.filter((r) => ROLL_COUNTED.includes(r.status)).reduce((a, r) => a + r.remain, 0))
/** Phần nhãn cũ còn lại = tồn lô − Σ cuộn. Âm = sổ lệch. */
export const oldRemain = (lot) => round3(lot.stoc - rollSum(lot))

const clone = (lots) => lots.map((l) => ({ ...l, rolls: l.rolls.map((r) => ({ ...r })) }))
const byFifo = (a, b) => a.firstDate.localeCompare(b.firstDate) || a.batch.localeCompare(b.batch) || a.shelf.localeCompare(b.shelf)

/**
 * mode 'LOT' = hiện tại (không ghi LABLE_ID); 'ROLL' = nhãn cũ trước rồi cuộn theo LABLE_ID.
 * Trả { ok, error, lines, after } — lỗi thì `after` = tồn trước (rollback), `lines` là các dòng đã tính dở.
 */
export function simulateIssue(lots, { transType, qty }, mode) {
  const need0 = Number(qty)
  const cfg = SIM_TRANSCONFIG.find((c) => c.CODE_NO === transType && c.IS_OPEN === 'Y')
  if (!transType || !cfg) return { ok: false, error: `TRANS_TYPE ${transType || '(rỗng)'} không có trong T_WMS_TRANSCONFIG với IS_OPEN = Y`, lines: [], after: lots }
  if (!(need0 > 0)) return { ok: false, error: 'Số lượng cần lĩnh phải > 0', lines: [], after: lots }

  const work = clone(lots)
  const lines = []
  let need = need0
  const add = (lot, q, roll, note) => {
    lines.push({ seq: lines.length + 1, batch: lot.batch, shelf: lot.shelf, qty: q, lable: roll?.id || '', note: note || '', old: !roll })
    lot.stoc = round3(lot.stoc - q)
    need = round3(need - q)
  }
  for (const lot of work.filter((l) => l.stoc > 0).sort(byFifo)) {
    if (need <= 0) break
    if (mode === 'LOT') {
      const take = Math.min(need, lot.stoc - lot.lock)
      if (take > 0) add(lot, take)
    } else {
      const oldTake = Math.min(need, Math.max(oldRemain(lot) - lot.lock, 0))
      if (oldTake > 0) add(lot, oldTake)
      for (const r of [...lot.rolls].sort((a, b) => a.id.localeCompare(b.id))) {
        if (need <= 0) break
        if (r.status !== 'AVAILABLE' || r.remain <= 0) continue
        const take = Math.min(need, r.remain)
        const left = round3(r.remain - take)
        add(lot, take, r, left > 0 ? `cần cắt — cuộn còn ${left}` : '')
        r.remain = left
        r.status = left === 0 ? 'ISSUED' : 'AVAILABLE'
        if (left > 0) r.zone = 'CUT'
      }
    }
  }
  if (need > 0) return { ok: false, error: `Thiếu tồn: còn thiếu ${need} ${SIM_ITEM.PR_UNIT} (không phát một phần)`, lines, after: lots }
  return { ok: true, error: '', lines, after: work }
}
