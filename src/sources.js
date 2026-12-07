// Nguồn dữ liệu từng màn hình. Field bắt đầu bằng "+" = ĐỀ XUẤT MỚI (không có trong DB hiện tại).
export const SOURCES = {
  dashboard: {
    title: 'Dashboard',
    tables: [
      { name: 'WMS_PICK_M / WMS_ISSUE_M / WMS_ADJUST_STOC_M / T_WMS_LOGISTICS_PICK_M', form: 'Tổng hợp', fields: ['INSERT_DATE', 'STATUS', 'REVIEW_DATE', 'OA_DATE_TO', 'OA_DATE_FROM'], note: 'Các thẻ chỉ đếm từ cột thật; "quá hạn" = chờ duyệt > 24h tính từ ngày gửi (WMS_APPROVAL_LOG hoặc OA_DATE_TO).' },
      { name: 'WMS_SUPPLEMENT_M', form: '(chưa có)', fields: ['+SUPPLEMENT_NO', '+STATUS', '+INSERT_DATE'], proposal: true },
      { name: 'WMS_APPROVAL_LOG', form: '(chưa có)', fields: ['+DOC_NO', '+DOC_TYPE', '+LEVEL', '+ACTION', '+ACTION_USER', '+ACTION_DATE', '+NOTE'], proposal: true },
    ],
  },
  pick: {
    title: 'Màn 1 — Lĩnh liệu nội bộ xưởng (nhu cầu từ SAP)',
    tables: [
      { name: 'WMS_PICK_M', form: 'F_WMS_Production_Picking / WMS_Pick_Auto', fields: ['PICK_NO', 'ORG_ID', 'STOC_NO', 'PICK_TYPE', 'DEPT_NO', 'COST_CENTER', 'TRANS_TYPE', 'REQ_DATE', 'REMARK', 'STATUS', 'VEND_NO', 'INSERT_USER', 'INSERT_DATE', 'LAST_DATE', 'COL1', 'COL2', 'COL3', 'INTERFACE_NO', 'ORDER_NO', 'INNER_ORDER'], note: 'SAP lập nhu cầu lãnh theo SO / lệnh sản xuất, duyệt trên SAP, rồi đồng bộ xuống (ZMM033, INTERFACE_NO MM036*, luôn STATUS 7). WMS không có insert vào bảng này: chỉ đọc, tra theo SO (WMS_PICK_D.COL3) và cộng dồn FINISH_QTY khi phát liệu.' },
      { name: 'WMS_PICK_D', form: 'F_WMS_Production_Picking', fields: ['PICK_NO', 'PICK_SEQ', 'RESERVED_NO', 'RESERVED_SEQ', 'ITEM_NO', 'REQ_QTY', 'ALLOW_QTY', 'FINISH_QTY', 'NOTE', 'COL3 (SO)', 'COL4 (size)', 'COL5 (ART)', 'TRANS_REASON', 'PRODUCTION_ORDER', 'IS_DELETE', 'SAP_SYNC_DATE', 'FALLBACK_QTY'], note: 'Dòng IS_DELETE = X bị loại khỏi mọi phép tính.' },
      { name: 'MES010M / MES010A4', form: 'Tra BOM theo SO', fields: ['PRODUCTION_ORDER', 'UDF01 (lệnh chính 0090…)', 'SALES_ORDER', 'UDF05 (= ITEM_NO)'], note: 'Dùng đúng tên bảng theo mô tả; cột REQ_QTY của BOM mock lấy tương đương WMS_PICK_D.REQ_QTY (chưa xác nhận cột nguồn).' },
      { name: 'WMS_STOC_LOCATION', form: 'RPT_PICK_STOCQTY', fields: ['ORG_ID', 'STOC_NO', 'ITEM_NO', 'BATCH_NO', 'SHELF_NO', 'STOC_QTY', 'ITEM_LRPZ', 'STOC_QTY_L', 'STOC_QTY_R'] },
      { name: 'MMS_MATERIAL_DEFAULT_STORAGE', form: 'Ngưỡng phát (B9)', fields: ['ORG_ID', 'WAREHOUSE_CODE', 'LOCATION_CODE', 'ITEM_NO', 'UDF01', 'UDF02', 'OVER_RATE', 'ITEM_TYPE'], note: 'over_qty = UDF01=="Y" ? OVER_RATE * UDF02 : 0. Copy nguyên công thức từ code WMS.' },
      { name: 'WMS_ISSUE_M / WMS_ISSUE_D', form: 'F_WMS_Production_Picking (Lãnh liệu xuất kho)', fields: ['ISSUE_NO', 'SOURCE_NO (= PICK_NO)', 'ISSUE_TYPE = A', 'STATUS', 'ITEM_NO', 'BATCH_NO', 'LOCATION_CODE', 'OV_QTY'] },
    ],
  },
  transfer: {
    title: 'Màn 2 — Lĩnh liệu ngoài xưởng & phân xưởng',
    tables: [
      { name: 'BDM_PURCHASE_ORDER_M', form: 'PO 45 (STO) — đầu PO', fields: ['ORDER_NO', 'ORG_ID (xưởng GIAO)', 'INTERFACE_NO = STO'], note: 'Đồng bộ từ SAP (ZMM032). Mock Oracle có bảng này; app lấy xưởng phát từ đây.' },
      { name: 'BDM_PURCHASE_ORDER_ITEM', form: 'PO 45 — dòng theo mã liệu', fields: ['ORDER_NO', 'ORDER_SEQ', 'ORG_ID (xưởng NHẬN)', 'STOC_NO (kho nhận)', 'ITEM_NO', 'PR_UNIT', 'PLAN_DATE', 'IS_MTO'], note: 'ORG_ID là "Nhà máy nhận liệu" (comment cột). PLAN_DATE là cột thật; chu kỳ Hằng ngày/Hằng tuần là giả định.' },
      { name: 'BDM_PURCHASE_ORDER_D', form: 'PO 45 — dòng kế hoạch theo SO', fields: ['ORDER_NO', 'ORDER_SEQ', 'PLAN_SEQ', 'SALES_ORDER', 'ORD_QTY'], note: 'ORD_QTY dùng trong lưới là của bảng này (theo từng SO).' },
      { name: 'WMS_ISSUE_SALEORDER', form: 'F_WMS_StockMaterial_Transfer', fields: ['ISSUE_NO', 'ISSUE_SEQ', 'PLAN_SEQ', 'SOURCE_NO', 'SOURCE_SEQ', 'SALE_ORDER', 'LOCATION_CODE', 'OV_QTY'], note: 'Còn lại = ORD_QTY − Σ OV_QTY, chỉ tính phiếu ISSUE STATUS = 7.' },
      { name: 'WMS_ISSUE_M', form: 'F_WMS_Issue (tab Chuyển giao phát hàng bằng đơn SO)', fields: ['ISSUE_NO', 'ISSUE_TYPE = GS', 'STATUS (1 → 7)', 'CREATE_TYPE', 'ORG_ID (xưởng phát)', 'IN_ORG_ID (xưởng nhận)', 'STOC_NO (kho phát)', 'SOURCE_NO (số PO)', 'REVIEW_USER (Người duyệt)', 'REVIEW_DATE', 'COL4 (Mã đơn gởi hàng)', '+RECV_USER', '+RECV_DATE'], note: 'TRANS_TYPE phiếu GS chưa xác nhận (để trống). Chữ ký xưởng nhận (RECV_USER/RECV_DATE) là ĐỀ XUẤT MỚI, chưa có trong Oracle.' },
      { name: 'WMS_ISSUE_D', form: 'Giấy xác nhận giao hàng', fields: ['ISSUE_NO', 'ISSUE_SEQ', 'SOURCE_NO', 'SOURCE_SEQ', 'ITEM_NO', 'PR_UNIT', 'BATCH_NO', 'LOCATION_CODE', 'OV_QTY'], note: 'BATCH_NO = SO nếu IS_MTO = Y, ngược lại là số PO. Demo tự gợi ý lô/kệ.' },
      { name: 'WMS_STOC_LOCATION', form: 'Tồn kệ (CheckStockShelfQty)', fields: ['ORG_ID', 'STOC_NO', 'ITEM_NO', 'BATCH_NO', 'SHELF_NO', 'STOC_QTY'], note: 'Số xuất không được vượt tồn kệ.' },
      { name: 'WMS_TO_SAP_LIST', form: 'Đồng bộ SAP', fields: ['VOUCHER_NO (= ISSUE_NO)', 'IS_SYNC (N/S/I/E)', 'SAP_MESSAGE'], note: 'Tra theo ISSUE_NO; không có dòng = chưa có gì để đẩy lên SAP.' },
    ],
  },
  supplement: {
    title: 'Màn 3 — Phiếu bất thường & bổ sung',
    tables: [
      { name: 'WMS_SUPPLEMENT_M', form: '(chưa có — ĐỀ XUẤT MỚI)', fields: ['+SUPPLEMENT_NO', '+ORG_ID', '+STOC_NO', '+PRODUCTION_ORDER', '+DEPT_NO', '+TRANS_REASON', '+STATUS', '+INSERT_USER', '+INSERT_DATE', '+REMARK'], proposal: true, note: 'DB hiện không có bảng phiếu bổ sung hao hụt. Ngưỡng 3% là GIÁ TRỊ GIẢ ĐỊNH.' },
      { name: 'WMS_SUPPLEMENT_D', form: '(chưa có — ĐỀ XUẤT MỚI)', fields: ['+SUPPLEMENT_NO', '+SUPPLEMENT_SEQ', '+ITEM_NO', '+QTY', '+COL3 (SO)', '+COL4 (size)', '+COL5 (ART)'], proposal: true },
      { name: 'WMS_PICK_D', form: 'F_WMS_Production_Picking', fields: ['TRANS_REASON', 'PRODUCTION_ORDER'], note: 'Mã TRANS_REASON thật: 0000, 0033, 0007, 1000, 0015 — nghĩa các mã ngoài 0000 CHƯA xác nhận, nhãn trên UI do tôi đặt.' },
      { name: 'WMS_ADJUST_STOC_M', form: 'F_WMS_Stoc_Adjust', fields: ['ADJUST_NO', 'ORG_ID', 'STOC_NO', 'TYPE (B/I/S)', 'ADJUST_DATE', 'TRANS_TYPE = 309', 'NOTE', 'STATUS (1/7)', 'INSERT_USER', 'INSERT_DATE', 'LAST_USER', 'LAST_DATE', 'MARK', 'VOUCHER_NO'], note: 'ADBH là điều chỉnh/thay thế tồn kho, KHÔNG phải phiếu bổ sung hao hụt.' },
      { name: 'WMS_ADJUST_STOC_D', form: 'F_WMS_Stoc_Adjust', fields: ['ADJUST_NO', 'ADJUST_SEQ', 'ITEM_NO1', 'ITEM_NO2', 'BATCH_NO1', 'BATCH_NO2', 'SHELF_NO1', 'SHELF_NO2', 'ADJUST_QTY'] },
    ],
  },
  issue: {
    title: 'Màn 4 — Phiếu xuất hàng (trả hàng / hủy)',
    tables: [
      { name: 'WMS_ISSUE_M', form: 'F_WMS_Miscellaneous_Issue / F_WMS_Production_Picking', fields: ['ISSUE_NO', 'ISSUE_TYPE', 'STATUS', 'SOURCE_NO', 'VOUCHER_NO', 'REVIEW_USER', 'REVIEW_DATE', 'INSERT_DATE', 'IN_ORG_ID', 'CREATE_TYPE'], note: 'ISSUE_TYPE thật: A, B, C, D, E (trả NCC), F (Claim), G, GS, LO, P, XS, EP — chú thích đầy đủ bị cắt, chưa xác nhận hết. Phiếu hủy dùng ISSUE_TYPE nào: CHƯA xác nhận (UI không mô phỏng hủy). STATUS 2 và 9 chưa rõ nghĩa — chỉ để lọc. STATUS 5 thật = kẹt khóa chờ SAP; luồng "chờ duyệt" là ĐỀ XUẤT.' },
      { name: 'WMS_ISSUE_D', form: 'Tác vụ soạn hàng', fields: ['ISSUE_NO', 'ISSUE_SEQ', 'ITEM_NO', 'BATCH_NO', 'LOCATION_CODE', 'OV_QTY'] },
      { name: 'WMS_STOC_LOCATION', form: 'RPT_PICK_STOCQTY', fields: ['ITEM_NO', 'BATCH_NO', 'SHELF_NO', 'STOC_QTY'], note: 'Xuất = trừ STOC_QTY ngay; hiển thị tồn trước/sau.' },
      { name: 'WMS_TO_SAP_LIST', form: 'Đồng bộ SAP', fields: ['VOUCHER_NO', 'IS_SYNC', 'SAP_MESSAGE'] },
      { name: 'WMS_APPROVAL_LOG', form: '(chưa có)', fields: ['+DOC_NO', '+DOC_TYPE', '+LEVEL', '+ACTION', '+ACTION_USER', '+ACTION_DATE', '+NOTE'], proposal: true, note: 'Bước "Gửi duyệt" và "Duyệt" là ĐỀ XUẤT MỚI.' },
    ],
  },
  vpp: {
    title: 'Phiếu VPP / hậu cần (có OA)',
    tables: [
      { name: 'T_WMS_LOGISTICS_PICK_M', form: 'F_WMS_Logistics_Issue / F_WMS_Logistics_IssueOut', fields: ['PICK_NO', 'REQ_DATE', 'ORG_ID', 'ORG_NAME', 'STOC_NO', 'STOC_NAME', 'DEPT_NO', 'DEPT_NAME', 'COSTCENTER_NO', 'COSTCENTER_NAME', 'ITEM_TYPE_NO', 'ITEM_TYPE_NAME', 'INSERT_USER_ID', 'INSERT_USER_NAME', 'INSERT_DATE', 'STATUS', 'REMARK', 'VIA_OA', 'OA_NO', 'LAST_USER', 'LAST_DATE', 'PRINT_STATUS', 'OA_DATE_TO', 'OA_DATE_FROM', 'PICK_TYPE', 'PICK_TYPE_NAME', 'OA_STATUS', 'OA_NOTE', 'APPROVER_NAME', 'CONTROLLER_NAME', 'MANAGER_NAME', 'CLOSE_USER', 'CLOSE_DATE', 'CLOSE_NOTE'], note: 'DUY NHẤT có OA. APPROVER_NAME / CONTROLLER_NAME / MANAGER_NAME / CLOSE_USER / CLOSE_NOTE / OA_NOTE đều RỖNG ở dữ liệu thật (OA không ghi tên người duyệt về MES) — UI hiển thị trống. OA_STATUS 4/5 chưa rõ nghĩa. PICK_TYPE ở bảng này: 1 = Thay thế, 2 = Cài đặt mới. "Đã duyệt" = OA_STATUS=3 AND OA_DATE_FROM IS NOT NULL. Source F_Logistics_IssueDAL.cs chưa đọc được → logic form VPP chưa kiểm tra.' },
      { name: 'T_WMS_LOGISTICS_PICK_D', form: 'F_WMS_Logistics_Issue', fields: ['PICK_NO', 'PICK_SEQ', 'ITEM_NO', 'ITEM_NAME', 'PR_UNIT', 'REQ_QTY', 'FINISH_QTY', 'NOTE'], note: 'CHỈ 8 cột — không có BATCH_NO, STOC, SO.' },
      { name: 'WMS_ISSUE_M (LO)', form: 'F_WMS_Logistics_IssueOut', fields: ['ISSUE_TYPE = LO', 'SOURCE_NO (= PICK_NO)', 'STATUS = 7'] },
    ],
  },
  approvals: {
    title: 'Hàng chờ duyệt',
    tables: [
      { name: 'WMS_APPROVAL_LOG', form: '(chưa có)', fields: ['+DOC_NO', '+DOC_TYPE (PICK|ISSUE|ADJUST|SUPPLEMENT|LOGISTICS)', '+LEVEL', '+ACTION (SUBMIT|APPROVE|REJECT)', '+ACTION_USER', '+ACTION_DATE', '+NOTE'], proposal: true, note: 'Dùng cho 4 loại phiếu không có OA. Phiếu VPP dùng OA_* thật.' },
      { name: 'T_WMS_LOGISTICS_PICK_M', form: 'OA', fields: ['STATUS', 'OA_STATUS', 'OA_DATE_TO', 'OA_DATE_FROM'], note: 'Trên màn này, nút duyệt VPP chỉ MÔ PHỎNG OA hoàn thành. Từ chối VPP bị khóa vì nghĩa OA_STATUS 4/5 chưa xác nhận.' },
    ],
  },
  waste: {
    title: 'Báo cáo hao hụt',
    tables: [
      { name: 'WMS_PICK_D', form: 'F_WMS_Production_Picking', fields: ['ITEM_NO', 'REQ_QTY', 'TRANS_REASON', 'COL5 (ART)', 'INSERT_DATE', 'IS_DELETE'], note: 'Các dòng TRANS_REASON ≠ 0000 và IS_DELETE ≠ X.' },
      { name: 'WMS_PICK_M', form: '—', fields: ['DEPT_NO'] },
      { name: 'WMS_SUPPLEMENT_M/D', form: '(chưa có)', fields: ['+DEPT_NO', '+TRANS_REASON', '+ITEM_NO', '+QTY', '+COL5'], proposal: true },
    ],
  },
  rollsim: {
    title: 'Mô phỏng phát liệu theo lô / theo cuộn',
    tables: [
      { name: 'WMS_STOC_LOCATION', form: 'Tồn theo lô + vị trí (sổ gốc)', fields: ['ORG_ID', 'STOC_NO', 'ITEM_NO', 'BATCH_NO', 'SHELF_NO', 'STOC_QTY', '+LOCK_QTY'], note: 'Cột LOCK_QTY là ĐỀ XUẤT MỚI: khoá phần nhãn cũ. Trong mô phỏng luôn bằng 0.' },
      { name: 'WMS_STOC_LABEL', form: '(chưa có — ĐỀ XUẤT MỚI)', fields: ['+LABLE_ID', '+BATCH_NO', '+LOCATION_CODE', '+REMAIN_QTY', '+RCPT_DATE', '+SOURCE_TYPE', '+STATUS', '+WORK_ZONE'], proposal: true, note: 'Tồn theo cuộn. Phần nhãn cũ còn lại không lưu: = STOC_QTY − Σ REMAIN_QTY của cuộn AVAILABLE/LOCKED/BLOCKED.' },
      { name: 'WMS_ISSUE_D', form: 'Dòng phiếu xuất', fields: ['ISSUE_NO', 'ISSUE_SEQ', 'BATCH_NO', 'LOCATION_CODE', 'OV_QTY', '+LABLE_ID'], note: 'LABLE_ID trống = phát theo lô (nhãn cũ).' },
      { name: 'T_WMS_TRANSCONFIG', form: 'Cặp mã biến động', fields: ['CODE_NO', 'TCODE_NO', 'IS_OPEN'], note: 'Phiếu lĩnh phải có TRANS_TYPE nằm trong CODE_NO với IS_OPEN = Y (301, 309 đang tắt).' },
    ],
  },
}
