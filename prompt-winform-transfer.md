# Prompt: màn hình "Giao liệu liên xưởng" (gom nhu cầu → phiếu giao → giấy xác nhận điện tử) — WinForms (.NET Framework)

> Dán toàn bộ nội dung dưới đây cho AI/lập trình viên. Phạm vi: **chỉ làm giao diện** + dữ liệu mock trong bộ nhớ.

---

## 1. Bối cảnh và mục tiêu

Yêu cầu nghiệp vụ ("Phiếu lĩnh liệu ngoại xưởng và phân xưởng"):
- **Hiện trạng:** xưởng đối tác gửi phiếu lĩnh liệu bằng giấy, phụ thuộc ghi chú và ký nhận viết tay.
- **Vấn đề:** thông tin giữa các nhà máy không theo thời gian thực; số viết tay mờ (ví dụ `36.203 YD` dễ đọc nhầm); khó bàn giao và đối chiếu sổ sách.
- **Tối ưu:** đưa vào một nền tảng tập trung, **gom nhu cầu theo định kỳ**, **tự động xuất giấy xác nhận giao hàng điện tử**, và **ký nhận liên nhà máy**.

Cần viết ứng dụng WinForms gồm:
1. `frmTransfer` — form chính, 2 tab: **Gom nhu cầu** (chọn dòng, tạo phiếu giao) và **Phiếu giao hàng** (danh sách).
2. `frmDeliveryNote` — **giấy xác nhận giao hàng điện tử** (xem, in, ký xuất, ký nhận).
3. `frmSignDialog` — hộp thoại nhập người ký (vì chưa có tài khoản).

Màn hình tối ưu cho **1366×768**, tự co giãn khi đổi kích thước.

## 2. Môi trường và ràng buộc kỹ thuật
- **.NET Framework 4.8** (máy dùng bản khác thì hạ xuống 4.7.2 hoặc 4.6.2; không dùng API chỉ có ở .NET Core/5+).
- **C# 7.3**: không dùng `record`, `switch expression`, `using var`, nullable reference types, `init`.
- Chỉ dùng WinForms chuẩn. **Không** dùng thư viện bên thứ ba (DevExpress, Telerik, ZXing...). In ấn dùng `PrintDocument` + `PrintPreviewDialog` có sẵn.
- Mở được bằng Visual Studio 2019/2022. Font `Segoe UI 9pt`, `AutoScaleMode = Dpi`. Chuỗi hiển thị **tiếng Việt**, file UTF-8 (có BOM).
- Tên field trong model dùng **đúng tên cột Oracle** (mục 4), không đổi tên.
- Số lượng dùng `decimal`, **không dùng `double`**. Hiển thị số theo `CultureInfo.InvariantCulture`, định dạng `#,##0.###` (dấu `,` ngăn nghìn, dấu `.` thập phân), **luôn kèm đơn vị** (`PR_UNIT`) ở nơi hiển thị số lượng (lưới, giấy in). Lý do: số như `36.203` mơ hồ (nghìn hay thập phân); đơn vị đi kèm và định dạng thống nhất giảm đọc nhầm.

## 3. Ngoài phạm vi (KHÔNG làm ở giai đoạn này)
- **Không kết nối Oracle/DB.** Dữ liệu từ lớp mock trong bộ nhớ (mục 9). Định nghĩa interface để sau thay bằng Oracle.
- **Không có tài khoản/đăng nhập/phân quyền.** Khi "ký", người dùng nhập tay một mã người ký (mục 8); không kiểm tra, không tách người lập/duyệt/phát.
- **Không xử lý SAP:** không có `INTERFACE_NO`, `VOUCHER_NO`, `WMS_TO_SAP_LIST`, cột "đồng bộ SAP". Để sẵn property trống trong model nếu cần, **không hiện trên giao diện**.
- Không làm: in tem/quét mã vạch, form Nhận liệu nhập kho (phiếu nhập `SL…/INH…`), bán thành phẩm (`MMS_TRACKOUT_LIST`), đơn công chính `0090…`.
- QR: **không** tự viết bộ sinh QR. Vẽ một **ô giữ chỗ** (hình vuông viền đen, chữ "QR") kèm payload hiển thị bên dưới; đặt sau interface `IQrRenderer` để sau thay bằng thư viện thật.

## 4. Mô hình dữ liệu (đã đối chiếu tài liệu thiết kế và comment cột Oracle)

Nhu cầu do **SAP lập** rồi đồng bộ về WMS (PO 45 / STO). WMS không tự tạo nhu cầu.

| Bảng | Vai trò | Cột dùng |
|---|---|---|
| `BDM_PURCHASE_ORDER_M` | Đầu PO. `INTERFACE_NO = 'STO'` = chuyển giao liên xưởng | `ORDER_NO`, `ORG_ID` = **xưởng GIAO** |
| `BDM_PURCHASE_ORDER_ITEM` | Dòng PO theo mã liệu | `ORDER_NO`, `ORDER_SEQ`, `ORG_ID` = **xưởng NHẬN**, `STOC_NO` = **kho nhận**, `ITEM_NO`, `PR_UNIT`, `PLAN_DATE` (kế hoạch giao), `IS_MTO` |
| `BDM_PURCHASE_ORDER_D` | Dòng kế hoạch theo SO | `ORDER_NO`, `ORDER_SEQ`, `PLAN_SEQ`, `SALES_ORDER`, `ORD_QTY` |
| `WMS_ISSUE_M` | Phiếu giao (đầu), `ISSUE_TYPE = 'GS'` | `ISSUE_NO`, `ORG_ID` = xưởng **phát**, `IN_ORG_ID` = xưởng nhận, `STOC_NO` = kho phát, `SOURCE_NO` = số PO, `STATUS`, `CREATE_TYPE`, `ISSUE_DATE`, `REMARK`, `COL3` (trạng thái in), `COL4` (mã đơn gởi hàng), `INSERT_USER/DATE`, `REVIEW_USER/DATE` ("Người duyệt/Ngày duyệt") |
| `WMS_ISSUE_D` | Dòng phiếu giao | `ISSUE_NO`, `ISSUE_SEQ`, `SOURCE_NO`, `SOURCE_SEQ`, `ITEM_NO`, `PR_UNIT`, `BATCH_NO`, `LOCATION_CODE`, `OV_QTY` |
| `WMS_ISSUE_SALEORDER` | Chia SL xuất theo SO | `ISSUE_NO`, `ISSUE_SEQ`, `PLAN_SEQ`, `SOURCE_NO`, `SOURCE_SEQ`, `SALE_ORDER`, `LOCATION_CODE`, `OV_QTY` |
| `WMS_STOC_LOCATION` | Tồn kệ ở xưởng phát | `ORG_ID`, `STOC_NO`, `ITEM_NO`, `BATCH_NO`, `SHELF_NO`, `STOC_QTY` |

Cột **đề xuất mới** (chưa có trong Oracle, gắn nhãn **ĐỀ XUẤT MỚI** trên giao diện): `RECV_USER`, `RECV_DATE` (xưởng nhận ký nhận).

### Model phẳng cho lưới gom nhu cầu: `DemandRow` (1 dòng = 1 dòng `BDM_PURCHASE_ORDER_D`)

| Property | Lấy từ | Ghi chú |
|---|---|---|
| `ORDER_NO`, `ORDER_SEQ`, `PLAN_SEQ` | `_D` | khóa của dòng |
| `ORG_ID` | `BDM_PURCHASE_ORDER_M.ORG_ID` | xưởng giao (= xưởng phát) |
| `IN_ORG_ID` | `BDM_PURCHASE_ORDER_ITEM.ORG_ID` | xưởng nhận (đặt tên `IN_ORG_ID` cho khớp `WMS_ISSUE_M`) |
| `STOC_IN` | `BDM_PURCHASE_ORDER_ITEM.STOC_NO` | kho nhận |
| `ITEM_NO`, `ITEM_NAME`, `PR_UNIT`, `IS_MTO`, `PLAN_DATE` | `_ITEM` (tên liệu: danh mục mock) | |
| `SALES_ORDER`, `ORD_QTY` | `_D` | `ORD_QTY` theo **từng SO** |

### Công thức (hàm thuần trong `TransferRules`, không phụ thuộc UI)
- **Đã xuất (`Issued`)** = Σ `WMS_ISSUE_SALEORDER.OV_QTY` của các phiếu có `WMS_ISSUE_M.STATUS = '7'`, nối theo `SOURCE_NO = ORDER_NO`, `SOURCE_SEQ = ORDER_SEQ`, `SALE_ORDER = SALES_ORDER`. **Phiếu STATUS 1 (chưa ký xuất) không được tính.**
- **Còn lại (`Remaining`)** = `ORD_QTY − Issued`.
- **`BATCH_NO` của dòng xuất** = `SALES_ORDER` nếu `IS_MTO = 'Y'`, ngược lại = `ORDER_NO`.
- **Tồn kệ (`ShelfQty`)** = `STOC_QTY` của dòng `WMS_STOC_LOCATION` khớp (`ORG_ID` xưởng giao, `ITEM_NO`, `BATCH_NO`). Nếu có nhiều kệ, demo **gợi ý kệ có tồn lớn nhất**; người dùng thật phải tự chọn lô/kệ (xem mục 5, "gợi ý").

## 5. Tab "Gom nhu cầu" — bố cục (1366×768)

```
┌ frmTransfer ─────────────────────────────────────────────────────────────────────┐
│ [Gom nhu cầu] [Phiếu giao hàng (n)]                                                │
├──────────────────────────────────────────────────────────────────────────────────┤
│ Chu kỳ gom [▼ Hằng ngày]  Xưởng phát [▼ Tất cả]  ☑ Chỉ dòng còn lại > 0  [Tìm…   ]  │
│ [Chọn hết] [Bỏ chọn] [Điền theo tồn]                                  (Fill, lưới) │
│ ─ chú thích: PLAN_DATE là cột thật; chu kỳ Hằng ngày/Hằng tuần là GIẢ ĐỊNH …       │
│ DataGridView (≥ 10 dòng nhìn thấy)                                                  │
├──────────────────────────────────────────────────────────────────────────────────┤
│ Ngày phát [dd/MM/yyyy]  Kho phát 🔒  Work center ▼ (chỉ khi kho nhận = 9998)         │
│ Ghi chú (REMARK, nhiều dòng, tối đa 200)                                            │
├──────────────────────────────────────────────────────────────────────────────────┤
│ Đã chọn: n dòng | Lỗi: n | Tồn thấp: n              [Tạo phiếu giao (n)] [Đóng]     │
├──────────────────────────────────────────────────────────────────────────────────┤
│ StatusStrip                                                                         │
└──────────────────────────────────────────────────────────────────────────────────┘
```

### Cách co giãn (bắt buộc)
- `TabControl` `Dock = Fill`. Mỗi tab dùng `TableLayoutPanel` 1 cột; hàng lưới `Percent 100`, các hàng còn lại `AutoSize`.
- **Cấm đặt `Location`/`Size` tuyệt đối** cho control con; chỉ `Dock`, `Anchor`, `TableLayoutPanel`.
- `MinimumSize = 1024×600`, `StartPosition = CenterScreen`.
- Lưới: `Dock = Fill`, `AutoSizeColumnsMode = None`, cột số/mã đặt `Width` cố định; riêng **Tên liệu** `AutoSizeMode = Fill`. Hẹp thì hiện thanh cuộn ngang, không bóp cột số. `DoubleBuffered = true` (reflection). `Frozen` 3 cột đầu.
- Kiểm tra ở 1366×768 (100% và 125% DPI), 1920×1080 và kéo nhỏ đến `MinimumSize`.

### Lưới gom nhu cầu — cột

| # | Cột | Field | Sửa? | Căn lề |
|---|---|---|---|---|
| 1 | ☑ | `Chosen` | Có | giữa |
| 2 | Xưởng phát (`PO_M.ORG_ID`) | `ORG_ID` + tên | Không | trái |
| 3 | Xưởng nhận (`PO_ITEM.ORG_ID`) | `IN_ORG_ID` + tên | Không | trái |
| 4 | PO 45 · SEQ (dòng nhỏ: `PLAN_SEQ n`) | `ORDER_NO`, `ORDER_SEQ`, `PLAN_SEQ` | Không | trái |
| 5 | Mã liệu / Tên liệu | `ITEM_NO`, `ITEM_NAME` | Không | trái |
| 6 | Đơn vị | `PR_UNIT` | Không | giữa |
| 7 | SALES_ORDER | `SALES_ORDER` | Không | trái |
| 8 | Kế hoạch giao (`PLAN_DATE`) | `PLAN_DATE` | Không | giữa |
| 9 | ORD_QTY | `ORD_QTY` | Không | phải, 3 số lẻ |
| 10 | OV_QTY đã xuất | `Issued` | Không | phải |
| 11 | **Còn lại** (in đậm) | `Remaining` | Không | phải |
| 12 | Tồn kệ (dòng nhỏ: kệ · lô) | `ShelfQty`, `SHELF_NO`, `BATCH_NO` | Không | phải |
| 13 | **SL xuất thực tế** | `Qty` | **Có (chỉ ô này)** | phải |

- Các cột chỉ-đọc nền xám rất nhạt; ô **SL xuất thực tế** nền trắng.
- **Lọc chu kỳ:** Hằng ngày = `PLAN_DATE ≤ hôm nay`; Hằng tuần = `PLAN_DATE ≤ hôm nay + 6 ngày`. Đặt hai hằng này trong một class cấu hình để dễ đổi (chu kỳ là **giả định**, chưa chốt với nghiệp vụ).
- **Mặc định khi tick** một dòng: `Qty = min(Remaining, ShelfQty)`. Đây chỉ là gợi ý; người dùng sửa theo hàng thực xuất. **Điền theo tồn** gán lại mặc định cho các dòng đang tick. **Chọn hết** chỉ tick các dòng `Remaining > 0`.
- Ô `Qty` chỉ nhận số ≥ 0, tối đa 3 số lẻ; chặn ký tự khác ngay khi gõ (`EditingControlShowing`).
- Tô màu cả dòng:
  - 🔴 đỏ nhạt: `Qty > Remaining` hoặc `Qty > ShelfQty` (**chặn tạo phiếu**).
  - 🟡 vàng nhạt: `ShelfQty < Remaining` (cảnh báo, chưa chặn nếu `Qty ≤ ShelfQty`).
  - ⚪ chữ xám, khóa ô tick: `Remaining = 0`.
- Lọc/tìm chỉ **ẩn/hiện dòng**, không mất trạng thái đã tick và đã nhập `Qty`.

## 6. Quy tắc tạo phiếu giao

Nút **Tạo phiếu giao** chỉ bật khi ≥ 1 dòng tick, mọi dòng tick có `Qty > 0`, không dòng nào đỏ, và (nếu kho nhận = `9998`) đã chọn Work center. Nút tắt phải có `ToolTip` nêu lý do.

Kiểm tra từng dòng, theo thứ tự, thông báo lỗi **đúng nguyên văn**:
1. `Qty ≤ 0` hoặc `Qty > Remaining` → `Do not exceed the maximum number of orders!`
2. `Qty > ShelfQty` → `Số lượng xuất vượt tồn kệ: {ITEM_NO} / {BATCH_NO} / {SHELF_NO} (tồn {x}, xuất {y}).`
3. Kho nhận = `9998` mà chưa chọn Work center → `Please select a work center!`

Khi hợp lệ, **gom theo `ORDER_NO`: mỗi PO ra một phiếu**. Mỗi phiếu ghi (vào mock):
- `WMS_ISSUE_M`: `ISSUE_NO` = `OUTH` + 8 chữ số tăng dần; `ISSUE_TYPE = 'GS'`; `STATUS = '1'`; `CREATE_TYPE = 'B'`; `ORG_ID` = xưởng giao; `IN_ORG_ID` = xưởng nhận; `STOC_NO` = kho phát của dòng đầu; `SOURCE_NO` = `ORDER_NO`; `ISSUE_DATE` = Ngày phát; `REMARK`; `COL3 = 'N'`; `COL4` = 8 chữ số ngẫu nhiên; `INSERT_DATE = now`; `TRANS_TYPE` **để trống** (mã chưa xác nhận, không tự đặt).
- `WMS_ISSUE_D` mỗi dòng: `ISSUE_SEQ` 1..n, `SOURCE_NO`, `SOURCE_SEQ = ORDER_SEQ`, `ITEM_NO`, `PR_UNIT`, `BATCH_NO` (theo `IS_MTO`), `LOCATION_CODE` = kệ gợi ý, `OV_QTY = Qty`.
- `WMS_ISSUE_SALEORDER` mỗi dòng: `ISSUE_NO`, `ISSUE_SEQ`, `PLAN_SEQ`, `SOURCE_NO`, `SOURCE_SEQ`, `SALE_ORDER = SALES_ORDER`, `LOCATION_CODE`, `OV_QTY`.

Sau khi tạo: hiện "Đã tạo OUTH… (GS · STATUS 1)", bỏ tick, tính lại `Remaining` (STATUS 1 **chưa** trừ), chuyển sang tab Phiếu giao và chọn phiếu mới.

> Ghi chú cho người đọc code: demo **tự gợi ý** lô/kệ. Form WMS thật bắt người dùng chọn lô, kệ và kho phát. Để sẵn `IShelfPicker` (mặc định trả kệ tồn lớn nhất) để sau thêm hộp thoại chọn kệ mà không sửa form.

## 7. Tab "Phiếu giao hàng"

`DataGridView` chỉ đọc, `Dock = Fill`, sắp xếp mặc định `INSERT_DATE` giảm dần, ô tìm nhanh theo `ISSUE_NO`/PO/`COL4`. Nhấp đúp một dòng (hoặc `Enter`) mở `frmDeliveryNote`.

| Cột | Field | Ghi chú |
|---|---|---|
| ISSUE_NO | `ISSUE_NO` | |
| STATUS | `STATUS` | nhãn "Mới" (1), "Hiệu lực" (7) là diễn giải của app, comment cột chưa liệt kê mã |
| Phát → Nhận | `ORG_ID → IN_ORG_ID` | |
| PO (SOURCE_NO) | `SOURCE_NO` | |
| Số giao hàng (COL4) | `COL4` | |
| CREATE_TYPE | `CREATE_TYPE` | A quét / B thủ công / C hệ thống |
| **Người duyệt / ký xuất** (`REVIEW_USER`) | `REVIEW_USER` + `REVIEW_DATE` | tên cột thật là "Người duyệt"; chưa khẳng định nghĩa "ký xuất" |
| Bên nhận ký **ĐỀ XUẤT MỚI** | `RECV_USER` + `RECV_DATE` | |
| INSERT_DATE | `INSERT_DATE` | |

Không có cột SAP.

## 8. Giấy xác nhận giao hàng điện tử (`frmDeliveryNote`) và ký

Dạng hộp thoại modal, ~900×700, tự co giãn. Gồm:
- **Khối đầu:** Xưởng phát (`ORG_ID` + tên), Xưởng nhận (`IN_ORG_ID` + tên), Số giao hàng (`COL4`), PO (`SOURCE_NO`), Kho phát (`STOC_NO`), Ngày lập (`INSERT_DATE`). Bên phải: ô giữ chỗ QR, payload hiển thị bên dưới: `GH:{COL4}|{ISSUE_NO}`.
- **Bảng dòng:** SEQ, Mã liệu + tên, BATCH_NO, LOCATION_CODE, **OV_QTY**, **Đơn vị**. Cột số lượng **chữ đậm, cỡ lớn hơn** để khó đọc nhầm.
- **Hai khung chữ ký cạnh nhau:**
  - "Xưởng phát — duyệt / ký xuất": `REVIEW_USER` / `REVIEW_DATE` (cột thật).
  - "Xưởng nhận — ký nhận" gắn nhãn **ĐỀ XUẤT MỚI**: `RECV_USER` / `RECV_DATE`.
  - Chưa ký thì hiện "Chưa ký" trong khung nét đứt.
- **Nút** (có điều kiện):
  - **In giấy giao hàng** — luôn có. Dùng `PrintDocument` + `PrintPreviewDialog`, khổ A4 dọc, bố cục như trên, in cả hai khung chữ ký (chưa ký thì để khung trống cho ký tay). Sau khi in thành công, đặt `COL3 = 'Y'` (trạng thái in).
  - **Xưởng phát ký xuất** — khi `STATUS = '1'`. Mở `frmSignDialog` (nhập mã người ký, bắt buộc, ≥ 2 ký tự). Thực hiện: **trừ tồn kệ** (`STOC_QTY −= OV_QTY` ở từng dòng; thiếu tồn thì báo `Không đủ tồn: {ITEM_NO} / {BATCH_NO} / {SHELF_NO} (tồn x, cần y)` và **không đổi trạng thái**), rồi `STATUS = '7'`, `REVIEW_USER = mã nhập`, `REVIEW_DATE = now`. Từ lúc này phiếu mới được tính vào `Issued`.
  - **Xưởng nhận ký nhận** — khi `STATUS = '7'` và chưa có `RECV_USER`. Nếu `STATUS = '1'` thì nút bị tắt, `ToolTip`: "Xưởng phát chưa ký xuất" (xưởng nhận không được nhận hàng mà phía phát chưa chốt).
  - **Đóng**.

Vì chưa có tài khoản, `frmSignDialog` là ô nhập tự do; **không** kiểm tra danh tính hay tách người ký. Ghi chú nhỏ trên hộp thoại: "Tạm thời nhập mã người ký; sẽ thay bằng tài khoản sau".

## 9. Dữ liệu mock và interface

```csharp
public interface ITransferDataSource
{
    IList<DemandRow> GetDemandRows();                        // 1 dòng = 1 dòng BDM_PURCHASE_ORDER_D (kèm cột từ _M/_ITEM)
    IList<IssueHeader> GetIssues();                          // WMS_ISSUE_M, ISSUE_TYPE = 'GS'
    IList<IssueLine> GetIssueLines(string issueNo);          // WMS_ISSUE_D
    IList<IssueSaleOrder> GetIssueSaleOrders();              // WMS_ISSUE_SALEORDER (toàn bộ, để tính Issued)
    ShelfStock FindShelf(string orgId, string itemNo, string batchNo);   // null nếu không có
    IList<Option> GetOrgs();                                 // mã xưởng + tên
    IList<Option> GetWorkCenters();
    string CreateDelivery(DeliveryHeaderInput header, IList<DeliveryLineInput> lines); // trả ISSUE_NO; lỗi: ném DeliveryException(message)
    void SignSender(string issueNo, string signer);
    void SignReceiver(string issueNo, string signer);
}
```

Danh mục xưởng: `4001 APH Footwear`, `4002 APH Bottom`, `4011 MEGA`, `4021 TERA`. Work center: `WC01 · Dán đế`, `WC02 · May mũi`.

### Dữ liệu mẫu (đặt ngày theo `DateTime.Today`; `Issued` phải **tính ra** từ các phiếu mẫu bên dưới, không gán cứng)

| # | PO · SEQ · PLAN | Giao → Nhận | Kho nhận | Mã liệu · Tên · ĐV | MTO | SO | `PLAN_DATE` | `ORD_QTY` | Issued | Tồn kệ | Kỳ vọng |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 4530280589 · 10 · 1 | 4002 → 4001 | 1000 | 3100963169 · Dây viền Binding 10mm · M | Y | 1032778394 | hôm nay | 133.569 | 64.706 | 120 (C-02-03) | ✅ Còn lại 68.863; mặc định 68.863 |
| 2 | 4530280589 · 20 · 1 | 4002 → 4001 | 1000 | 3117406078 · Lót giày EVA 3mm · PR | Y | 1040221509 | hôm nay | 142.915 | 47.492 | 200 (C-03-04) | ✅ Còn lại 95.423 |
| 3 | 4530280589 · 20 · 2 | 4002 → 4001 | 1000 | 3117406078 · Lót giày EVA 3mm · PR | Y | 1087805918 | hôm nay | 142.915 | 0 | **60** (C-05-01) | 🟡 tồn < còn lại; mặc định = 60; nhập 100 → 🔴 `vượt tồn kệ` |
| 4 | 4549541179 · 10 · 1 | 4021 → 4001 | 1000 | 3188488841 · Vải dệt kim Flyknit xanh · M | Y | 1023347947 | hôm qua | 94.838 | 94.838 | 150 | ⚪ Còn lại 0: ẩn khi bật "Chỉ dòng còn lại > 0", xám khi tắt |
| 5 | 4576183971 · 10 · 1 | 4011 → 4001 | 1000 | 3199524762 · Tem hologram chống giả · PC | **N** | 1097372626 | hôm nay | 53.803 | 0 | 53.803 | ✅ `BATCH_NO` = số PO `4576183971` (không phải SO). Có phiếu STATUS 1 (xem dưới) nhưng **Còn lại vẫn 53.803** |
| 6 | 4584521281 · 10 · 1 | 4002 → 4001 | 1000 | 3180220061 · Vải lót Tricot xám · M | Y | 1000131338 | hôm nay + 3 | 45.37 | 0 | 45.37 | Chỉ hiện ở chu kỳ **Hằng tuần** |
| 7 | 4528141937 · 30 · 1 | 4021 → 4001 | 1000 | 3188036233 · Da PU lót mũi · M2 | Y | 1023347947 | hôm nay + 10 | 210.141 | 0 | 210.141 | Không hiện ở cả hai chu kỳ |
| 8 | 4500843069 · 30 · 1 | 4011 → 4002 | **9998** | L4405155 · Đế EVA phylon · PR | Y | 1000360321 | hôm nay | 630 | 0 | 700 | ✅ Kho nhận 9998 → **bắt buộc Work center** (xưởng nhận khác 4001) |

Phiếu giao mẫu (để tính `Issued` và để tab 2 có dữ liệu):
- `OUTH24297263` · PO `4530280589` · 4002 → 4001 · **STATUS 7** · đã ký xuất · chưa ký nhận · 2 dòng: (SEQ 10 · PLAN 1 · 64.706) và (SEQ 20 · PLAN 1 · 47.492).
- `OUTH24297258` · PO `4549541179` · 4021 → 4001 · **STATUS 7** · đã ký xuất **và** ký nhận · 1 dòng: (SEQ 10 · PLAN 1 · 94.838).
- `OUTH24297264` · PO `4576183971` · 4011 → 4001 · **STATUS 1** · chưa ký · 1 dòng: (SEQ 10 · PLAN 1 · 20) — chứng minh STATUS 1 **không** trừ Còn lại.

## 10. Bàn phím và trải nghiệm
- `Enter` ở ô tìm = Tìm. `F5` = nạp lại. `Ctrl+S` không dùng. `Esc` = Đóng (hỏi nếu có dòng đã tick/đã nhập `Qty` chưa tạo phiếu).
- `TabIndex` đúng thứ tự: chu kỳ → xưởng phát → tìm → lưới → Ngày phát → Work center → Ghi chú → Tạo phiếu giao.
- Trong lưới: `Space` tick/bỏ tick; `Tab` nhảy sang ô `Qty` của dòng kế tiếp.
- Lỗi nhập dùng `ErrorProvider`/`StatusStrip`; hạn chế `MessageBox` (chỉ dùng để xác nhận tạo phiếu, xác nhận thoát và báo lỗi nguyên văn ở mục 6).
- Đổi **Chu kỳ gom** hoặc **Xưởng phát** khi đang có dòng tick: giữ nguyên các dòng vẫn còn hiển thị; dòng bị ẩn thì bỏ tick (hiện thông báo ở StatusStrip).

## 11. Cấu trúc file cần giao

```
WmsTransfer/
 ├─ WmsTransfer.csproj
 ├─ Program.cs                       // mở frmTransfer để chạy thử độc lập
 ├─ Forms/frmTransfer.cs (+ .Designer.cs)
 ├─ Forms/frmDeliveryNote.cs (+ .Designer.cs)
 ├─ Forms/frmSignDialog.cs (+ .Designer.cs)
 ├─ Models/DemandRow.cs, IssueHeader.cs, IssueLine.cs, IssueSaleOrder.cs, ShelfStock.cs, Option.cs
 ├─ Rules/TransferRules.cs           // Issued, Remaining, BatchOf, ValidateLine, GroupByPo (hàm thuần)
 ├─ Printing/DeliveryNotePrinter.cs  // PrintDocument; IQrRenderer + PlaceholderQrRenderer
 └─ Data/ITransferDataSource.cs + MockTransferDataSource.cs + IShelfPicker.cs
```
Logic nghiệp vụ nằm trong `TransferRules` và `MockTransferDataSource`, **không** viết trong code-behind.

## 12. Tiêu chí nghiệm thu
1. Build sạch, không cảnh báo, chạy trên Windows với .NET Framework 4.8.
2. Ở 1366×768 nhìn thấy đủ các vùng của tab Gom nhu cầu, **không** có thanh cuộn của form; lưới ≥ 10 dòng. Kéo giãn/thu nhỏ không control nào bị cắt hoặc chồng.
3. 8 dòng mẫu ở mục 9 cho đúng kết quả mong đợi (màu, `Remaining`, mặc định `Qty`, hiện/ẩn theo chu kỳ, `BATCH_NO`, Work center).
4. Nhập `Qty > Remaining` → đúng thông báo `Do not exceed the maximum number of orders!`; `Qty > ShelfQty` → đúng thông báo vượt tồn kệ; không văng exception.
5. Tạo phiếu từ 2 dòng thuộc 2 PO khác nhau → ra **2 phiếu**, mỗi phiếu đủ `WMS_ISSUE_M/D/SALEORDER` đúng khóa ở mục 6. Sau khi tạo, `Remaining` **không đổi** (STATUS 1); sau khi **ký xuất** mới giảm đúng bằng `Qty`, đồng thời tồn kệ giảm.
6. Nút **Xưởng nhận ký nhận** bị tắt khi phiếu chưa ký xuất (có tooltip lý do). Ký nhận xong, cột "Bên nhận ký" hiện người ký và ngày giờ.
7. Giấy giao hàng in thử (PrintPreview) hiện đủ khối đầu, bảng dòng có **đơn vị**, ô QR giữ chỗ, hai khung chữ ký; số lượng in đậm.
8. Không có chỗ nào tham chiếu tài khoản người dùng, Oracle hay SAP; không có cột/nút "đồng bộ SAP".

## 13. Điểm cần xác nhận lại với tôi nếu mơ hồ
- Phiên bản .NET Framework thật (mặc định 4.8).
- Chu kỳ gom thật (Hằng ngày/Hằng tuần/theo ca) và ai duyệt danh sách đã gom; hiện là giả định cấu hình được.
- `TRANS_TYPE` của phiếu `GS` (tài liệu nói 311 hoặc 641/541) — tạm để trống.
- Ý nghĩa "ký xuất" so với `REVIEW_USER` ("Người duyệt").
- Chữ ký nhận điện tử thay hay chạy song song với form Nhận liệu nhập kho; cột `RECV_USER/RECV_DATE` hay bảng mới.
- Có cần trừ cả phiếu STATUS 1 vào `Còn lại` (giữ chỗ) để tránh hai người cùng tạo phiếu cho một dòng PO không; hiện theo form WMS thật chỉ tính STATUS 7.
- Mã QR thật (thư viện nào) và payload cuối cùng.
