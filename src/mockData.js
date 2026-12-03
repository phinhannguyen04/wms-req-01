// =====================================================================================
// mockData.js — toàn bộ dữ liệu giả lập, bám tên cột Oracle MES00 (APH).
// Mọi bảng/cột KHÔNG có trong DB hiện tại được đánh dấu "ĐỀ XUẤT MỚI" (xem SOURCES trong src/sources.js).
// Dữ liệu sinh bằng RNG có seed => cùng một bộ số mỗi lần mở app; ngày tháng tính tương đối theo "bây giờ".
// =====================================================================================
import { fmtDate, round3 } from '@/lib/utils'

// ---------- RNG có seed ----------
function mulberry32(a) {
  return function () {
    a |= 0; a = (a + 0x6d2b79f5) | 0
    let t = Math.imul(a ^ (a >>> 15), 1 | a)
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296
  }
}
const rnd = mulberry32(20260211)
const ri = (a, b) => Math.floor(rnd() * (b - a + 1)) + a
const pickOf = (arr) => arr[Math.floor(rnd() * arr.length)]
const digits = (n) => Array.from({ length: n }, () => ri(0, 9)).join('')
const padN = (v, w) => String(v).padStart(w, '0')
const q3 = (min, max) => round3(min + rnd() * (max - min))

export const NOW = new Date(); NOW.setSeconds(0, 0)
const sinceMidnightH = Math.max(0.2, NOW.getHours() + NOW.getMinutes() / 60)
export const ago = (hours) => fmtDate(new Date(NOW.getTime() - hours * 3600e3))
const agoToday = (frac) => ago(Math.max(0.05, frac * sinceMidnightH)) // chắc chắn trong hôm nay
const addMin = (s, m) => fmtDate(new Date(new Date(s.replace(' ', 'T')).getTime() + m * 60e3))

// ---------- Danh mục THẬT (từ prompt) ----------
export const ORGS = { 4001: 'APH Footwear', 4002: 'APH Bottom', 4011: 'MEGA', 4021: 'TERA', 4003: 'APH R&D', 4004: 'APH2 Footwear' }
export const STOCS = {
  1000: 'Kho nguyên liệu', 1001: 'Kho VPP', 1002: '1002', 1007: '1007', 1010: 'Nguyên liệu đế 3', 1011: 'Kho đế1',
  2000: 'Kho thành phẩm 1', 2008: 'Kho dán đế 1', 2009: 'Kho mặt giày1', 3000: 'Kho đế', 3001: 'Kho mặt giày',
}
export const DEPTS = {
  '4001IP2FA': '4001IP2FA', '4001DPL10': '4001DPL10', '4001FPL17': '4001FPL17', '4001EPT06': '4001EPT06', '4002FI': '4002FI', LM: 'LM',
  '003392': 'R3.VĂN PHÒNG XƯỞNG', '003908': 'S2.VĂN PHÒNG XƯỞNG', '003756': 'P2.VĂN PHÒNG XƯỞNG', '003729': 'P1.VĂN PHÒNG XƯỞNG',
}
export const PROD_DEPTS = ['4001IP2FA', '4001DPL10', '4001FPL17', '4001EPT06', '4002FI', 'LM']
export const COST_CENTERS = {
  C400040023: 'Xưởng R lầu 3', C400040039: 'Xưởng S lầu 2', C400040035: 'P lầu 2', C400040034: 'P lầu 1', C400040012: 'C400040012',
}
const VPP_DEPT_CC = {
  '003392': 'C400040023', '003908': 'C400040039', '003756': 'C400040035', '003729': 'C400040034',
}
export const TRANS_TYPES = ['261', '201', '541', 'Z31', 'Z51', 'Z61', 'Z81', 'Z01']
// Nhãn TRANS_REASON do tôi đặt, CHƯA xác nhận nghĩa mã.
export const TRANS_REASONS = {
  '0000': 'Định mức thường (0000)',
  '0007': 'Mã 0007 — nhãn tạm: hao hụt/lỗi chuyền',
  '0033': 'Mã 0033 — nhãn tạm: sai quy cách',
  '1000': 'Mã 1000 — nhãn tạm: bổ sung ngoài định mức',
  '0015': 'Mã 0015 — nhãn tạm: hư hỏng khi vận chuyển',
}
export const ISSUE_TYPES = {
  A: 'Lĩnh liệu', B: 'Xuất khác', C: 'Xuất khác theo TTCP', D: 'Chuyển/dời kho', E: 'Trả hàng thu mua (trả NCC)',
  F: 'Trả Claim', G: 'Chuyển xuất', GS: 'Chuyển xuất theo SO', LO: 'Hậu cần/VPP',
  P: 'P (hệ thống — chưa rõ nghĩa)', XS: 'XS (chưa rõ nghĩa)', EP: 'EP (chưa rõ nghĩa)',
}
export const INTERFACES = ['MM036H1', 'MM036D', 'MM036G1', 'MM036H2', 'MM036E']
export const PICK_TYPES = { 1: 'Lĩnh', 2: 'Trả sản xuất', 3: 'Trả gia công thu mua', 4: 'Loại 4' }
export const USERS = ['APH_941', 'APH_8860', 'APH_0031102', 'TERA_000315']
export const APPROVERS = ['QL_NGUYEN.A', 'QL_TRAN.B', 'QL_LE.C']

// ---------- Vật liệu ----------
const ITEM_DEFS = [
  ['Da PU mặt giày 1.2mm đen', 'M2'], ['Vải lưới Mesh 3D trắng', 'M'], ['Keo PU dán đế WB-206', 'KG'], ['Chỉ may nylon 40/3 đen', 'CONE'],
  ['Lót giày EVA 3mm', 'PR'], ['Mút đệm gót 5mm', 'PR'], ['Dây giày dẹt 140cm', 'PR'], ['Khoen sắt 5mm mạ niken', 'PC'],
  ['Nhãn dệt size', 'PC'], ['Foam cổ giày 6mm', 'M2'], ['Đế EVA phylon 8.5', 'PR'], ['Đế cao su outsole RB-12', 'PR'],
  ['Da PU lót mũi', 'M2'], ['Băng gai dính 25mm', 'M'], ['Vải lót Tricot xám', 'M'], ['Mex định hình mũi 0.8', 'M2'],
  ['Keo xử lý Primer P-88', 'KG'], ['Chất đóng rắn CL-10', 'KG'], ['Tem hologram chống giả', 'PC'], ['Túi PE đóng gói', 'PC'],
  ['Vải dệt kim Flyknit xanh', 'M'], ['Gân TPU gia cố hông', 'PR'], ['Dây viền Binding 10mm', 'M'], ['Giấy độn mũi giày', 'KG'],
]
const usedItem = new Set()
export const ITEMS = ITEM_DEFS.map(([name, unit]) => {
  let no; do { no = '31' + padN(ri(0, 99999999), 8) } while (usedItem.has(no))
  usedItem.add(no)
  return { ITEM_NO: no, ITEM_NAME: name, PR_UNIT: unit, ITEM_TYPE: 'HMA02' }
})
export const ITEM_BY_NO = Object.fromEntries(ITEMS.map((i) => [i.ITEM_NO, i]))

// ---------- B9: MMS_MATERIAL_DEFAULT_STORAGE ----------
const MMS_MATERIAL_DEFAULT_STORAGE = ITEMS.map((it) => ({
  ORG_ID: '4001', WAREHOUSE_CODE: '1000', LOCATION_CODE: 'A-0' + ri(1, 9) + '-0' + ri(1, 5), ITEM_NO: it.ITEM_NO,
  UDF01: rnd() < 0.5 ? 'Y' : 'N', UDF02: ri(10, 50), OVER_RATE: round3(0.05 + rnd() * 0.25), ITEM_TYPE: it.ITEM_TYPE,
}))
export function overQtyOf(cfgList, itemNo) {
  const c = cfgList.find((x) => x.ITEM_NO === itemNo)
  if (!c) return 0
  return c.UDF01 === 'Y' ? round3(c.OVER_RATE * c.UDF02) : 0
}
/** Quy tắc B9 (copy từ code WMS). sumFinish/sumReq đã loại IS_DELETE='X'. Trả null nếu hợp lệ, hoặc chuỗi lỗi. */
export function checkB9({ itemNo, sumFinish, sumReq, itemQty, overQty }) {
  sumFinish = round3(sumFinish); sumReq = round3(sumReq); itemQty = round3(itemQty)
  if (sumFinish >= sumReq) return `Failed! material ${itemNo} The issued materials cannot be issued again`
  if (round3(sumFinish + itemQty) > round3(sumReq + overQty)) return `Failed! material ${itemNo} The issued quantity exceeds`
  return null
}

// ---------- Sales order / lệnh sản xuất / BOM ----------
const ART_POOL = ['DX4521', 'NM8830', 'FQ1207', 'KT5519', 'BL9042', 'ZR3316', 'HP7788', 'CV2204']
const SIZE_POOL = ['6', '6.5', '7', '7.5', '8', '8.5', '9', '9.5', '10']
export const SO_TEST = {} // SO -> mô tả ca kiểm thử
const SALES = []
const STOC_LOCATION = []
const itemsOfSO = []
for (let s = 0; s < 8; s++) {
  const so = s === 0 ? '1000131338' : '10' + padN(ri(0, 99999999), 8)
  const art = ART_POOL[s]
  const main = '0090' + digits(8)
  const itemSet = [...ITEMS].sort(() => rnd() - 0.5).slice(0, 9)
  const pos = []
  const nPo = ri(2, 3)
  for (let p = 0; p < nPo; p++) {
    const po = (s === 0 && p === 0) ? '1109439217' : '11' + padN(ri(0, 99999999), 8)
    const bomItems = [...itemSet].sort(() => rnd() - 0.5).slice(0, ri(4, 6))
    pos.push({
      PRODUCTION_ORDER: po, SIZE: SIZE_POOL[(s + p * 2) % SIZE_POOL.length],
      BOM: bomItems.map((it) => ({ ITEM_NO: it.ITEM_NO, REQ_QTY: q3(18, 60) })),
    })
  }
  SALES.push({ SALES_ORDER: so, UDF01: main, ART: art, ORG_ID: '4001', ORDERS: pos })
  itemsOfSO.push(itemSet)
  const stoc = pickOf(['1000', '1002', '1007', '1010'])
  itemSet.forEach((it, idx) => {
    const totReq = pos.reduce((a, p) => a + (p.BOM.find((b) => b.ITEM_NO === it.ITEM_NO)?.REQ_QTY || 0), 0)
    if (totReq === 0) return
    STOC_LOCATION.push({
      ORG_ID: '4001', STOC_NO: stoc, ITEM_NO: it.ITEM_NO, BATCH_NO: so, SHELF_NO: `A-0${ri(1, 9)}-0${ri(1, 6)}`,
      STOC_QTY: round3(totReq * (1.3 + rnd() * 0.8)), INSERT_DATE: ago(24 * ri(10, 40)), LAST_DATE: ago(ri(1, 200)),
      ITEM_LRPZ: 'N', STOC_QTY_L: null, STOC_QTY_R: null,
    })
  })
}
// Tồn rải thêm: batch thường (không MTO) cho ca xuất khác / trả NCC / điều chuyển (nhiều kho)
for (let i = 0; i < 40; i++) {
  const it = pickOf(ITEMS)
  const stoc = pickOf(['1000', '1002', '1007', '1010', '1011', '2008', '2009'])
  const batch = 'B25' + padN(ri(1, 12), 2) + digits(3)
  const lrpz = rnd() < 0.12
  const qty = q3(30, 400)
  STOC_LOCATION.push({
    ORG_ID: '4001', STOC_NO: stoc, ITEM_NO: it.ITEM_NO, BATCH_NO: batch, SHELF_NO: `B-0${ri(1, 9)}-0${ri(1, 6)}`,
    STOC_QTY: qty, INSERT_DATE: ago(24 * ri(20, 90)), LAST_DATE: ago(ri(1, 300)),
    ITEM_LRPZ: lrpz ? 'Y' : 'N', STOC_QTY_L: lrpz ? round3(qty / 2) : null, STOC_QTY_R: lrpz ? round3(qty / 2) : null,
  })
}

// ---- Ca kiểm thử B9 trên SO[0]: dòng 0 (đã lĩnh đủ), dòng 1-2 (vượt ngưỡng)
const T_SO = SALES[0]
const T_PO = T_SO.ORDERS[0]
const T_ITEMS = T_PO.BOM.slice(0, 3)
const cfgOf = (no) => MMS_MATERIAL_DEFAULT_STORAGE.find((c) => c.ITEM_NO === no)
Object.assign(cfgOf(T_ITEMS[0].ITEM_NO), { UDF01: 'N' })
Object.assign(cfgOf(T_ITEMS[1].ITEM_NO), { UDF01: 'Y', UDF02: 10, OVER_RATE: 0.1 }) // over_qty = 1
Object.assign(cfgOf(T_ITEMS[2].ITEM_NO), { UDF01: 'N' })
SO_TEST[T_SO.SALES_ORDER] = '3 dòng vượt ngưỡng B9 (1 dòng đã lĩnh đủ, 2 dòng vượt số lượng)'
// ---- Ca thiếu tồn trên SO[1]: 2 dòng
const L_SO = SALES[1]
const lowItems = L_SO.ORDERS[0].BOM.slice(0, 2)
lowItems.forEach((b) => {
  // dòng thiếu tồn chỉ xuất hiện ở 1 lệnh để đếm đúng 2 dòng
  L_SO.ORDERS.slice(1).forEach((o) => { o.BOM = o.BOM.filter((x) => x.ITEM_NO !== b.ITEM_NO) })
  const st = STOC_LOCATION.find((r) => r.BATCH_NO === L_SO.SALES_ORDER && r.ITEM_NO === b.ITEM_NO)
  if (st) st.STOC_QTY = round3(b.REQ_QTY * 0.4)
  const cf = MMS_MATERIAL_DEFAULT_STORAGE.find((c) => c.ITEM_NO === b.ITEM_NO); if (cf) cf.UDF01 = 'N'
})
SO_TEST[L_SO.SALES_ORDER] = '2 dòng thiếu tồn (cảnh báo vàng)'
export const SALES_ORDERS = SALES

// ---- Hỗ trợ truy xuất BOM từ lệnh
const PO_INDEX = {}
SALES.forEach((s) => s.ORDERS.forEach((o) => { PO_INDEX[o.PRODUCTION_ORDER] = { so: s, order: o } }))
export const poInfo = (po) => PO_INDEX[po]

// =====================================================================================
// B1/B2: WMS_PICK_M / WMS_PICK_D
// =====================================================================================
const PICK_M = []
const PICK_D = []
const ifacePlan = [...Array(38).fill('MM036H1'), ...Array(20).fill('MM036D'), ...Array(10).fill('MM036G1'), ...Array(3).fill('MM036H2'), 'MM036E']
  .sort(() => rnd() - 0.5) // 72 phiếu SAP + 8 phiếu nội bộ = 80
let ifaceCursor = 0
const usedPick = new Set()
function newPickNo(type) {
  let n; do { n = type === '2' ? 'R1' + padN(ri(0, 99999999), 8) : type === '3' ? '2025' + padN(ri(0, 999999), 6) : 'C1' + padN(ri(0, 99999999), 8) } while (usedPick.has(n))
  usedPick.add(n); return n
}
let resSeq = 0
function addPickLine(pickNo, seqIdx, po, bom, o = {}) {
  const info = PO_INDEX[po]
  const req = o.REQ_QTY ?? round3(bom.REQ_QTY * (0.05 + rnd() * 0.1))
  const fr = rnd()
  const fin = o.FINISH_QTY ?? (fr < 0.6 ? req : fr < 0.85 ? round3(req * (0.3 + rnd() * 0.5)) : 0)
  PICK_D.push({
    PICK_NO: pickNo, PICK_SEQ: 100001 + seqIdx, RESERVED_NO: '2025' + padN(ri(0, 999999), 6), RESERVED_SEQ: ++resSeq % 9 + 1,
    ITEM_NO: bom.ITEM_NO, REQ_QTY: req, ALLOW_QTY: o.ALLOW_QTY ?? req, FINISH_QTY: o.status === 'draft' ? 0 : fin,
    NOTE: '', INSERT_USER: o.INSERT_USER, INSERT_DATE: o.INSERT_DATE, LAST_DATE: o.LAST_DATE,
    COL3: info.so.SALES_ORDER, COL4: info.order.SIZE, COL5: info.so.ART,
    TRANS_REASON: o.TRANS_REASON ?? (rnd() < 0.78 ? '0000' : pickOf(['0033', '0007', '1000', '0015'])),
    PRODUCTION_ORDER: po, IS_DELETE: o.IS_DELETE ?? (rnd() < 0.07 ? 'X' : ''), SAP_SYNC_DATE: o.SAP_SYNC_DATE ?? '', FALLBACK_QTY: 0,
  })
}
const INTERNAL_IDX = new Set([2, 5, 9, 14, 21, 27, 33, 40]) // 8 phiếu nội bộ (ĐỀ XUẤT MỚI)
const INTERNAL_STATUS = { 2: '5', 5: '5', 9: '5', 14: '1', 21: '7', 27: '7', 33: '7', 40: '7' }
for (let i = 0; i < 80; i++) {
  const internal = INTERNAL_IDX.has(i)
  const iface = internal ? '' : ifacePlan[ifaceCursor++]
  const ptype = internal ? '1' : iface === 'MM036H2' ? '2' : iface === 'MM036E' ? '3' : '1'
  const no = newPickNo(ptype)
  const so = SALES[i % SALES.length]
  const st = internal ? INTERNAL_STATUS[i] : '7'
  const hAgo = i < 6 ? 0 : i * 9 + ri(0, 8)
  const ins = i < 6 ? agoToday((i + 1) / 8) : (INTERNAL_STATUS[i] === '5' ? ago(18) : ago(hAgo))
  const ttype = ptype === '3' ? '541' : ptype === '2' ? pickOf(['Z61', 'Z81']) : pickOf(['261', '261', '261', '201', 'Z31', 'Z51', 'Z01'])
  const user = pickOf(USERS)
  const dept = pickOf(PROD_DEPTS)
  PICK_M.push({
    PICK_NO: no, ORG_ID: '4001', STOC_NO: pickOf(['1000', '1002', '1007', '1010', '1011']), PICK_TYPE: ptype, DEPT_NO: dept,
    COST_CENTER: pickOf(Object.keys(COST_CENTERS)), TRANS_TYPE: ttype, REQ_DATE: ins.slice(0, 10) + ' 00:00',
    REMARK: internal ? 'Yêu cầu lĩnh nội bộ xưởng (số hóa, thay giấy)' : '', STATUS: st, VEND_NO: ptype === '3' ? '00001' + digits(5) : '',
    INSERT_USER: user, INSERT_DATE: ins, LAST_DATE: addMin(ins, ri(1, 90)), COL1: '', COL2: '', COL3: '', INTERFACE_NO: iface,
    ORDER_NO: '', INNER_ORDER: '', _SO: so.SALES_ORDER, _INTERNAL: internal,
  })
  const m = PICK_M[PICK_M.length - 1]
  const nLines = ri(1, 5)
  let order = so.ORDERS[i % so.ORDERS.length]
  if (so === T_SO && order === T_PO) order = so.ORDERS[1] // PO[0] của SO[0] chỉ dành cho ca kiểm thử B9
  m.ORDER_NO = order.PRODUCTION_ORDER
  let boms = [...order.BOM].sort(() => rnd() - 0.5).slice(0, nLines)
  // 3 phiếu đầu giữ lại để nhúng ca B9 (SO[0], PO[0]) — dùng lại ở dưới
  if (i === 0 || i === 1) { m._SO = T_SO.SALES_ORDER; m.ORDER_NO = T_PO.PRODUCTION_ORDER }
  const base = { INSERT_USER: user, INSERT_DATE: ins, LAST_DATE: m.LAST_DATE, SAP_SYNC_DATE: internal ? '' : addMin(ins, 5) }
  if (i === 0) {
    m.STATUS = '7'; m._INTERNAL = false; m.INTERFACE_NO = 'MM036H1'; m.PICK_TYPE = '1'
    // ca "đã lĩnh đủ": FINISH = tổng định mức
    addPickLine(m.PICK_NO, 0, T_PO.PRODUCTION_ORDER, T_ITEMS[0], { ...base, REQ_QTY: T_ITEMS[0].REQ_QTY, FINISH_QTY: T_ITEMS[0].REQ_QTY, IS_DELETE: '', TRANS_REASON: '0000' })
  } else if (i === 1) {
    m.STATUS = '7'; m._INTERNAL = false; m.INTERFACE_NO = 'MM036H1'; m.PICK_TYPE = '1'
    addPickLine(m.PICK_NO, 0, T_PO.PRODUCTION_ORDER, T_ITEMS[1], { ...base, REQ_QTY: round3(T_ITEMS[1].REQ_QTY * 0.3), FINISH_QTY: round3(T_ITEMS[1].REQ_QTY * 0.3), IS_DELETE: '', TRANS_REASON: '0000' })
    addPickLine(m.PICK_NO, 1, T_PO.PRODUCTION_ORDER, T_ITEMS[2], { ...base, REQ_QTY: round3(T_ITEMS[2].REQ_QTY * 0.5), FINISH_QTY: round3(T_ITEMS[2].REQ_QTY * 0.5), IS_DELETE: '', TRANS_REASON: '0000' })
  } else {
    boms.forEach((b, k) => addPickLine(m.PICK_NO, k, order.PRODUCTION_ORDER, b, { ...base, status: st === '7' ? '' : 'draft' }))
  }
  // dòng ALLOW_QTY = 0 (vẫn phát được nếu over_qty đủ)
  if (i === 3) {
    const L = PICK_D.filter((d) => d.PICK_NO === m.PICK_NO)
    L[0].ALLOW_QTY = 0; L[0].IS_DELETE = ''; L[0].FINISH_QTY = 0; L[0].NOTE = 'ALLOW_QTY=0 — vẫn phát được theo B9 nếu over_qty đủ'
    m._ALLOW0 = true
  }
}
// Phiếu nội bộ: chặn IS_DELETE ở dòng đầu để luôn có ít nhất 1 dòng hiệu lực
PICK_M.filter((m) => m._INTERNAL).forEach((m) => {
  const L = PICK_D.filter((d) => d.PICK_NO === m.PICK_NO)
  if (L.every((d) => d.IS_DELETE === 'X')) L[0].IS_DELETE = ''
})
// đảm bảo mọi phiếu có ≥1 dòng hiệu lực
PICK_M.forEach((m) => {
  const L = PICK_D.filter((d) => d.PICK_NO === m.PICK_NO)
  if (L.length && L.every((d) => d.IS_DELETE === 'X')) L[0].IS_DELETE = ''
})
PICK_M.sort((a, b) => b.INSERT_DATE.localeCompare(a.INSERT_DATE))

// =====================================================================================
// B3/B4: WMS_ISSUE_M / WMS_ISSUE_D  (+ PO 45, ISSUE_SALEORDER, TO_SAP_LIST)
// =====================================================================================
const ISSUE_M = []
const ISSUE_D = []
const ISSUE_SALEORDER = []
const WMS_TO_SAP_LIST = []
const usedIssue = new Set()
export function nextNo(prefix, existing, width = 8) {
  const nums = existing.map((x) => parseInt(String(x).slice(prefix.length), 10)).filter((n) => !isNaN(n))
  return prefix + padN((nums.length ? Math.max(...nums) : 10000000) + 1, width)
}
const newIssueNo = () => { let n; do { n = 'OUTH' + padN(ri(24000000, 24300000), 8) } while (usedIssue.has(n)); usedIssue.add(n); return n }
const vno = () => 'OV' + padN(ri(0, 99999999), 8)

// PO 45 — chuyển giao liên xưởng, mô phỏng 3 bảng SAP đồng bộ về:
//   BDM_PURCHASE_ORDER_M    : ORG_ID = xưởng GIAO, INTERFACE_NO = 'STO'
//   BDM_PURCHASE_ORDER_ITEM : ORG_ID = xưởng NHẬN, STOC_NO = kho nhận, ITEM_NO, PR_UNIT, PLAN_DATE (kế hoạch giao), IS_MTO, SALES_ORDER
//   BDM_PURCHASE_ORDER_D    : dòng kế hoạch theo SO (PLAN_SEQ, SALES_ORDER, ORD_QTY)
// Mỗi phần tử PO45 = 1 dòng _D (đơn vị của bảng gom nhu cầu), kèm các cột lấy từ _M/_ITEM.
const PO45 = []
{
  const srcOrgs = ['4011', '4021', '4002']
  const used = new Set()
  for (let p = 0; p < 12; p++) {
    let no; do { no = '45' + padN(ri(0, 99999999), 8) } while (used.has(no)); used.add(no)
    const org = srcOrgs[p % 3] // PO_M.ORG_ID (xưởng giao)
    const planDate = ago(24 * (p % 4 === 0 ? 0 : p % 4 === 1 ? -3 : p % 4 === 2 ? 1 : -10)).slice(0, 10) // PO_ITEM.PLAN_DATE
    const nSeq = ri(2, 3)
    for (let k = 0; k < nSeq; k++) {
      const so1 = SALES[(p + k) % SALES.length]
      const it = pickOf(itemsOfSO[(p + k) % SALES.length])
      const isMto = p === 4 ? 'N' : 'Y' // PO số 5: không MTO → BATCH_NO = số PO (ca kiểm thử)
      const sos = (p + k) % 3 === 0 ? [so1] : [so1, SALES[(p + k + 1) % SALES.length]] // 1–2 dòng kế hoạch theo SO
      sos.forEach((so, pl) => {
        const ord = q3(40, 220)
        const row = {
          ORDER_NO: no, ORDER_SEQ: (k + 1) * 10, PLAN_SEQ: pl + 1,
          ORG_ID: org, IN_ORG_ID: '4001', STOC_IN: '1000',
          ITEM_NO: it.ITEM_NO, PR_UNIT: ITEM_BY_NO[it.ITEM_NO].PR_UNIT, IS_MTO: isMto,
          SALES_ORDER: so.SALES_ORDER, ORD_QTY: ord, PLAN_DATE: planDate,
        }
        PO45.push(row)
        const batch = isMto === 'Y' ? so.SALES_ORDER : no
        const stocN = org === '4002' ? '3000' : '3001'
        let st = STOC_LOCATION.find((r) => r.ORG_ID === org && r.ITEM_NO === it.ITEM_NO && r.BATCH_NO === batch)
        if (!st) {
          st = {
            ORG_ID: org, STOC_NO: stocN, ITEM_NO: it.ITEM_NO, BATCH_NO: batch, SHELF_NO: `C-0${ri(1, 9)}-0${ri(1, 6)}`,
            STOC_QTY: round3(ord * 1.4), INSERT_DATE: ago(24 * 30), LAST_DATE: ago(5), ITEM_LRPZ: 'N', STOC_QTY_L: null, STOC_QTY_R: null,
          }
          STOC_LOCATION.push(st)
        }
        if (p === 2 && k === 0 && pl === 0) { st.STOC_QTY = round3(ord * 0.25); row._LOW_STOCK = true } // ca kiểm thử: tồn kệ < còn lại
      })
    }
  }
}

function pushIssue(h, lines) {
  ISSUE_M.push({
    ISSUE_NO: h.ISSUE_NO, ORG_ID: h.ORG_ID || '4001', STOC_NO: h.STOC_NO, ISSUE_TYPE: h.ISSUE_TYPE, ISSUE_DATE: h.INSERT_DATE.slice(0, 10) + ' 00:00',
    SOURCE_NO: h.SOURCE_NO || '', DEPT_NO: h.DEPT_NO || '', COST_CENTER: h.COST_CENTER || '', TRANS_TYPE: h.TRANS_TYPE || '', REMARK: h.REMARK || '',
    STATUS: h.STATUS, INSERT_USER: h.INSERT_USER, INSERT_DATE: h.INSERT_DATE, REVIEW_USER: h.REVIEW_USER || '', REVIEW_DATE: h.REVIEW_DATE || '',
    LAST_USER: h.LAST_USER || h.INSERT_USER, LAST_DATE: h.LAST_DATE || h.INSERT_DATE, CREATE_TYPE: h.CREATE_TYPE, TRANS_REASON: h.TRANS_REASON || '0000',
    IN_ORG_ID: h.IN_ORG_ID || '', COL3: h.COL3 || '', COL4: h.COL4 || '', COL5: h.COL5 || '', VOUCHER_NO: h.VOUCHER_NO || '',
    RECV_USER: h.RECV_USER || '', RECV_DATE: h.RECV_DATE || '', // ĐỀ XUẤT MỚI (chữ ký xưởng nhận)
  })
  lines.forEach((l, k) => ISSUE_D.push({
    ISSUE_NO: h.ISSUE_NO, ISSUE_SEQ: k + 1, ORG_ID: h.ORG_ID || '4001', STOC_NO: h.STOC_NO, SOURCE_NO: h.SOURCE_NO || '', SOURCE_SEQ: l.SOURCE_SEQ ?? '',
    ITEM_NO: l.ITEM_NO, PR_UNIT: ITEM_BY_NO[l.ITEM_NO]?.PR_UNIT || l.PR_UNIT || 'PC', BATCH_NO: l.BATCH_NO || '', LOCATION_CODE: l.LOCATION_CODE || '',
    OV_QTY: l.OV_QTY, NOTE: l.NOTE || '', INSERT_DATE: h.INSERT_DATE, LAST_DATE: h.LAST_DATE || h.INSERT_DATE, P_SRC_NO: l.P_SRC_NO || '', P_ITEM_NO: l.P_ITEM_NO || '',
  }))
  if (h.STATUS === '7' && h.CREATE_TYPE !== 'C') {
    WMS_TO_SAP_LIST.push({ VOUCHER_NO: h.VOUCHER_NO || '', ISSUE_NO: h.ISSUE_NO, IS_SYNC: h.VOUCHER_NO ? 'S' : 'N', SAP_MESSAGE: h.VOUCHER_NO ? 'OK' : '' })
  }
}

const typePlan = [
  ...Array(25).fill('A'), ...Array(8).fill('B'), ...Array(6).fill('C'), ...Array(8).fill('D'), ...Array(8).fill('E'),
  ...Array(3).fill('F'), ...Array(3).fill('G'), ...Array(12).fill('GS'), ...Array(4).fill('P'), ...Array(2).fill('XS'), 'EP',
]
// A: từ phiếu lĩnh có FINISH>0
const aPicks = PICK_M.filter((m) => m.STATUS === '7' && PICK_D.some((d) => d.PICK_NO === m.PICK_NO && d.IS_DELETE !== 'X' && d.FINISH_QTY > 0)).slice(0, 25)
let aIdx = 0, gsIdx = 0
const others = typePlan.filter((t) => t !== 'A' && t !== 'GS').sort(() => rnd() - 0.5)
const seqPlan = []
for (let i = 0; i < 80; i++) seqPlan.push(i)
const orderedTypes = []
{
  const a = Array(25).fill('A'), g = Array(12).fill('GS'); let oi = 0
  for (let i = 0; i < 80; i++) {
    const r = i % 80
    if (a.length && (r % 3 === 0 || oi >= others.length)) orderedTypes.push(a.pop())
    else if (g.length && r % 7 === 1) orderedTypes.push(g.pop())
    else if (oi < others.length) orderedTypes.push(others[oi++])
    else orderedTypes.push(a.length ? a.pop() : g.pop())
  }
}
const stockPool = STOC_LOCATION.filter((r) => r.ORG_ID === '4001')
for (let i = 0; i < 80; i++) {
  let t = orderedTypes[i]
  if (t === 'A' && aIdx >= aPicks.length) t = 'B'
  if (t === 'GS' && gsIdx >= PO45.length) t = 'G'
  const no = newIssueNo()
  const hAgo = i < 5 ? 0 : i * 8 + ri(0, 7)
  const ins = i < 5 ? agoToday((i + 1) / 7) : ago(hAgo)
  const user = pickOf(USERS)
  let status = '7'
  if (i < 3) status = '7' // 3 phiếu mới nhất: STATUS 7 nhưng thiếu VOUCHER_NO (ca kiểm thử)
  else if (i === 3 || i === 4) status = '5'
  else if (i >= 5 && i < 17) status = '1'
  else if (i === 17) status = '2'
  else if (i === 18) status = '9'
  const base = { ISSUE_NO: no, ISSUE_TYPE: t, INSERT_USER: user, INSERT_DATE: ins, STATUS: status, LAST_DATE: addMin(ins, ri(2, 60)) }
  const finalize = (h, lines) => {
    if (h.STATUS === '7') {
      h.REVIEW_USER = pickOf(APPROVERS); h.REVIEW_DATE = addMin(h.INSERT_DATE, ri(5, 90))
      h.VOUCHER_NO = i < 3 ? '' : vno()
    }
    pushIssue(h, lines)
  }
  if (t === 'A') {
    const pk = aPicks[aIdx++]
    const lines = PICK_D.filter((d) => d.PICK_NO === pk.PICK_NO && d.IS_DELETE !== 'X' && d.FINISH_QTY > 0).map((d) => {
      const st = STOC_LOCATION.find((r) => r.ITEM_NO === d.ITEM_NO && r.BATCH_NO === d.COL3) || pickOf(stockPool)
      return { SOURCE_SEQ: d.PICK_SEQ, ITEM_NO: d.ITEM_NO, BATCH_NO: st.BATCH_NO, LOCATION_CODE: st.SHELF_NO, OV_QTY: d.FINISH_QTY, P_SRC_NO: d.PRODUCTION_ORDER, P_ITEM_NO: d.ITEM_NO }
    })
    finalize({ ...base, STOC_NO: pk.STOC_NO, SOURCE_NO: pk.PICK_NO, DEPT_NO: pk.DEPT_NO, COST_CENTER: pk.COST_CENTER, TRANS_TYPE: pk.TRANS_TYPE, CREATE_TYPE: 'A', COL3: pickOf(['Y', 'N']) }, lines)
  } else if (t === 'GS') {
    const po = PO45[gsIdx++]
    const batch = po.IS_MTO === 'Y' ? po.SALES_ORDER : po.ORDER_NO // theo code WMS: SO nếu MTO, ngược lại số PO
    const lines = [{ SOURCE_SEQ: po.ORDER_SEQ, ITEM_NO: po.ITEM_NO, BATCH_NO: batch, LOCATION_CODE: '', OV_QTY: round3(po.ORD_QTY * (0.25 + rnd() * 0.35)), P_SRC_NO: po.SALES_ORDER }]
    const st = STOC_LOCATION.find((r) => r.ORG_ID === po.ORG_ID && r.ITEM_NO === po.ITEM_NO && r.BATCH_NO === batch)
    lines[0].LOCATION_CODE = st?.SHELF_NO || ''
    // TRANS_TYPE của phiếu GS: CHƯA xác nhận (tài liệu nói 311 hoặc 641/541) → để trống như dữ liệu mock Oracle
    const h = { ...base, ORG_ID: po.ORG_ID, STOC_NO: st?.STOC_NO || '3001', SOURCE_NO: po.ORDER_NO, IN_ORG_ID: po.IN_ORG_ID, CREATE_TYPE: 'A', TRANS_TYPE: '', COL3: 'Y', COL4: digits(8), COL5: '' }
    finalize(h, lines)
    if (status === '7' || status === '1') ISSUE_SALEORDER.push({ ISSUE_NO: no, ISSUE_SEQ: 1, PLAN_SEQ: po.PLAN_SEQ, SOURCE_NO: po.ORDER_NO, SOURCE_SEQ: po.ORDER_SEQ, SALE_ORDER: po.SALES_ORDER, LOCATION_CODE: st?.SHELF_NO || '', OV_QTY: lines[0].OV_QTY })
  } else {
    const nL = ri(1, 3)
    const rows = Array.from({ length: nL }, () => pickOf(stockPool))
    const lines = rows.map((r) => ({ ITEM_NO: r.ITEM_NO, BATCH_NO: r.BATCH_NO, LOCATION_CODE: r.SHELF_NO, OV_QTY: round3(Math.min(r.STOC_QTY * 0.2, q3(2, 30))) }))
    const h = { ...base, STOC_NO: rows[0].STOC_NO, CREATE_TYPE: t === 'P' ? 'C' : 'B', DEPT_NO: pickOf(PROD_DEPTS), COST_CENTER: t === 'C' ? pickOf(Object.keys(COST_CENTERS)) : '', TRANS_TYPE: t === 'E' || t === 'F' ? 'Z61' : pickOf(['201', '541', 'Z01']), COL5: t === 'F' || t === 'E' ? '' : '', REMARK: t === 'E' ? 'Trả NCC hàng lỗi' : t === 'F' ? 'Trả hàng Claim' : t === 'D' ? 'Dời kho nội bộ' : '' }
    if (t === 'D') h.IN_ORG_ID = ''
    finalize(h, lines)
  }
}
// Hậu cần/VPP (LO) sinh kèm từ phiếu LG — ở dưới

// =====================================================================================
// B5: ADJUST_STOC
// =====================================================================================
const ADJUST_M = []
const ADJUST_D = []
{
  const types = [...Array(55).fill('I'), ...Array(3).fill('B'), ...Array(2).fill('S')].sort(() => rnd() - 0.5)
  const used = new Set()
  for (let i = 0; i < 60; i++) {
    let no; do { no = 'ADBH' + padN(ri(10400000, 10509999), 8) } while (used.has(no)); used.add(no)
    const ins = i === 0 ? agoToday(0.3) : ago(i * 24 + ri(0, 20))
    const type = types[i]; const stoc = pickOf(['1000', '1002', '1007'])
    const status = i === 0 ? '1' : '7'
    ADJUST_M.push({
      ADJUST_NO: no, ORG_ID: '4001', STOC_NO: stoc, TYPE: type, ADJUST_DATE: ins.slice(0, 10) + ' 00:00', TRANS_TYPE: '309', NOTE: type === 'I' ? 'Thay thế vật liệu theo BOM' : type === 'B' ? 'Chuyển batch' : 'Đổi vị trí',
      STATUS: status, INSERT_USER: pickOf(USERS), INSERT_DATE: ins, LAST_USER: pickOf(USERS), LAST_DATE: addMin(ins, ri(1, 30)), MARK: '', VOUCHER_NO: status === '7' ? vno() : '',
    })
    for (let k = 0; k < ri(1, 3); k++) {
      const a = pickOf(ITEMS); const b = type === 'I' ? pickOf(ITEMS.filter((x) => x !== a)) : a
      ADJUST_D.push({
        ADJUST_NO: no, ADJUST_SEQ: k + 1, ORG_ID: '4001', STOC_NO: stoc, ITEM_NO1: a.ITEM_NO, ITEM_NO2: b.ITEM_NO,
        BATCH_NO1: pickOf(SALES).SALES_ORDER, BATCH_NO2: type === 'B' ? pickOf(SALES).SALES_ORDER : pickOf(SALES).SALES_ORDER,
        SHELF_NO1: `A-0${ri(1, 9)}-0${ri(1, 6)}`, SHELF_NO2: `A-0${ri(1, 9)}-0${ri(1, 6)}`, ADJUST_QTY: q3(1, 40),
      })
    }
  }
  ADJUST_M.sort((a, b) => b.INSERT_DATE.localeCompare(a.INSERT_DATE))
}

// =====================================================================================
// B6/B7: T_WMS_LOGISTICS_PICK_M / _D
// =====================================================================================
export const VPP_ITEM_TYPES = { HFA01: '文具用品类Văn phòng phẩm', HFA02: '消耗品类Hàng tiêu hao' }
const VPP_ITEMS = [
  ['HFA01', 'Bút bi Thiên Long TL-027 xanh', 'PC'], ['HFA01', 'Giấy A4 Double A 70gsm', 'REAM'], ['HFA01', 'Kẹp giấy 32mm', 'BOX'], ['HFA01', 'Băng keo trong 48mm', 'ROLL'],
  ['HFA01', 'Bút lông bảng đen', 'PC'], ['HFA01', 'Sổ tay A5 bìa cứng', 'PC'], ['HFA02', 'Găng tay vải bảo hộ', 'PR'], ['HFA02', 'Khẩu trang y tế 4 lớp', 'BOX'],
  ['HFA02', 'Dầu máy khâu 1L', 'L'], ['HFA02', 'Kim may DBx1 #14', 'BOX'], ['HFA02', 'Giẻ lau công nghiệp', 'KG'], ['HFA02', 'Túi rác 60L', 'KG'],
].map((v, i) => ({ ITEM_TYPE_NO: v[0], ITEM_NAME: v[1], PR_UNIT: v[2], ITEM_NO: 'V' + padN(100200 + i * 7, 6) }))
const VPP_NAMES = ['Nguyễn Thị Hoa', 'Trần Văn Minh', 'Lê Thị Lan', 'Phạm Quốc Bảo', 'Hoàng Thị Mai']
const LOG_M = []
const LOG_D = []
{
  const plan = [
    ...Array(33).fill({ s: '99', oa: '3' }), ...Array(17).fill({ s: '7', oa: '3' }),
    { s: '99', oa: '4' }, { s: '99', oa: '5' }, { s: '1', oa: '' }, { s: '1', oa: '' },
    ...Array(6).fill({ s: '2', oa: '', overdue: false }),
  ]
  // 5 phiếu STATUS 2 quá 24h, 1 phiếu gần đây
  let od = 0
  const planM = plan.map((p) => (p.s === '2' ? { ...p, overdue: od++ < 5 } : p)).sort(() => rnd() - 0.5)
  planM.forEach((p, i) => {
    const no = 'LG' + padN(10012380 + i, 8)
    const dept = pickOf(['003392', '003908', '003756', '003729'])
    let hAgo = p.s === '99' ? 24 * (4 + i) + ri(0, 10) : p.s === '7' ? ri(3, 70) : p.s === '1' ? ri(1, 20) : p.overdue ? 26 + ri(0, 44) : ri(2, 18)
    const ins = ago(hAgo + (p.s === '2' ? 0.3 : 0.2))
    const sent = p.s === '1' ? '' : addMin(ins, ri(1, 20))
    const done = p.oa ? addMin(sent, ri(1, 15)) : ''
    const ptype = pickOf(['1', '2'])
    const itype = pickOf(['HFA01', 'HFA02'])
    LOG_M.push({
      PICK_NO: no, REQ_DATE: ins.slice(0, 10) + ' 00:00', ORG_ID: '4001', ORG_NAME: ORGS[4001], STOC_NO: '1001', STOC_NAME: 'Kho VPP', DEPT_NO: dept, DEPT_NAME: DEPTS[dept],
      COSTCENTER_NO: VPP_DEPT_CC[dept], COSTCENTER_NAME: COST_CENTERS[VPP_DEPT_CC[dept]], ITEM_TYPE_NO: itype, ITEM_TYPE_NAME: VPP_ITEM_TYPES[itype],
      INSERT_USER_ID: String(28000 + ri(100, 900)), INSERT_USER_NAME: pickOf(VPP_NAMES), INSERT_DATE: ins, STATUS: p.s, REMARK: '',
      VIA_OA: p.s === '1' ? 'N' : 'Y', OA_NO: p.s === '1' ? '' : 'PKGWH002' + padN(ri(0, 99999999), 8), LAST_USER: '', LAST_DATE: done || sent || ins,
      PRINT_STATUS: p.s === '99' && (p.oa === '4' || p.oa === '5') ? 'N' : p.s === '99' ? 'Y' : 'N', OA_DATE_TO: sent, OA_DATE_FROM: done,
      PICK_TYPE: ptype, PICK_TYPE_NAME: ptype === '1' ? 'Thay thế' : 'Cài đặt mới', OA_STATUS: p.oa, OA_NOTE: '',
      APPROVER_NAME: '', CONTROLLER_NAME: '', MANAGER_NAME: '', CLOSE_USER: '', CLOSE_DATE: '', CLOSE_NOTE: '', _OVERDUE: !!p.overdue,
    })
    const items = VPP_ITEMS.filter((v) => v.ITEM_TYPE_NO === itype).sort(() => rnd() - 0.5).slice(0, ri(1, 4))
    items.forEach((v, k) => {
      const req = ri(1, 20)
      LOG_D.push({
        PICK_NO: no, PICK_SEQ: k + 1, ITEM_NO: v.ITEM_NO, ITEM_NAME: v.ITEM_NAME, PR_UNIT: v.PR_UNIT, REQ_QTY: req,
        FINISH_QTY: p.s === '99' ? req : p.s === '7' ? (rnd() < 0.5 ? req : 0) : 0, NOTE: '',
      })
    })
  })
  // 3 phiếu 99 có CLOSE_DATE (thực tế chỉ 8/1400) — bỏ trống CLOSE_USER/CLOSE_NOTE
  LOG_M.filter((m) => m.STATUS === '99' && m.OA_STATUS === '3').slice(0, 3).forEach((m) => { m.CLOSE_DATE = addMin(m.OA_DATE_FROM, 60 * ri(3, 30)) })
  LOG_M.sort((a, b) => b.INSERT_DATE.localeCompare(a.INSERT_DATE))
  // Phiếu LO (kho phát VPP): phiếu 99 → đã phát; phiếu 7 → một nửa đã phát
  LOG_M.forEach((m, i) => {
    const issued = m.STATUS === '99' || (m.STATUS === '7' && LOG_D.filter((d) => d.PICK_NO === m.PICK_NO).every((d) => d.FINISH_QTY > 0))
    if (!issued) return
    const base = addMin(m.OA_DATE_FROM, ri(10, 600))
    const lines = LOG_D.filter((d) => d.PICK_NO === m.PICK_NO).map((d) => ({ SOURCE_SEQ: d.PICK_SEQ, ITEM_NO: d.ITEM_NO, PR_UNIT: d.PR_UNIT, LOCATION_CODE: 'V-01', OV_QTY: d.REQ_QTY }))
    pushIssue({
      ISSUE_NO: newIssueNo(), ISSUE_TYPE: 'LO', STOC_NO: '1001', SOURCE_NO: m.PICK_NO, DEPT_NO: m.DEPT_NO, COST_CENTER: m.COSTCENTER_NO, TRANS_TYPE: '201',
      INSERT_USER: 'APH_941', INSERT_DATE: base, STATUS: '7', CREATE_TYPE: 'A', REVIEW_USER: 'APH_941', REVIEW_DATE: base, VOUCHER_NO: vno(),
    }, lines)
  })
}

// =====================================================================================
// ĐỀ XUẤT MỚI: WMS_SUPPLEMENT_M/D, WMS_APPROVAL_LOG
// =====================================================================================
const SUPP_M = []
const SUPP_D = []
const APPROVAL_LOG = []
{
  const allPO = SALES.flatMap((s) => s.ORDERS.map((o) => ({ s, o })))
  const stPlan = [...Array(14).fill('7'), ...Array(6).fill('5'), '1', '1', '5', '7', '7', '5'].slice(0, 26)
  stPlan.forEach((st, i) => {
    const { s, o } = allPO[i % allPO.length]
    const no = 'BS' + padN(10001000 + i, 8)
    const ins = i < 3 ? agoToday((i + 1) / 5) : st === '5' ? ago(2 + (i % 5) * 3) : ago(i * 15 + ri(0, 10))
    const user = pickOf(USERS)
    SUPP_M.push({
      SUPPLEMENT_NO: no, ORG_ID: '4001', STOC_NO: pickOf(['1000', '1002']), PRODUCTION_ORDER: o.PRODUCTION_ORDER, DEPT_NO: pickOf(PROD_DEPTS),
      TRANS_REASON: pickOf(['0007', '0033', '1000', '0015', '0007']), STATUS: st, INSERT_USER: user, INSERT_DATE: ins, REMARK: '',
    })
    const b = pickOf(o.BOM)
    SUPP_D.push({ SUPPLEMENT_NO: no, SUPPLEMENT_SEQ: 1, ITEM_NO: b.ITEM_NO, QTY: q3(0.5, i % 5 === 0 ? 7 : 3), COL3: s.SALES_ORDER, COL4: o.SIZE, COL5: s.ART })
    APPROVAL_LOG.push({ DOC_NO: no, DOC_TYPE: 'SUPPLEMENT', LEVEL: 1, ACTION: 'SUBMIT', ACTION_USER: user, ACTION_DATE: addMin(ins, 3), NOTE: '' })
  })
  SUPP_M.sort((a, b) => b.INSERT_DATE.localeCompare(a.INSERT_DATE))
}
// Log duyệt cho phiếu lĩnh nội bộ (SUBMIT từ 20 giờ trước để có ca quá hạn)
PICK_M.filter((m) => m._INTERNAL && m.STATUS !== '1').forEach((m, i) => {
  const subAt = m.STATUS === '5' && i === 0 ? ago(30) : addMin(m.INSERT_DATE, 4)
  if (m.STATUS === '5' && i === 0) m.INSERT_DATE = ago(30.5)
  APPROVAL_LOG.push({ DOC_NO: m.PICK_NO, DOC_TYPE: 'PICK', LEVEL: 1, ACTION: 'SUBMIT', ACTION_USER: m.INSERT_USER, ACTION_DATE: subAt, NOTE: '' })
  if (m.STATUS === '7') APPROVAL_LOG.push({ DOC_NO: m.PICK_NO, DOC_TYPE: 'PICK', LEVEL: 1, ACTION: 'APPROVE', ACTION_USER: pickOf(APPROVERS), ACTION_DATE: addMin(m.INSERT_DATE, 40), NOTE: '' })
})
// Log cho phiếu xuất STATUS 5: #1 đã duyệt (chờ soạn/xuất), #2 chờ duyệt
ISSUE_M.filter((m) => m.STATUS === '5').forEach((m, i) => {
  APPROVAL_LOG.push({ DOC_NO: m.ISSUE_NO, DOC_TYPE: 'ISSUE', LEVEL: 1, ACTION: 'SUBMIT', ACTION_USER: m.INSERT_USER, ACTION_DATE: addMin(m.INSERT_DATE, 3), NOTE: '' })
  if (i === 0) APPROVAL_LOG.push({ DOC_NO: m.ISSUE_NO, DOC_TYPE: 'ISSUE', LEVEL: 1, ACTION: 'APPROVE', ACTION_USER: pickOf(APPROVERS), ACTION_DATE: addMin(m.INSERT_DATE, 25), NOTE: '' })
})
// Log cho adjust STATUS 1
ADJUST_M.filter((m) => m.STATUS === '1').forEach((m) => APPROVAL_LOG.push({ DOC_NO: m.ADJUST_NO, DOC_TYPE: 'ADJUST', LEVEL: 1, ACTION: 'SUBMIT', ACTION_USER: m.INSERT_USER, ACTION_DATE: addMin(m.INSERT_DATE, 2), NOTE: '' }))

export function buildInitialDB() {
  const clone = (x) => JSON.parse(JSON.stringify(x))
  return {
    PICK_M: clone(PICK_M), PICK_D: clone(PICK_D), ISSUE_M: clone(ISSUE_M), ISSUE_D: clone(ISSUE_D), ISSUE_SALEORDER: clone(ISSUE_SALEORDER),
    WMS_TO_SAP_LIST: clone(WMS_TO_SAP_LIST), PO45: clone(PO45), ADJUST_M: clone(ADJUST_M), ADJUST_D: clone(ADJUST_D),
    LOG_M: clone(LOG_M), LOG_D: clone(LOG_D), SUPP_M: clone(SUPP_M), SUPP_D: clone(SUPP_D), APPROVAL_LOG: clone(APPROVAL_LOG),
    STOC_LOCATION: clone(STOC_LOCATION), STORAGE_CFG: clone(MMS_MATERIAL_DEFAULT_STORAGE), issueTrace: {}, threshold: 3,
  }
}
export { VPP_ITEMS, SALES }
