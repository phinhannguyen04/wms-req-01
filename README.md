# APH WMS — Demo số hóa chứng từ kho (mock)

React 18 + Vite + Tailwind + shadcn/ui (viết tay theo style shadcn, có `components.json` để sau này chạy `npx shadcn add`) + recharts.
**Chỉ mock data trong bộ nhớ, không gọi API.** UI tiếng Việt. Tên field = tên cột Oracle MES00; mọi thứ không có trong DB được gắn nhãn **ĐỀ XUẤT MỚI**.

```bash
npm install
npm run dev      # http://localhost:5173
npm run build
```

## Cấu trúc

| File | Vai trò |
|---|---|
| `src/mockData.js` | Toàn bộ dữ liệu giả (RNG có seed) + quy tắc B9 `checkB9` / `overQtyOf` |
| `src/context/FakeDB.jsx` | Context "FakeDB": state + mọi thao tác (phát liệu, gửi duyệt/duyệt/từ chối phiếu xuất, xuất kho, ký, OA…) |
| `src/lib/domain.js` | Hàm nghiệp vụ thuần: BOM, ngưỡng bổ sung, hàng chờ duyệt, còn lại của PO 45, dữ liệu hao hụt |
| `src/sources.js` | Nội dung popup "Nguồn dữ liệu" của từng màn |
| `src/components/` | DataTable, StatusBadge, ApprovalTimeline, SlideOver, Toast, PrintQR, SourceDialog, `ui/` (shadcn) |
| `src/pages/` | Dashboard, Approvals, PickInternal, PickNew, Transfer, Supplement, IssueOut, Vpp, Waste |

Nút **Đặt lại dữ liệu** (sidebar) khôi phục mock ban đầu; reload trang cũng đặt lại.

## Ca kiểm thử được nhúng sẵn

| Ca | Ở đâu |
|---|---|
| 5 phiếu VPP STATUS 2 quá 24h | `/vpp` → tick "Chỉ quá hạn" |
| 3 dòng vượt ngưỡng B9 (1 "đã lĩnh đủ", 2 "exceeds") | `/pick` → lọc SO `1000131338` (SO của ca B9) |
| 2 dòng thiếu tồn (cảnh báo vàng) | `/pick` → cột **Tồn kho** ở chi tiết phiếu (đỏ khi tồn < còn cần phát) |
| 2 issue STATUS 5 (1 chờ duyệt, 1 đã duyệt chờ soạn/xuất) | `/issue` |
| 1 PICK_D có ALLOW_QTY = 0 (vẫn phát được) | `/pick` → phiếu có ghi chú xanh |
| 3 issue STATUS 7 chưa có VOUCHER_NO | `/issue` → tick "STATUS 7 chưa có VOUCHER_NO" |
| Lỗi "Chỉ xem xét các đơn đặt hàng mới!" | `/issue` → nút **Hợp lệ** trên phiếu STATUS 7 |
| Lỗi "Do not exceed the maximum number of orders!" | `/transfer` → nhập SL > còn lại → Tạo phiếu giao |
| Lỗi "Số lượng xuất vượt tồn kệ" | `/transfer` → dòng có ô **Tồn kệ** màu đỏ → nhập SL > tồn → Tạo phiếu giao |

## Quy trình lĩnh liệu nội bộ (cập nhật: nhu cầu từ SAP)

Giấy phiếu lãnh được ký **trước khi** sang WMS, nên WMS **không có bước tạo hay duyệt phiếu lãnh**:

1. **SAP** lập nhu cầu lãnh theo SO / lệnh sản xuất và duyệt (hiện bằng chữ ký giấy; số hóa bước này là việc phía SAP).
2. **Đồng bộ** xuống `WMS_PICK_M/D` bằng ZMM033, luôn `STATUS 7`, có `RESERVED_NO`. WMS chỉ đọc và cộng dồn `FINISH_QTY`.
3. **Kho tổng hợp** trên `/pick`: lọc theo SO (`WMS_PICK_D.COL3`), loại phiếu, bộ phận, "chỉ phiếu còn cần phát"; chi tiết phiếu có cột **Tồn kho** theo từng dòng.
4. **Thủ kho phát** (`KHO_TRAN.D`): mở phiếu → chọn cách phát (theo lô / theo cuộn) → **Phát đủ phần còn lại**. Số lượng điền sẵn = `REQ − FINISH`; B9 kiểm tra lúc phát.

Hàng chờ duyệt (`/approvals`) chỉ còn 4 loại (phiếu xuất, điều chỉnh tồn, bổ sung, VPP). Tick "Bắt buộc tách người lập / duyệt / phát" không còn áp cho phiếu lãnh.

## Quy mô mock thực tế

80 WMS_PICK_M (~238 dòng PICK_D, ~22 dòng `IS_DELETE='X'`) · 80 WMS_ISSUE_M "thường" **+ ~39 phiếu `LO` sinh kèm từ phiếu VPP** (để timeline VPP có bước "Kho phát"; tổng ~119) · 60 ADBH · 60 LG · 26 phiếu bổ sung (đề xuất) · 31 dòng PO 45.
Phân bố 60 phiếu VPP: 33 (99+OA3), 17 (7+OA3), 2 (99+OA4/5), 2 (STATUS 1), 6 (STATUS 2, trong đó 5 quá hạn) — lệch nhẹ so với tỷ lệ thật vì phải nhúng đủ 5 ca quá hạn.

## Các giả định tôi tự đặt (cần bạn xác nhận)

1. **INTERFACE_NO ↔ PICK_TYPE**: MM036H1/MM036D/MM036G1 = `PICK_TYPE 1` (lĩnh, số `C1…`), MM036H2 = `2` (trả sản xuất, số `R1…`), MM036E = `3` (số `2025…`). Câu gốc "MM036H2 trả liệu loại 1" mơ hồ.
2. **B9 trên màn 1 (chưa có PICK_NO)**: `sumFinish` tính theo `PRODUCTION_ORDER + ITEM_NO` trên mọi dòng PICK_D chưa xóa, `sumReq` = REQ_QTY của BOM. Khi kho phát (đã có PICK_NO) thì tính đúng `PICK_NO + ITEM_NO` như code WMS.
3. `OVER_RATE` được dùng như **tỷ lệ** (0.05–0.3) vì công thức gốc là `OVER_RATE * UDF02`; mô tả cột ghi "số lượng MAX" mâu thuẫn với công thức.
4. `RECV_USER/RECV_DATE` là đề xuất. Chu kỳ Hằng ngày/Hằng tuần là giả định, lọc theo `PLAN_DATE` (cột thật của `BDM_PURCHASE_ORDER_ITEM`). `TRANS_TYPE` của phiếu `GS` để trống vì chưa xác nhận mã. `TRANS_TYPE` của phiếu xuất ngoài loại A lấy ngẫu nhiên trong danh sách mã đã cho.
5. Tên DEPT 003756/003729 = "P2/P1.VĂN PHÒNG XƯỞNG" (prompt ghi "P2...", "P1...").
6. Phiếu ADJUST STATUS `1` coi là "chờ duyệt"; duyệt xong → `7` (không áp hiệu ứng lên tồn).
7. Phiếu ISSUE STATUS `5` có log `APPROVE` = "đã duyệt, có tác vụ soạn hàng" (STATUS vẫn 5 đến khi Xuất). Lưu ý STATUS 5 thật = "kẹt khóa chờ SAP".

## Chưa xác nhận (hiển thị nguyên mã / nhãn tạm trên UI)

OA_STATUS 4/5 ("OA khác") · ISSUE STATUS 2/9 (chỉ để lọc) · ISSUE_TYPE P/XS/EP · nghĩa TRANS_REASON 0033/0007/1000/0015 · ISSUE_TYPE của phiếu hủy (không mô phỏng) · logic form VPP (`F_Logistics_IssueDAL.cs` chưa đọc được). Từ chối phiếu VPP bị khóa vì lý do này.

## Bảng ánh xạ màn hình → bảng → form WMS

Cột form là **suy luận của tôi** từ tên form, cần đối chiếu với WMS thật.

| Màn hình | Bảng Oracle | Form WMS hiện có |
|---|---|---|
| Dashboard | PICK_M, ISSUE_M, ADJUST_STOC_M, T_WMS_LOGISTICS_PICK_M, (đề xuất) SUPPLEMENT_M, APPROVAL_LOG | — (tổng hợp) |
| Màn 1 · Lĩnh liệu nội bộ (`/pick`, chỉ đọc + phát) | WMS_PICK_M/D, MES010M, MES010A4, WMS_STOC_LOCATION, MMS_MATERIAL_DEFAULT_STORAGE, WMS_ISSUE_M/D, (đề xuất) WMS_APPROVAL_LOG | **F_WMS_Production_Picking**, **WMS_Pick_Auto**, **RPT_PICK_STOCQTY** |
| Màn 2 · Lĩnh liệu ngoài xưởng (`/transfer`) | BDM_PURCHASE_ORDER_M/ITEM/_D (xưởng giao = `_M.ORG_ID`, xưởng nhận = `_ITEM.ORG_ID`, `PLAN_DATE`), WMS_ISSUE_SALEORDER, WMS_ISSUE_M/D, WMS_TO_SAP_LIST, (đề xuất) RECV_USER/RECV_DATE | **F_WMS_StockMaterial_Transfer**, **F_WMS_Bottom_IssueByPickNo**, **F_WMS_Material_Receipt** |
| Màn 3 · Bất thường & bổ sung (`/supplement`) | (đề xuất) WMS_SUPPLEMENT_M/D; WMS_PICK_D.TRANS_REASON; WMS_ADJUST_STOC_M/D | **F_WMS_Stoc_Adjust** (phần ADBH) |
| Màn 4 · Phiếu xuất hàng (`/issue`) | WMS_ISSUE_M/D, WMS_STOC_LOCATION, WMS_TO_SAP_LIST, (đề xuất) WMS_APPROVAL_LOG | **F_WMS_Miscellaneous_Issue**, **F_WMS_Production_Picking**, **RPT_PICK_STOCQTY** |
| VPP / hậu cần (`/vpp`) | T_WMS_LOGISTICS_PICK_M/D, WMS_ISSUE_M (LO) | **F_WMS_Logistics_Issue**, **F_WMS_Logistics_IssueOut** |
| Hàng chờ duyệt (`/approvals`) | (đề xuất) WMS_APPROVAL_LOG + cột OA_* của VPP | — |
| Báo cáo hao hụt (`/waste`) | WMS_PICK_D, WMS_PICK_M, (đề xuất) WMS_SUPPLEMENT_M/D | — |

## Màn 2 sau khi đối chiếu code/tài liệu thiết kế WMS

- Gom nhu cầu theo **dòng kế hoạch** (PO · SEQ · PLAN_SEQ · SO), không theo dòng PO. Xưởng phát lấy từ đầu PO (`_M.ORG_ID`), xưởng nhận từ `_ITEM.ORG_ID`.
- Thêm cột **Đơn vị** và **Tồn kệ**; SL xuất mặc định = min(Còn lại, Tồn kệ), người dùng sửa theo hàng thực xuất. Chặn vượt Còn lại và vượt tồn kệ.
- Demo vẫn **gợi ý** lô/kệ (dòng tồn đầu tiên), form WMS thật bắt người dùng chọn lô, kệ, kho phát; chưa có work center (kho nhận 9998).
- Cột Đồng bộ SAP đọc `WMS_TO_SAP_LIST.IS_SYNC` theo `ISSUE_NO`, không dùng `VOUCHER_NO`.

## Lệch so với prompt gốc

- Prompt gốc nói "không thêm thư viện khác"; yêu cầu của bạn dùng shadcn nên có thêm `@radix-ui/*`, `class-variance-authority`, `clsx`, `tailwind-merge`, `tailwindcss-animate`, `lucide-react` và `qrcode.react` (QR thật cho giấy giao hàng). Tailwind dùng v3.
- Router dùng `HashRouter` để mở được từ bất kỳ static host nào.


## Mô phỏng phát liệu theo lô / theo cuộn (đề xuất)

Màn `/#/rollsim` ("Mô phỏng phát theo cuộn") chạy cùng một yêu cầu lĩnh qua hai cơ chế: FIFO theo lô (hiện tại) và nhãn cũ trước rồi cuộn theo `LABLE_ID` (sau khi quản lý theo cuộn).
Dữ liệu cuộn giả lập nằm trong `src/lib/rollSim.js`, không ghi vào kho của các màn khác. Cùng kịch bản và quy tắc với Oracle: `mock-roll-cases.sql` (bảng + case 1-7) và `mock-issue-sim.sql` (package `PKG_ISSUE_SIM`).
Kết luận chính: phát theo lô trên lô đã có cuộn làm Σ cuộn vượt tồn lô (phần nhãn cũ âm), nên chế độ phát phải chọn theo từng lô/kệ đã có cuộn hay chưa.

### Hai cách phát liệu trong luồng thật của demo (đề xuất)
Nút **Cách phát liệu** (Theo lô / Theo cuộn) xuất hiện ở 3 chỗ, dùng chung một giá trị: phát liệu theo phiếu lĩnh nội bộ (`/#/pick`), ký xuất phiếu giao liên xưởng GS (`/#/transfer`) và bước "Đã soạn → Xuất" của phiếu xuất (`/#/issue`).
- **Theo lô (hiện tại):** chỉ trừ `WMS_STOC_LOCATION`, `LABLE_ID` trống. Nếu lô đã có cuộn, cột "Sổ cuộn" ở phiếu xuất báo **LỆCH** (nhãn cũ còn lại âm).
- **Theo cuộn:** trong lô/kệ của dòng phiếu, lấy phần nhãn cũ trước rồi cuộn theo `LABLE_ID`; dòng `WMS_ISSUE_D` tách theo cuộn, cuộn lấy dở đánh dấu ✂ cần cắt.
- Dữ liệu cuộn (`db.ROLLS`) là giả lập: cứ 2 dòng tồn thì 1 dòng chia 3 cuộn (~60% tồn). Trang `/#/rollsim` vẫn dùng để so sánh hai cơ chế trên cùng một yêu cầu.
