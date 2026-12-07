# Quy trình lĩnh liệu — hiện trạng, điểm giao với SAP, và dữ liệu mock

Tài liệu này mô tả **quy trình lĩnh liệu hiện tại** (trước khi số hóa), phần **tương tác với SAP**, và cách dữ liệu mock trong Oracle ([mock-test-data.sql](mock-test-data.sql)) phản ánh quy trình đó.
Quy trình đề xuất của app demo xem [README.md](README.md).

> **Cách đọc mức độ chắc chắn**
> - **[Xác nhận]**: có trong tài liệu dự án bạn đưa (ảnh "Số hóa chứng từ"), hoặc là tên cột/comment cột thật của Oracle MES00.
> - **[Suy ra]**: tôi suy từ cấu trúc bảng và dữ liệu mock; chưa được người nắm hệ thống xác nhận.
> - **[Chưa biết]**: cần hỏi IT/SAP.

---

## 1. Quy trình lĩnh liệu nội bộ xưởng hiện tại (chưa số hóa)

**[Xác nhận]** theo tài liệu dự án:

> *"Mỗi xưởng một định dạng khác nhau; in giấy từ SAP rồi chạy phiếu xin chữ ký thủ công, sau đó chuyển đến kho tra cứu vật tư bằng tay."*
> *Vấn đề: mỗi tháng hàng nghìn phiếu, có rủi ro soi sót do nhập liệu lần hai bằng tay, không truy vết được tiến độ của từng tâm làm việc.*

Diễn giải thành các bước:

| # | Bước | Ai | Hệ thống | Mức chắc chắn |
|---|---|---|---|---|
| 1 | Có lệnh sản xuất / nhu cầu vật liệu cho một SO. SAP tạo **đơn dự trữ** (reservation) và **phiếu lĩnh** | SAP | **SAP** | [Suy ra] |
| 2 | SAP đẩy phiếu xuống WMS/MES qua giao diện `MM036*` → ghi vào `WMS_PICK_M` / `WMS_PICK_D` với `STATUS = 7` | Tự động | **SAP → WMS** | [Suy ra] từ `INTERFACE_NO` |
| 3 | **In phiếu từ SAP** ra giấy; mỗi xưởng dùng một định dạng riêng | Xưởng | SAP / giấy | [Xác nhận] |
| 4 | **Xin chữ ký thủ công** của cấp quản lý trên giấy | Xưởng, quản lý | Giấy | [Xác nhận] |
| 5 | Mang giấy đến kho; thủ kho **tra cứu vật tư bằng tay** (tồn, vị trí kệ) | Thủ kho | Giấy + tra tay | [Xác nhận] |
| 6 | Thủ kho soạn và phát liệu; ghi số lượng thực phát (`FINISH_QTY`) | Thủ kho | WMS | [Suy ra] |
| 7 | Phiếu xuất (`WMS_ISSUE_M`/`_D`) được đẩy lên SAP qua hàng đợi `WMS_TO_SAP_LIST` để **trừ tồn bên SAP** | WMS → SAP | **WMS → SAP** | [Suy ra] |
| 8 | SAP trả số chứng từ (`SAP_DELIVERY_NO`) và trạng thái (`SAP_STATUS`) | SAP | **SAP → WMS** | [Suy ra] |

### Điểm đáng chú ý của hiện trạng
- **Nguồn gốc phiếu là SAP, không phải WMS.** Cột `INTERFACE_NO` (comment: "Mã giao diện chuyển lên SAP") luôn có giá trị `MM036*` trong dữ liệu thật, và `STATUS` luôn là `7`. WMS hiện chỉ *nhận* phiếu rồi phát liệu; việc "xin duyệt" diễn ra **ngoài hệ thống, trên giấy**.
- **Không có bước duyệt điện tử [Suy ra].** Trong các bảng đã biết (`WMS_PICK_M`/`_D`) không có cột người duyệt/ngày duyệt; việc duyệt nằm trên giấy. Điều này khớp với ý "không truy vết được tiến độ" trong tài liệu dự án.
- **Kiểm soát số lượng nằm ở lúc phát (quy tắc B9)**, xem mục 4.

---

## 2. Tương tác với SAP — chi tiết

### 2.1. Hai chiều dữ liệu

```
          (1) phiếu lĩnh + đơn dự trữ
  SAP ───────────────────────────────────► WMS_PICK_M / WMS_PICK_D
   ▲        INTERFACE_NO = MM036*            RESERVED_NO, RESERVED_SEQ
   │
   │      (2) phiếu xuất sau khi phát liệu
   └─────────────────────────────────────── WMS_ISSUE_M/_D ──► WMS_TO_SAP_LIST
          SAP trả SAP_DELIVERY_NO + SAP_STATUS
```

| Chiều | Bảng/cột | Ý nghĩa | Mức chắc chắn |
|---|---|---|---|
| SAP → WMS | `WMS_PICK_M.INTERFACE_NO` | "Mã giao diện chuyển lên SAP" (comment thật) | [Xác nhận] tên cột; hướng [Suy ra] |
| SAP → WMS | `WMS_PICK_D.RESERVED_NO`, `RESERVED_SEQ` | Mã đơn dự trữ / số dòng đơn dự trữ | [Xác nhận] |
| SAP → WMS | `WMS_PICK_D.SAP_SYNC_DATE`, `MES010M.SAP_SYNC_DATE` | "Thời gian phân phát cuối cùng của SAP" | [Xác nhận] |
| SAP → WMS | `MES010A4.RESERVED_LINENO` | Số dòng dự lưu của BOM | [Xác nhận] |
| WMS → SAP | `WMS_TO_SAP_LIST` | Hàng đợi chứng từ đẩy lên SAP | [Xác nhận] |
| SAP → WMS | `WMS_TO_SAP_LIST.SAP_DELIVERY_NO`, `SAP_YEAR` | Số + năm chứng từ SAP trả về | [Xác nhận] |

### 2.2. Các trạng thái đồng bộ trong `WMS_TO_SAP_LIST`

| Cột | Giá trị | Nghĩa (comment thật) |
|---|---|---|
| `IS_SYNC` | `N` | Không đồng bộ / chưa đồng bộ |
| | `S` | Đồng bộ thành công |
| | `I` | Không xử lý |
| | `E` | (lỗi — **[Suy ra]**, có trong dữ liệu mock nhưng comment không liệt kê) |
| `SAP_STATUS` | `S` / `E` | Trạng thái check đơn SAP: thành công / lỗi **[Suy ra]** |
| `SAP_MESSAGE`, `SYNC_MESSAGE` | text | Phản hồi của SAP / của bước đồng bộ |
| `VOUCHER_NO` | | "Chứng nhận tham khảo" — số phiếu gốc của WMS (ví dụ `OUTH…`, `INH…`, `ADBH…`) |

### 2.3. Mã giao diện `MM036*` đang có trong dữ liệu mock

Phân bố theo `WMS_PICK_M` (800 phiếu):

| `INTERFACE_NO` | `TRANS_TYPE` | `PICK_TYPE` | Số phiếu | Ghi chú |
|---|---|---|---|---|
| `MM036H1` | **261** | 1 | 240 | **Lĩnh cho lệnh sản xuất — đây là loại phiếu của "lĩnh liệu nội bộ xưởng"** |
| `MM036H1` | 262 | 2 | 48 | Trả liệu về kho (đảo của 261) |
| `MM036H1` | Z61 | 1 | 80 | |
| `MM036D` | 541 | 1 | 144 | |
| `MM036E` | 542 | 3 | 32 | Trả liệu thu mua ngoài |
| `MM036G1` | 201, Z01, Z02, Z09, Z51, Z63, Z81 | 1 | 208 | |
| `MM036H2` | Z31, Z33 | 1 | 48 | |

- `PICK_TYPE`: 1 = đơn lĩnh liệu, 2 = đơn trả liệu sản xuất, 3 = trả liệu thu mua ngoài (comment thật) **[Xác nhận]**.
- Các mã `TRANS_TYPE` kiểu `261/262/541/542/201` giống **movement type của SAP MM** (261 = xuất cho lệnh sản xuất, 262 = đảo 261…) **[Suy ra]**; các mã `Z..` là mã tùy biến của công ty, chưa biết nghĩa.
- Việc gán `INTERFACE_NO` ↔ `PICK_TYPE` trong mock là **giả định** (xem mục "Các giả định" trong README.md).

### 2.4. Lĩnh liệu đề xuất (app demo) thay đổi gì?

Giấy được ký **trước** khi phiếu sang `WMS_PICK_M/D`, nên WMS không thêm lớp duyệt (không cần `WMS_PICK_APPROVAL`, không chặn phát theo trạng thái duyệt).

| Bước | Hiện trạng | Đề xuất | Tương tác SAP |
|---|---|---|---|
| Lập nhu cầu theo SO | SAP tạo, in giấy | **Phía SAP**: lập và duyệt điện tử thay chữ ký giấy (cần bộ phận SAP xác nhận khả năng) | Có — ngoài phạm vi WMS |
| Duyệt | Ký tay trên giấy, trước khi sang WMS | Như trên, trên SAP | Có |
| Nhận đơn | ZMM033 → `WMS_PICK_M/D` (STATUS 7) | Giữ nguyên | Giữ nguyên |
| Tra theo SO + tồn kho | Kho tra tay | Màn `/pick` chỉ đọc: lọc SO, cột Tồn kho, "còn cần phát" | Không |
| Phát liệu | Thủ kho nhập lô/kệ | Một chạm "Phát đủ phần còn lại"; chọn theo lô / theo cuộn; B9 vẫn kiểm | Không đổi (post bằng `RESERVED_NO`) |
| Trừ tồn SAP | Qua `WMS_TO_SAP_LIST` | Giữ nguyên | Có, như hiện trạng |

### 2.5. ⚠ Rủi ro lớn nhất — **[Chưa biết]**

Phiếu lĩnh do **SAP đẩy xuống** luôn có **đơn dự trữ** (`RESERVED_NO`). Phiếu do **xưởng tự lập trong WMS** thì **không có**.

> **SAP có chấp nhận chứng từ xuất kho `261` khi không có số đơn dự trữ hay không?**

- Nếu **có** → đề xuất "không giấy" đi được trọn vẹn.
- Nếu **không** → WMS phải tạo đơn dự trữ bên SAP ngay lúc lập phiếu; "hoàn toàn không giấy" cần thêm một bước tương tác SAP (API/interface tạo reservation).

**Cách kiểm chứng nhanh trên DB thật** (không cần hỏi ai):
```sql
-- Có dòng nào đẩy SAP thành công mà RESERVED_NO rỗng không?
SELECT SAP_STATUS,
       COUNT(*)                                          AS tong,
       SUM(CASE WHEN RESERVED_NO IS NULL THEN 1 ELSE 0 END) AS khong_co_dat_truoc
FROM   WMS_TO_SAP_LIST
WHERE  TRANS_TYPE = '261'
GROUP  BY SAP_STATUS;
```
Nếu có dòng `SAP_STATUS = 'S'` với `RESERVED_NO` rỗng ⇒ SAP **không bắt buộc**.

> Trong **mock**, `WMS_PICK_D.RESERVED_NO` rỗng ở 186/2000 dòng (~9%) — con số này do script sinh ngẫu nhiên (`chance(10)`), **không phản ánh thực tế**, không dùng để kết luận.

Hai câu hỏi cho bộ phận SAP/IT:
1. Chứng từ xuất `261` có bắt buộc số đơn dự trữ không?
2. Nếu có, WMS có API/interface nào để tạo đơn dự trữ không?

---

## 3. Dữ liệu nguồn của một phiếu lĩnh (khi nối với Oracle)

| Phần của phiếu | Bảng.cột | Ghi chú |
|---|---|---|
| SO → lệnh sản xuất | `MES010M.SALES_ORDER` → `MES010M.PRODUCTION_ORDER` | |
| Size | `MES010M.MATERIAL_SPECIFICATIONS` | |
| Vật liệu của lệnh SX (BOM) | `MES010A4.MATERIAL_NO2` / `MATERIAL_NAME2` | Cặp **không có số 2** là thành phẩm/BTP, **không phải** vật liệu |
| Định mức 1 đơn vị | `MES010A4.QTY` ("Lượng sử dụng") | |
| **Số cần lĩnh (`REQ_QTY`)** | `MES010A4.QTY2` ("Số lượng cần lĩnh") | = `QTY` × `MES010M.QTY` trong mock |
| Số đã lĩnh | `MES010A4.QTY3` hoặc `SUM(WMS_PICK_D.FINISH_QTY)` | **[Chưa biết]** nguồn nào hệ thống thật dùng |
| Ngưỡng vượt | `MMS_MATERIAL_DEFAULT_STORAGE.UDF01/UDF02/OVER_RATE` | |
| Tồn kho | `WMS_STOC_LOCATION` (`STOC_NO`, `BATCH_NO`, `STOC_QTY`) | |
| Đầu phiếu | `WMS_PICK_M` (`STOC_NO`, `DEPT_NO`, `COST_CENTER`, `REQ_DATE`, `TRANS_TYPE`, `REMARK`) | |
| Dòng phiếu | `WMS_PICK_D` (`ITEM_NO`, `REQ_QTY`, `ALLOW_QTY`, `FINISH_QTY`, `TRANS_REASON`, `RESERVED_NO`…) | |
| Danh mục bộ phận | `BASE005M` (`DEPARTMENT_CODE`, `DEP_SAP`, `FACTORY_SAP`) | **Mới có trong mock** (phần B) |
| Danh mục nhà máy | `BASE001M` (`ORG_CODE`, `ORG_NAME`) | **Mới có trong mock** (phần B) |
| Danh mục kho/kệ | `MMS_WAREHOUSE_MANAGE`, `MMS_WAREHOUSE_SHELF_MANAGE`, `MMS_WAREHOUSE_KIND` | **Mới có trong mock** (phần B) |

`BASE005M.DEP_SAP` / `FACTORY_SAP` là **mã bộ phận/nhà máy theo SAP** — `WMS_PICK_M.DEPT_NO` khớp với `DEP_SAP`, `ORG_ID` khớp `FACTORY_SAP`. Đây là chỗ WMS ánh xạ danh mục nội bộ sang mã SAP.

---

## 4. Công thức kiểm soát số lượng lúc lĩnh (quy tắc B9)

```
REQ_QTY    = MES010A4.QTY2
FINISH_QTY = SUM(WMS_PICK_D.FINISH_QTY)  theo PRODUCTION_ORDER + ITEM_NO, bỏ IS_DELETE='X'
OVER_QTY   = (UDF01 = 'Y') ? OVER_RATE × UDF02 : 0

(a) FINISH_QTY >= REQ_QTY                     → chặn: "đã lĩnh đủ, không được lĩnh lại"
(b) FINISH_QTY + itemQty > REQ_QTY + OVER_QTY → chặn: "exceeds"

Tối đa lĩnh được = REQ_QTY + OVER_QTY − FINISH_QTY
```
Tồn kho thiếu chỉ **cảnh báo**, không chặn (cách app đang làm; chưa xác nhận WMS thật).

---

## 5. File mock và cách chạy

[mock-test-data.sql](mock-test-data.sql) gộp 3 script + phần B2, chạy **một lần**, trên **schema test riêng** (ví dụ `MES_TEST`), **không** chạy trên `MES00`.

| Phần | Nguồn gốc | Nội dung |
|---|---|---|
| A | `mock-test-01.sql` (trùng 100% `mock-test-03-base001m.sql`) | 16 bảng giao dịch + dữ liệu ngẫu nhiên (seed 7, `c_today = 2026-11-28`) |
| B | `mock-test-02.sql` | Danh mục `BASE001M`, `BASE002M`, `BASE005M`, `MMS_WAREHOUSE_*`; UPDATE giao dịch cho khớp danh mục |
| B2 | (mới, chạy giữa B và C) | Thêm `BDM_PURCHASE_ORDER_M`; thống nhất xưởng giao/nhận của PO 45 với phiếu `G`/`GS`; `BATCH_NO` theo `IS_MTO`; SL xuất ≤ `ORD_QTY`; dựng lại `WMS_ISSUE_SALEORDER` theo `BDM_PURCHASE_ORDER_D`. Có 13 phép kiểm tra nhất quán, lỗi thì dừng và ROLLBACK |
| C | `mock-test-04-wms-trans-m-d.sql` | `WMS_INSTOCK_M/D`, `WMS_TRANS_M/D` sinh từ phiếu mock; UPDATE nhẹ `WMS_ISSUE_M`, `WMS_TO_SAP_LIST` |

Bảng liên quan SAP trong mock: `WMS_TO_SAP_LIST` (2000 dòng), `WMS_PICK_D.RESERVED_NO/SAP_SYNC_DATE`, `WMS_ISSUE_M.VOUCHER_NO` (chỉ có ở STATUS 5), `WMS_TRANS_M.SAP_VOUCHER` (lấy từ dòng SAP thành công của đúng phiếu gốc).

**Lưu ý:** `mock-test-01..04.sql` cũ **không** có phần B2 — chỉ dùng file gộp. Trong `MES_TEST`, `WMS_PICK_M/D` có thêm dữ liệu do người dùng tạo (phiếu `DEMO`); khi chạy lại script phải sao lưu hai bảng này trước.

**Lưu ý:** số SO `1000131338` trong app (`src/mockData.js`) **không có** trong Oracle mock — hai bộ mock độc lập. Dùng SO có thật trong DB, ví dụ `1000360293`.

---

## 6. Việc cần xác nhận với IT / SAP

1. `261` không có `RESERVED_NO` có được SAP chấp nhận không? (mục 2.5)
2. `FINISH_QTY` thật lấy từ `MES010A4.QTY3` hay tổng `WMS_PICK_D.FINISH_QTY`?
3. `MES010A4.QTY4`, `QTY_BASE` dùng để làm gì?
4. `OVER_RATE` là tỷ lệ hay số lượng tối đa? (comment và công thức mâu thuẫn)
5. Nghĩa các mã `TRANS_TYPE` kiểu `Z..` và `TRANS_REASON` (`0007`, `0033`, `1000`, `0015`).
6. `IS_SYNC = 'E'` và `SAP_STATUS = 'E'` có đúng là "lỗi" không? Khi lỗi, ai xử lý và gửi lại bằng cách nào?

---

## 7. Giao nhận liệu / bán thành phẩm giữa các xưởng (liên xưởng) — hiện trạng

> **Nguồn:** đoạn mô tả bạn tìm được (không rõ tác giả). Chưa đối chiếu với DB thật hay với người vận hành, nên dùng nhãn riêng:
> - **[Tài liệu]**: nằm trong đoạn mô tả đó.
> - **[Khớp mock]**: đoạn mô tả và mock/prompt gốc cùng nói như vậy.
> - **[Chưa kiểm]**: chỉ có trong đoạn mô tả (tên form, tcode, mã loại nhận) — chưa tìm thấy trong DB hay mock.

Ví dụ xưởng: phát 4002 (Bottom) → nhận 4001 (Footwear); hoặc giữa các xưởng thành viên MEGA/TERA/APH.

### 7.1. Điểm xuất phát nằm ở SAP

| Chứng từ SAP | Vai trò | Bảng WMS | Mức |
|---|---|---|---|
| **PO 45xxxxxxxx** (đơn chuyển giao, STO) | Tạo nhu cầu giao liệu. MES **không** tự sinh nhu cầu. Đồng bộ về WMS qua interface `ZMM032` | `BDM_PURCHASE_ORDER_M` (đầu PO), `_ITEM` (dòng theo mã liệu), `_D` (dòng theo SO) | [Tài liệu] · [Khớp mock] |
| **Đơn công chính 0090xxxxxxxx** | Định mức, lộ trình di dời công đoạn, nhà gia công | Chưa rõ | [Chưa kiểm] |

**Ý nghĩa `ORG_ID` (đã đối chiếu tài liệu thiết kế + comment cột):**

| Cột | Ý nghĩa |
|---|---|
| `BDM_PURCHASE_ORDER_M.ORG_ID` | Xưởng **giao** của đơn điều phối. `INTERFACE_NO = 'STO'` = chuyển giao liên xưởng |
| `BDM_PURCHASE_ORDER_ITEM.ORG_ID`, `STOC_NO` | Xưởng **nhận** và kho nhận ("Nhà máy nhận liệu", "Kho nhận liệu") |
| `WMS_ISSUE_M.ORG_ID` | Xưởng **phát** ("Mã nhà máy phát hàng") |
| `WMS_ISSUE_M.IN_ORG_ID` | Xưởng nhận của đơn phân phối |

> **Đính chính các nhận định trước đây:** (1) `ORG_ID` của dòng PO là xưởng nhận, **không** phải xưởng phát; xưởng phát nằm ở bảng đầu PO. (2) Phiếu giao tạo ở STATUS 1 rồi xác nhận thành 7 là **đúng với form WMS thật**, không phải đề xuất mới. (3) `NEED_DATE` không tồn tại; cột thật là `PLAN_DATE` ("Kế hoạch giao hàng"). Chu kỳ Hằng ngày/Hằng tuần vẫn là giả định.

### 7.2. Các bước trên MES/WMS

| # | Bước | Người làm | Form / bảng | Đồng bộ SAP | Mức |
|---|---|---|---|---|---|
| 1 | **In tem** mã vạch / mã thùng theo mã đơn công chính (0090…) hoặc PO 45; hệ thống kéo dữ liệu từ SAP | Người dùng xưởng phát | `F_WMS_QrCode_ByOrder`, `F_WMS_Bottom_ByQrCode` | Đọc từ SAP | [Chưa kiểm] |
| 2 | **Xưởng phát quét xuất kho chuyển giao**: quét tem hoặc nhập PO 45. Sinh phiếu xuất `OUTH…`, trừ tồn xưởng phát | Xưởng phát | **Nguyên liệu:** `F_WMS_Production_Picking` (tab *Allocate Shipment By Sales Order*) → `WMS_ISSUE_M/D` (`ISSUE_TYPE` `GS`/`G`, `CREATE_TYPE` `A`).<br>**Bán thành phẩm:** `F_MMS_TrackOut_List` → `MMS_TRACKOUT_LIST` | Đẩy SAP (tcode `MM036N` / `ZMM030`) | `WMS_ISSUE_M`: [Khớp mock]. `MMS_TRACKOUT_LIST`, tcode: [Chưa kiểm] |
| 3 | **Vận chuyển** kèm tem / phiếu giao nhận | Vận chuyển | Giấy | — | [Tài liệu] |
| 4 | **Xưởng nhận quét nhập kho chuyển giao**: chọn nguồn "Nhận liệu chuyển giao", nhập/quét `OUTH…` hoặc PO 45. Kiểm tra **SL nhận ≤ SL xưởng phát đã xuất**. Lưu → sinh phiếu nhập `SL…` / `INH…`, cộng tồn xưởng nhận | Xưởng nhận | `F_WMS_Material_Receipt` → `WMS_INSTOCK_M/D` (mock) | Đẩy SAP (`MM037A`) | Form `F_WMS_Material_Receipt`, số `INH`, phiếu nhập `INSTOCK_TYPE='D'` nối `SOURCE_NO = ISSUE_NO`: [Khớp mock]. `Receiving Type = 02`, `MM037A`, số `SL…`: [Chưa kiểm] |

### 7.3. Hạn chế của quy trình hiện tại (lý do số hóa)

1. **Vẫn dùng phiếu giấy và chữ ký tay** giữa hai xưởng để đối chiếu song song. [Tài liệu]
2. **Lệch thời gian giữa hai xưởng.** Nếu xưởng phát chưa quét xuất (hoặc giao dịch SAP kẹt/lỗi) mà xưởng nhận đã nhận hàng thật, xưởng nhận bị chặn với lỗi:
   - `Batch does not exist`
   - `Received quantity is greater than issued quantity`

   [Tài liệu]

### 7.4. So sánh với màn 2 của demo (`/transfer`)

| Mục | Hiện trạng | Demo số hóa | Ghi chú |
|---|---|---|---|
| Nhu cầu | PO 45 từ SAP | Bảng gom theo PO 45 (`BDM_PURCHASE_ORDER_*`) | Khớp |
| Cách xuất | Quét tem (`CREATE_TYPE A`) | Chọn dòng → Tạo phiếu giao (`CREATE_TYPE B`) | Demo **chưa** có bước in tem/quét |
| Chứng từ giao | Tem + giấy | Giấy xác nhận giao hàng điện tử + QR | Đề xuất |
| Xưởng nhận ký | Quét nhập ở form riêng, tạo phiếu `SL/INH` | Ký nhận ngay trên phiếu giao (`RECV_USER/RECV_DATE`) | Demo **chưa** sinh phiếu nhập hay cộng tồn xưởng nhận |
| Chặn lệch | Chỉ chặn khi nhận (báo lỗi) | Xưởng nhận chỉ ký được sau khi xưởng phát ký xuất (STATUS 7) | Giải quyết lỗi *Batch does not exist* |
| SL nhận ≤ SL xuất | Có kiểm | **Chưa kiểm** (demo chỉ nhận trọn phiếu) | Cần bổ sung nếu cho nhận từng phần |
| Bán thành phẩm (`MMS_TRACKOUT_LIST`) | Có luồng riêng | **Không** có | Ngoài phạm vi mock hiện tại |

### 7.5. Quan hệ bảng và công thức "còn lại" (đã chạy được trên `MES_TEST`)

```
BDM_PURCHASE_ORDER_M (ORDER_NO)           WMS_ISSUE_M (ISSUE_NO)
  │ 1:N ORDER_NO                            │ SOURCE_NO ───────► ORDER_NO (PO)
  ▼                                         │ 1:N ISSUE_NO
BDM_PURCHASE_ORDER_ITEM (ORDER_NO, SEQ)     ▼
  │ 1:N ORDER_NO + ORDER_SEQ              WMS_ISSUE_D (ISSUE_NO, ISSUE_SEQ)
  ▼                                         │ SOURCE_NO + SOURCE_SEQ ─► ORDER_NO + ORDER_SEQ (ITEM)
BDM_PURCHASE_ORDER_D (ORDER_NO, SEQ, PLAN_SEQ)    │ 1:N ISSUE_NO + ISSUE_SEQ
  ▲  SALES_ORDER, ORD_QTY                   ▼
  └──── SOURCE_NO, SOURCE_SEQ, PLAN_SEQ, SALE_ORDER ── WMS_ISSUE_SALEORDER (ISSUE_NO, ISSUE_SEQ, PLAN_SEQ)
```

- **Còn lại** của một dòng kế hoạch = `PO_D.ORD_QTY − Σ WMS_ISSUE_SALEORDER.OV_QTY` (chỉ phiếu `WMS_ISSUE_M.STATUS = '7'`), nối theo `SOURCE_NO = ORDER_NO`, `SOURCE_SEQ = ORDER_SEQ`, `SALE_ORDER = SALES_ORDER`.
- `BATCH_NO` của dòng xuất = SO nếu `PO_ITEM.IS_MTO = 'Y'`, ngược lại là số PO.
- Tổng `WMS_ISSUE_SALEORDER.OV_QTY` của một dòng phiếu = `WMS_ISSUE_D.OV_QTY`.
- Truy vấn gom nhu cầu mẫu: lọc `PO_M.INTERFACE_NO = 'STO'`, nối `_ITEM`, `_D`, rồi `LEFT JOIN` bảng đã gộp `SUM` theo `(SOURCE_NO, SOURCE_SEQ, SALE_ORDER)`.

### 7.6. Việc tự động hóa được và việc vẫn cần người

| Việc ở form thủ công | Tự động được không |
|---|---|
| Chọn xưởng nhận, số PO 45 (chỉ PO `STO`) | Được: danh sách có sẵn |
| Xưởng phát, kho nhận, `ISSUE_TYPE = GS`, ngày phát | Được: điền sẵn |
| Chọn dòng PO/SO, số lượng ≤ `ORD_QTY − OV_QTY` | Được: tick dòng, mặc định = Còn lại |
| Chia số lượng theo SO | Được: hệ thống tính |
| **Chọn lô, kệ, kho phát** | Chỉ gợi ý |
| **SL ≤ tồn kệ** | Kiểm tự động; quyết định giao thiếu là của người |
| Work center khi kho nhận = 9998 | Không suy ra được |
| **Bấm xác nhận xuất** (STATUS 1 → 7, trừ tồn, SAP) | Người làm |
| Ký nhận của xưởng nhận | Người ở xưởng nhận; chưa có cột (`RECV_*` là đề xuất) |

→ Kết luận: **bán tự động** (hệ thống điền, người chọn và xác nhận), không thay thế hoàn toàn.

### 7.7. Phạm vi hiện tại của demo

**Chỉ làm:** gom nhu cầu từ PO 45 → chọn dòng → **Tạo phiếu giao** (bước 2 phía xưởng phát).
**Chưa làm (để sau):** in tem/quét, xưởng nhận quét nhập kho (sinh phiếu `SL/INH`, kiểm SL nhận ≤ SL xuất), bán thành phẩm (`MMS_TRACKOUT_LIST`), đẩy SAP.
Các dòng "Demo chưa…" trong bảng 7.4 vì vậy là **ngoài phạm vi**, không phải thiếu sót.

### 7.8. Cần xác nhận

1. *(hoãn — ngoài phạm vi hiện tại)* Chữ ký nhận điện tử thay cho form *Nhận liệu nhập kho*, hay chạy song song (vẫn phải quét nhập kho)?
2. *(hoãn)* Nhận từng phần: cho phép nhận ít hơn số đã xuất không, phần chênh xử lý thế nào?
3. *(hoãn)* Demo có bao gồm **bán thành phẩm** (`MMS_TRACKOUT_LIST`) hay chỉ nguyên liệu (`WMS_ISSUE_M`)?
4. Đối chiếu tên form, tcode (`MM036N`, `ZMM030`, `MM037A`) và `Receiving Type = 02` với DB và người vận hành.
5. *(hoãn)* Bước in tem (mục 7.2 #1) có nằm trong phạm vi số hóa không?
6. **Gom nhu cầu:** cột `Còn lại` có nên trừ cả phiếu giao STATUS 1 (đã tạo, chưa ký xuất) để tránh hai người cùng tạo phiếu cho một dòng PO không? Hiện chỉ trừ phiếu STATUS 7.
7. **Gom nhu cầu:** PO 45 từ SAP vào `BDM_PURCHASE_ORDER_*` bằng giao diện nào, có độ trễ không? Chu kỳ Hằng ngày/Hằng tuần và `NEED_DATE` có thật không?
