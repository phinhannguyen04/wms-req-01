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

### 2.4. Lĩnh liệu đề xuất (app demo) thay đổi gì về SAP?

| Bước | Hiện trạng | Đề xuất trong app | Tương tác SAP |
|---|---|---|---|
| Lập phiếu | SAP tạo, in giấy | **Xưởng tự lập** trên `/pick/new` (chọn SO → BOM → dòng cần lĩnh) | **Không có** — `INTERFACE_NO`, `RESERVED_NO`, `RESERVED_SEQ` để trống |
| Duyệt | Ký tay trên giấy | **Duyệt điện tử** (STATUS 5 → 7) | Không |
| Phát liệu | Thủ kho tra tay | Một chạm "Phát đủ phần còn lại", B9 vẫn kiểm | Không |
| Trừ tồn SAP | Qua `WMS_TO_SAP_LIST` | Giữ nguyên | **Có**, như hiện trạng |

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

[mock-test-data.sql](mock-test-data.sql) gộp 3 script, chạy **một lần**, trên **schema test riêng** (ví dụ `MES_TEST`), **không** chạy trên `MES00`.

| Phần | Nguồn gốc | Nội dung |
|---|---|---|
| A | `mock-test-01.sql` (trùng 100% `mock-test-03-base001m.sql`) | 16 bảng giao dịch + dữ liệu ngẫu nhiên (seed 7, `c_today = 2026-11-28`) |
| B | `mock-test-02.sql` | Danh mục `BASE001M`, `BASE002M`, `BASE005M`, `MMS_WAREHOUSE_*`; UPDATE giao dịch cho khớp danh mục |
| C | `mock-test-04-wms-trans-m-d.sql` | `WMS_INSTOCK_M/D`, `WMS_TRANS_M/D` sinh từ phiếu mock; UPDATE nhẹ `WMS_ISSUE_M`, `WMS_TO_SAP_LIST` |

Bảng liên quan SAP trong mock: `WMS_TO_SAP_LIST` (2000 dòng), `WMS_PICK_D.RESERVED_NO/SAP_SYNC_DATE`, `WMS_ISSUE_M.VOUCHER_NO` (chỉ có ở STATUS 5), `WMS_TRANS_M.SAP_VOUCHER` (lấy từ dòng SAP thành công của đúng phiếu gốc).

**Lưu ý:** số SO `1000131338` trong app (`src/mockData.js`) **không có** trong Oracle mock — hai bộ mock độc lập. Dùng SO có thật trong DB, ví dụ `1000360293`.

---

## 6. Việc cần xác nhận với IT / SAP

1. `261` không có `RESERVED_NO` có được SAP chấp nhận không? (mục 2.5)
2. `FINISH_QTY` thật lấy từ `MES010A4.QTY3` hay tổng `WMS_PICK_D.FINISH_QTY`?
3. `MES010A4.QTY4`, `QTY_BASE` dùng để làm gì?
4. `OVER_RATE` là tỷ lệ hay số lượng tối đa? (comment và công thức mâu thuẫn)
5. Nghĩa các mã `TRANS_TYPE` kiểu `Z..` và `TRANS_REASON` (`0007`, `0033`, `1000`, `0015`).
6. `IS_SYNC = 'E'` và `SAP_STATUS = 'E'` có đúng là "lỗi" không? Khi lỗi, ai xử lý và gửi lại bằng cách nào?
