# Prompt: màn hình "Tạo phiếu lĩnh liệu nội bộ xưởng" — WinForms (.NET Framework)
> **ĐÃ THAY ĐỔI HƯỚNG:** nhu cầu lãnh theo SO được lập + duyệt trên SAP rồi đồng bộ xuống `WMS_PICK_M/D` (STATUS 7). WMS **không còn form tạo phiếu lãnh**; prompt này không còn áp dụng, giữ lại để tham khảo. Màn thay thế là tra theo SO + phát liệu (xem `prompt-winform-pick-manage.md`).


> Dán toàn bộ nội dung dưới đây cho AI/lập trình viên. Phạm vi: **chỉ làm giao diện** + dữ liệu mock trong bộ nhớ.

---

## 1. Mục tiêu
Viết **một form WinForms duy nhất** (`frmPickNew`) để xưởng tạo phiếu lĩnh liệu nội bộ theo SO. Form gộp 3 bước (nhập SO → chọn vật liệu BOM → thông tin phiếu) vào **một màn hình**, hiển thị tốt ở **1366×768** và **tự co giãn** khi đổi kích thước.

## 2. Môi trường và ràng buộc kỹ thuật
- **.NET Framework 4.8** (nếu máy dùng bản khác, hạ xuống 4.7.2 hoặc 4.6.2; không dùng API chỉ có ở .NET Core/5+).
- **C# 7.3**: không dùng `record`, `switch expression`, `using var`, nullable reference types, `init`.
- Chỉ dùng WinForms chuẩn. **Không** dùng thư viện UI bên thứ ba (DevExpress, Telerik...).
- Tạo project dạng SDK-style hoặc `.csproj` cũ đều được, nhưng phải mở được bằng Visual Studio 2019/2022.
- Font `Segoe UI 9pt`, `AutoScaleMode = Dpi`. Chuỗi hiển thị **tiếng Việt**, file lưu UTF-8 (có BOM).
- Tên cột/field dùng **đúng tên cột Oracle** (xem mục 6), không đổi tên.

## 3. Ngoài phạm vi (KHÔNG làm ở giai đoạn này)
- **Không kết nối Oracle/DB.** Dữ liệu lấy từ lớp mock trong bộ nhớ (mục 7).
- **Không có tài khoản/đăng nhập/phân quyền.** Hiện chưa có bảng account trong dữ liệu mock, nên **không khóa `DEPT_NO`/`COST_CENTER` theo người dùng**.
- **Không xử lý SAP**: không có `INTERFACE_NO`, `RESERVED_NO`, `RESERVED_SEQ`, hàng đợi đẩy SAP. Các trường này **không xuất hiện trên giao diện**. Để sẵn chỗ trong lớp model (property để trống) cho giai đoạn sau.
- Không làm màn duyệt, màn phát liệu, in ấn.

## 4. Bố cục (vẽ cho 1366×768, vùng làm việc ~1366×700)

```
┌ frmPickNew ──────────────────────────────────────────────────────────────────────┐
│ ① TÌM SO                                                      cao ~56, cố định     │
│   Sales Order: [10xxxxxxxx ] [Tìm]    ART: …   Số lệnh SX: …   Số dòng BOM: …     │
├──────────────────────────────────────────────────────────────────────────────────┤
│ ② VẬT LIỆU BOM                                          cao = phần còn lại (Fill)  │
│   Lệnh SX [▼ Tất cả]  ☐ Chỉ dòng còn thiếu   [Chọn hết][Bỏ chọn][Điền số còn lại]  │
│   DataGridView (≈15 dòng nhìn thấy)                                                │
├──────────────────────────────────────────────────────────────────────────────────┤
│ ③ THÔNG TIN PHIẾU                                             cao ~150, cố định    │
│   STOC_NO 🔒   DEPT_NO ▼       COST_CENTER ▼                                       │
│   REQ_DATE     TRANS_TYPE 🔒   TRANS_REASON ▼                                      │
│   REMARK (nhiều dòng, gộp cột)                                                     │
├──────────────────────────────────────────────────────────────────────────────────┤
│  Đã chọn: n dòng | Lỗi B9: n | Thiếu tồn: n      [Lưu nháp] [Gửi duyệt] [Đóng]     │
├──────────────────────────────────────────────────────────────────────────────────┤
│ StatusStrip: thông báo ngắn                                                        │
└──────────────────────────────────────────────────────────────────────────────────┘
```

### Cách co giãn (bắt buộc)
- Khung chính là `TableLayoutPanel` 1 cột, 5 hàng: `AutoSize` / `Percent 100` / `AutoSize` / `Absolute 48` / `StatusStrip`. `Dock = Fill`.
- **Cấm đặt `Location`/`Size` tuyệt đối** cho control con; chỉ dùng `Dock`, `Anchor`, `TableLayoutPanel`.
- Phần ③: `TableLayoutPanel` 6 cột `Percent` đều nhau (nhãn/ô xen kẽ). `REMARK` dùng `ColumnSpan`.
- `MinimumSize = 1024×600`. `StartPosition = CenterScreen`.
- Lưới: `Dock = Fill`, `AutoSizeColumnsMode = None` + đặt `Width` cố định cho cột số/mã, riêng cột **Tên liệu** và **Cảnh báo** dùng `AutoSizeMode = Fill` (`FillWeight` 60/40). Khi cửa sổ hẹp lưới hiện thanh cuộn ngang, **không bóp cột số**.
- Kiểm tra ở: 1366×768 (100% và 125% DPI), 1920×1080, và kéo nhỏ đến `MinimumSize`.

## 5. Lưới BOM — cột và hành vi

| # | Cột | Tên field | Sửa? | Căn lề |
|---|---|---|---|---|
| 1 | ☑ | `Chosen` (CheckBox) | Có | giữa |
| 2 | Lệnh SX | `PRODUCTION_ORDER` | Không | trái |
| 3 | Size | `SIZE` | Không | giữa |
| 4 | Mã liệu | `ITEM_NO` | Không | trái |
| 5 | Tên liệu | `ITEM_NAME` | Không | trái |
| 6 | Cần lĩnh | `REQ_QTY` | Không | phải, 3 số lẻ |
| 7 | Đã lĩnh | `FINISH_QTY` | Không | phải, 3 số lẻ |
| 8 | Cho phép vượt | `OVER_QTY` | Không | phải, 3 số lẻ |
| 9 | Còn lại | `REMAIN` = `REQ_QTY − FINISH_QTY` (≥ 0) | Không | phải, 3 số lẻ |
| 10 | **SL lĩnh** | `QTY` | **Có (chỉ ô này)** | phải, 3 số lẻ |
| 11 | Kho / Kệ | `STOC_NO` / `SHELF_NO` | Không | trái |
| 12 | Tồn | `STOC_QTY` | Không | phải |
| 13 | Cảnh báo | `Warning` | Không | trái |

- Các cột chỉ-đọc nền xám rất nhạt; ô **SL lĩnh** nền trắng để người dùng nhận ra chỗ nhập.
- Khi tick chọn một dòng: **điền sẵn `QTY = REMAIN`** nếu ô đang trống.
- Chỉ nhận số ≥ 0, tối đa 3 chữ số thập phân; chặn ký tự khác ngay khi gõ (`EditingControlShowing`).
- Nút **Điền số còn lại**: gán `QTY = REMAIN` cho mọi dòng đang được tick. **Chọn hết** chỉ tick các dòng chưa "đã lĩnh đủ".
- Tô màu **cả dòng**:
  - 🔴 nền đỏ nhạt: vi phạm B9 (mục 8).
  - 🟡 nền vàng nhạt: `QTY > STOC_QTY` (thiếu tồn) — chỉ **cảnh báo**, vẫn cho gửi.
  - ⚪ chữ xám, khóa ô tick: đã lĩnh đủ (`FINISH_QTY >= REQ_QTY`).
- Cố định (`Frozen`) 4 cột đầu để cuộn ngang vẫn thấy mã liệu.
- Bật `DoubleBuffered` cho lưới (reflection) để cuộn mượt.
- Lọc "Lệnh SX" và "Chỉ dòng còn thiếu" chỉ **ẩn/hiện dòng**, không mất trạng thái đã tick/đã nhập.

## 6. Thông tin phiếu (mục ③) — nguồn và quy tắc ô

| Ô | Field | Kiểu điều khiển | Quy tắc |
|---|---|---|---|
| STOC_NO | `WMS_PICK_M.STOC_NO` | TextBox `ReadOnly` + biểu tượng 🔒 | **Tự suy ra** từ kho của các dòng đang tick. Nếu các dòng thuộc nhiều kho khác nhau: hiện nhãn vàng "Các dòng thuộc nhiều kho" và **chặn Gửi duyệt** (người dùng bỏ tick bớt) |
| DEPT_NO | `WMS_PICK_M.DEPT_NO` | `ComboBox` DropDownList | **Chọn tay** từ danh sách mock (mục 7). Bắt buộc |
| COST_CENTER | `WMS_PICK_M.COST_CENTER` | `ComboBox` DropDownList | **Chọn tay** từ danh sách mock. Bắt buộc |
| REQ_DATE | `WMS_PICK_M.REQ_DATE` | `DateTimePicker`, định dạng `dd/MM/yyyy` | Mặc định hôm nay; không cho chọn ngày quá khứ |
| TRANS_TYPE | `WMS_PICK_M.TRANS_TYPE` | TextBox `ReadOnly` + 🔒 | Luôn `261` |
| TRANS_REASON | `WMS_PICK_D.TRANS_REASON` | `ComboBox` DropDownList | Một giá trị chung cho cả phiếu (sau này ghi xuống từng dòng `WMS_PICK_D`) |
| REMARK | `WMS_PICK_M.REMARK` | TextBox nhiều dòng, `MaxLength = 200` | Không bắt buộc |

Ghi chú: ô có 🔒 hiển thị nền xám + chú thích nhỏ giải thích vì sao khóa ("Suy ra từ kho của dòng đã chọn", "Lĩnh liệu sản xuất luôn là 261").

## 7. Dữ liệu mock (lớp `MockPickDataSource`, bộ nhớ)

Tạo interface để sau này thay bằng Oracle mà không sửa form:

```csharp
public interface IPickDataSource
{
    SalesOrderInfo FindSalesOrder(string so);            // null nếu không có
    IList<BomRow> GetBom(string so);
    IList<Option> GetDepartments();                      // DEPT_NO, tên hiển thị
    IList<Option> GetCostCenters();                      // COST_CENTER, tên hiển thị
    IList<Option> GetTransReasons();                     // TRANS_REASON, tên hiển thị
}
```

Dữ liệu mẫu tối thiểu:
- **DEPT_NO**: `4001IP2FA`, `4001DPL10`, `4001FPL17`, `4001EPT06`, `4002FI`, `LM`.
- **COST_CENTER**: `C400040023 · Xưởng R lầu 3`, thêm 3–4 giá trị tương tự.
- **TRANS_REASON**: `0000 · Định mức thường`, `0007`, `0033`, `1000`, `0015` (nhãn tạm, **chưa xác nhận nghĩa các mã**, hiển thị đúng như vậy).
- **SO mẫu** `1000131338` (ART `DX4521`) có BOM 6 dòng bên dưới. Thêm 2 SO khác tự sinh, mỗi SO 4–8 dòng. SO không tồn tại phải báo "Không tìm thấy SO".

BOM của SO `1000131338`, lệnh SX `1109439217`, dùng để test đúng các ca:

| # | `ITEM_NO` | `REQ_QTY` | `FINISH_QTY` | `OVER_QTY` | `STOC_QTY` (kho 1002) | `QTY` điền sẵn | Kết quả mong đợi |
|---|---|---|---|---|---|---|---|
| 1 | 3100010001 | 120 | 0 | 0 | 500 | 120 | ✅ hợp lệ |
| 2 | 3100010002 | 200 | 80 | 10 | 500 | 120 | ✅ hợp lệ |
| 3 | 3100010003 | 50 | 50 | 5 | 500 | — | 🔴 "Đã lĩnh đủ", khóa ô tick |
| 4 | 3100010004 | 100 | 60 | 5 | 500 | 50 | 🔴 vượt: 60+50=110 > 105 |
| 5 | 3100010005 | 300 | 0 | 0 | 120 | 300 | 🟡 thiếu tồn (300 > 120), vẫn gửi được |
| 6 | 3100010006 | 100 | 60 | 5 | 500 | 45 | ✅ hợp lệ, đúng ngưỡng 60+45=105 |

## 8. Quy tắc kiểm tra B9 (hàm thuần, không phụ thuộc UI)

```csharp
// Trả về null nếu hợp lệ, ngược lại là thông báo lỗi.
static string CheckB9(string itemNo, decimal sumFinish, decimal sumReq, decimal itemQty, decimal overQty)
{
    sumFinish = Math.Round(sumFinish, 3); sumReq = Math.Round(sumReq, 3);
    itemQty   = Math.Round(itemQty, 3);   overQty = Math.Round(overQty, 3);
    if (sumFinish >= sumReq)
        return "Đã lĩnh đủ, không được lĩnh lại";
    if (sumFinish + itemQty > sumReq + overQty)
        return "Vượt định mức (tối đa còn " + (sumReq + overQty - sumFinish).ToString("0.###") + ")";
    return null;
}
```
- Dùng `decimal`, **không dùng `double`** cho số lượng.
- Chạy lại khi `CellValueChanged` của cột `QTY` và khi tick/bỏ tick. Kết quả ghi vào cột **Cảnh báo** và tô màu dòng.
- Chỉ kiểm các dòng **đang được tick** và có `QTY > 0`.

## 9. Trạng thái nút và luồng

| Nút | Điều kiện bật | Hành vi (giai đoạn UI) |
|---|---|---|
| **Gửi duyệt** | ≥ 1 dòng tick có `QTY > 0`; **không** có dòng lỗi B9; STOC_NO xác định được; `DEPT_NO`, `COST_CENTER` đã chọn | Hỏi xác nhận → gọi `IPickDataSource.SavePick(...)` của mock (chỉ lưu vào danh sách trong bộ nhớ) → hiện "Đã gửi duyệt phiếu C1xxxxxx (STATUS 5)" → xóa form |
| **Lưu nháp** | Như trên nhưng được phép thiếu `DEPT_NO`/`COST_CENTER` | Tương tự, `STATUS = 1` |
| **Đóng** | Luôn | Nếu có thay đổi chưa lưu: hỏi xác nhận |

- Khi nút bị tắt, đưa `ToolTip` giải thích lý do (ví dụ "Còn 2 dòng vi phạm B9").
- Đổi SO khi đang có dòng đã tick: hỏi "Bỏ các dòng đã chọn?".
- Số phiếu giả lập: `C1` + 8 chữ số tăng dần (mock).
- `STATUS`: nháp = `1`, chờ duyệt = `5` (đây là **đề xuất mới**, dữ liệu thật hiện chỉ có `7`).

## 10. Bàn phím và trải nghiệm
- `Enter` ở ô SO = Tìm. `F5` = Tìm lại. `Ctrl+S` = Lưu nháp. `Esc` = Đóng (có hỏi nếu chưa lưu).
- `TabIndex` đúng thứ tự: SO → Tìm → lưới → DEPT_NO → COST_CENTER → REQ_DATE → TRANS_REASON → REMARK → Gửi duyệt.
- Trong lưới: `Tab` nhảy sang ô **SL lĩnh** của dòng kế tiếp; `Space` tick/bỏ tick.
- Lỗi nhập dùng `ErrorProvider`/`StatusStrip`, hạn chế `MessageBox` (trừ xác nhận gửi và thoát).

## 11. Cấu trúc file cần giao

```
WmsPickNew/
 ├─ WmsPickNew.csproj
 ├─ Program.cs                  // mở frmPickNew để chạy thử độc lập
 ├─ Forms/frmPickNew.cs
 ├─ Forms/frmPickNew.Designer.cs
 ├─ Models/BomRow.cs            // property trùng tên cột ở mục 5; có RESERVED_NO/INTERFACE_NO để trống (chưa dùng)
 ├─ Models/Option.cs
 ├─ Rules/B9Rule.cs             // hàm ở mục 8
 └─ Data/IPickDataSource.cs + MockPickDataSource.cs
```
Logic nghiệp vụ (B9, suy ra STOC_NO, tính REMAIN) tách khỏi code-behind để dễ kiểm thử.

## 12. Tiêu chí nghiệm thu
1. Build sạch, không cảnh báo, chạy được trên Windows với .NET Framework 4.8.
2. Ở 1366×768 nhìn thấy đủ 4 vùng, **không** có thanh cuộn của form; lưới ≥ 12 dòng.
3. Kéo giãn/thu nhỏ cửa sổ: không control nào bị cắt hoặc chồng nhau; bị hẹp thì lưới cuộn ngang.
4. 6 dòng mẫu ở mục 7 cho đúng kết quả mong đợi (màu, thông báo, trạng thái nút).
5. Không có chỗ nào tham chiếu tài khoản người dùng, Oracle hay SAP.
6. Nhập SO sai → báo lỗi, không văng exception.

## 13. Điểm cần xác nhận lại với tôi nếu mơ hồ
- Phiên bản .NET Framework thật (mặc định 4.8).
- Ý nghĩa các mã `TRANS_REASON` (tạm dùng nhãn trong mục 7).
- `STATUS` 1/5 là đề xuất; nếu WMS thật không cho dùng, đổi sau.
