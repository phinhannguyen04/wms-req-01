import { createContext, useCallback, useContext, useMemo, useRef, useState } from 'react'
import { buildInitialDB, nextNo, overQtyOf, checkB9, SALES_ORDERS } from '@/mockData'
import { fmtDate, fmtQty, round3 } from '@/lib/utils'
import { approvedLevels, batchOfPo, issueApproved, requiredLevels, shelfStockOf, supplementRatio } from '@/lib/domain'

const Ctx = createContext(null)
export const useDB = () => useContext(Ctx)
export const DEMO_USERS = [
  // DEPT_NO / COST_CENTER gắn với tài khoản xưởng (giả định: phiếu của xưởng nào thì mang bộ phận + trung tâm chi phí của xưởng đó)
  { id: 'APH_941', role: 'Xưởng — người lập', DEPT_NO: '4001IP2FA', COST_CENTER: 'C400040023' },
  { id: 'QL_NGUYEN.A', role: 'Quản lý — người duyệt' },
  { id: 'KHO_TRAN.D', role: 'Thủ kho — người phát' },
] // tài khoản demo, không có trong DB thật
const nowS = () => fmtDate(new Date())
const ok = (extra = {}) => ({ ok: true, ...extra })
const fail = (error) => ({ ok: false, error })
const vno = () => 'OV' + String(Math.floor(Math.random() * 1e8)).padStart(8, '0')

export function FakeDBProvider({ children }) {
  const [db, setDb] = useState(() => buildInitialDB())
  const [user, setUserState] = useState('APH_941')
  const [separation, setSepState] = useState(true) // bắt buộc tách người lập / duyệt / phát (giả định)
  const userRef = useRef(user), sepRef = useRef(separation)
  const me = () => userRef.current
  const setUser = (u) => { userRef.current = u; setUserState(u) }
  const setSeparation = (v) => { sepRef.current = v; setSepState(v) }
  const ref = useRef(db)
  const commit = useCallback((fn) => { const next = fn(ref.current); ref.current = next; setDb(next); return next }, [])
  const get = () => ref.current

  const addLog = (d, DOC_NO, DOC_TYPE, ACTION, NOTE = '', user = me(), LEVEL = 1) =>
    ({ ...d, APPROVAL_LOG: [...d.APPROVAL_LOG, { DOC_NO, DOC_TYPE, LEVEL, ACTION, ACTION_USER: user, ACTION_DATE: nowS(), NOTE }] })

  /** Trừ tồn + ghi vết trước/sau; trả {db, trace} hoặc {error}. */
  const deduct = (d, issue, lines) => {
    const trace = []
    const stoc = d.STOC_LOCATION.map((r) => ({ ...r }))
    for (const l of lines) {
      const r = stoc.find((x) => x.ORG_ID === issue.ORG_ID && x.STOC_NO === issue.STOC_NO && x.ITEM_NO === l.ITEM_NO && x.BATCH_NO === l.BATCH_NO && x.SHELF_NO === l.LOCATION_CODE)
      if (!r) { trace.push({ ITEM_NO: l.ITEM_NO, BATCH_NO: l.BATCH_NO, SHELF_NO: l.LOCATION_CODE, before: null, after: null, qty: l.OV_QTY }); continue }
      if (r.STOC_QTY < l.OV_QTY) return { error: `Không đủ tồn: ${l.ITEM_NO} / ${l.BATCH_NO} / ${l.LOCATION_CODE} (tồn ${r.STOC_QTY}, cần ${l.OV_QTY})` }
      const before = r.STOC_QTY
      r.STOC_QTY = round3(r.STOC_QTY - l.OV_QTY)
      if (r.ITEM_LRPZ === 'Y') { r.STOC_QTY_L = round3(r.STOC_QTY / 2); r.STOC_QTY_R = round3(r.STOC_QTY / 2) }
      r.LAST_DATE = nowS()
      trace.push({ ITEM_NO: l.ITEM_NO, BATCH_NO: l.BATCH_NO, SHELF_NO: l.LOCATION_CODE, before, after: r.STOC_QTY, qty: l.OV_QTY })
    }
    return { db: { ...d, STOC_LOCATION: stoc }, trace }
  }

  const doExecute = (d, issueNo, who = me()) => {
    const issue = d.ISSUE_M.find((m) => m.ISSUE_NO === issueNo)
    const lines = d.ISSUE_D.filter((l) => l.ISSUE_NO === issueNo)
    const res = deduct(d, issue, lines)
    if (res.error) return { error: res.error }
    const t = nowS()
    const next = {
      ...res.db,
      ISSUE_M: res.db.ISSUE_M.map((m) => (m.ISSUE_NO === issueNo ? { ...m, STATUS: '7', REVIEW_USER: m.REVIEW_USER || who, REVIEW_DATE: m.REVIEW_DATE || t, LAST_DATE: t, LAST_USER: me() } : m)),
      WMS_TO_SAP_LIST: [...res.db.WMS_TO_SAP_LIST.filter((x) => x.ISSUE_NO !== issueNo), { VOUCHER_NO: '', ISSUE_NO: issueNo, IS_SYNC: 'N', SAP_MESSAGE: '' }],
      issueTrace: { ...res.db.issueTrace, [issueNo]: res.trace },
    }
    return { db: next }
  }

  const actions = useMemo(() => ({
    // ---------------- Màn 1: lĩnh liệu nội bộ ----------------
    createPick({ header, lines, submit }) {
      const d = get()
      // kiểm tra lại B9 phía server (mô phỏng)
      for (const l of lines) {
        const over = overQtyOf(d.STORAGE_CFG, l.ITEM_NO)
        const e = checkB9({ itemNo: l.ITEM_NO, sumFinish: l.FINISH_QTY, sumReq: l.REQ_QTY_BOM, itemQty: l.REQ_QTY, overQty: over })
        if (e) return fail(e)
      }
      const no = nextNo('C1', d.PICK_M.map((m) => m.PICK_NO).filter((n) => n.startsWith('C1')))
      const t = nowS()
      const status = submit ? '5' : '1'
      commit((x) => {
        let n = {
          ...x,
          PICK_M: [{ PICK_NO: no, ORG_ID: '4001', STOC_NO: header.STOC_NO, PICK_TYPE: '1', DEPT_NO: header.DEPT_NO, COST_CENTER: header.COST_CENTER, TRANS_TYPE: header.TRANS_TYPE, REQ_DATE: header.REQ_DATE + ' 00:00', REMARK: header.REMARK, STATUS: status, VEND_NO: '', INSERT_USER: me(), INSERT_DATE: t, LAST_DATE: t, COL1: '', COL2: '', COL3: '', INTERFACE_NO: '', ORDER_NO: lines[0]?.PRODUCTION_ORDER || '', INNER_ORDER: '', _SO: header.SO, _INTERNAL: true }, ...x.PICK_M],
          PICK_D: [...x.PICK_D, ...lines.map((l, k) => ({ PICK_NO: no, PICK_SEQ: 100001 + k, RESERVED_NO: '', RESERVED_SEQ: '', ITEM_NO: l.ITEM_NO, REQ_QTY: l.REQ_QTY, ALLOW_QTY: l.ALLOW_QTY, FINISH_QTY: 0, NOTE: '', INSERT_USER: me(), INSERT_DATE: t, LAST_DATE: t, COL3: l.COL3, COL4: l.COL4, COL5: l.COL5, TRANS_REASON: header.TRANS_REASON, PRODUCTION_ORDER: l.PRODUCTION_ORDER, IS_DELETE: '', SAP_SYNC_DATE: '', FALLBACK_QTY: 0 }))],
        }
        if (submit) n = addLog(n, no, 'PICK', 'SUBMIT')
        return n
      })
      return ok({ no })
    },
    /** Kho phát liệu theo phiếu lĩnh: áp B9 theo PICK_NO + ITEM_NO */
    issueFromPick(pickNo, qtyBySeq) {
      const d = get()
      const pk = d.PICK_M.find((m) => m.PICK_NO === pickNo)
      if (!pk || pk.STATUS !== '7') return fail('Chỉ phát liệu cho phiếu lĩnh STATUS 7.')
      if (sepRef.current && pk._INTERNAL) {
        const approver = d.APPROVAL_LOG.find((l) => l.DOC_NO === pickNo && l.ACTION === 'APPROVE')?.ACTION_USER
        if (me() === pk.INSERT_USER) return fail(`Người phát không được trùng người lập (${pk.INSERT_USER}). Đổi người dùng ở sidebar.`)
        if (me() === approver) return fail(`Người phát không được trùng người duyệt (${approver}). Đổi người dùng ở sidebar.`)
      }
      const act = d.PICK_D.filter((x) => x.PICK_NO === pickNo && x.IS_DELETE !== 'X')
      const entries = Object.entries(qtyBySeq).filter(([, q]) => Number(q) > 0)
      if (!entries.length) return fail('Chưa nhập số lượng phát.')
      const issueLines = []
      for (const [seq, qRaw] of entries) {
        const line = act.find((x) => x.PICK_SEQ === Number(seq))
        const qty = Number(qRaw)
        const sumFinish = act.filter((x) => x.ITEM_NO === line.ITEM_NO).reduce((a, x) => a + x.FINISH_QTY, 0)
        const sumReq = act.filter((x) => x.ITEM_NO === line.ITEM_NO).reduce((a, x) => a + x.REQ_QTY, 0)
        const e = checkB9({ itemNo: line.ITEM_NO, sumFinish, sumReq, itemQty: qty, overQty: overQtyOf(d.STORAGE_CFG, line.ITEM_NO) })
        if (e) return fail(e)
        const st = d.STOC_LOCATION.find((r) => r.ITEM_NO === line.ITEM_NO && r.BATCH_NO === line.COL3 && r.ORG_ID === '4001') || d.STOC_LOCATION.find((r) => r.ITEM_NO === line.ITEM_NO && r.ORG_ID === '4001')
        if (!st) return fail(`Không có tồn vị trí cho ${line.ITEM_NO}`)
        issueLines.push({ SOURCE_SEQ: line.PICK_SEQ, ITEM_NO: line.ITEM_NO, BATCH_NO: st.BATCH_NO, LOCATION_CODE: st.SHELF_NO, STOC_NO: st.STOC_NO, OV_QTY: qty, P_SRC_NO: line.PRODUCTION_ORDER, P_ITEM_NO: line.ITEM_NO })
      }
      const t = nowS()
      const no = nextNo('OUTH', d.ISSUE_M.map((m) => m.ISSUE_NO))
      const stoc = issueLines[0].STOC_NO
      const header = { ISSUE_NO: no, ORG_ID: '4001', STOC_NO: stoc, ISSUE_TYPE: 'A', ISSUE_DATE: t.slice(0, 10) + ' 00:00', SOURCE_NO: pickNo, DEPT_NO: pk.DEPT_NO, COST_CENTER: pk.COST_CENTER, TRANS_TYPE: pk.TRANS_TYPE, REMARK: '', STATUS: '5', INSERT_USER: me(), INSERT_DATE: t, REVIEW_USER: '', REVIEW_DATE: '', LAST_USER: me(), LAST_DATE: t, CREATE_TYPE: 'A', TRANS_REASON: '0000', IN_ORG_ID: '', COL3: '', COL4: '', COL5: '', VOUCHER_NO: '', RECV_USER: '', RECV_DATE: '' }
      const lines = issueLines.map((l, k) => ({ ISSUE_NO: no, ISSUE_SEQ: k + 1, ORG_ID: '4001', STOC_NO: l.STOC_NO, SOURCE_NO: pickNo, SOURCE_SEQ: l.SOURCE_SEQ, ITEM_NO: l.ITEM_NO, PR_UNIT: '', BATCH_NO: l.BATCH_NO, LOCATION_CODE: l.LOCATION_CODE, OV_QTY: l.OV_QTY, NOTE: '', INSERT_DATE: t, LAST_DATE: t, P_SRC_NO: l.P_SRC_NO, P_ITEM_NO: l.P_ITEM_NO }))
      let err = null
      commit((x) => {
        let n = { ...x, ISSUE_M: [header, ...x.ISSUE_M], ISSUE_D: [...x.ISSUE_D, ...lines] }
        const r = doExecute(n, no, me())
        if (r.error) { err = r.error; return x }
        n = r.db
        n = { ...n, PICK_D: n.PICK_D.map((pd) => { const l = issueLines.find((il) => pd.PICK_NO === pickNo && pd.PICK_SEQ === il.SOURCE_SEQ); return l ? { ...pd, FINISH_QTY: round3(pd.FINISH_QTY + l.OV_QTY), LAST_DATE: t } : pd }) }
        return n
      })
      return err ? fail(err) : ok({ no })
    },
    // ---------------- duyệt dùng chung ----------------
    submitDoc(docType, no) {
      const d = get()
      if (docType === 'PICK') {
        const m = d.PICK_M.find((x) => x.PICK_NO === no)
        if (m.STATUS !== '1') return fail('Chỉ gửi duyệt phiếu STATUS 1.')
        commit((x) => addLog({ ...x, PICK_M: x.PICK_M.map((p) => (p.PICK_NO === no ? { ...p, STATUS: '5', LAST_DATE: nowS() } : p)) }, no, 'PICK', 'SUBMIT'))
      } else if (docType === 'ISSUE') {
        const m = d.ISSUE_M.find((x) => x.ISSUE_NO === no)
        if (m.STATUS !== '1') return fail('Chỉ gửi duyệt phiếu STATUS 1.')
        commit((x) => addLog({ ...x, ISSUE_M: x.ISSUE_M.map((p) => (p.ISSUE_NO === no ? { ...p, STATUS: '5', LAST_DATE: nowS() } : p)) }, no, 'ISSUE', 'SUBMIT'))
      } else if (docType === 'SUPPLEMENT') {
        commit((x) => addLog({ ...x, SUPP_M: x.SUPP_M.map((p) => (p.SUPPLEMENT_NO === no ? { ...p, STATUS: '5' } : p)) }, no, 'SUPPLEMENT', 'SUBMIT'))
      }
      return ok()
    },
    approveDoc(docType, no) {
      const d = get()
      if (docType === 'PICK') {
        const m = d.PICK_M.find((x) => x.PICK_NO === no)
        if (m?.STATUS !== '5') return fail('Phiếu không ở trạng thái chờ duyệt.')
        if (sepRef.current && m._INTERNAL && m.INSERT_USER === me()) return fail(`Người duyệt không được trùng người lập (${m.INSERT_USER}). Đổi người dùng ở sidebar.`)
        commit((x) => addLog({ ...x, PICK_M: x.PICK_M.map((p) => (p.PICK_NO === no ? { ...p, STATUS: '7', LAST_DATE: nowS() } : p)) }, no, 'PICK', 'APPROVE', '', me()))
      } else if (docType === 'ISSUE') {
        const m = d.ISSUE_M.find((x) => x.ISSUE_NO === no)
        if (m?.STATUS !== '5') return fail('Chỉ xem xét các đơn đặt hàng mới!')
        if (issueApproved(d, no)) return fail('Phiếu đã duyệt, đang chờ soạn hàng.')
        commit((x) => addLog(x, no, 'ISSUE', 'APPROVE', '', me()))
      } else if (docType === 'ADJUST') {
        const m = d.ADJUST_M.find((x) => x.ADJUST_NO === no)
        if (m?.STATUS !== '1') return fail('Phiếu không ở trạng thái chờ duyệt.')
        commit((x) => addLog({ ...x, ADJUST_M: x.ADJUST_M.map((p) => (p.ADJUST_NO === no ? { ...p, STATUS: '7', VOUCHER_NO: vno(), LAST_DATE: nowS() } : p)) }, no, 'ADJUST', 'APPROVE', '', me()))
      } else if (docType === 'SUPPLEMENT') {
        const m = d.SUPP_M.find((x) => x.SUPPLEMENT_NO === no)
        if (m?.STATUS !== '5') return fail('Phiếu không ở trạng thái chờ duyệt.')
        const need = requiredLevels(d, 'SUPPLEMENT', m)
        const have = approvedLevels(d, no)
        commit((x) => {
          let n = addLog(x, no, 'SUPPLEMENT', 'APPROVE', '', me(), have + 1)
          if (have + 1 >= need) n = { ...n, SUPP_M: n.SUPP_M.map((p) => (p.SUPPLEMENT_NO === no ? { ...p, STATUS: '7' } : p)) }
          return n
        })
        return ok({ partial: have + 1 < need })
      } else if (docType === 'LOGISTICS') {
        return this.oaDone(no)
      }
      return ok()
    },
    rejectDoc(docType, no, note) {
      if (!note || !note.trim()) return fail('Từ chối bắt buộc ghi chú.')
      if (docType === 'LOGISTICS') return fail('Phiếu VPP do OA quyết định — nghĩa OA_STATUS 4/5 chưa xác nhận nên không mô phỏng từ chối.')
      commit((x) => {
        let n = addLog(x, no, docType, 'REJECT', note, me())
        if (docType === 'PICK') n = { ...n, PICK_M: n.PICK_M.map((p) => (p.PICK_NO === no ? { ...p, STATUS: '1' } : p)) }
        if (docType === 'ISSUE') n = { ...n, ISSUE_M: n.ISSUE_M.map((p) => (p.ISSUE_NO === no ? { ...p, STATUS: '1' } : p)) }
        if (docType === 'SUPPLEMENT') n = { ...n, SUPP_M: n.SUPP_M.map((p) => (p.SUPPLEMENT_NO === no ? { ...p, STATUS: '1' } : p)) }
        return n
      })
      return ok()
    },
    // ---------------- Màn 4: phiếu xuất ----------------
    createIssueDraft({ ISSUE_TYPE, STOC_NO, remark, lines }) {
      const d = get()
      if (!lines.length) return fail('Chưa chọn dòng tồn kho nào.')
      for (const l of lines) if (l.qty > l.STOC_QTY) return fail(`Số lượng vượt tồn sổ sách: ${l.ITEM_NO} / ${l.BATCH_NO}`)
      const no = nextNo('OUTH', d.ISSUE_M.map((m) => m.ISSUE_NO))
      const t = nowS()
      commit((x) => ({
        ...x,
        ISSUE_M: [{ ISSUE_NO: no, ORG_ID: '4001', STOC_NO, ISSUE_TYPE, ISSUE_DATE: t.slice(0, 10) + ' 00:00', SOURCE_NO: '', DEPT_NO: '', COST_CENTER: '', TRANS_TYPE: 'Z61', REMARK: remark, STATUS: '1', INSERT_USER: me(), INSERT_DATE: t, REVIEW_USER: '', REVIEW_DATE: '', LAST_USER: me(), LAST_DATE: t, CREATE_TYPE: 'B', TRANS_REASON: '0000', IN_ORG_ID: '', COL3: '', COL4: '', COL5: '', VOUCHER_NO: '', RECV_USER: '', RECV_DATE: '' }, ...x.ISSUE_M],
        ISSUE_D: [...x.ISSUE_D, ...lines.map((l, k) => ({ ISSUE_NO: no, ISSUE_SEQ: k + 1, ORG_ID: '4001', STOC_NO, SOURCE_NO: '', SOURCE_SEQ: '', ITEM_NO: l.ITEM_NO, PR_UNIT: '', BATCH_NO: l.BATCH_NO, LOCATION_CODE: l.SHELF_NO, OV_QTY: l.qty, NOTE: '', INSERT_DATE: t, LAST_DATE: t, P_SRC_NO: '', P_ITEM_NO: '' }))],
      }))
      return ok({ no })
    },
    /** Nút "Hợp lệ": chỉ STATUS 1/5 */
    validIssue(no) {
      const d = get()
      const m = d.ISSUE_M.find((x) => x.ISSUE_NO === no)
      if (!['1', '5'].includes(m.STATUS)) return fail('Chỉ xem xét các đơn đặt hàng mới!')
      if (m.STATUS === '1') return this.submitDoc('ISSUE', no)
      return this.approveDoc('ISSUE', no)
    },
    /** Bước 4: Đã soạn → Xuất (STATUS 7, trừ tồn). Yêu cầu đã duyệt (STATUS 5 + APPROVE). */
    executeIssue(no) {
      const d = get()
      const m = d.ISSUE_M.find((x) => x.ISSUE_NO === no)
      if (m.STATUS !== '5' || !issueApproved(d, no)) return fail('Phiếu chưa duyệt — chưa có tác vụ soạn hàng.')
      let err = null
      commit((x) => { const r = doExecute(x, no); if (r.error) { err = r.error; return x } return r.db })
      return err ? fail(err) : ok()
    },
    syncSap(no) {
      const v = vno()
      commit((x) => ({
        ...x,
        ISSUE_M: x.ISSUE_M.map((m) => (m.ISSUE_NO === no ? { ...m, VOUCHER_NO: v } : m)),
        WMS_TO_SAP_LIST: x.WMS_TO_SAP_LIST.map((s) => (s.ISSUE_NO === no ? { ...s, VOUCHER_NO: v, IS_SYNC: 'S', SAP_MESSAGE: 'OK' } : s)),
      }))
      return ok({ voucher: v })
    },
    // ---------------- Màn 2: giao hàng liên xưởng ----------------
    createDelivery(rows) {
      // rows: [{po, qty, remaining}] — mỗi po là 1 dòng gom (PO · SEQ · SO)
      const d = get()
      for (const r of rows) {
        if (!(r.qty > 0) || r.qty > r.remaining) return fail('Do not exceed the maximum number of orders!')
        const sh = shelfStockOf(d, r.po)
        if (r.qty > sh.qty) return fail(`Số lượng xuất vượt tồn kệ: ${r.po.ITEM_NO} / ${batchOfPo(r.po)} / ${sh.row?.SHELF_NO || 'không có kệ'} (tồn ${fmtQty(sh.qty)}, xuất ${fmtQty(r.qty)}).`)
      }
      const groups = {}
      rows.forEach((r) => { (groups[r.po.ORDER_NO] ||= []).push(r) })
      const made = []
      commit((x) => {
        let n = x
        Object.entries(groups).forEach(([orderNo, rs]) => {
          const no = nextNo('OUTH', n.ISSUE_M.map((m) => m.ISSUE_NO))
          const t = nowS()
          const org = rs[0].po.ORG_ID // PO_M.ORG_ID: xưởng giao = xưởng phát
          const lines = rs.map((r, k) => {
            const st = shelfStockOf(n, r.po).row
            return { ISSUE_NO: no, ISSUE_SEQ: k + 1, ORG_ID: org, STOC_NO: st?.STOC_NO || '3001', SOURCE_NO: orderNo, SOURCE_SEQ: r.po.ORDER_SEQ, ITEM_NO: r.po.ITEM_NO, PR_UNIT: r.po.PR_UNIT, BATCH_NO: batchOfPo(r.po), LOCATION_CODE: st?.SHELF_NO || '', OV_QTY: r.qty, NOTE: '', INSERT_DATE: t, LAST_DATE: t, P_SRC_NO: r.po.SALES_ORDER, P_ITEM_NO: '' }
          })
          n = {
            ...n,
            // TRANS_TYPE của phiếu GS: chưa xác nhận → để trống (không tự đặt mã)
            ISSUE_M: [{ ISSUE_NO: no, ORG_ID: org, STOC_NO: lines[0].STOC_NO, ISSUE_TYPE: 'GS', ISSUE_DATE: t.slice(0, 10) + ' 00:00', SOURCE_NO: orderNo, DEPT_NO: '', COST_CENTER: '', TRANS_TYPE: '', REMARK: '', STATUS: '1', INSERT_USER: me(), INSERT_DATE: t, REVIEW_USER: '', REVIEW_DATE: '', LAST_USER: me(), LAST_DATE: t, CREATE_TYPE: 'B', TRANS_REASON: '0000', IN_ORG_ID: rs[0].po.IN_ORG_ID, COL3: 'N', COL4: String(Math.floor(Math.random() * 1e8)).padStart(8, '0'), COL5: '', VOUCHER_NO: '', RECV_USER: '', RECV_DATE: '' }, ...n.ISSUE_M],
            ISSUE_D: [...n.ISSUE_D, ...lines],
            ISSUE_SALEORDER: [...n.ISSUE_SALEORDER, ...rs.map((r, k) => ({ ISSUE_NO: no, ISSUE_SEQ: k + 1, PLAN_SEQ: r.po.PLAN_SEQ, SOURCE_NO: orderNo, SOURCE_SEQ: r.po.ORDER_SEQ, SALE_ORDER: r.po.SALES_ORDER, LOCATION_CODE: lines[k].LOCATION_CODE, OV_QTY: r.qty }))],
          }
          made.push(no)
        })
        return n
      })
      return ok({ made })
    },
    /** Xưởng phát ký (REVIEW_USER/DATE) → xuất kho */
    signSender(no) {
      const d = get()
      const m = d.ISSUE_M.find((x) => x.ISSUE_NO === no)
      if (m.STATUS === '7') return fail('Phiếu đã hiệu lực.')
      if (!['1', '5'].includes(m.STATUS)) return fail('Chỉ xem xét các đơn đặt hàng mới!')
      let err = null
      commit((x) => { const r = doExecute(x, no, me()); if (r.error) { err = r.error; return x } return r.db })
      return err ? fail(err) : ok()
    },
    signReceiver(no) {
      const d = get()
      const m = d.ISSUE_M.find((x) => x.ISSUE_NO === no)
      if (m.STATUS !== '7') return fail('Xưởng phát chưa ký xuất.')
      commit((x) => ({ ...x, ISSUE_M: x.ISSUE_M.map((p) => (p.ISSUE_NO === no ? { ...p, RECV_USER: 'APH_8860', RECV_DATE: nowS() } : p)) }))
      return ok()
    },
    // ---------------- Màn 3: bổ sung ----------------
    createSupplement({ PRODUCTION_ORDER, DEPT_NO, TRANS_REASON, STOC_NO, remark, lines }) {
      if (!PRODUCTION_ORDER) return fail('Thiếu PRODUCTION_ORDER (lệnh gốc) — không cho lưu.')
      if (!DEPT_NO) return fail('Thiếu DEPT_NO (đơn vị chịu trách nhiệm) — không cho lưu.')
      if (!lines.length || lines.some((l) => !(l.QTY > 0))) return fail('Cần ít nhất 1 dòng với số lượng > 0.')
      const d = get()
      const no = nextNo('BS', d.SUPP_M.map((m) => m.SUPPLEMENT_NO))
      const t = nowS()
      commit((x) => addLog({
        ...x,
        SUPP_M: [{ SUPPLEMENT_NO: no, ORG_ID: '4001', STOC_NO, PRODUCTION_ORDER, DEPT_NO, TRANS_REASON, STATUS: '5', INSERT_USER: me(), INSERT_DATE: t, REMARK: remark }, ...x.SUPP_M],
        SUPP_D: [...x.SUPP_D, ...lines.map((l, k) => ({ SUPPLEMENT_NO: no, SUPPLEMENT_SEQ: k + 1, ITEM_NO: l.ITEM_NO, QTY: l.QTY, COL3: l.COL3, COL4: l.COL4, COL5: l.COL5 }))],
      }, no, 'SUPPLEMENT', 'SUBMIT'))
      return ok({ no })
    },
    setThreshold(v) { commit((x) => ({ ...x, threshold: Number(v) })) },
    // ---------------- VPP / hậu cần ----------------
    createVpp({ DEPT_NO, ITEM_TYPE_NO, PICK_TYPE, lines, remark, deptName, ccNo, ccName, itemTypeName }) {
      const d = get()
      if (!lines.length) return fail('Chưa chọn vật tư.')
      const no = nextNo('LG', d.LOG_M.map((m) => m.PICK_NO))
      const t = nowS()
      commit((x) => ({
        ...x,
        LOG_M: [{ PICK_NO: no, REQ_DATE: t.slice(0, 10) + ' 00:00', ORG_ID: '4001', ORG_NAME: 'APH Footwear', STOC_NO: '1001', STOC_NAME: 'Kho VPP', DEPT_NO, DEPT_NAME: deptName, COSTCENTER_NO: ccNo, COSTCENTER_NAME: ccName, ITEM_TYPE_NO, ITEM_TYPE_NAME: itemTypeName, INSERT_USER_ID: '28598', INSERT_USER_NAME: 'Nguyễn Thị Hoa', INSERT_DATE: t, STATUS: '1', REMARK: remark, VIA_OA: 'N', OA_NO: '', LAST_USER: '', LAST_DATE: t, PRINT_STATUS: 'N', OA_DATE_TO: '', OA_DATE_FROM: '', PICK_TYPE, PICK_TYPE_NAME: PICK_TYPE === '1' ? 'Thay thế' : 'Cài đặt mới', OA_STATUS: '', OA_NOTE: '', APPROVER_NAME: '', CONTROLLER_NAME: '', MANAGER_NAME: '', CLOSE_USER: '', CLOSE_DATE: '', CLOSE_NOTE: '' }, ...x.LOG_M],
        LOG_D: [...x.LOG_D, ...lines.map((l, k) => ({ PICK_NO: no, PICK_SEQ: k + 1, ITEM_NO: l.ITEM_NO, ITEM_NAME: l.ITEM_NAME, PR_UNIT: l.PR_UNIT, REQ_QTY: l.REQ_QTY, FINISH_QTY: 0, NOTE: '' }))],
      }))
      return ok({ no })
    },
    sendOA(no) {
      const t = nowS()
      commit((x) => ({ ...x, LOG_M: x.LOG_M.map((m) => (m.PICK_NO === no && m.STATUS === '1' ? { ...m, STATUS: '2', VIA_OA: 'Y', OA_NO: 'PKGWH002' + String(Math.floor(Math.random() * 1e8)).padStart(8, '0'), OA_DATE_TO: t, LAST_DATE: t } : m)) }))
      return ok()
    },
    oaDone(no) {
      const d = get()
      const m = d.LOG_M.find((x) => x.PICK_NO === no)
      if (m.STATUS !== '2') return fail('Phiếu không ở trạng thái đã gửi OA (STATUS 2).')
      const t = nowS()
      commit((x) => ({ ...x, LOG_M: x.LOG_M.map((p) => (p.PICK_NO === no ? { ...p, STATUS: '7', OA_STATUS: '3', OA_DATE_FROM: t, LAST_DATE: t } : p)) }))
      return ok()
    },
    issueLO(no) {
      const d = get()
      const m = d.LOG_M.find((x) => x.PICK_NO === no)
      if (m.STATUS !== '7') return fail('Chỉ phát phiếu đã OA xong (STATUS 7).')
      if (d.ISSUE_M.some((i) => i.ISSUE_TYPE === 'LO' && i.SOURCE_NO === no && i.STATUS === '7')) return fail('Phiếu này đã có phiếu phát LO.')
      const t = nowS()
      const ino = nextNo('OUTH', d.ISSUE_M.map((x) => x.ISSUE_NO))
      const ls = d.LOG_D.filter((l) => l.PICK_NO === no)
      commit((x) => ({
        ...x,
        ISSUE_M: [{ ISSUE_NO: ino, ORG_ID: '4001', STOC_NO: '1001', ISSUE_TYPE: 'LO', ISSUE_DATE: t.slice(0, 10) + ' 00:00', SOURCE_NO: no, DEPT_NO: m.DEPT_NO, COST_CENTER: m.COSTCENTER_NO, TRANS_TYPE: '201', REMARK: '', STATUS: '7', INSERT_USER: me(), INSERT_DATE: t, REVIEW_USER: me(), REVIEW_DATE: t, LAST_USER: me(), LAST_DATE: t, CREATE_TYPE: 'A', TRANS_REASON: '0000', IN_ORG_ID: '', COL3: '', COL4: '', COL5: '', VOUCHER_NO: '', RECV_USER: '', RECV_DATE: '' }, ...x.ISSUE_M],
        ISSUE_D: [...x.ISSUE_D, ...ls.map((l, k) => ({ ISSUE_NO: ino, ISSUE_SEQ: k + 1, ORG_ID: '4001', STOC_NO: '1001', SOURCE_NO: no, SOURCE_SEQ: l.PICK_SEQ, ITEM_NO: l.ITEM_NO, PR_UNIT: l.PR_UNIT, BATCH_NO: '', LOCATION_CODE: 'V-01', OV_QTY: l.REQ_QTY, NOTE: '', INSERT_DATE: t, LAST_DATE: t, P_SRC_NO: '', P_ITEM_NO: '' }))],
        WMS_TO_SAP_LIST: [...x.WMS_TO_SAP_LIST, { VOUCHER_NO: '', ISSUE_NO: ino, IS_SYNC: 'N', SAP_MESSAGE: '' }],
        LOG_D: x.LOG_D.map((l) => (l.PICK_NO === no ? { ...l, FINISH_QTY: l.REQ_QTY } : l)),
      }))
      return ok({ no: ino })
    },
    closeVpp(no) {
      const d = get()
      const m = d.LOG_M.find((x) => x.PICK_NO === no)
      if (m.STATUS !== '7') return fail('Chỉ kết án phiếu STATUS 7.')
      if (!d.ISSUE_M.some((i) => i.ISSUE_TYPE === 'LO' && i.SOURCE_NO === no && i.STATUS === '7')) return fail('Kho chưa phát (chưa có phiếu LO) — chưa kết án được.')
      const t = nowS()
      commit((x) => ({ ...x, LOG_M: x.LOG_M.map((p) => (p.PICK_NO === no ? { ...p, STATUS: '99', CLOSE_DATE: t, PRINT_STATUS: 'Y', LAST_DATE: t } : p)) })) // CLOSE_USER để trống như dữ liệu thật
      return ok()
    },
    resetAll() { const f = buildInitialDB(); ref.current = f; setDb(f) },
  }), [commit])

  return <Ctx.Provider value={{ db, user, setUser, separation, setSeparation, ...actions }}>{children}</Ctx.Provider>
}
