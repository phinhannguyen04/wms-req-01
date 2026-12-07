# Dữ liệu kiểm thử — phát liệu theo lô → theo cuộn (MES_TEST)

Nạp bằng `mock-roll-testseed.sql` (chạy sau `mock-test-data.sql` và `mock-roll-cases.sql`). Chạy lại script = **reset** về trạng thái dưới đây (chỉ xoá dữ liệu của chính nó: mã liệu `99900000xx`, kho `TLOT/TROLL/TGATE/TMIX/TREC`, chứng từ `*-TST-*`). Case 1–7 cũ của `mock-roll-cases.sql` (mã `4040100514`, kho `4001`) là **trạng thái sau case**, không dùng để chạy lại; dữ liệu mới là **trạng thái trước case**.

Mọi dữ liệu là MOCK. ORG_ID = `4001`. Đơn vị YD. Phiếu lĩnh `STATUS 7`, `INTERFACE_NO = 'TEST'`.

## Điều cần biết trước khi code (giả định của dữ liệu mock)
| Giả định | Chi tiết |
|---|---|
| Nhóm vật tư của `ITEM_NO` | Tra bảng mock `T_ITEM_GROUP_MOCK(ITEM_NO, ITEM_GROUP)` (DB mock không có danh mục vật tư có nhóm). Nhóm: `VAI`, `DA`, `PU`, `PHU`. |
| Ngày nhận đầu tiên của lô | `MIN(WMS_RCPT_M.RCPT_DATE)` nối `WMS_RCPT_D` theo `STOC_NO + ITEM_NO + BATCH_NO`. Mỗi lô đều có phiếu nhận `RC-TST-…` + 2 tem cũ `OLD-…` (LABLE_QTY = cả dòng nhận, lặp trên mọi tem). |
| Tồn cuộn | `STOC_QTY` lô = nhãn cũ còn lại + Σ `REMAIN_QTY` cuộn `AVAILABLE/LOCKED/BLOCKED` (kể cả cuộn ở khu `CUT`). Cuộn `ISSUED/EMPTY` không tính. |
| Chế độ | `WMS_LABEL_CUTOFF(ORG_ID, STOC_NO, ITEM_GROUP).RELABEL_DONE`. Không có dòng → chế độ **LÔ**. |
| `TRANS_TYPE` | `T_WMS_TRANSCONFIG`: 261/262, 541/542, 201/202, Z51 mở; 301, 309 tắt; `999` **không có** (cố ý). |
| Nhập tay | Không có máy quét: nhập tay mã vào ô quét. Mã tem cũ để thử: `OLD-TST-SCAN-01`. |

Chế độ từng kho: `TLOT` = LÔ (VAI=N) · `TROLL` = CUỘN (VAI=Y; đổi `c_relabel_roll_wh` đầu script để thử 'N') · `TGATE` = cả 3 nhóm N (thử cổng chuyển) · `TMIX` = VAI=Y, DA=N · `TREC` = VAI=N.

## Bảng kịch bản và kết quả mong đợi
Mỗi dòng độc lập (mã liệu riêng). Các phiếu cùng mã (vd A1…A7) loại trừ nhau khi chạy tuần tự — **reset** giữa các lần.

### Chế độ LÔ (kho TLOT)
| Phiếu | Mã liệu | Dữ liệu trước | Mong đợi |
|---|---|---|---|
| `PK-TST-A1` (Case 2) | 9990000001 | Lô `TST-B` 520 (nhận 15/10, kệ A-01-01); `TST-A` 300 (nhận 20/11, A-02-01). Dòng 2 `IS_DELETE='X'` (9999) | Cần **200** → lấy từ **TST-B** (FIFO theo ngày nhận, **không** theo BATCH_NO: `TST-A` < `TST-B` theo tên). `LABLE_ID` trống. Dòng IS_DELETE bị bỏ qua. TST-B còn 320, đối chiếu không lệch |
| `PK-TST-A2` | 9990000001 | như trên | Cần 700 → TST-B 520 + TST-A 180 (2 dòng task). Có SO `1000TST001` → ghi `WMS_ISSUE_SALEORDER` |
| `PK-TST-A3` | 9990000001 | tồn 820 | Cần 900 → **CHẶN** thiếu tồn (mặc định); không đổi tồn, không để lại `LOCK_QTY` |
| `PK-TST-A4/A5/A6` | 9990000001 | — | `TRANS_TYPE` = 301 (IS_OPEN=N) / rỗng / 999 (không có) → **báo lỗi**, không phân bổ |
| `PK-TST-A7` | 9990000001 | REQ 300, FINISH 100 | Số cần = **200** (REQ − FINISH) |
| `PK-TST-B1` (Case 5, Z51) | 9990000002 | `L01` 320 (nhận 15/10) · `L02` 300 (nhận 20/11) gồm nhãn cũ 120 + cuộn `B-L02-R001` 60 + `B-L02-R002` 120 | Cần **500** → L01 320 (nhãn cũ) + L02 nhãn cũ 120 + **60 trừ vào cuộn `B-L02-R001`** (FIFO RCPT_DATE, LABLE_ID) → cuộn đó **ISSUED**; `B-L02-R002` còn 120. Dòng `WMS_ISSUE_D.LABLE_ID` của phần trừ vào cuộn có giá trị, còn lại trống. Sau đó phần nhãn cũ mọi lô = 0 |
| `PK-TST-C1` (Case 6, lô) | 9990000003 | `L01` 320 (đã phát 200 trước đó: `OUTH-TST-C0`) | Trả 30 (262) → `INOUT_PZ='IN'`, **cộng vào lô gốc L01 = 350**, **không tạo cuộn** |
| `PK-TST-J1` / `J2` | 9990000013 | Lô `M01` tồn 200, `LOCK_QTY` 150 | Khả dụng = 50. J1 cần 100 → thiếu (chặn; phát một phần nếu bật cấu hình). J2 cần 50 → đủ |
| `PK-TST-L1` | 9990000015 (nhóm PHU) | Không có dòng cut-off | → chế độ **LÔ** |
| `PK-TST-M1` / `M2` | 9990000016 | Lô `C01` 100 | Hai cửa sổ cùng phân bổ 100: **một** thành công, phiên sau nhận lỗi khoá (FOR UPDATE NOWAIT) hoặc thiếu tồn; tồn không âm |

### Chế độ CUỘN (kho TROLL, VAI = Y)
| Phiếu | Mã liệu | Dữ liệu trước | Mong đợi |
|---|---|---|---|
| `PK-TST-E1` (Case 7) | 9990000007 | Lô `R7`: `E-R7-001` 50 (01/11), `E-R7-002` 60 (05/11), `E-R7-003` 80 (01/12). Lô `R7X`: `LCK` 40 (LOCKED bởi `TASK-TST-OTHER`), `BLK` 25 (BLOCKED), `CUT` 35 (AVAILABLE nhưng khu CUT), `ISS`/`EMP` (hết) | Cần **100** → `E-R7-001` **nguyên 50** (`CUT_FLAG='N'`) + `E-R7-002` **cắt 50** (`CUT_FLAG='Y'`, `PLAN_QTY=50`). Cuộn chọn → `LOCKED`, `LOCK_REF=TASK_NO`. Sau cắt: nhãn A (50, `SOURCE_TYPE='CUT'`, `PARENT_LABLE_ID='E-R7-002'`, `WORK_ZONE='DONE'`), nhãn B (`E-R7-002` còn **10**, `AVAILABLE`) + `WMS_PUTAWAY_TASK SRC_TYPE='CUT'`. Cuộn R7X **không** được chọn |
| `PK-TST-E2` | 9990000007 | như trên | Cần 190 → 3 cuộn nguyên (50, 60, 80), không cắt |
| `PK-TST-E3` | 9990000007 | khả dụng 190 | Cần 400 → CHẶN thiếu tồn |
| `PK-TST-E4` | 9990000007 | | Cần 40 → cắt 40 từ `E-R7-001` (còn 10) |
| Quét lỗi (soạn hàng E1) | | | Quét `OLD-TST-SCAN-01` → chặn "kho đã chuyển sang nhãn cuộn". Quét `E-R7X-LCK` (LOCKED phiếu khác), `E-R7X-ISS`, `E-R7X-EMP`, `E-R7X-BLK` → chặn. Quét cuộn khác mã (vd `F-F01-R001`) → chặn sai mã. Quét `E-R7-003` (cùng mã + lô, AVAILABLE) thay `E-R7-001` → hỏi đổi cuộn |
| `PK-TST-F1` | 9990000008 | `F01`: 50 (01/11), 60 (05/11), 80 (01/12). `F02`: `F-F02-R001` 70 (**20/10**) | FIFO xuyên lô theo `RCPT_DATE`: cần **100** → `F-F02-R001` **70 nguyên** + cắt **30** từ `F-F01-R001` (còn 20). Không theo BATCH_NO |
| `PK-TST-G1` (Case 6, cuộn) | 9990000009 | Lô `G01` 130 (rcpt 01/11): 90 + 40 | Trả 30 → tạo cuộn mới `SOURCE_TYPE='RETURN'`, **giữ `BATCH_NO=G01` và `RCPT_DATE=2026-11-01`**, in nhãn, sinh `WMS_PUTAWAY_TASK SRC_TYPE='RETURN'`; tồn G01 = 160 |
| `PK-TST-H1` (Z51) | 9990000010 | Lô `H01`: 3 cuộn × 60 | Cần 180 → 3 cuộn nguyên; **phiếu giao liệt kê 3 `LABLE_ID`** để xưởng nhận quét xác nhận |
| `PK-TST-N1` / `N2` | 9990000017 | 1 cuộn `N-N01-R001` 100 | Hai phiên cùng phân bổ: một khoá được cuộn, phiên sau lỗi khoá; không âm tồn |

### Phiếu nhiều nhóm (kho TMIX)
| Phiếu | Dữ liệu | Mong đợi |
|---|---|---|
| `PK-TST-I1` | Dòng 1 mã 9990000011 (VAI=Y): `I-K01-R001` 30 + `I-K01-R002` 50. Dòng 2 mã 9990000012 (DA=N): lô `D01` 100 | Dòng 1 (CUỘN): cần 40 → 30 nguyên + **cắt 10** từ `R002`. Dòng 2 (LÔ): 40 từ `D01`, `LABLE_ID` trống. Màn hình hiển thị chế độ **theo từng dòng** |

### Cổng chuyển chế độ (kho TGATE, cả 3 nhóm đang N)
| Nhóm / mã | Dữ liệu | Có cho đặt `RELABEL_DONE='Y'`? |
|---|---|---|
| `VAI` / 9990000004 | Lô `G01` tồn 400 = cuộn 250 + **nhãn cũ 150**; lô `G02` tồn 200 = cuộn 200 | **Không** (nhãn cũ lô G01 = 150 > 0) |
| `DA` / 9990000005 | Nhãn cũ 0 nhưng có `ADJ-TST-01` **STATUS '1'** (chờ duyệt) | **Không** (còn phiếu điều chỉnh chờ duyệt) |
| `PU` / 9990000006 | Nhãn cũ 0, không phiếu chờ | **Được** |

### Đối chiếu (kho TREC)
Mã 9990000014: lô `Q01` tồn 100, Σ cuộn 130 → **nhãn cũ = −30 (hiển thị đỏ)**; lô `Q02` tồn 200, Σ cuộn 150 → nhãn cũ 50 (bình thường). Dùng thử tra cứu theo mã/lô/vị trí và `% đã đổi nhãn = Σ cuộn / tồn lô` (Q01 130%, Q02 75%).

## Câu SQL đối chiếu (kỳ vọng sau mỗi case: không dòng nào nhãn cũ < 0, trừ lô Q01 cố ý)
```sql
SELECT NVL(s.ITEM_NO, l.ITEM_NO) item_no, NVL(s.BATCH_NO, l.BATCH_NO) batch_no, NVL(s.SHELF_NO, l.LOCATION_CODE) shelf,
       NVL(s.STOC_QTY, 0) ton, NVL(l.q, 0) cuon, NVL(s.STOC_QTY, 0) - NVL(l.q, 0) nhan_cu
  FROM WMS_STOC_LOCATION s
  FULL OUTER JOIN (SELECT ITEM_NO, BATCH_NO, LOCATION_CODE, SUM(REMAIN_QTY) q FROM WMS_STOC_LABEL
                    WHERE STATUS IN ('AVAILABLE','LOCKED','BLOCKED') GROUP BY ITEM_NO, BATCH_NO, LOCATION_CODE) l
    ON l.ITEM_NO = s.ITEM_NO AND l.BATCH_NO = s.BATCH_NO AND l.LOCATION_CODE = s.SHELF_NO
 WHERE NVL(s.STOC_QTY, 0) - NVL(l.q, 0) < 0;
```
Thêm lọc `ITEM_NO LIKE '99900000%'` khi chỉ xét dữ liệu test. Cũng kiểm `Σ STOC_LOCATION = STOC_BATCH = STOC_M` theo mã.
