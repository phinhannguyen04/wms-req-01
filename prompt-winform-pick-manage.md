# Prompt: màn hình "Quản lý phiếu lĩnh liệu nội bộ" — WinForms (.NET Framework)
> **Cập nhật:** phiếu lãnh do SAP lập/duyệt và đồng bộ xuống (STATUS 7). Bỏ mọi nút/logic Gửi duyệt, Duyệt, Từ chối, Sửa/Xóa nháp và trạng thái 1/5 của phiếu lãnh; phiếu chỉ đọc, kho tra theo SO/bộ phận, xem tồn kho từng dòng và phát liệu. Không còn phụ thuộc `frmPickNew`.


> Dán toàn bộ nội dung dưới đây cho AI/lập trình viên. Làm **tiếp** trong cùng project với màn hình tạo phiếu (`prompt-winform-pick-new.md`). Phạm vi: **chỉ giao diện** + dữ liệu mock trong bộ nhớ.

---

## 1. Mục tiêu
Viết **một form WinForms** `frmPickList` để xem, tìm kiếm và xử lý các phiếu lĩnh liệu (`WMS_PICK_M` / `WMS_PICK_D`) đã tạo từ màn hình `frmPickNew`. Bố cục **master–detail**: danh sách phiếu ở trên, chi tiết phiếu đang chọn ở dưới, thanh nút thao tác theo trạng thái. Hiển thị tốt ở **1366×768** và **tự co giãn**.

Các thao tác cần có: tìm/lọc, xem chi tiết, **sửa/xóa nháp, gửi duyệt, duyệt, từ chối, phát liệu**, xem lịch sử xử lý.

## 2. Môi trường và ràng buộc kỹ thuật
- **.NET Framework 4.8** (hạ 4.7.2 / 4.6.2 nếu cần; không dùng API chỉ có ở .NET Core/5+).
- **C# 7.3**: không dùng `record`, `switch expression`, `using var`, nullable reference types.
- Chỉ WinForms chuẩn, **không** thư viện UI bên thứ ba.
- Font `Segoe UI 9pt`, `AutoScaleMode = Dpi`, giao diện **tiếng Việt**, file UTF-8 có BOM.
- Tên cột/field dùng **đúng tên cột Oracle** (mục 5, 6), không đổi tên.
- **Dùng chung project, `B9Rule` và lớp mock** với `frmPickNew`. Nếu đã có `IPickDataSource`, **mở rộng nó** (mục 9) thay vì tạo interface thứ hai, để phiếu vừa tạo ở `frmPickNew` hiện ngay trong danh sách này.

## 3. Ngoài phạm vi (KHÔNG làm ở giai đoạn này)
- **Không kết nối Oracle/DB**; mọi dữ liệu từ lớp mock trong bộ nhớ.
- **Không có tài khoản/đăng nhập/phân quyền.** Mọi nút hiển thị theo **trạng thái phiếu**, không theo người dùng. **Không** kiểm tra "người duyệt khác người lập". Để sẵn một property `CurrentUser` (chuỗi cố định `"DEMO"`) để ghi vào lịch sử và dùng sau này.
- **Không xử lý SAP**: không đẩy hàng đợi, không `RESERVED_NO`, không lập phiếu xuất `WMS_ISSUE`. "Phát liệu" ở giai đoạn này **chỉ cộng `FINISH_QTY` trong mock** và ghi lịch sử.
- Không in phiếu, không xuất Excel.

## 4. Bố cục (vẽ cho 1366×768, vùng làm việc ~1366×700)

```
┌ frmPickList ─────────────────────────────────────────────────────────────────────┐
│ ① BỘ LỌC                                                      cao ~64, cố định     │
│  Số phiếu [______] Trạng thái [▼ Tất cả] Loại [▼] Bộ phận [▼] SO [______]          │
│  Ngày tạo từ [dd/MM/yyyy] đến [dd/MM/yyyy]  ☐ Chỉ phiếu nội bộ  [Tìm] [Xóa lọc] [+ Tạo phiếu mới]│
├──────────────────────────────────────────────────────────────────────────────────┤
│ ② DANH SÁCH PHIẾU (WMS_PICK_M)                    ≈ 40% chiều cao, SplitContainer  │
│  PICK_NO | Loại | Trạng thái | Nhà máy | Kho | Bộ phận | Cost center | Ngày yêu cầu │
│          | Người tạo | Ngày tạo | Số dòng | Tiến độ ▓▓▓░ 60% | Nguồn              │
├═════════════════════════ (thanh kéo SplitContainer) ═════════════════════════════┤
│ ③ CHI TIẾT PHIẾU ĐANG CHỌN                         ≈ 60% chiều cao                 │
│  Đầu phiếu (chỉ đọc): STOC_NO · DEPT_NO · COST_CENTER · REQ_DATE · TRANS_TYPE · REMARK│
│  [ Dòng vật liệu ] [ Lịch sử xử lý ]                  ← TabControl                  │
│  DataGridView WMS_PICK_D …                                                          │
├──────────────────────────────────────────────────────────────────────────────────┤
│  Nút thao tác theo trạng thái (mục 8)                          cao ~48, cố định    │
├──────────────────────────────────────────────────────────────────────────────────┤
│ StatusStrip: "Hiển thị 12/25 phiếu"                                                │
└──────────────────────────────────────────────────────────────────────────────────┘
```

### Cách co giãn (bắt buộc)
- Khung chính là `TableLayoutPanel` 1 cột, các hàng: `AutoSize` (bộ lọc) / `Percent 100` (SplitContainer) / `Absolute 48` (nút) / `StatusStrip`. `Dock = Fill`.
- **Cấm đặt `Location`/`Size` tuyệt đối**; chỉ dùng `Dock`, `Anchor`, `TableLayoutPanel`, `FlowLayoutPanel`.
- Bộ lọc dùng `FlowLayoutPanel` (`WrapContents = true`) để tự xuống dòng khi cửa sổ hẹp.
- `SplitContainer` chiều ngang, tỉ lệ ban đầu 40/60, `Panel1MinSize = 120`, `Panel2MinSize = 200`; **ghi nhớ vị trí thanh kéo** khi đóng/mở lại trong cùng phiên.
- Cả hai lưới: `Dock = Fill`; cột số/mã có `Width` cố định, cột **REMARK/Tên liệu** dùng `AutoSizeMode = Fill`. Cửa sổ hẹp thì hiện thanh cuộn ngang, **không bóp cột số**.
- `MinimumSize = 1024×600`, `StartPosition = CenterScreen`.
- Kiểm tra ở: 1366×768 (100% và 125% DPI), 1920×1080, kéo nhỏ đến `MinimumSize`.

## 5. Danh sách phiếu (mục ②) — nguồn `WMS_PICK_M`

| Cột hiển thị | Field | Ghi chú |
|---|---|---|
| Số phiếu | `PICK_NO` | Căn trái, đậm |
| Loại | `PICK_TYPE` | `1` = Lĩnh liệu, `2` = Trả liệu sản xuất, `3` = Trả liệu thu mua ngoài |
| Trạng thái | `STATUS` | Hiển thị nhãn + màu, xem bảng dưới |
| Nhà máy | `ORG_ID` | |
| Kho | `STOC_NO` | |
| Bộ phận | `DEPT_NO` | |
| Cost center | `COST_CENTER` | |
| Ngày yêu cầu | `REQ_DATE` | `dd/MM/yyyy` |
| Người tạo | `INSERT_USER` | |
| Ngày tạo | `INSERT_DATE` | `dd/MM/yyyy HH:mm` |
| Số dòng | đếm `WMS_PICK_D` chưa xóa | **Cột tính** |
| Tiến độ | `Σ FINISH_QTY / Σ REQ_QTY` | **Cột tính**, thanh phần trăm vẽ tay trong ô (`CellPainting`) |
| Nguồn | suy từ `INTERFACE_NO` rỗng hay không | **Cột tính**: rỗng → "Nội bộ", có giá trị → "Hệ thống". Chỉ để hiển thị, không xử lý gì |

Nhãn và màu trạng thái:

| `STATUS` | Nhãn | Màu | Ghi chú |
|---|---|---|---|
| `1` | Nháp | xám | **Đề xuất mới** (dữ liệu thật chưa có) |
| `5` | Chờ duyệt | vàng | **Đề xuất mới** |
| `7` | Hiệu lực | xanh lá | Dữ liệu thật hiện luôn là `7` |

- Nếu phiếu `STATUS 7` và mọi dòng đã `FINISH_QTY ≥ REQ_QTY` thì hiện thêm nhãn phụ **"Đã phát đủ"** (đây là **suy ra**, không phải giá trị `STATUS`).
- Sắp xếp được theo mọi cột (bấm tiêu đề); mặc định `INSERT_DATE` giảm dần.
- Chọn một dòng → ngay lập tức nạp chi tiết (mục ③); giữ nguyên dòng đang chọn sau khi làm mới danh sách nếu phiếu còn tồn tại.
- Nhấp đúp một dòng = đưa tiêu điểm xuống lưới chi tiết.

## 6. Chi tiết phiếu (mục ③)

**Đầu phiếu (chỉ đọc)**, hiển thị dạng `TableLayoutPanel` 6 cột nhãn/giá trị: `STOC_NO`, `DEPT_NO`, `COST_CENTER`, `REQ_DATE`, `TRANS_TYPE`, `REMARK`, cộng `PICK_TYPE`, `INSERT_USER`, `INSERT_DATE`, `LAST_DATE`. Giá trị dùng `Label` có nền nhẹ để nhìn ra là không sửa được.

**Tab "Dòng vật liệu" (`WMS_PICK_D`)**

| Cột | Field | Sửa? |
|---|---|---|
| Dòng | `PICK_SEQ` | Không |
| Mã liệu | `ITEM_NO` | Không |
| Tên liệu | `ITEM_NAME` | Không |
| Lệnh SX | `PRODUCTION_ORDER` | Không |
| SO / Size | `COL3` / `COL4` | Không |
| Cần lĩnh | `REQ_QTY` | Không |
| Cho phép | `ALLOW_QTY` | Không |
| Đã phát | `FINISH_QTY` | Không |
| Còn lại | `REQ_QTY − FINISH_QTY` (≥ 0) | Không |
| **SL phát** | `IssueQty` (chỉ để nhập, không thuộc `WMS_PICK_D`) | **Có**, chỉ khi ở chế độ phát liệu |
| Lý do | `TRANS_REASON` | Không |
| Ghi chú | `NOTE` | Không |

- Dòng `IS_DELETE = 'X'`: **mặc định ẩn**; ô tick "Hiện dòng đã xóa" để hiện, khi đó chữ xám gạch ngang và không nhập được.
- Dòng đã phát đủ: chữ xám, khóa ô "SL phát".
- Dòng có `ALLOW_QTY = 0`: **vẫn phát được** (hiển thị ghi chú nhỏ màu xanh "Cho phép = 0 vẫn phát"). Đây là ca có thật ở WMS.
- Chế độ phát liệu: ô "SL phát" nền trắng, các cột còn lại nền xám nhạt.

**Tab "Lịch sử xử lý"** (`ListView` hoặc `DataGridView` chỉ đọc): Thời điểm · Hành động (Lập, Lưu nháp, Gửi duyệt, Duyệt, Từ chối, Phát) · Người thực hiện (`CurrentUser`) · Ghi chú/lý do. Mới nhất ở trên.
*(Nguồn dữ liệu lịch sử là bảng `WMS_APPROVAL_LOG` — đây là **đề xuất mới**, hiện chỉ lưu trong mock.)*

## 7. Bộ lọc (mục ①)
- **Số phiếu**: chứa chuỗi (không phân biệt hoa thường).
- **Trạng thái**: `ComboBox` — Tất cả / Nháp / Chờ duyệt / Hiệu lực / Đã phát đủ.
- **Loại**: Tất cả / 1 / 2 / 3.
- **Bộ phận**: danh sách `DEPT_NO` từ mock.
- **SO**: tìm trong `COL3` của các dòng.
- **Ngày tạo từ/đến**: `DateTimePicker` có ô tick "bật lọc" (mặc định tắt, tránh hiện ngày giả).
- **Chỉ phiếu nội bộ**: lọc `INTERFACE_NO` rỗng.
- `Enter` ở bất kỳ ô nào = Tìm. **Xóa lọc** đưa tất cả về mặc định rồi tìm lại.
- Lọc xong hiển thị "Hiển thị x/y phiếu" ở `StatusStrip`. Không có kết quả → hiện dòng chữ giữa lưới "Không có phiếu phù hợp".

## 8. Thao tác theo trạng thái (hàm thuần, không phụ thuộc UI)

Đặt trong `Rules/PickActionRules.cs`:

```csharp
[Flags]
public enum PickAction { None = 0, Edit = 1, Delete = 2, Submit = 4, Approve = 8, Reject = 16, Issue = 32 }

public static PickAction AllowedActions(string status, bool isInternal, bool fullyIssued)
{
    switch (status)
    {
        case "1": return isInternal ? PickAction.Edit | PickAction.Delete | PickAction.Submit : PickAction.None;
        case "5": return PickAction.Approve | PickAction.Reject;
        case "7": return fullyIssued ? PickAction.None : PickAction.Issue;
        default:  return PickAction.None;
    }
}
```

| Nút | Bật khi | Hành vi |
|---|---|---|
| **Sửa** | Nháp, nội bộ | Mở `frmPickNew` ở **chế độ sửa** (nạp lại SO, các dòng đã chọn, đầu phiếu); lưu xong làm mới danh sách |
| **Xóa nháp** | Nháp, nội bộ | Hỏi xác nhận → xóa khỏi mock |
| **Gửi duyệt** | Nháp, nội bộ | `STATUS 1 → 5`, ghi lịch sử |
| **Duyệt** | Chờ duyệt | `STATUS 5 → 7`, ghi lịch sử |
| **Từ chối** | Chờ duyệt | Hộp thoại `frmReasonDialog` **bắt buộc nhập lý do (≥ 5 ký tự)** → `STATUS 5 → 1`, ghi lý do vào lịch sử |
| **Phát liệu** | Hiệu lực, chưa phát đủ | Vào chế độ phát liệu (mục 6); hiện thêm nút **Phát đủ phần còn lại** và **Xác nhận phát** |
| **+ Tạo phiếu mới** (ở thanh bộ lọc) | Luôn | Mở `frmPickNew`; đóng xong tự làm mới danh sách và chọn phiếu vừa tạo |

- Nút nào không dùng được thì **tắt** (không ẩn), kèm `ToolTip` nêu lý do (ví dụ "Phiếu do hệ thống đẩy xuống, không sửa được").
- Phiếu có `Nguồn = Hệ thống` (`INTERFACE_NO` có giá trị): **không** có Sửa/Xóa/Gửi duyệt; vẫn có Phát liệu nếu `STATUS = 7`.

### Phát liệu — quy tắc
- **Phát đủ phần còn lại**: điền `IssueQty = REMAIN` cho mọi dòng chưa phát đủ.
- **Xác nhận phát** kiểm tra B9 **cho từng dòng có `IssueQty > 0`**, tính theo **`PICK_NO + ITEM_NO`** (tổng các dòng cùng mã liệu trong **chính phiếu này**):
  - `sumFinish` = Σ `FINISH_QTY` cùng `ITEM_NO` (bỏ `IS_DELETE = 'X'`).
  - `sumReq` = Σ `REQ_QTY` cùng `ITEM_NO`.
  - `overQty` = ngưỡng vượt của mã liệu (lấy từ mock, cột `OVER_QTY` của dòng).
  - Dùng lại hàm `B9Rule.Check(...)` đã có ở `frmPickNew`. Nếu lỗi: tô đỏ dòng, ghi lý do vào cột cảnh báo, **không phát dòng nào** (phát theo kiểu "tất cả hoặc không có gì").
- Hợp lệ → cộng `FINISH_QTY`, ghi lịch sử "Phát (n dòng)", làm mới danh sách (cột Tiến độ đổi), thoát chế độ phát.
- Dùng `decimal`, làm tròn 3 số lẻ, **không dùng `double`**.
- Số lượng nhập: chỉ nhận số ≥ 0, tối đa 3 chữ số thập phân.

## 9. Dữ liệu mock và interface

Mở rộng interface dữ liệu dùng chung (nếu chưa có thì tạo):

```csharp
public interface IPickRepository
{
    IList<PickHeader> Search(PickFilter filter);             // danh sách + cột tính
    PickHeader GetHeader(string pickNo);
    IList<PickLine> GetLines(string pickNo, bool includeDeleted);
    IList<HistoryEntry> GetHistory(string pickNo);

    string SavePick(PickHeader h, IList<PickLine> lines, string status); // dùng chung với frmPickNew
    void Submit(string pickNo);
    void Approve(string pickNo);
    void Reject(string pickNo, string reason);
    void DeleteDraft(string pickNo);
    void Issue(string pickNo, IDictionary<int, decimal> qtyBySeq);       // key = PICK_SEQ

    IList<Option> GetDepartments();
}
```
- Mock là **một đối tượng duy nhất dùng chung** (singleton hoặc truyền qua constructor) cho cả `frmPickNew` và `frmPickList`.
- Mọi hàm phải ném `InvalidOperationException` kèm thông báo tiếng Việt khi sai trạng thái; form bắt và hiện ở `StatusStrip`, **không để văng exception ra ngoài**.

### Dữ liệu mẫu khi khởi động (~25 phiếu)
Phân bố: 6 nháp, 6 chờ duyệt, 10 hiệu lực (nội bộ), 3 hiệu lực do hệ thống (`INTERFACE_NO = MM036H1`). Số phiếu nội bộ dạng `C1000001…`, phiếu hệ thống dạng `C1040001…`. Ngày tạo rải trong 30 ngày. Các phiếu sau **bắt buộc có** để nghiệm thu:

| Phiếu | Trạng thái | Nội dung | Dùng để kiểm tra |
|---|---|---|---|
| `C1000001` | Nháp | 2 dòng | Sửa / Xóa / Gửi duyệt |
| `C1000002` | Chờ duyệt | 3 dòng | Duyệt / Từ chối (lý do) |
| `C1000003` | Hiệu lực | 3 dòng, chưa phát | "Phát đủ phần còn lại" |
| `C1000004` | Hiệu lực | 2 dòng, đã phát ~50% | Tiến độ ~50% |
| `C1000005` | Hiệu lực | mọi dòng đã phát đủ | Nhãn "Đã phát đủ", nút Phát tắt |
| `C1000006` | Hiệu lực | 1 dòng có `ALLOW_QTY = 0` | Vẫn phát được |
| `C1000007` | Hiệu lực | có 1 dòng `IS_DELETE = 'X'` | Ẩn/hiện dòng đã xóa |
| `C1000008` | Hiệu lực | 1 dòng: `REQ 100`, `FINISH 60`, `OVER 5` | Nhập 45 → hợp lệ; nhập 46 → báo "Vượt định mức (tối đa còn 45)" |
| `C1040001` | Hiệu lực | **do hệ thống**, `INTERFACE_NO = MM036H1` | Không có Sửa/Xóa, vẫn Phát liệu được |

## 10. Bàn phím và trải nghiệm
- `F5` làm mới, `F2` tạo phiếu mới, `Ctrl+F` đưa tiêu điểm vào ô "Số phiếu", `Delete` = Xóa nháp (khi đủ điều kiện), `Esc` thoát chế độ phát liệu (hỏi nếu có số đã nhập).
- `TabIndex` đúng thứ tự: bộ lọc → danh sách → đầu phiếu → lưới chi tiết → các nút.
- Trong lưới chi tiết ở chế độ phát: `Tab` nhảy sang ô "SL phát" của dòng kế tiếp.
- Hạn chế `MessageBox`: chỉ dùng cho xác nhận xóa, xác nhận phát, và thoát khi chưa lưu. Lỗi nhập hiển thị ở ô cảnh báo hoặc `StatusStrip`.
- Bật `DoubleBuffered` cho cả hai lưới để cuộn mượt.

## 11. Cấu trúc file cần thêm vào project

```
 ├─ Forms/frmPickList.cs
 ├─ Forms/frmPickList.Designer.cs
 ├─ Forms/frmReasonDialog.cs (+ .Designer.cs)   // nhập lý do từ chối
 ├─ Models/PickHeader.cs, PickLine.cs, HistoryEntry.cs, PickFilter.cs
 ├─ Rules/PickActionRules.cs                    // mục 8
 ├─ Rules/B9Rule.cs                             // dùng chung, không viết lại
 └─ Data/IPickRepository.cs + MockPickRepository.cs
```
Logic nghiệp vụ (cột tính, trạng thái, thao tác cho phép, B9) tách khỏi code-behind để dễ kiểm thử.

## 12. Tiêu chí nghiệm thu
1. Build sạch, không cảnh báo, chạy trên Windows với .NET Framework 4.8.
2. Ở 1366×768 thấy đủ 4 vùng, **không** có thanh cuộn ở mức form; danh sách ≥ 6 dòng và lưới chi tiết ≥ 6 dòng nhìn thấy cùng lúc.
3. Kéo giãn/thu nhỏ: không control bị cắt hoặc chồng nhau; hẹp thì lưới cuộn ngang; thanh kéo `SplitContainer` hoạt động.
4. Chín phiếu ở mục 9 cho đúng kết quả mong đợi (nhãn, màu, nút bật/tắt, thông báo).
5. Phiếu tạo mới ở `frmPickNew` hiện ngay trong danh sách (cùng một mock) với `STATUS` 1 hoặc 5.
6. Luồng đầy đủ chạy được: Tạo → Gửi duyệt → Duyệt → Phát liệu → "Đã phát đủ"; Từ chối → quay về Nháp và **lý do hiện ở tab Lịch sử**.
7. Không có chỗ nào tham chiếu tài khoản, Oracle hay SAP; không exception chưa bắt khi thao tác sai trạng thái.

## 13. Điểm cần xác nhận với tôi nếu mơ hồ
- **Từ chối → quay về Nháp (`STATUS 1`)**: đây là cách app web demo đang làm, chưa phải quy tắc đã xác nhận.
- **`STATUS` 1/5 và bảng lịch sử xử lý** là đề xuất mới, dữ liệu thật chưa có.
- Khi làm thật, "Phát liệu" sẽ **tạo phiếu xuất** (`WMS_ISSUE_M/D`) và đẩy hàng đợi SAP; ở giai đoạn UI chỉ cộng `FINISH_QTY` trong mock.
- Quy tắc **tách người lập / người duyệt / người phát** chỉ có ở app web (giả định của tôi), cố ý bỏ ở prompt này vì chưa có tài khoản.
