// Hàm nghiệp vụ thuần (không state) dùng chung giữa các màn hình.
import { round3, parseDate } from '@/lib/utils'
import { overQtyOf, poInfo, SALES_ORDERS } from '@/mockData'

export const OVERDUE_HOURS = 24
export const hoursSince = (s) => (s ? (Date.now() - parseDate(s).getTime()) / 3600e3 : 0)
export const isToday = (s) => {
  if (!s) return false
  const d = parseDate(s), n = new Date()
  return d.getFullYear() === n.getFullYear() && d.getMonth() === n.getMonth() && d.getDate() === n.getDate()
}

export const pickLines = (db, pickNo, showDeleted = false) =>
  db.PICK_D.filter((d) => d.PICK_NO === pickNo && (showDeleted || d.IS_DELETE !== 'X'))

/** tổng FINISH/REQ của BOM dòng (PRODUCTION_ORDER + ITEM_NO) trên các dòng PICK_D chưa xóa (loại phiếu nháp/chờ duyệt đã tính REQ nhưng FINISH=0). */
export function bomSums(db, po, itemNo) {
  let sumFinish = 0
  db.PICK_D.forEach((d) => { if (d.PRODUCTION_ORDER === po && d.ITEM_NO === itemNo && d.IS_DELETE !== 'X') sumFinish += d.FINISH_QTY })
  return { sumFinish: round3(sumFinish) }
}

export const stockOf = (db, itemNo, batch) => db.STOC_LOCATION.filter((r) => r.ITEM_NO === itemNo && r.BATCH_NO === batch && r.ORG_ID === '4001')
export const totalStock = (rows) => round3(rows.reduce((a, r) => a + r.STOC_QTY, 0))

/** Bảng BOM của 1 SO (bước 2 màn 1). */
export function buildBomRows(db, soNo) {
  const so = SALES_ORDERS.find((s) => s.SALES_ORDER === soNo)
  if (!so) return []
  const rows = []
  so.ORDERS.forEach((o) => o.BOM.forEach((b) => {
    const { sumFinish } = bomSums(db, o.PRODUCTION_ORDER, b.ITEM_NO)
    const st = stockOf(db, b.ITEM_NO, soNo)[0]
    const over = overQtyOf(db.STORAGE_CFG, b.ITEM_NO)
    const remaining = Math.max(0, round3(b.REQ_QTY - sumFinish))
    // Ca kiểm thử: dòng 2-3 của lệnh đầu SO[0] được điền sẵn số lượng vượt (mô phỏng người dùng nhập dư)
    const isTestOver = so === SALES_ORDERS[0] && o === so.ORDERS[0] && (b.ITEM_NO === o.BOM[1].ITEM_NO || b.ITEM_NO === o.BOM[2].ITEM_NO)
    rows.push({
      key: o.PRODUCTION_ORDER + '|' + b.ITEM_NO, PRODUCTION_ORDER: o.PRODUCTION_ORDER, SIZE: o.SIZE, ART: so.ART, SO: soNo, MAIN_ORDER: so.UDF01,
      ITEM_NO: b.ITEM_NO, REQ_QTY: b.REQ_QTY, ALLOW_QTY: b.REQ_QTY, FINISH_QTY: sumFinish, OVER_QTY: over,
      STOC_NO: st?.STOC_NO || '', BATCH_NO: soNo, SHELF_NO: st?.SHELF_NO || '', STOC_QTY: st?.STOC_QTY ?? 0,
      hint: isTestOver ? round3(remaining + over + 2) : remaining,
    })
  }))
  return rows
}

/** Ngưỡng bổ sung: tổng bổ sung lũy kế của lệnh / tổng REQ_QTY BOM của lệnh. */
export function supplementRatio(db, po, extraQty = 0) {
  const info = poInfo(po)
  if (!info) return { ratio: 0, sum: 0, req: 0 }
  const req = info.order.BOM.reduce((a, b) => a + b.REQ_QTY, 0)
  const nos = new Set(db.SUPP_M.filter((m) => m.PRODUCTION_ORDER === po && (m.STATUS === '5' || m.STATUS === '7')).map((m) => m.SUPPLEMENT_NO))
  const sum = db.SUPP_D.filter((d) => nos.has(d.SUPPLEMENT_NO)).reduce((a, d) => a + d.QTY, 0) + extraQty
  return { ratio: req ? (sum / req) * 100 : 0, sum: round3(sum), req: round3(req) }
}
export const suppOver = (db, m) => supplementRatio(db, m.PRODUCTION_ORDER).ratio > db.threshold
export const requiredLevels = (db, docType, doc) => (docType === 'SUPPLEMENT' && suppOver(db, doc) ? 2 : 1)

export const logsOf = (db, docNo) => db.APPROVAL_LOG.filter((l) => l.DOC_NO === docNo).sort((a, b) => a.ACTION_DATE.localeCompare(b.ACTION_DATE))
export const approvedLevels = (db, docNo) => db.APPROVAL_LOG.filter((l) => l.DOC_NO === docNo && l.ACTION === 'APPROVE').length
export const issueApproved = (db, no) => db.APPROVAL_LOG.some((l) => l.DOC_NO === no && l.DOC_TYPE === 'ISSUE' && l.ACTION === 'APPROVE')

export const DOC_LABEL = { PICK: 'Lĩnh liệu nội bộ', ISSUE: 'Phiếu xuất', ADJUST: 'Điều chỉnh tồn', SUPPLEMENT: 'Bổ sung', LOGISTICS: 'VPP / hậu cần' }

/** Danh sách chờ duyệt gộp 5 loại chứng từ. */
export function getPending(db) {
  const out = []
  const submitDate = (no, fallback) => {
    const s = db.APPROVAL_LOG.filter((l) => l.DOC_NO === no && l.ACTION === 'SUBMIT').sort((a, b) => b.ACTION_DATE.localeCompare(a.ACTION_DATE))[0]
    return s ? s.ACTION_DATE : fallback
  }
  db.ISSUE_M.filter((m) => m.STATUS === '5' && !issueApproved(db, m.ISSUE_NO)).forEach((m) => out.push({ DOC_TYPE: 'ISSUE', DOC_NO: m.ISSUE_NO, date: submitDate(m.ISSUE_NO, m.INSERT_DATE), user: m.INSERT_USER, info: `Loại ${m.ISSUE_TYPE} · kho ${m.STOC_NO}`, levels: 1, done: 0 }))
  db.ADJUST_M.filter((m) => m.STATUS === '1').forEach((m) => out.push({ DOC_TYPE: 'ADJUST', DOC_NO: m.ADJUST_NO, date: submitDate(m.ADJUST_NO, m.INSERT_DATE), user: m.INSERT_USER, info: `TYPE ${m.TYPE} · kho ${m.STOC_NO}`, levels: 1, done: 0 }))
  db.SUPP_M.filter((m) => m.STATUS === '5').forEach((m) => {
    const lv = requiredLevels(db, 'SUPPLEMENT', m)
    out.push({ DOC_TYPE: 'SUPPLEMENT', DOC_NO: m.SUPPLEMENT_NO, date: submitDate(m.SUPPLEMENT_NO, m.INSERT_DATE), user: m.INSERT_USER, info: `Lệnh ${m.PRODUCTION_ORDER} · ${m.DEPT_NO}`, levels: lv, done: approvedLevels(db, m.SUPPLEMENT_NO), over: lv === 2 })
  })
  db.LOG_M.filter((m) => m.STATUS === '2' && !m.OA_DATE_FROM).forEach((m) => out.push({ DOC_TYPE: 'LOGISTICS', DOC_NO: m.PICK_NO, date: m.OA_DATE_TO, user: m.INSERT_USER_NAME, info: `${m.DEPT_NAME} · OA ${m.OA_NO}`, levels: 1, done: 0 }))
  return out.map((p) => ({ ...p, overdue: hoursSince(p.date) > OVERDUE_HOURS, waitH: hoursSince(p.date) })).sort((a, b) => a.date.localeCompare(b.date))
}

/** Còn lại của 1 dòng gom (PO 45 · SEQ · SO) = ORD_QTY (BDM_PURCHASE_ORDER_D) − Σ WMS_ISSUE_SALEORDER.OV_QTY của phiếu STATUS 7 (nối SOURCE_NO + SOURCE_SEQ + SALE_ORDER). */
export function poRemaining(db, po) {
  const okIssues = new Set(db.ISSUE_M.filter((m) => m.STATUS === '7' && m.SOURCE_NO === po.ORDER_NO).map((m) => m.ISSUE_NO))
  const issued = db.ISSUE_SALEORDER.filter((s) => okIssues.has(s.ISSUE_NO) && s.SOURCE_SEQ === po.ORDER_SEQ && s.SALE_ORDER === po.SALES_ORDER).reduce((a, s) => a + s.OV_QTY, 0)
  return { issued: round3(issued), remaining: round3(po.ORD_QTY - issued) }
}

/** BATCH_NO của dòng xuất: SO nếu IS_MTO = 'Y', ngược lại là số PO (theo code WMS). */
export const batchOfPo = (po) => (po.IS_MTO === 'Y' ? po.SALES_ORDER : po.ORDER_NO)

/** Tồn kệ ở xưởng phát cho dòng PO: dòng WMS_STOC_LOCATION đầu tiên khớp (xưởng phát, mã liệu, lô). Người dùng thật phải chọn lô/kệ; demo chỉ gợi ý. */
export function shelfStockOf(db, po) {
  const row = db.STOC_LOCATION.find((s) => s.ORG_ID === po.ORG_ID && s.ITEM_NO === po.ITEM_NO && s.BATCH_NO === batchOfPo(po)) || null
  return { row, qty: row ? row.STOC_QTY : 0 }
}

const ROLL_COUNTED = ['AVAILABLE', 'LOCKED', 'BLOCKED']
const sameRow = (x, r) => x.ORG_ID === r.ORG_ID && x.STOC_NO === r.STOC_NO && x.ITEM_NO === r.ITEM_NO && x.BATCH_NO === r.BATCH_NO && x.SHELF_NO === r.SHELF_NO
export const rollsOfRow = (db, r) => (r ? db.ROLLS.filter((x) => sameRow(x, r)) : [])
/** Thống kê cuộn của một dòng tồn lô + vị trí: số cuộn, Σ cuộn, phần nhãn cũ còn lại (âm = sổ lệch). */
export function rollStat(db, r) {
  const rs = rollsOfRow(db, r)
  const sum = round3(rs.filter((x) => ROLL_COUNTED.includes(x.STATUS)).reduce((a, x) => a + x.REMAIN_QTY, 0))
  return { n: rs.filter((x) => x.STATUS === 'AVAILABLE').length, sum, old: r ? round3(r.STOC_QTY - sum) : 0 }
}
export const ISSUE_MODES = { LOT: 'Theo lô (hiện tại)', ROLL: 'Theo cuộn (sau chuyển đổi)' }

/** Dữ liệu hao hụt chuẩn hóa: phiếu bổ sung đề xuất + dòng PICK_D có TRANS_REASON khác '0000'. */
export function wasteRecords(db) {
  const rec = []
  const mByNo = Object.fromEntries(db.PICK_M.map((m) => [m.PICK_NO, m]))
  db.PICK_D.filter((d) => d.IS_DELETE !== 'X' && d.TRANS_REASON !== '0000').forEach((d) => {
    const m = mByNo[d.PICK_NO]
    if (!m) return
    rec.push({ src: 'PICK_D', docNo: d.PICK_NO, dept: m.DEPT_NO, art: d.COL5, item: d.ITEM_NO, qty: d.REQ_QTY, reason: d.TRANS_REASON, date: d.INSERT_DATE })
  })
  const sm = Object.fromEntries(db.SUPP_M.map((m) => [m.SUPPLEMENT_NO, m]))
  db.SUPP_D.forEach((d) => {
    const m = sm[d.SUPPLEMENT_NO]
    if (!m || m.STATUS === '1') return
    rec.push({ src: 'SUPPLEMENT (đề xuất)', docNo: d.SUPPLEMENT_NO, dept: m.DEPT_NO, art: d.COL5, item: d.ITEM_NO, qty: d.QTY, reason: m.TRANS_REASON, date: m.INSERT_DATE })
  })
  return rec
}
