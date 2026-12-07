-- =====================================================================
-- mock-db-all.sql  -  TOÀN BỘ LỆNH DỰNG CSDL ORACLE MOCK THÀNH MỘT FILE
-- Gộp theo đúng thứ tự phụ thuộc:
--   0. (ngoài SQL) container Docker Oracle 23ai Free
--   1. SYS  : tạo schema MES00 (rỗng) và MES_TEST (mock) + quyền
--   2. MES_TEST: mock-test-data.sql   (16 bảng giao dịch + danh mục + PO + WMS_TRANS)
--   3. MES_TEST: mock-roll-cases.sql  (bảng quản lý theo cuộn + case 1-7, T_WMS_TRANSCONFIG)
--   4. MES_TEST: mock-issue-sim.sql   (PKG_ISSUE_SIM, kịch bản mô phỏng mã 4040100777)
--   5. MES_TEST: mock-roll-testseed.sql (dữ liệu kiểm thử WinForms, mã 99900000xx)
-- Các file con vẫn dùng riêng được; file này chỉ là bản nối + bước tạo user.
--
-- 0) TẠO CONTAINER (chạy ở shell, một lần):
--   docker run -d --name oracle-lite -p 1521:1521 \
--     -e ORACLE_PWD=<mat_khau_sys> -v oracle-lite-data:/opt/oracle/oradata \
--     container-registry.oracle.com/database/free:latest-lite
--   (đợi log "DATABASE IS READY TO USE!")
--
-- CÁCH CHẠY FILE NÀY (ở thư mục chứa các file; @ cần đường dẫn tương đối):
--   docker cp mock-db-all.sql oracle-lite:/tmp/mock-db-all.sql
--   docker exec -i -e NLS_LANG=.AL32UTF8 oracle-lite \
--       sqlplus -s / as sysdba @/tmp/mock-db-all.sql
-- !! CHẠY LẠI = XOÁ SẠCH và dựng lại MES_TEST (và MES00). Không dùng khi MES_TEST có dữ liệu cần giữ.
-- Mật khẩu 2 user bên dưới là mật khẩu mock, đổi tuỳ ý (và đổi cả dòng CONNECT).
-- =====================================================================
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET DEFINE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED FEEDBACK OFF LINESIZE 200
ALTER SESSION SET CONTAINER = FREEPDB1;

-- ---------- 1. SCHEMA + QUYỀN ----------
DROP USER IF EXISTS MES_TEST CASCADE;
DROP USER IF EXISTS MES00 CASCADE;

-- MES00: schema "thật", để rỗng (không bao giờ nạp mock vào đây)
CREATE USER MES00 IDENTIFIED BY "Mes00_pwd_1" DEFAULT TABLESPACE USERS TEMPORARY TABLESPACE TEMP QUOTA UNLIMITED ON USERS;
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE, CREATE PROCEDURE, CREATE TRIGGER TO MES00;

-- MES_TEST: schema chứa toàn bộ dữ liệu mock
CREATE USER MES_TEST IDENTIFIED BY "Mes_test_pwd_1" DEFAULT TABLESPACE USERS TEMPORARY TABLESPACE TEMP QUOTA UNLIMITED ON USERS;
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE, CREATE PROCEDURE, CREATE TRIGGER TO MES_TEST;

-- Từ đây chạy dưới chính user MES_TEST (mock-test-data.sql yêu cầu CURRENT_SCHEMA = USER)
CONNECT MES_TEST/"Mes_test_pwd_1"@//localhost:1521/FREEPDB1
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET DEFINE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED FEEDBACK OFF LINESIZE 200


-- #####################################################################
-- NGUỒN: mock-test-data.sql
-- #####################################################################
-- =====================================================================
-- mock-test-data.sql  -  GOP 3 SCRIPT MOCK + PHAN B2 THANH MOT FILE
--   PHAN A (tu mock-test-01.sql, trung 100% mock-test-03-base001m.sql):
--           16 bang giao dich WMS/MES + du lieu ngau nhien (seed 7)
--   PHAN B (tu mock-test-02.sql): bang DANH MUC BASE001M/BASE002M/BASE005M,
--           MMS_WAREHOUSE_* + UPDATE du lieu giao dich cho khop danh muc
--   PHAN B2 (moi): BDM_PURCHASE_ORDER_M + dong bo mo hinh PO 45 <-> phieu xuat G/GS
--           (xuong giao/nhan, BATCH_NO, SALEORDER dung khoa PO_D) - chay giua B va C
--   PHAN C (tu mock-test-04-wms-trans-m-d.sql): WMS_INSTOCK_M/D, WMS_TRANS_M/D
--           sinh tu phieu mock (co UPDATE nhe WMS_ISSUE_M, WMS_TO_SAP_LIST)
--
-- CACH CHAY: tren schema TEST rieng (vd MES_TEST), KHONG chay tren MES00.
--   Chay ca file mot lan (F5 / SQLcl / SQL*Plus voi NLS_LANG=.AL32UTF8).
--   Cac bang phai chua ton tai/rong. Muon chay lai: DROP USER ... CASCADE roi tao lai.
--   Moi phan tu kiem tra dieu kien tien quyet; loi thi dung va ROLLBACK.
-- Ma vat tu, user, SO, PO, ART, vendor deu la gia.
-- =====================================================================

-- #####################################################################
-- PHAN A. 16 BANG GIAO DICH (mock-test-01.sql)
-- #####################################################################
-- =====================================================================
-- MOCK DATA WMS/MES (du lieu gia) - CHI chay tren schema TEST rieng
-- Chay toan bo file bang SQL*Plus / SQLcl / SQL Developer (F5), UTF-8
--   SQL*Plus: dat NLS_LANG=.AL32UTF8 truoc khi chay
-- Ma vat tu, user, SO, PO, ART, vendor deu la gia
-- =====================================================================
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET DEFINE OFF
SET SERVEROUTPUT ON

BEGIN
  IF SYS_CONTEXT('USERENV','CURRENT_SCHEMA') = 'MES00' OR USER = 'MES00' THEN
    RAISE_APPLICATION_ERROR(-20001, 'Khong duoc chay mock tren schema MES00');
  END IF;
END;
/

CREATE TABLE BDM_PURCHASE_ORDER_ITEM (
  ORDER_NO                  VARCHAR2(20) NOT NULL,
  ORDER_SEQ                 NUMBER(5) NOT NULL,
  ORG_ID                    VARCHAR2(20) NOT NULL,
  STOC_NO                   VARCHAR2(20),
  ITEM_NO                   VARCHAR2(30),
  PR_UNIT                   VARCHAR2(8),
  ORD_QTY                   NUMBER(14,4),
  ALLOW_QTY                 NUMBER(14,4),
  RCPT_QTY                  NUMBER(14,4),
  RETURN_QTY                NUMBER(14,4),
  ORDER_LEVEL               VARCHAR2(30),
  PART_NO                   VARCHAR2(1000),
  PR_SIZE                   VARCHAR2(2),
  PLAN_DATE                 DATE,
  STATUS                    VARCHAR2(2),
  NOTE                      VARCHAR2(2048),
  GIVE_YN                   VARCHAR2(2),
  INSERT_DATE               DATE,
  LAST_DATE                 DATE,
  IS_MTO                    VARCHAR2(2),
  SALES_ORDER               VARCHAR2(20),
  COL1                      VARCHAR2(20),
  COL2                      VARCHAR2(20),
  COL3                      VARCHAR2(20),
  COL4                      VARCHAR2(20),
  COL5                      VARCHAR2(40),
  COL6                      VARCHAR2(40),
  COL7                      VARCHAR2(40),
  COL8                      NUMBER(20,4),
  COL9                      NUMBER(20,4),
  COL10                     DATE,
  WORKORDER_NO              VARCHAR2(20),
  PROCEDURE_NO              VARCHAR2(20),
  DESCRIPTION_SHORTTEXT     VARCHAR2(2000),
  CONSTRAINT PK_MOCK_01 PRIMARY KEY (ORDER_NO,ORDER_SEQ)
);
COMMENT ON TABLE BDM_PURCHASE_ORDER_ITEM IS '[MOCK] Chi tiết đơn thu mua / PO chuyển giao';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.ORDER_NO IS 'Mã đơn hàng thu mua';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.ORDER_SEQ IS 'Mục đơn hàng thu mua';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.ORG_ID IS 'Nhà máy nhận liệu';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.STOC_NO IS 'Kho nhận liệu';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.ITEM_NO IS 'Mã liệu';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.PR_UNIT IS 'Đơn vị thu mua';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.ORD_QTY IS 'Số lượng thu mua';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.ALLOW_QTY IS 'Số lượng cho nhận nhiều nhất';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.RCPT_QTY IS 'Số lượng nhận liệu';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.RETURN_QTY IS 'Số lượng trả liệu';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.ORDER_LEVEL IS 'Giai đoạn';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.PART_NO IS 'Tổng hợp Tên bộ vị';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.PR_SIZE IS 'Có phân size không  Y-Có，N-Không';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.PLAN_DATE IS 'Kế hoạch giao hàng';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.STATUS IS 'Trạng thái';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.NOTE IS 'Ghi chú';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.GIVE_YN IS 'Có tặng không';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.INSERT_DATE IS 'Chèn ngày';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.LAST_DATE IS 'Ngày cuối cùng';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.IS_MTO IS 'Có phải đơn hàng MTO không  Y-Có  N-Không';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.SALES_ORDER IS 'Mã đơn kinh doanh';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.COL1 IS 'Loại hạng mục 3-Thuê ngoài';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.WORKORDER_NO IS 'Mã đơn hàng';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.PROCEDURE_NO IS 'Thủ tục STT';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_ITEM.DESCRIPTION_SHORTTEXT IS 'Mô tả ngắn';

CREATE TABLE BDM_PURCHASE_ORDER_D (
  ORDER_NO                  VARCHAR2(20) NOT NULL,
  ORDER_SEQ                 NUMBER(5) NOT NULL,
  PLAN_SEQ                  NUMBER(4) NOT NULL,
  ITEM_NO                   VARCHAR2(30),
  ART_NO                    VARCHAR2(20),
  SALES_ORDER               VARCHAR2(20) NOT NULL,
  ORD_QTY                   NUMBER(14,4),
  INSERT_DATE               DATE,
  LAST_DATE                 DATE,
  COL1                      VARCHAR2(20),
  COL2                      VARCHAR2(20),
  COL3                      VARCHAR2(20),
  COL4                      VARCHAR2(20),
  COL5                      VARCHAR2(40),
  COL6                      VARCHAR2(40),
  COL7                      VARCHAR2(40),
  RCPT_QTY                  NUMBER(14,4),
  COL9                      NUMBER(20,4),
  COL10                     DATE,
  CONSTRAINT PK_MOCK_02 PRIMARY KEY (ORDER_NO,ORDER_SEQ,PLAN_SEQ)
);
COMMENT ON TABLE BDM_PURCHASE_ORDER_D IS '[MOCK] Dòng kế hoạch của PO theo SO (chỉ dòng MTO)';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_D.ORDER_NO IS 'Số đơn hàng thu mua';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_D.ORDER_SEQ IS 'Mục đơn hàng thu mua';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_D.PLAN_SEQ IS 'Số dòng kế hoạch';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_D.ITEM_NO IS 'Mã liệu';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_D.ART_NO IS 'Loại giày';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_D.SALES_ORDER IS 'Số đơn hàng kinh doanh';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_D.ORD_QTY IS 'Số lượng thu mua';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_D.INSERT_DATE IS 'Ngày tạo bản ghi';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_D.LAST_DATE IS 'Ngày sửa cuối';

CREATE TABLE WMS_PICK_M (
  PICK_NO                   VARCHAR2(20) NOT NULL,
  ORG_ID                    VARCHAR2(20) NOT NULL,
  STOC_NO                   VARCHAR2(20) NOT NULL,
  PICK_TYPE                 VARCHAR2(4) NOT NULL,
  DEPT_NO                   VARCHAR2(20),
  COST_CENTER               VARCHAR2(20),
  TRANS_TYPE                VARCHAR2(8),
  REQ_DATE                  DATE,
  REMARK                    VARCHAR2(200),
  STATUS                    VARCHAR2(2),
  VEND_NO                   VARCHAR2(20),
  INSERT_USER               VARCHAR2(20),
  INSERT_DATE               DATE,
  LAST_DATE                 DATE,
  COL1                      VARCHAR2(20),
  COL2                      VARCHAR2(20),
  COL3                      VARCHAR2(20),
  INTERFACE_NO              VARCHAR2(20) NOT NULL,
  ORDER_NO                  VARCHAR2(20),
  CONSTRAINT PK_MOCK_03 PRIMARY KEY (PICK_NO)
);
COMMENT ON TABLE WMS_PICK_M IS '[MOCK] Phiếu lãnh/trả liệu - header';
COMMENT ON COLUMN WMS_PICK_M.PICK_NO IS 'Mã đơn lãnh/trả liệu';
COMMENT ON COLUMN WMS_PICK_M.ORG_ID IS 'Mã nhà máy';
COMMENT ON COLUMN WMS_PICK_M.STOC_NO IS 'Mã kho';
COMMENT ON COLUMN WMS_PICK_M.PICK_TYPE IS 'Loại chứng từ 1-Đơn lãnh liệu  2-Đơn trả liệu sản xuất 3-Trả liệu thu mua ngoài';
COMMENT ON COLUMN WMS_PICK_M.DEPT_NO IS 'Bộ phận lãnh/trả liệu（đơn vị）';
COMMENT ON COLUMN WMS_PICK_M.COST_CENTER IS 'Trung tâm chi phí';
COMMENT ON COLUMN WMS_PICK_M.TRANS_TYPE IS 'Loại hình thay đổi';
COMMENT ON COLUMN WMS_PICK_M.REQ_DATE IS 'Ngày yêu cầu';
COMMENT ON COLUMN WMS_PICK_M.REMARK IS 'Ghi chú';
COMMENT ON COLUMN WMS_PICK_M.STATUS IS 'Trạng thái';
COMMENT ON COLUMN WMS_PICK_M.VEND_NO IS 'Mã nhà cung ứng';
COMMENT ON COLUMN WMS_PICK_M.INSERT_USER IS 'Người tạo';
COMMENT ON COLUMN WMS_PICK_M.INSERT_DATE IS 'Ngày tạo bản ghi';
COMMENT ON COLUMN WMS_PICK_M.LAST_DATE IS 'Ngày sửa cuối';
COMMENT ON COLUMN WMS_PICK_M.COL1 IS 'Kênh phân phối';
COMMENT ON COLUMN WMS_PICK_M.INTERFACE_NO IS 'Mã giao diện chuyển lên SAP';

CREATE TABLE WMS_PICK_D (
  PICK_NO                   VARCHAR2(20) NOT NULL,
  PICK_SEQ                  NUMBER(15) NOT NULL,
  RESERVED_NO               VARCHAR2(20),
  RESERVED_SEQ              NUMBER(4),
  ITEM_NO                   VARCHAR2(30),
  REQ_QTY                   NUMBER(14,4),
  ALLOW_QTY                 NUMBER(14,4),
  FINISH_QTY                NUMBER(14,4),
  NOTE                      VARCHAR2(200),
  INSERT_USER               VARCHAR2(20),
  INSERT_DATE               DATE,
  LAST_DATE                 DATE,
  COL1                      NUMBER(14,4),
  COL2                      NUMBER(14,4),
  COL3                      VARCHAR2(20),
  COL4                      VARCHAR2(20),
  COL5                      VARCHAR2(20),
  TRANS_REASON              VARCHAR2(20),
  PRODUCTION_ORDER          VARCHAR2(20),
  IS_DELETE                 VARCHAR2(4),
  SAP_SYNC_DATE             DATE,
  CONSTRAINT PK_MOCK_04 PRIMARY KEY (PICK_NO,PICK_SEQ)
);
COMMENT ON TABLE WMS_PICK_D IS '[MOCK] Phiếu lãnh/trả liệu - chi tiết';
COMMENT ON COLUMN WMS_PICK_D.PICK_NO IS 'Mã đơn lãnh/trả liệu';
COMMENT ON COLUMN WMS_PICK_D.PICK_SEQ IS 'Số dòng đơn lãnh/trả liệu';
COMMENT ON COLUMN WMS_PICK_D.RESERVED_NO IS 'Mã đơn dự trữ';
COMMENT ON COLUMN WMS_PICK_D.RESERVED_SEQ IS 'Số dòng đơn dự trữ';
COMMENT ON COLUMN WMS_PICK_D.ITEM_NO IS 'Mã liệu';
COMMENT ON COLUMN WMS_PICK_D.REQ_QTY IS 'Số lượng yêu cầu';
COMMENT ON COLUMN WMS_PICK_D.ALLOW_QTY IS 'Số lượng tối đa cho phép';
COMMENT ON COLUMN WMS_PICK_D.FINISH_QTY IS 'Số lượng đã lãnh/ trả';
COMMENT ON COLUMN WMS_PICK_D.NOTE IS 'Ghi chú';
COMMENT ON COLUMN WMS_PICK_D.INSERT_USER IS 'Người tạo';
COMMENT ON COLUMN WMS_PICK_D.INSERT_DATE IS 'Ngày tạo bản ghi';
COMMENT ON COLUMN WMS_PICK_D.LAST_DATE IS 'Ngày sửa cuối';
COMMENT ON COLUMN WMS_PICK_D.COL3 IS 'S.O';
COMMENT ON COLUMN WMS_PICK_D.COL4 IS 'Size S.O';
COMMENT ON COLUMN WMS_PICK_D.COL5 IS 'ART';
COMMENT ON COLUMN WMS_PICK_D.PRODUCTION_ORDER IS 'Mã đơn công phụ';
COMMENT ON COLUMN WMS_PICK_D.IS_DELETE IS 'Đánh dấu xóa X-Đã xóa';
COMMENT ON COLUMN WMS_PICK_D.SAP_SYNC_DATE IS 'Thời gian phân phát cuối cùng của SAP';

CREATE TABLE T_WMS_LOGISTICS_PICK_M (
  PICK_NO                   VARCHAR2(20) NOT NULL,
  REQ_DATE                  DATE,
  ORG_ID                    VARCHAR2(20) NOT NULL,
  STOC_NO                   VARCHAR2(20),
  DEPT_NO                   VARCHAR2(20),
  COSTCENTER_NO             VARCHAR2(20),
  ITEM_TYPE_NO              VARCHAR2(8),
  INSERT_USER_ID            VARCHAR2(20),
  STATUS                    VARCHAR2(2),
  VIA_OA                    VARCHAR2(1),
  OA_NO                     VARCHAR2(20),
  OA_STATUS                 VARCHAR2(2),
  PICK_TYPE                 VARCHAR2(4),
  PRINT_STATUS              VARCHAR2(1),
  CONSTRAINT PK_MOCK_05 PRIMARY KEY (PICK_NO)
);
COMMENT ON TABLE T_WMS_LOGISTICS_PICK_M IS '[MOCK] Phiếu VPP/hậu cần qua OA - header';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_M.PICK_NO IS 'Số phiếu LG';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_M.REQ_DATE IS 'Ngày yêu cầu';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_M.ORG_ID IS 'Nhà máy';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_M.STOC_NO IS 'Kho';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_M.DEPT_NO IS 'Bộ phận';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_M.COSTCENTER_NO IS 'Trung tâm chi phí';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_M.ITEM_TYPE_NO IS 'Loại vật tư';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_M.INSERT_USER_ID IS 'Người tạo';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_M.STATUS IS 'Trạng thái phiếu (quan sát: 1, 2, 7, 99)';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_M.VIA_OA IS 'Có đi qua OA (Y/N)';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_M.OA_NO IS 'Số đơn OA';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_M.OA_STATUS IS 'Trạng thái OA (quan sát: 3, 4, 5, NULL)';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_M.PICK_TYPE IS 'Loại phiếu (1, 2); ý nghĩa chưa xác nhận';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_M.PRINT_STATUS IS 'Trạng thái in';

CREATE TABLE T_WMS_LOGISTICS_PICK_D (
  PICK_NO                   VARCHAR2(20) NOT NULL,
  PICK_SEQ                  NUMBER(15) NOT NULL,
  ITEM_NO                   VARCHAR2(30),
  ITEM_NAME                 VARCHAR2(100),
  PR_UNIT                   VARCHAR2(8),
  REQ_QTY                   NUMBER(14,4),
  FINISH_QTY                NUMBER(14,4),
  CONSTRAINT PK_MOCK_06 PRIMARY KEY (PICK_NO,PICK_SEQ)
);
COMMENT ON TABLE T_WMS_LOGISTICS_PICK_D IS '[MOCK] Phiếu VPP/hậu cần - chi tiết';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_D.PICK_NO IS 'Số phiếu LG';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_D.PICK_SEQ IS 'Số dòng';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_D.ITEM_NO IS 'Mã vật tư';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_D.ITEM_NAME IS 'Tên vật tư';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_D.PR_UNIT IS 'Đơn vị';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_D.REQ_QTY IS 'SL yêu cầu';
COMMENT ON COLUMN T_WMS_LOGISTICS_PICK_D.FINISH_QTY IS 'SL đã cấp';

CREATE TABLE MES010M (
  ID                        NUMBER(11) NOT NULL,
  PRODUCTION_ORDER          VARCHAR2(50 CHAR) NOT NULL,
  SALES_ORDER               VARCHAR2(50 CHAR),
  ORDER_DATE                VARCHAR2(50 CHAR),
  MATERIAL_NO               VARCHAR2(50 CHAR) NOT NULL,
  MATERIAL_NAME             VARCHAR2(50 CHAR),
  MATERIAL_SPECIFICATIONS   VARCHAR2(100 CHAR),
  QTY                       NUMBER,
  QTY_FINISH                NUMBER,
  QTY_BAD                   NUMBER,
  QTY_BF                    NUMBER,
  PROCESS                   VARCHAR2(50 CHAR),
  PRODUCTIONLINE_NO         VARCHAR2(50 CHAR),
  QAPROCESS_NO              VARCHAR2(50 CHAR),
  STATUS                    VARCHAR2(20 CHAR),
  DOSUREBY                  VARCHAR2(20 CHAR),
  DOSUREDATETIME            VARCHAR2(19 CHAR),
  AUDITBY                   VARCHAR2(20 CHAR),
  AUDITDATETIME             VARCHAR2(19 CHAR),
  ORG                       VARCHAR2(20 CHAR),
  ENABLE                    VARCHAR2(50 CHAR),
  CREATEBY                  VARCHAR2(20 CHAR),
  CREATEDATE                VARCHAR2(10 CHAR),
  CREATETIME                VARCHAR2(8 CHAR),
  MODIFYBY                  VARCHAR2(20 CHAR),
  MODIFYDATE                VARCHAR2(10 CHAR),
  MODIFYTIME                VARCHAR2(8 CHAR),
  DELETEBY                  VARCHAR2(20 CHAR),
  DELETEDATE                VARCHAR2(10 CHAR),
  DELETETIME                VARCHAR2(8 CHAR),
  ISDELETE                  VARCHAR2(50 CHAR),
  GUID                      VARCHAR2(50 CHAR),
  TIMESTAMP                 BLOB,
  SYN_TIME                  VARCHAR2(50 CHAR),
  ERP_SYN_TIME              VARCHAR2(50 CHAR),
  ERP_DOC                   VARCHAR2(50 CHAR),
  UDF01                     VARCHAR2(100 CHAR),
  UDF02                     VARCHAR2(100 CHAR),
  UDF03                     VARCHAR2(100 CHAR),
  UDF04                     VARCHAR2(100 CHAR),
  UDF05                     VARCHAR2(100 CHAR),
  UDF06                     VARCHAR2(100 CHAR),
  UDF07                     VARCHAR2(100 CHAR),
  UDF08                     VARCHAR2(100 CHAR),
  UDF09                     VARCHAR2(100 CHAR),
  UDF10                     VARCHAR2(100 CHAR),
  DATE_FINISH_PLAN          VARCHAR2(50 CHAR),
  DATE_FINISH               VARCHAR2(50 CHAR),
  DATE_START_PLAN           VARCHAR2(50 CHAR),
  DATE_START                VARCHAR2(50 CHAR),
  MATERIAL_PACK_NO          VARCHAR2(20 CHAR),
  MATERIAL_PKG_TYPE         VARCHAR2(20 CHAR),
  QTY_QA                    NUMBER,
  LOT_BARCODE               VARCHAR2(100 CHAR),
  QASTANDARD                VARCHAR2(100 CHAR),
  MATERIAL_VER              VARCHAR2(100 CHAR),
  BILL_NO                   VARCHAR2(100 CHAR),
  TABLE_NAME                VARCHAR2(100 CHAR),
  SALES_ORDER_ID            VARCHAR2(20 CHAR),
  MATERIAL_MANUFACTURER     VARCHAR2(20 CHAR),
  MATERIAL_GRADE            VARCHAR2(20 CHAR),
  DIAMETER                  VARCHAR2(20 CHAR),
  HIGH_MAX                  VARCHAR2(20 CHAR),
  HIGH_MIN                  VARCHAR2(20 CHAR),
  SIDE_LENGTH               VARCHAR2(20 CHAR),
  RES_MAX                   VARCHAR2(20 CHAR),
  RES_MIN                   VARCHAR2(20 CHAR),
  MPD_MAX                   VARCHAR2(20 CHAR),
  BOW_MAX                   VARCHAR2(20 CHAR),
  BOW_MIN                   VARCHAR2(20 CHAR),
  LTV_MAX                   VARCHAR2(20 CHAR),
  WARP_MAX                  VARCHAR2(20 CHAR),
  TTV_MAX                   VARCHAR2(20 CHAR),
  ORDER_TYPE                VARCHAR2(10 CHAR),
  PRINT1                    VARCHAR2(100 CHAR),
  PRINT2                    VARCHAR2(100 CHAR) NOT NULL,
  PRINT3                    VARCHAR2(100 CHAR),
  PRINT4                    VARCHAR2(100 CHAR),
  PRINT5                    VARCHAR2(100 CHAR),
  PRINT6                    VARCHAR2(100 CHAR),
  PRINT7                    VARCHAR2(100 CHAR),
  PRINT8                    VARCHAR2(100 CHAR),
  PRINT9                    VARCHAR2(100 CHAR),
  PRINT10                   VARCHAR2(100 CHAR),
  EMERGENT                  VARCHAR2(100 CHAR),
  PROCESS_NAME              VARCHAR2(100 CHAR),
  NOTE                      VARCHAR2(100 CHAR),
  SALES_SEQ                 VARCHAR2(10 CHAR),
  UNIT                      VARCHAR2(10 CHAR),
  SAP_SYNC_DATE             DATE,
  CONSTRAINT PK_MOCK_07 PRIMARY KEY (ID)
);
COMMENT ON TABLE MES010M IS '[MOCK] Lệnh sản xuất con';
COMMENT ON COLUMN MES010M.ID IS 'Khóa chính';
COMMENT ON COLUMN MES010M.PRODUCTION_ORDER IS 'Đơn công sản xuất phụ';
COMMENT ON COLUMN MES010M.SALES_ORDER IS 'S.O';
COMMENT ON COLUMN MES010M.ORDER_DATE IS 'Ngày đặt hàng';
COMMENT ON COLUMN MES010M.MATERIAL_NO IS 'Mã liệu';
COMMENT ON COLUMN MES010M.MATERIAL_NAME IS 'Tên liệu';
COMMENT ON COLUMN MES010M.MATERIAL_SPECIFICATIONS IS 'Quy định（SIZE）';
COMMENT ON COLUMN MES010M.QTY IS 'Số lượng kế hoạch';
COMMENT ON COLUMN MES010M.QTY_FINISH IS 'Số lượng đã sản xuất';
COMMENT ON COLUMN MES010M.QTY_BAD IS 'Số lượng không đạt';
COMMENT ON COLUMN MES010M.QTY_BF IS 'Số lượng báo phế';
COMMENT ON COLUMN MES010M.PROCESS IS 'Mã lưu trình công nghệ';
COMMENT ON COLUMN MES010M.PRODUCTIONLINE_NO IS 'Mã trung tâm việc làm';
COMMENT ON COLUMN MES010M.QAPROCESS_NO IS 'Lưu trình kiểm tra chất lượng';
COMMENT ON COLUMN MES010M.STATUS IS 'Trạng thái';
COMMENT ON COLUMN MES010M.DOSUREBY IS 'Người xác nhận';
COMMENT ON COLUMN MES010M.DOSUREDATETIME IS 'Ngày xác nhận';
COMMENT ON COLUMN MES010M.AUDITBY IS 'Người phê duyệt';
COMMENT ON COLUMN MES010M.AUDITDATETIME IS 'Thời gian ngày phê duyệt';
COMMENT ON COLUMN MES010M.ORG IS 'Tổ chức（mã nhà máy）';
COMMENT ON COLUMN MES010M.ENABLE IS 'Có mở không';
COMMENT ON COLUMN MES010M.CREATEBY IS 'Người tạo';
COMMENT ON COLUMN MES010M.CREATEDATE IS 'Ngày tạo';
COMMENT ON COLUMN MES010M.CREATETIME IS 'Thời gian tạo';
COMMENT ON COLUMN MES010M.MODIFYBY IS 'Người thay đổi';
COMMENT ON COLUMN MES010M.MODIFYDATE IS 'Ngày thay đổi';
COMMENT ON COLUMN MES010M.MODIFYTIME IS 'Thời gian sửa đổi';
COMMENT ON COLUMN MES010M.DELETEBY IS 'Người xóa';
COMMENT ON COLUMN MES010M.DELETEDATE IS 'Ngày xóa';
COMMENT ON COLUMN MES010M.DELETETIME IS 'Thời gian xóa';
COMMENT ON COLUMN MES010M.ISDELETE IS 'Đã xóa hay chưa';
COMMENT ON COLUMN MES010M.GUID IS 'Ký hiệu duy nhất toàn bộ';
COMMENT ON COLUMN MES010M.TIMESTAMP IS 'Dấu thời gian';
COMMENT ON COLUMN MES010M.SYN_TIME IS 'Thời gian đồng bộ';
COMMENT ON COLUMN MES010M.ERP_SYN_TIME IS 'ERPThời gian đồng bộ';
COMMENT ON COLUMN MES010M.ERP_DOC IS 'tên văn bản nhập vào ERP';
COMMENT ON COLUMN MES010M.UDF01 IS 'Đơn công chính';
COMMENT ON COLUMN MES010M.UDF02 IS 'Liệu cơ bản';
COMMENT ON COLUMN MES010M.UDF03 IS 'PO khách hàng';
COMMENT ON COLUMN MES010M.UDF04 IS 'Thời gian xác nhận';
COMMENT ON COLUMN MES010M.UDF05 IS 'Mã lệnh';
COMMENT ON COLUMN MES010M.UDF06 IS 'Định tuyến công nghệ';
COMMENT ON COLUMN MES010M.UDF07 IS 'Phiên bản định tuyến công nghệ';
COMMENT ON COLUMN MES010M.UDF08 IS 'BOM';
COMMENT ON COLUMN MES010M.UDF09 IS 'Phiên bản BOM';
COMMENT ON COLUMN MES010M.UDF10 IS 'ARTNO';
COMMENT ON COLUMN MES010M.PRINT1 IS 'ART SIZE';
COMMENT ON COLUMN MES010M.PRINT2 IS 'Có phải đã phân bổ không?';
COMMENT ON COLUMN MES010M.NOTE IS 'Ghi chú';
COMMENT ON COLUMN MES010M.SALES_SEQ IS 'STT S.O';
COMMENT ON COLUMN MES010M.UNIT IS 'Đơn vị';
COMMENT ON COLUMN MES010M.SAP_SYNC_DATE IS 'ThỜI gian phát xuống cuối cùng của SAP';

CREATE TABLE MES010A4 (
  ID                        NUMBER(20) NOT NULL,
  PRODUCTION_ORDER          VARCHAR2(50 CHAR) NOT NULL,
  MATERIAL_NO               VARCHAR2(200 CHAR),
  MATERIAL_NAME             VARCHAR2(200 CHAR),
  BOM_VER                   VARCHAR2(200 CHAR),
  PRODUCTS_BARCODE          VARCHAR2(200 CHAR),
  MATERIAL_SPECIFICATIONS   VARCHAR2(200 CHAR),
  SERIAL_NUMBER             VARCHAR2(200 CHAR),
  MATERIAL_NO2              VARCHAR2(200 CHAR),
  MATERIAL_NAME2            VARCHAR2(200 CHAR),
  MATERIAL_SPECIFICATIONS2  VARCHAR2(200 CHAR),
  PROCESS_NO                VARCHAR2(200 CHAR),
  PROCESS_NAME              VARCHAR2(200 CHAR),
  PROCEDURE_NO              VARCHAR2(200 CHAR),
  PROCEDURE_NAME            VARCHAR2(200 CHAR),
  PROCEDURE_DESCRIPTION     VARCHAR2(200 CHAR),
  QTY                       NUMBER,
  WASTAGE_RATE              NUMBER,
  QTY2                      NUMBER,
  QTY3                      NUMBER,
  QTY4                      NUMBER,
  ORG                       VARCHAR2(20 CHAR),
  ENABLE                    VARCHAR2(50 CHAR),
  CREATEBY                  VARCHAR2(20 CHAR),
  CREATEDATE                VARCHAR2(10 CHAR),
  CREATETIME                VARCHAR2(8 CHAR),
  MODIFYBY                  VARCHAR2(20 CHAR),
  MODIFYDATE                VARCHAR2(10 CHAR),
  MODIFYTIME                VARCHAR2(8 CHAR),
  DELETEBY                  VARCHAR2(20 CHAR),
  DELETEDATE                VARCHAR2(10 CHAR),
  DELETETIME                VARCHAR2(8 CHAR),
  ISDELETE                  VARCHAR2(50 CHAR),
  GUID                      VARCHAR2(50 CHAR),
  TIMESTAMP                 BLOB,
  GXU                       VARCHAR2(50 CHAR),
  SYN_TIME                  VARCHAR2(50 CHAR),
  ERP_SYN_TIME              VARCHAR2(50 CHAR),
  ERP_DOC                   VARCHAR2(50 CHAR),
  UDF01                     VARCHAR2(100 CHAR),
  UDF02                     VARCHAR2(100 CHAR),
  UDF03                     VARCHAR2(100 CHAR),
  UDF04                     VARCHAR2(100 CHAR),
  UDF05                     VARCHAR2(100 CHAR),
  UDF06                     VARCHAR2(100 CHAR),
  UDF07                     VARCHAR2(100 CHAR),
  UDF08                     VARCHAR2(100 CHAR),
  UDF09                     VARCHAR2(100 CHAR),
  UDF10                     VARCHAR2(100 CHAR),
  UNIT                      VARCHAR2(100 CHAR),
  QTY_BASE                  VARCHAR2(100 CHAR),
  ORDERBOM_CODE             VARCHAR2(20 CHAR) NOT NULL,
  ORDERBOM_LINENO           VARCHAR2(20 CHAR) NOT NULL,
  BOM_SERIALNO              VARCHAR2(10 CHAR),
  RESERVED_LINENO           VARCHAR2(20 CHAR) NOT NULL,
  CONSTRAINT PK_MOCK_08 PRIMARY KEY (ID)
);
COMMENT ON TABLE MES010A4 IS '[MOCK] BOM của lệnh sản xuất';
COMMENT ON COLUMN MES010A4.ID IS 'Khóa chính';
COMMENT ON COLUMN MES010A4.PRODUCTION_ORDER IS 'Đơn công sản xuất phụ';
COMMENT ON COLUMN MES010A4.MATERIAL_NO IS 'Mã liệu';
COMMENT ON COLUMN MES010A4.MATERIAL_NAME IS 'Tên liệu';
COMMENT ON COLUMN MES010A4.BOM_VER IS 'Mã BOM';
COMMENT ON COLUMN MES010A4.MATERIAL_SPECIFICATIONS IS 'Quy cách liệu';
COMMENT ON COLUMN MES010A4.SERIAL_NUMBER IS 'STT';
COMMENT ON COLUMN MES010A4.MATERIAL_NO2 IS 'Mã liệu phụ';
COMMENT ON COLUMN MES010A4.MATERIAL_NAME2 IS 'Tên kiện phụ';
COMMENT ON COLUMN MES010A4.MATERIAL_SPECIFICATIONS2 IS 'Quy cách kiện phụ';
COMMENT ON COLUMN MES010A4.QTY IS 'Lượng sử dụng';
COMMENT ON COLUMN MES010A4.WASTAGE_RATE IS 'Tỉ lệ hao tổn';
COMMENT ON COLUMN MES010A4.QTY2 IS 'Số lượng cần lãnh';
COMMENT ON COLUMN MES010A4.QTY3 IS 'Số lượng lãnh dùng';
COMMENT ON COLUMN MES010A4.QTY4 IS 'Số lượng liệu nhập';
COMMENT ON COLUMN MES010A4.ORG IS 'Tổ chức（Mã nhà máy）';
COMMENT ON COLUMN MES010A4.ENABLE IS 'Có mở không';
COMMENT ON COLUMN MES010A4.CREATEBY IS 'Người tạo';
COMMENT ON COLUMN MES010A4.CREATEDATE IS 'Ngày tạo';
COMMENT ON COLUMN MES010A4.CREATETIME IS 'Thời gian tạo';
COMMENT ON COLUMN MES010A4.MODIFYBY IS 'Người thay đổi';
COMMENT ON COLUMN MES010A4.MODIFYDATE IS 'Ngày thay đổi';
COMMENT ON COLUMN MES010A4.MODIFYTIME IS 'Thời gian sửa đổi';
COMMENT ON COLUMN MES010A4.DELETEBY IS 'Người xóa';
COMMENT ON COLUMN MES010A4.DELETEDATE IS 'Ngày xóa';
COMMENT ON COLUMN MES010A4.DELETETIME IS 'Thời gian xóa';
COMMENT ON COLUMN MES010A4.ISDELETE IS 'Đã xóa hay chưa';
COMMENT ON COLUMN MES010A4.GUID IS 'Ký hiệu duy nhất toàn bộ';
COMMENT ON COLUMN MES010A4.TIMESTAMP IS 'Dấu thời gian';
COMMENT ON COLUMN MES010A4.SYN_TIME IS 'Thời gian đồng bộ';
COMMENT ON COLUMN MES010A4.UDF01 IS 'Bộ vị';
COMMENT ON COLUMN MES010A4.UDF02 IS 'Công nghệ đặc biệt';
COMMENT ON COLUMN MES010A4.UDF03 IS 'Qúa trình';
COMMENT ON COLUMN MES010A4.UDF04 IS 'Đơn vị';
COMMENT ON COLUMN MES010A4.UDF05 IS 'Mã tổ kiện';
COMMENT ON COLUMN MES010A4.UNIT IS 'Đơn vị';
COMMENT ON COLUMN MES010A4.ORDERBOM_CODE IS 'Mã BOM đơn công';
COMMENT ON COLUMN MES010A4.ORDERBOM_LINENO IS 'Số dòng BOM đơn công';
COMMENT ON COLUMN MES010A4.BOM_SERIALNO IS 'Số thứ tự BOM';
COMMENT ON COLUMN MES010A4.RESERVED_LINENO IS 'Số dòng dự lưu';

CREATE TABLE WMS_ISSUE_M (
  ISSUE_NO                  VARCHAR2(20) NOT NULL,
  ORG_ID                    VARCHAR2(20) NOT NULL,
  STOC_NO                   VARCHAR2(20) NOT NULL,
  ISSUE_TYPE                VARCHAR2(2),
  ISSUE_DATE                DATE,
  SOURCE_NO                 VARCHAR2(20),
  DEPT_NO                   VARCHAR2(20),
  COST_CENTER               VARCHAR2(20),
  TRANS_TYPE                VARCHAR2(8),
  REMARK                    VARCHAR2(300),
  STATUS                    VARCHAR2(2),
  INSERT_USER               VARCHAR2(20),
  INSERT_DATE               DATE NOT NULL,
  REVIEW_USER               VARCHAR2(20),
  REVIEW_DATE               DATE,
  LAST_USER                 VARCHAR2(20),
  LAST_DATE                 DATE NOT NULL,
  CREATE_TYPE               VARCHAR2(8),
  TRANS_REASON              VARCHAR2(8),
  IN_ORG_ID                 VARCHAR2(20),
  COL3                      VARCHAR2(2),
  COL4                      VARCHAR2(40),
  COL5                      VARCHAR2(20),
  COL6                      NUMBER(20,4),
  VOUCHER_NO                VARCHAR2(20),
  CONSTRAINT PK_MOCK_09 PRIMARY KEY (ISSUE_NO)
);
COMMENT ON TABLE WMS_ISSUE_M IS '[MOCK] Phiếu xuất kho - header';
COMMENT ON COLUMN WMS_ISSUE_M.ISSUE_NO IS 'Mã đơn phát liệu';
COMMENT ON COLUMN WMS_ISSUE_M.ORG_ID IS 'Mã nhà máy phát hàng';
COMMENT ON COLUMN WMS_ISSUE_M.STOC_NO IS 'Mã kho';
COMMENT ON COLUMN WMS_ISSUE_M.ISSUE_TYPE IS 'Loại phát liệu  A-phát liệu đơn lãnh liệu  B-phát những liệu vụn khác C-Phát vụn trung tâm chi phí D-Phân phối/Chuyển kho E-Đơn trả hàng thu mua F-Đơn Claim trả hàng G- xuất kho phân phối GS-dựa vào S.O xuất kho phân phối H- xuất kho báo phế P-Nhận vào bằng với phát liệu EP-Trả hàng đơn thu mua AU-bù trừ bao bì';
COMMENT ON COLUMN WMS_ISSUE_M.ISSUE_DATE IS 'Ngày phát liệu';
COMMENT ON COLUMN WMS_ISSUE_M.SOURCE_NO IS 'Mã đơn gốc –đơn lãnh liệu';
COMMENT ON COLUMN WMS_ISSUE_M.DEPT_NO IS 'Bộ phận lãnh liệu';
COMMENT ON COLUMN WMS_ISSUE_M.COST_CENTER IS 'Trung tâm chi phí';
COMMENT ON COLUMN WMS_ISSUE_M.TRANS_TYPE IS 'Loại thay đổi';
COMMENT ON COLUMN WMS_ISSUE_M.REMARK IS 'Ghi chú';
COMMENT ON COLUMN WMS_ISSUE_M.STATUS IS 'Trạng thái (tài liệu không liệt kê mã)';
COMMENT ON COLUMN WMS_ISSUE_M.INSERT_USER IS 'Người tạo';
COMMENT ON COLUMN WMS_ISSUE_M.INSERT_DATE IS 'Ngày tạo bản ghi';
COMMENT ON COLUMN WMS_ISSUE_M.REVIEW_USER IS 'Người duyệt';
COMMENT ON COLUMN WMS_ISSUE_M.REVIEW_DATE IS 'Ngày duyệt';
COMMENT ON COLUMN WMS_ISSUE_M.LAST_USER IS 'Người sửa cuối';
COMMENT ON COLUMN WMS_ISSUE_M.LAST_DATE IS 'Ngày sửa cuối';
COMMENT ON COLUMN WMS_ISSUE_M.CREATE_TYPE IS 'Loại thao tác  A-quét xuất nhập kho B-xuất nhập kho thủ công  C-check hệ thống';
COMMENT ON COLUMN WMS_ISSUE_M.TRANS_REASON IS 'Nguyên nhân thay đổi';
COMMENT ON COLUMN WMS_ISSUE_M.IN_ORG_ID IS 'mã nhà máy nhận hàng đơn phân phối';
COMMENT ON COLUMN WMS_ISSUE_M.COL3 IS 'Trạng thái in';
COMMENT ON COLUMN WMS_ISSUE_M.COL4 IS 'Mã đơn gởi hàng';
COMMENT ON COLUMN WMS_ISSUE_M.COL5 IS 'Mã đơn gốc trả liệu thành phẩm';
COMMENT ON COLUMN WMS_ISSUE_M.COL6 IS 'Ghi chú';
COMMENT ON COLUMN WMS_ISSUE_M.VOUCHER_NO IS 'Số voucher SAP; mock chỉ có khi STATUS=5';

CREATE TABLE WMS_ISSUE_D (
  ISSUE_NO                  VARCHAR2(20) NOT NULL,
  ISSUE_SEQ                 NUMBER(15) NOT NULL,
  ORG_ID                    VARCHAR2(20) NOT NULL,
  STOC_NO                   VARCHAR2(20) NOT NULL,
  SOURCE_NO                 VARCHAR2(20),
  SOURCE_SEQ                NUMBER(15),
  ITEM_NO                   VARCHAR2(30),
  PR_UNIT                   VARCHAR2(8),
  BATCH_NO                  VARCHAR2(20),
  LOCATION_CODE             VARCHAR2(20),
  OV_QTY                    NUMBER(14,4),
  NOTE                      VARCHAR2(300),
  INSERT_DATE               DATE,
  LAST_DATE                 DATE,
  COL1                      VARCHAR2(20),
  COL2                      VARCHAR2(20),
  COL3                      VARCHAR2(40),
  COL4                      VARCHAR2(40),
  COL5                      NUMBER(20,4),
  COL6                      NUMBER(20,4),
  P_SRC_NO                  VARCHAR2(20),
  P_ITEM_NO                 VARCHAR2(30),
  CONSTRAINT PK_MOCK_10 PRIMARY KEY (ISSUE_NO,ISSUE_SEQ)
);
COMMENT ON TABLE WMS_ISSUE_D IS '[MOCK] Phiếu xuất kho - chi tiết';
COMMENT ON COLUMN WMS_ISSUE_D.ISSUE_NO IS 'Mục đơn phát liệu';
COMMENT ON COLUMN WMS_ISSUE_D.ISSUE_SEQ IS 'Số dòng phiếu xuất';
COMMENT ON COLUMN WMS_ISSUE_D.ORG_ID IS 'Mã nhà máy';
COMMENT ON COLUMN WMS_ISSUE_D.STOC_NO IS 'Mã kho';
COMMENT ON COLUMN WMS_ISSUE_D.SOURCE_NO IS 'Mã đơn lãnh liệu';
COMMENT ON COLUMN WMS_ISSUE_D.SOURCE_SEQ IS 'Mục đơn lãnh liệu';
COMMENT ON COLUMN WMS_ISSUE_D.ITEM_NO IS 'Mã phát liệu';
COMMENT ON COLUMN WMS_ISSUE_D.PR_UNIT IS 'Đơn vị';
COMMENT ON COLUMN WMS_ISSUE_D.BATCH_NO IS 'Lô';
COMMENT ON COLUMN WMS_ISSUE_D.LOCATION_CODE IS 'Không gian lưu trữ';
COMMENT ON COLUMN WMS_ISSUE_D.OV_QTY IS 'Số lượng phát liệu';
COMMENT ON COLUMN WMS_ISSUE_D.NOTE IS 'Ghi chú';
COMMENT ON COLUMN WMS_ISSUE_D.INSERT_DATE IS 'Ngày tạo bản ghi';
COMMENT ON COLUMN WMS_ISSUE_D.LAST_DATE IS 'Ngày sửa cuối';
COMMENT ON COLUMN WMS_ISSUE_D.P_SRC_NO IS 'Đơn gốc mã đơn chính/Mã đơn công';
COMMENT ON COLUMN WMS_ISSUE_D.P_ITEM_NO IS 'Mã liệu yêu cầu';

CREATE TABLE WMS_ISSUE_SALEORDER (
  ISSUE_NO                  VARCHAR2(20) NOT NULL,
  ISSUE_SEQ                 NUMBER(4) NOT NULL,
  PLAN_SEQ                  NUMBER(4) NOT NULL,
  SOURCE_NO                 VARCHAR2(20),
  SOURCE_SEQ                NUMBER(4),
  OV_QTY                    NUMBER(14,4),
  SALE_ORDER                VARCHAR2(20) NOT NULL,
  LOCATION_CODE             VARCHAR2(20) NOT NULL,
  CONSTRAINT PK_MOCK_11 PRIMARY KEY (ISSUE_NO,ISSUE_SEQ,PLAN_SEQ)
);
COMMENT ON TABLE WMS_ISSUE_SALEORDER IS '[MOCK] Phân bổ dòng xuất G/GS theo SO';
COMMENT ON COLUMN WMS_ISSUE_SALEORDER.ISSUE_NO IS 'Mã đơn phát liệu';
COMMENT ON COLUMN WMS_ISSUE_SALEORDER.ISSUE_SEQ IS 'Mục phát liệu';
COMMENT ON COLUMN WMS_ISSUE_SALEORDER.PLAN_SEQ IS 'Mục dòng kế hoạch';
COMMENT ON COLUMN WMS_ISSUE_SALEORDER.SOURCE_NO IS 'Mã đơn gốc';
COMMENT ON COLUMN WMS_ISSUE_SALEORDER.SOURCE_SEQ IS 'Đơn gốcSố dòng';
COMMENT ON COLUMN WMS_ISSUE_SALEORDER.OV_QTY IS 'Số lượng phát liệu';
COMMENT ON COLUMN WMS_ISSUE_SALEORDER.SALE_ORDER IS 'Mã đơn SO';
COMMENT ON COLUMN WMS_ISSUE_SALEORDER.LOCATION_CODE IS 'Không gian lưu trữ';

CREATE TABLE WMS_ADJUST_STOC_M (
  ADJUST_NO                 VARCHAR2(20) NOT NULL,
  ORG_ID                    VARCHAR2(20) NOT NULL,
  STOC_NO                   VARCHAR2(20) NOT NULL,
  TYPE                      VARCHAR2(4) NOT NULL,
  ADJUST_DATE               DATE,
  TRANS_TYPE                VARCHAR2(8),
  NOTE                      VARCHAR2(300),
  STATUS                    VARCHAR2(2),
  INSERT_USER               VARCHAR2(20),
  INSERT_DATE               DATE NOT NULL,
  LAST_USER                 VARCHAR2(20),
  LAST_DATE                 DATE NOT NULL,
  MARK                      VARCHAR2(2),
  CONSTRAINT PK_MOCK_12 PRIMARY KEY (ADJUST_NO)
);
COMMENT ON TABLE WMS_ADJUST_STOC_M IS '[MOCK] Chuyển đổi tồn kho - header';
COMMENT ON COLUMN WMS_ADJUST_STOC_M.ADJUST_NO IS 'Mã đơn';
COMMENT ON COLUMN WMS_ADJUST_STOC_M.ORG_ID IS 'Nhà máy';
COMMENT ON COLUMN WMS_ADJUST_STOC_M.STOC_NO IS 'Kho';
COMMENT ON COLUMN WMS_ADJUST_STOC_M.TYPE IS 'Loại hình   B-Phân bổ lô   I-Thay thế liệu   S-Thay thế không gian lưu trữ';
COMMENT ON COLUMN WMS_ADJUST_STOC_M.ADJUST_DATE IS 'Ngày điều chỉnh';
COMMENT ON COLUMN WMS_ADJUST_STOC_M.TRANS_TYPE IS 'Loại hình thay đổi';
COMMENT ON COLUMN WMS_ADJUST_STOC_M.NOTE IS 'Ghi chú';
COMMENT ON COLUMN WMS_ADJUST_STOC_M.STATUS IS 'Trạng thái (tài liệu không liệt kê mã)';
COMMENT ON COLUMN WMS_ADJUST_STOC_M.INSERT_USER IS 'Người tạo';
COMMENT ON COLUMN WMS_ADJUST_STOC_M.INSERT_DATE IS 'Ngày tạo bản ghi';
COMMENT ON COLUMN WMS_ADJUST_STOC_M.LAST_USER IS 'Người sửa cuối';
COMMENT ON COLUMN WMS_ADJUST_STOC_M.LAST_DATE IS 'Ngày sửa cuối';
COMMENT ON COLUMN WMS_ADJUST_STOC_M.MARK IS 'Chuyển tồn kho có sẵn';

CREATE TABLE WMS_ADJUST_STOC_D (
  ADJUST_NO                 VARCHAR2(20) NOT NULL,
  ADJUST_SEQ                VARCHAR2(20) NOT NULL,
  ORG_ID                    VARCHAR2(20) NOT NULL,
  STOC_NO                   VARCHAR2(20) NOT NULL,
  ITEM_NO1                  VARCHAR2(30) NOT NULL,
  ITEM_NO2                  VARCHAR2(30),
  BATCH_NO1                 VARCHAR2(20),
  BATCH_NO2                 VARCHAR2(20),
  SHELF_NO1                 VARCHAR2(20),
  SHELF_NO2                 VARCHAR2(20),
  ADJUST_QTY                NUMBER(14,4),
  INSERT_DATE               DATE,
  LAST_DATE                 DATE,
  CONSTRAINT PK_MOCK_13 PRIMARY KEY (ADJUST_NO,ADJUST_SEQ)
);
COMMENT ON TABLE WMS_ADJUST_STOC_D IS '[MOCK] Chuyển đổi tồn kho - chi tiết';
COMMENT ON COLUMN WMS_ADJUST_STOC_D.ADJUST_NO IS 'Mã đơn';
COMMENT ON COLUMN WMS_ADJUST_STOC_D.ADJUST_SEQ IS 'Số dòng';
COMMENT ON COLUMN WMS_ADJUST_STOC_D.ORG_ID IS 'Nhà máy';
COMMENT ON COLUMN WMS_ADJUST_STOC_D.STOC_NO IS 'Kho';
COMMENT ON COLUMN WMS_ADJUST_STOC_D.ITEM_NO1 IS 'Nguyên liệu thô';
COMMENT ON COLUMN WMS_ADJUST_STOC_D.ITEM_NO2 IS 'Nguyên liệu sau khi chuyển đổi';
COMMENT ON COLUMN WMS_ADJUST_STOC_D.BATCH_NO1 IS 'Lô gốc';
COMMENT ON COLUMN WMS_ADJUST_STOC_D.BATCH_NO2 IS 'Lô sau khi thay thế';
COMMENT ON COLUMN WMS_ADJUST_STOC_D.SHELF_NO1 IS 'Không gian lưu trữ ban đầu';
COMMENT ON COLUMN WMS_ADJUST_STOC_D.SHELF_NO2 IS 'Không gian lưu trữ sau khi thay thế';
COMMENT ON COLUMN WMS_ADJUST_STOC_D.ADJUST_QTY IS 'Số lượng điều chỉnh';
COMMENT ON COLUMN WMS_ADJUST_STOC_D.INSERT_DATE IS 'Ngày tạo bản ghi';
COMMENT ON COLUMN WMS_ADJUST_STOC_D.LAST_DATE IS 'Ngày sửa cuối';

CREATE TABLE WMS_STOC_LOCATION (
  ORG_ID                    VARCHAR2(20) NOT NULL,
  STOC_NO                   VARCHAR2(30) NOT NULL,
  ITEM_NO                   VARCHAR2(30) NOT NULL,
  BATCH_NO                  VARCHAR2(20) NOT NULL,
  SHELF_NO                  VARCHAR2(20) NOT NULL,
  STOC_QTY                  NUMBER(20,6),
  INSERT_DATE               DATE,
  LAST_DATE                 DATE,
  ITEM_LRPZ                 VARCHAR2(1),
  STOC_QTY_L                NUMBER(20,6),
  STOC_QTY_R                NUMBER(20,6),
  COLUMN1                   VARCHAR2(20),
  COLUMN2                   VARCHAR2(20),
  COLUMN3                   VARCHAR2(20),
  CONSTRAINT PK_MOCK_14 PRIMARY KEY (ORG_ID,STOC_NO,ITEM_NO,BATCH_NO,SHELF_NO)
);
COMMENT ON TABLE WMS_STOC_LOCATION IS '[MOCK] Tồn kho theo lô và vị trí';
COMMENT ON COLUMN WMS_STOC_LOCATION.ORG_ID IS 'Mã tổ chức (Mã nhà máy)';
COMMENT ON COLUMN WMS_STOC_LOCATION.STOC_NO IS 'Mã kho';
COMMENT ON COLUMN WMS_STOC_LOCATION.ITEM_NO IS 'Mã liệu';
COMMENT ON COLUMN WMS_STOC_LOCATION.BATCH_NO IS 'Lô';
COMMENT ON COLUMN WMS_STOC_LOCATION.STOC_QTY IS 'Lượng tồn trên sổ sách';
COMMENT ON COLUMN WMS_STOC_LOCATION.INSERT_DATE IS 'Ngày tạo bản ghi';
COMMENT ON COLUMN WMS_STOC_LOCATION.LAST_DATE IS 'Ngày sửa cuối';
COMMENT ON COLUMN WMS_STOC_LOCATION.ITEM_LRPZ IS 'Phân biệt trái phải:Y: đúng N: k đúng';
COMMENT ON COLUMN WMS_STOC_LOCATION.STOC_QTY_L IS 'Lượng tồn kho trên sổ của giày trái';
COMMENT ON COLUMN WMS_STOC_LOCATION.STOC_QTY_R IS 'Lượng tồn kho trên sổ của giày phải';

CREATE TABLE MMS_MATERIAL_DEFAULT_STORAGE (
  ORG_ID                    VARCHAR2(20) NOT NULL,
  WAREHOUSE_CODE            VARCHAR2(20) NOT NULL,
  LOCATION_CODE             VARCHAR2(20) NOT NULL,
  ITEM_NO                   VARCHAR2(50) NOT NULL,
  CREATEBY                  VARCHAR2(20),
  CREATETIME                DATE,
  MODIFYBY                  VARCHAR2(20),
  MODIFYTIME                DATE,
  UDF01                     VARCHAR2(20),
  UDF02                     VARCHAR2(20),
  UDF03                     VARCHAR2(20),
  ITEM_TYPE                 VARCHAR2(8),
  OVER_RATE                 NUMBER(8,4),
  PACKING_QTY               NUMBER(6),
  CONSTRAINT PK_MOCK_15 PRIMARY KEY (ORG_ID,WAREHOUSE_CODE,LOCATION_CODE,ITEM_NO)
);
COMMENT ON TABLE MMS_MATERIAL_DEFAULT_STORAGE IS '[MOCK] Thuộc tính mặc định của vật liệu trong kho';
COMMENT ON COLUMN MMS_MATERIAL_DEFAULT_STORAGE.ORG_ID IS 'Mã nhà máy';
COMMENT ON COLUMN MMS_MATERIAL_DEFAULT_STORAGE.WAREHOUSE_CODE IS 'Mã kho';
COMMENT ON COLUMN MMS_MATERIAL_DEFAULT_STORAGE.LOCATION_CODE IS 'Mã vị trí tồn';
COMMENT ON COLUMN MMS_MATERIAL_DEFAULT_STORAGE.ITEM_NO IS 'Mã liệu';
COMMENT ON COLUMN MMS_MATERIAL_DEFAULT_STORAGE.CREATEBY IS 'Người tạo';
COMMENT ON COLUMN MMS_MATERIAL_DEFAULT_STORAGE.CREATETIME IS 'Thời gian tạo';
COMMENT ON COLUMN MMS_MATERIAL_DEFAULT_STORAGE.MODIFYBY IS 'Người sửa';
COMMENT ON COLUMN MMS_MATERIAL_DEFAULT_STORAGE.MODIFYTIME IS 'Thời gian sửa';
COMMENT ON COLUMN MMS_MATERIAL_DEFAULT_STORAGE.UDF01 IS 'Liệu nhận dư';
COMMENT ON COLUMN MMS_MATERIAL_DEFAULT_STORAGE.UDF02 IS 'Lượng phát liệu nhỏ nhất của liệu nhận dư';
COMMENT ON COLUMN MMS_MATERIAL_DEFAULT_STORAGE.ITEM_TYPE IS 'Phân loại tồn kho';
COMMENT ON COLUMN MMS_MATERIAL_DEFAULT_STORAGE.OVER_RATE IS 'Tỷ lệ dư ra nhiều nhất của liệu nhận dư';
COMMENT ON COLUMN MMS_MATERIAL_DEFAULT_STORAGE.PACKING_QTY IS 'Số lượng đóng gói đơn';

CREATE TABLE WMS_TO_SAP_LIST (
  INTERFACE_NO              VARCHAR2(10) NOT NULL,
  GUID                      VARCHAR2(100) NOT NULL,
  VOUCHER_NO                VARCHAR2(20),
  INSERT_DAY                VARCHAR2(8),
  POST_DAY                  VARCHAR2(8),
  SOURCE_NO                 VARCHAR2(20),
  TRANS_TYPE                VARCHAR2(4),
  DEPT_NO                   VARCHAR2(20),
  NOTE                      VARCHAR2(200),
  MARK                      VARCHAR2(2),
  ITEM_NO                   VARCHAR2(30),
  ORG_ID1                   VARCHAR2(10),
  STOC_NO1                  VARCHAR2(20),
  ORG_ID2                   VARCHAR2(10),
  STOC_NO2                  VARCHAR2(20),
  ITEM_NO2                  VARCHAR2(30),
  QTY                       NUMBER(13,3),
  BATCH_NO1                 VARCHAR2(20),
  BATCH_NO2                 VARCHAR2(20),
  UNIT                      VARCHAR2(8),
  VEND_NO                   VARCHAR2(20),
  REMARK                    VARCHAR2(100),
  COST_CENTER               VARCHAR2(20),
  ORDER_NO                  VARCHAR2(20),
  ORDER_SEQ                 NUMBER(15),
  RESERVED_NO               VARCHAR2(20),
  RESERVED_SEQ              NUMBER(15),
  PRODUTION_ORDER           VARCHAR2(30),
  TRANS_REASON              VARCHAR2(20),
  P_ITEM_NO                 VARCHAR2(30),
  CREATE_DATE               DATE,
  IS_SYNC                   VARCHAR2(2),
  SYNC_DATE                 DATE,
  SYNC_MESSAGE              VARCHAR2(255),
  UUID                      VARCHAR2(100),
  SYNC_TIMES                NUMBER,
  TRANSPORT_WAY             VARCHAR2(20),
  SAP_STATUS                VARCHAR2(2),
  SAP_MESSAGE               VARCHAR2(600),
  SAP_DELIVERY_NO           VARCHAR2(10),
  SAP_YEAR                  VARCHAR2(4),
  CONSTRAINT PK_MOCK_16 PRIMARY KEY (GUID)
);
COMMENT ON TABLE WMS_TO_SAP_LIST IS '[MOCK] Hàng đợi chứng từ đẩy lên SAP';
COMMENT ON COLUMN WMS_TO_SAP_LIST.INTERFACE_NO IS 'Mã giao diện chuyển lên SAP';
COMMENT ON COLUMN WMS_TO_SAP_LIST.GUID IS 'Ký hiệu duy nhất';
COMMENT ON COLUMN WMS_TO_SAP_LIST.VOUCHER_NO IS 'Chứng nhận tham khảo';
COMMENT ON COLUMN WMS_TO_SAP_LIST.INSERT_DAY IS 'Ngày tạo chứng nhận';
COMMENT ON COLUMN WMS_TO_SAP_LIST.POST_DAY IS 'Ngày check chứng nhận';
COMMENT ON COLUMN WMS_TO_SAP_LIST.SOURCE_NO IS 'Đơn ban đầu/ đơn gởi hàng';
COMMENT ON COLUMN WMS_TO_SAP_LIST.TRANS_TYPE IS 'Loại hình thay đổi';
COMMENT ON COLUMN WMS_TO_SAP_LIST.DEPT_NO IS 'Bộ phận';
COMMENT ON COLUMN WMS_TO_SAP_LIST.NOTE IS 'Văn bản chứng nhận đầu vào';
COMMENT ON COLUMN WMS_TO_SAP_LIST.MARK IS 'Ký hiệu chuyển tồn kho có sẵn  ''X''';
COMMENT ON COLUMN WMS_TO_SAP_LIST.ITEM_NO IS 'Mã liệu';
COMMENT ON COLUMN WMS_TO_SAP_LIST.ORG_ID1 IS 'Nhà máy';
COMMENT ON COLUMN WMS_TO_SAP_LIST.STOC_NO1 IS 'Kho';
COMMENT ON COLUMN WMS_TO_SAP_LIST.ORG_ID2 IS 'Nhà máy nhận';
COMMENT ON COLUMN WMS_TO_SAP_LIST.STOC_NO2 IS 'Kho nhận';
COMMENT ON COLUMN WMS_TO_SAP_LIST.ITEM_NO2 IS 'Liệu nhân';
COMMENT ON COLUMN WMS_TO_SAP_LIST.QTY IS 'Số lượng';
COMMENT ON COLUMN WMS_TO_SAP_LIST.BATCH_NO1 IS 'Lô';
COMMENT ON COLUMN WMS_TO_SAP_LIST.BATCH_NO2 IS 'Lô nhận';
COMMENT ON COLUMN WMS_TO_SAP_LIST.UNIT IS 'Đơn vị';
COMMENT ON COLUMN WMS_TO_SAP_LIST.VEND_NO IS 'Nhà cung ứng';
COMMENT ON COLUMN WMS_TO_SAP_LIST.REMARK IS 'Ghi chú';
COMMENT ON COLUMN WMS_TO_SAP_LIST.COST_CENTER IS 'Trung tâm chi phí';
COMMENT ON COLUMN WMS_TO_SAP_LIST.ORDER_NO IS 'Đơn thu mua';
COMMENT ON COLUMN WMS_TO_SAP_LIST.ORDER_SEQ IS 'Số dòng đơn thu mua';
COMMENT ON COLUMN WMS_TO_SAP_LIST.RESERVED_NO IS 'Mã đơn dự lưu';
COMMENT ON COLUMN WMS_TO_SAP_LIST.RESERVED_SEQ IS 'Số dòng đơn dự lưu';
COMMENT ON COLUMN WMS_TO_SAP_LIST.PRODUTION_ORDER IS 'Mã đơn đặt sản xuất';
COMMENT ON COLUMN WMS_TO_SAP_LIST.TRANS_REASON IS 'Nguyên nhân thay đổi';
COMMENT ON COLUMN WMS_TO_SAP_LIST.P_ITEM_NO IS 'Nguyên liệu thô được thay thế';
COMMENT ON COLUMN WMS_TO_SAP_LIST.CREATE_DATE IS 'Thời gian tạo';
COMMENT ON COLUMN WMS_TO_SAP_LIST.IS_SYNC IS 'Đồng bộ hay không,N—không đồng bộ，S—đồng bộ thành công，I—không xử lý';
COMMENT ON COLUMN WMS_TO_SAP_LIST.SYNC_DATE IS 'Thời gian đồng bộ';
COMMENT ON COLUMN WMS_TO_SAP_LIST.SYNC_MESSAGE IS 'Thông tin phản hồi đồng bộ';
COMMENT ON COLUMN WMS_TO_SAP_LIST.UUID IS 'Ký hiệu duy nhất chuyển choSAP';
COMMENT ON COLUMN WMS_TO_SAP_LIST.TRANSPORT_WAY IS 'Cách vận chuyển';
COMMENT ON COLUMN WMS_TO_SAP_LIST.SAP_STATUS IS 'Trạng thái check đơn SAP';
COMMENT ON COLUMN WMS_TO_SAP_LIST.SAP_MESSAGE IS 'Thông tin văn bản SAP';
COMMENT ON COLUMN WMS_TO_SAP_LIST.SAP_DELIVERY_NO IS 'Giấy tờ chứng nhận SAP';
COMMENT ON COLUMN WMS_TO_SAP_LIST.SAP_YEAR IS 'Năm chứng nhận tại liệu SAP';

DECLARE
  c_today CONSTANT DATE := DATE '2026-11-28';   -- moc ngay, doi tai day neu can
  c_po CONSTANT PLS_INTEGER := 1500;  c_pod CONSTANT PLS_INTEGER := 2000;
  c_pm CONSTANT PLS_INTEGER := 800;   c_pd  CONSTANT PLS_INTEGER := 2000;
  c_lm CONSTANT PLS_INTEGER := 500;   c_ld  CONSTANT PLS_INTEGER := 1200;
  c_mm CONSTANT PLS_INTEGER := 1000;  c_a4  CONSTANT PLS_INTEGER := 2000;
  c_im CONSTANT PLS_INTEGER := 1200;  c_id  CONSTANT PLS_INTEGER := 2000;
  c_iso CONSTANT PLS_INTEGER := 1000;
  c_am CONSTANT PLS_INTEGER := 500;   c_ad  CONSTANT PLS_INTEGER := 700;
  c_stk CONSTANT PLS_INTEGER := 2000; c_mms CONSTANT PLS_INTEGER := 800;
  c_sap CONSTANT PLS_INTEGER := 2000;
  c_items CONSTANT PLS_INTEGER := 600;

  TYPE t_po IS TABLE OF BDM_PURCHASE_ORDER_ITEM%ROWTYPE INDEX BY PLS_INTEGER;
  TYPE t_pm IS TABLE OF WMS_PICK_M%ROWTYPE INDEX BY PLS_INTEGER;
  TYPE t_pd IS TABLE OF WMS_PICK_D%ROWTYPE INDEX BY PLS_INTEGER;
  TYPE t_lm IS TABLE OF T_WMS_LOGISTICS_PICK_M%ROWTYPE INDEX BY PLS_INTEGER;
  TYPE t_ld IS TABLE OF T_WMS_LOGISTICS_PICK_D%ROWTYPE INDEX BY PLS_INTEGER;
  TYPE t_mm IS TABLE OF MES010M%ROWTYPE INDEX BY PLS_INTEGER;
  TYPE t_a4 IS TABLE OF MES010A4%ROWTYPE INDEX BY PLS_INTEGER;
  TYPE t_im IS TABLE OF WMS_ISSUE_M%ROWTYPE INDEX BY PLS_INTEGER;
  TYPE t_id IS TABLE OF WMS_ISSUE_D%ROWTYPE INDEX BY PLS_INTEGER;
  TYPE t_num IS TABLE OF PLS_INTEGER INDEX BY PLS_INTEGER;
  TYPE t_map IS TABLE OF t_num INDEX BY PLS_INTEGER;
  TYPE t_str IS TABLE OF VARCHAR2(40) INDEX BY PLS_INTEGER;

  po t_po; pm t_pm; pd t_pd; lm t_lm; ld t_ld; mm t_mm; a4 t_a4; im t_im; idt t_id;
  pm_lines t_map; lm_lines t_map; mm_lines t_map;
  mto t_num; a_src t_num; gs_lines t_num; cnt t_num;
  items t_str; units t_str; itypes t_str; types t_str;
  adj_type t_str; adj_no t_str; adj_stoc t_str;

  r_pod BDM_PURCHASE_ORDER_D%ROWTYPE;
  r_iso WMS_ISSUE_SALEORDER%ROWTYPE;
  r_am  WMS_ADJUST_STOC_M%ROWTYPE;
  r_ad  WMS_ADJUST_STOC_D%ROWTYPE;
  r_stk WMS_STOC_LOCATION%ROWTYPE;
  r_mms MMS_MATERIAL_DEFAULT_STORAGE%ROWTYPE;
  r_sap WMS_TO_SAP_LIST%ROWTYPE;

  x_idx PLS_INTEGER;
  g PLS_INTEGER; k PLS_INTEGER; n PLS_INTEGER; s PLS_INTEGER; p PLS_INTEGER;
  v_pre VARCHAR2(4); v_t VARCHAR2(4); v_q NUMBER; v_sum NUMBER; v_x PLS_INTEGER;

  FUNCTION ri(a PLS_INTEGER, b PLS_INTEGER) RETURN PLS_INTEGER IS
  BEGIN RETURN TRUNC(DBMS_RANDOM.VALUE(a, b + 1)); END;
  FUNCTION chance(pct NUMBER) RETURN BOOLEAN IS
  BEGIN RETURN DBMS_RANDOM.VALUE(0, 100) < pct; END;
  -- chon 1 phan tu trong danh sach 'a,b,c'; '~' nghia la NULL
  FUNCTION pk(lst VARCHAR2) RETURN VARCHAR2 IS
    v VARCHAR2(200);
  BEGIN
    v := REGEXP_SUBSTR(lst, '[^,]+', 1, ri(1, REGEXP_COUNT(lst, ',') + 1));
    IF v = '~' THEN RETURN NULL; END IF;
    RETURN v;
  END;
  FUNCTION d_back(maxd PLS_INTEGER) RETURN DATE IS
  BEGIN RETURN c_today - ri(1, maxd) + ri(6*3600, 20*3600) / 86400; END;
  FUNCTION usr RETURN VARCHAR2 IS BEGIN RETURN 'U' || TO_CHAR(ri(1001, 1030)); END;
  FUNCTION so_no RETURN VARCHAR2 IS BEGIN RETURN '1000' || TO_CHAR(ri(360000, 360400)); END;
  FUNCTION art RETURN VARCHAR2 IS BEGIN RETURN pk('MK0001,MK0002,MK0003,MK0004,MK0005,MK0006,MK0007,MK0008'); END;
  FUNCTION qty(lo NUMBER, hi NUMBER) RETURN NUMBER IS
  BEGIN RETURN ROUND(DBMS_RANDOM.VALUE(lo, hi), 3); END;
BEGIN
  -- Chan chay nham: chi chen vao bang do script nay tao va con rong
  IF SYS_CONTEXT('USERENV','CURRENT_SCHEMA') = 'MES00' THEN
    RAISE_APPLICATION_ERROR(-20001, 'Khong duoc chay mock tren schema MES00');
  END IF;
  FOR t IN (SELECT COLUMN_VALUE tn FROM TABLE(SYS.ODCIVARCHAR2LIST('BDM_PURCHASE_ORDER_ITEM','BDM_PURCHASE_ORDER_D','WMS_PICK_M','WMS_PICK_D','T_WMS_LOGISTICS_PICK_M','T_WMS_LOGISTICS_PICK_D','MES010M','MES010A4','WMS_ISSUE_M','WMS_ISSUE_D','WMS_ISSUE_SALEORDER','WMS_ADJUST_STOC_M','WMS_ADJUST_STOC_D','WMS_STOC_LOCATION','MMS_MATERIAL_DEFAULT_STORAGE','WMS_TO_SAP_LIST'))) LOOP
    SELECT COUNT(*) INTO n FROM USER_TAB_COMMENTS WHERE TABLE_NAME = t.tn AND COMMENTS LIKE '[MOCK]%';
    IF n = 0 OR SYS_CONTEXT('USERENV','CURRENT_SCHEMA') <> USER THEN
      RAISE_APPLICATION_ERROR(-20002, t.tn || ': khong phai bang mock cua user hien tai');
    END IF;
    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM ' || t.tn INTO n;
    IF n > 0 THEN RAISE_APPLICATION_ERROR(-20003, t.tn || ' da co du lieu'); END IF;
  END LOOP;

  DBMS_RANDOM.SEED(7);

  -- Danh muc vat tu gia (khong phai ma that)
  FOR i IN 1..c_items LOOP
    CASE MOD(i, 6)
      WHEN 0 THEN items(i) := '30101' || LPAD(i, 6, '0'); units(i) := 'PR';  itypes(i) := '30101';  -- mui giay
      WHEN 1 THEN items(i) := '31102' || LPAD(i, 6, '0'); units(i) := 'PR';  itypes(i) := '31102';  -- de
      WHEN 2 THEN items(i) := '40100' || LPAD(i, 6, '0'); units(i) := pk('YD,M,FT2,KG'); itypes(i) := '401';
      WHEN 3 THEN items(i) := '50200' || LPAD(i, 6, '0'); units(i) := pk('PC,SET,M,KG'); itypes(i) := '502';
      WHEN 4 THEN items(i) := '70103' || LPAD(i, 5, '0'); units(i) := pk('PC,BOX,BL'); itypes(i) := pk('HFA01,HFA02,HMA02');
      ELSE items(i) := 'L' || LPAD(440000 + i, 6, '0') || pk('5,6.5,8,9.5,11'); units(i) := 'PR'; itypes(i) := 'FG';
    END CASE;
  END LOOP;

  ------------------------------------------------------------------ BDM_PURCHASE_ORDER_ITEM
  FOR i IN 1..c_po LOOP
    g := CEIL(i / 3);  k := ri(1, c_items);
    v_pre := CASE MOD(g, 10) WHEN 0 THEN '69' WHEN 1 THEN '65' WHEN 2 THEN '65' WHEN 3 THEN '60' WHEN 4 THEN '60' ELSE '45' END;
    po(i).ORDER_NO := v_pre || LPAD(843000 + g, 8, '0');
    po(i).ORDER_SEQ := (MOD(i - 1, 3) + 1) * 10;
    po(i).ORG_ID := CASE MOD(g, 20) WHEN 19 THEN '4021' WHEN 18 THEN '4011' WHEN 17 THEN '4011' ELSE pk('4001,4001,4001,4002,4002,4002,4003') END;
    po(i).STOC_NO := CASE po(i).ORG_ID WHEN '4002' THEN '3000' WHEN '4011' THEN '3001' ELSE pk('1000,1000,1010,2008,~') END;
    po(i).ITEM_NO := items(k);  po(i).PR_UNIT := units(k);
    po(i).ORD_QTY := CASE units(k) WHEN 'PR' THEN ri(5, 200) * 12 ELSE qty(20, 5000) END;
    po(i).ALLOW_QTY := CASE WHEN chance(30) THEN NULL ELSE ROUND(po(i).ORD_QTY * 1.03, 3) END;
    -- chua nhan / nhan mot phan / du / vuot / NULL
    po(i).RCPT_QTY := CASE MOD(i, 8) WHEN 0 THEN 0 WHEN 1 THEN NULL WHEN 2 THEN ROUND(po(i).ORD_QTY / 2, 3)
                      WHEN 3 THEN ROUND(po(i).ORD_QTY * 1.02, 3) ELSE po(i).ORD_QTY END;
    po(i).RETURN_QTY := CASE WHEN chance(4) THEN ROUND(NVL(po(i).RCPT_QTY, 0) * 0.05, 3) ELSE 0 END;
    po(i).PR_SIZE := CASE WHEN units(k) = 'PR' THEN 'Y' ELSE 'N' END;
    po(i).IS_MTO := CASE WHEN MOD(i, 4) = 0 THEN 'N' ELSE 'Y' END;
    IF po(i).IS_MTO = 'Y' THEN po(i).SALES_ORDER := so_no; mto(mto.COUNT + 1) := i; END IF;
    po(i).STATUS := '7';
    po(i).INSERT_DATE := d_back(90);
    po(i).PLAN_DATE := CASE WHEN chance(8) THEN NULL ELSE TRUNC(po(i).INSERT_DATE) + ri(7, 45) END;
    po(i).LAST_DATE := CASE WHEN chance(20) THEN NULL ELSE LEAST(po(i).INSERT_DATE + ri(0, 10), c_today) END;
    po(i).NOTE := CASE WHEN chance(5) THEN 'MOCK ghi chu PO' END;
    po(i).GIVE_YN := pk('N,N,N,Y,~');
    INSERT INTO BDM_PURCHASE_ORDER_ITEM VALUES po(i);
  END LOOP;

  ------------------------------------------------------------------ BDM_PURCHASE_ORDER_D (chi cho dong MTO)
  FOR i IN 1..c_pod LOOP
    x_idx := MOD(i - 1, mto.COUNT) + 1;
    k := mto(x_idx);
    p := CEIL(i / mto.COUNT);
    n := TRUNC(c_pod / mto.COUNT) + CASE WHEN x_idx <= MOD(c_pod, mto.COUNT) THEN 1 ELSE 0 END;  -- so dong ke hoach
    r_pod := NULL;
    r_pod.ORDER_NO := po(k).ORDER_NO; r_pod.ORDER_SEQ := po(k).ORDER_SEQ; r_pod.PLAN_SEQ := p;
    r_pod.ITEM_NO := po(k).ITEM_NO;
    r_pod.ART_NO := CASE WHEN chance(5) THEN NULL ELSE art END;
    r_pod.SALES_ORDER := CASE WHEN p = 1 THEN po(k).SALES_ORDER ELSE so_no END;
    -- dong cuoi nhan phan du, tong cac dong = so luong dong PO
    r_pod.ORD_QTY := CASE WHEN p < n THEN ROUND(po(k).ORD_QTY / n, 3) ELSE po(k).ORD_QTY - ROUND(po(k).ORD_QTY / n, 3) * (n - 1) END;
    r_pod.RCPT_QTY := CASE WHEN p < n THEN ROUND(po(k).RCPT_QTY / n, 3) ELSE po(k).RCPT_QTY - ROUND(po(k).RCPT_QTY / n, 3) * (n - 1) END;
    r_pod.INSERT_DATE := po(k).INSERT_DATE;
    r_pod.LAST_DATE := po(k).LAST_DATE;
    INSERT INTO BDM_PURCHASE_ORDER_D VALUES r_pod;
  END LOOP;

  ------------------------------------------------------------------ WMS_PICK_M
  FOR i IN 1..c_pm LOOP
    -- ty le: 261/C (30), 541 (18), Z01 (8), Z09, Z81, Z61, Z31, Z33, 262, 542, 201, Z51, Z63
    v_x := MOD(i - 1, 100);
    pm(i).PICK_TYPE := '1';  pm(i).ORG_ID := '4001';  pm(i).STOC_NO := '1000';
    CASE
      WHEN v_x < 30 THEN v_pre := 'C104'; pm(i).TRANS_TYPE := '261'; pm(i).INTERFACE_NO := 'MM036H1'; pm(i).ORG_ID := pk('4001,4001,4001,4002');
      WHEN v_x < 48 THEN v_pre := '2025'; pm(i).TRANS_TYPE := '541'; pm(i).INTERFACE_NO := 'MM036D'; pm(i).STOC_NO := '1010';
      WHEN v_x < 56 THEN v_pre := '2025'; pm(i).TRANS_TYPE := 'Z01'; pm(i).INTERFACE_NO := 'MM036G1'; pm(i).STOC_NO := '1001';
      WHEN v_x < 61 THEN v_pre := '2025'; pm(i).TRANS_TYPE := 'Z09'; pm(i).INTERFACE_NO := 'MM036G1'; pm(i).STOC_NO := '1001';
      WHEN v_x < 66 THEN v_pre := '2025'; pm(i).TRANS_TYPE := 'Z81'; pm(i).INTERFACE_NO := 'MM036G1'; pm(i).STOC_NO := '1002';
      WHEN v_x < 76 THEN v_pre := 'S104'; pm(i).TRANS_TYPE := 'Z61'; pm(i).INTERFACE_NO := 'MM036H1';
      WHEN v_x < 82 THEN v_pre := pk('C104,S104'); pm(i).TRANS_TYPE := pk('Z31,Z33'); pm(i).INTERFACE_NO := 'MM036H2'; pm(i).ORG_ID := '4003';
      WHEN v_x < 88 THEN v_pre := 'R104'; pm(i).TRANS_TYPE := '262'; pm(i).INTERFACE_NO := 'MM036H1'; pm(i).PICK_TYPE := '2'; pm(i).STOC_NO := '1018';
      WHEN v_x < 92 THEN v_pre := '2025'; pm(i).TRANS_TYPE := '542'; pm(i).INTERFACE_NO := 'MM036E'; pm(i).PICK_TYPE := '3'; pm(i).STOC_NO := '1002';
      ELSE v_pre := '2024'; pm(i).TRANS_TYPE := pk('201,Z51,Z63,Z02'); pm(i).INTERFACE_NO := 'MM036G1';
    END CASE;
    IF pm(i).ORG_ID = '4002' THEN pm(i).STOC_NO := '4000'; END IF;
    pm(i).PICK_NO := v_pre || LPAD(CASE WHEN v_pre IN ('2024','2025') THEN 100000 + i ELSE 400000 + i END, 6, '0');
    pm(i).DEPT_NO := pk('PO1L2,PS1AC,LM,003894,002836,~');
    pm(i).COST_CENTER := CASE WHEN SUBSTR(v_pre, 1, 1) = '2' THEN 'C400040030' END;
    pm(i).INSERT_DATE := d_back(90);
    pm(i).REQ_DATE := CASE WHEN MOD(i, 97) = 0 THEN c_today + 3 WHEN MOD(i, 53) = 0 THEN NULL ELSE TRUNC(pm(i).INSERT_DATE) + ri(0, 3) END;
    pm(i).LAST_DATE := CASE WHEN chance(10) THEN NULL ELSE LEAST(pm(i).INSERT_DATE + 1, c_today) END;
    pm(i).STATUS := '7';   -- du lieu quan sat: luon 7
    pm(i).REMARK := CASE WHEN chance(8) THEN 'MOCK ghi chu phieu' END;
    IF pm(i).TRANS_TYPE IN ('541', '542', 'Z81') THEN
      pm(i).VEND_NO := '00000' || ri(90001, 90020);
      k := mto(ri(1, mto.COUNT)); pm(i).ORDER_NO := po(k).ORDER_NO;
    END IF;
    pm(i).INSERT_USER := CASE WHEN chance(2) THEN NULL ELSE usr END;
    -- ca ngay bat thuong: ma cu, INSERT_DATE nam 4000
    IF i = 50 THEN pm(i).PICK_NO := '2002999197'; pm(i).STOC_NO := '1001'; pm(i).INSERT_DATE := DATE '4000-11-01'; pm(i).LAST_DATE := NULL; END IF;
    INSERT INTO WMS_PICK_M VALUES pm(i);
    cnt(i) := 0;
  END LOOP;

  ------------------------------------------------------------------ WMS_PICK_D
  FOR i IN 1..c_pd LOOP
    p := CASE WHEN i <= c_pm THEN i ELSE ri(1, c_pm) END;
    cnt(p) := cnt(p) + 1;  k := ri(1, c_items);
    pd(i).PICK_NO := pm(p).PICK_NO;
    pd(i).PICK_SEQ := CASE WHEN SUBSTR(pm(p).PICK_NO, 1, 1) IN ('C','S','R') THEN cnt(p) * 100000 + cnt(p) ELSE cnt(p) END;
    pd(i).RESERVED_NO := CASE WHEN chance(10) THEN NULL ELSE '2024' || ri(100000, 999999) END;
    pd(i).RESERVED_SEQ := CASE WHEN pd(i).RESERVED_NO IS NOT NULL THEN cnt(p) END;
    pd(i).ITEM_NO := items(k);
    v_q := CASE MOD(i, 10) WHEN 0 THEN 0.003 WHEN 1 THEN 0.5 ELSE qty(1, 600) END;
    pd(i).REQ_QTY := v_q;
    pd(i).ALLOW_QTY := CASE MOD(i, 3) WHEN 0 THEN 0 WHEN 1 THEN NULL ELSE ROUND(v_q * 1.05, 3) END;
    -- chua phat / NULL / phat mot phan / vuot / du
    pd(i).FINISH_QTY := CASE MOD(i, 9) WHEN 0 THEN 0 WHEN 1 THEN NULL WHEN 2 THEN ROUND(v_q / 2, 3) WHEN 3 THEN ROUND(v_q * 1.05, 3) ELSE v_q END;
    pd(i).TRANS_REASON := pk('0000,0000,0000,0000,0000,0000,0000,1000,0033,0007,0001,0005,0002,~');
    pd(i).IS_DELETE := CASE WHEN MOD(i, 11) = 0 THEN 'X' END;
    pd(i).COL3 := CASE WHEN chance(15) THEN NULL ELSE so_no END;
    pd(i).COL4 := CASE WHEN pd(i).COL3 IS NOT NULL THEN pk('5,6.5,8,9.5,11,~') END;
    pd(i).COL5 := CASE WHEN chance(10) THEN NULL ELSE art END;
    pd(i).PRODUCTION_ORDER := CASE WHEN pm(p).TRANS_TYPE IN ('261','262','Z61') THEN '11' || LPAD(9400000 + ri(1, c_mm), 8, '0') END;
    pd(i).NOTE := CASE WHEN chance(4) THEN 'MOCK ghi chu dong' END;
    pd(i).INSERT_USER := pm(p).INSERT_USER;
    pd(i).INSERT_DATE := pm(p).INSERT_DATE;
    pd(i).LAST_DATE := pm(p).LAST_DATE;
    pd(i).SAP_SYNC_DATE := CASE WHEN chance(30) OR pm(p).INSERT_DATE > c_today THEN NULL ELSE pm(p).INSERT_DATE + 1/24 END;
    INSERT INTO WMS_PICK_D VALUES pd(i);
    pm_lines(p)(cnt(p)) := i;
  END LOOP;

  ------------------------------------------------------------------ T_WMS_LOGISTICS_PICK_M (VPP qua OA)
  cnt.DELETE;
  FOR i IN 1..c_lm LOOP
    lm(i).PICK_NO := 'LG' || LPAD(10012000 + i, 8, '0');
    lm(i).ORG_ID := '4001'; lm(i).STOC_NO := '1001'; lm(i).DEPT_NO := pk('003908,003894,002836');
    lm(i).COSTCENTER_NO := pk('C400040039,C400040033,C400040035,~');
    lm(i).ITEM_TYPE_NO := pk('HFA01,HFA02,HMA02');
    lm(i).INSERT_USER_ID := usr; lm(i).REQ_DATE := TRUNC(d_back(60));
    lm(i).PICK_TYPE := pk('1,2'); lm(i).VIA_OA := 'Y';
    CASE MOD(i, 10)
      WHEN 0 THEN lm(i).STATUS := '99'; lm(i).OA_STATUS := '3';
      WHEN 1 THEN lm(i).STATUS := '99'; lm(i).OA_STATUS := '3';
      WHEN 2 THEN lm(i).STATUS := '99'; lm(i).OA_STATUS := '3';
      WHEN 3 THEN lm(i).STATUS := '7';  lm(i).OA_STATUS := '3';
      WHEN 4 THEN lm(i).STATUS := '7';  lm(i).OA_STATUS := '3';
      WHEN 5 THEN lm(i).STATUS := '99'; lm(i).OA_STATUS := '4';
      WHEN 6 THEN lm(i).STATUS := '99'; lm(i).OA_STATUS := '5';
      WHEN 7 THEN lm(i).STATUS := '2';  lm(i).OA_STATUS := NULL;
      ELSE lm(i).STATUS := '1'; lm(i).OA_STATUS := NULL; lm(i).VIA_OA := 'N';
    END CASE;
    lm(i).OA_NO := CASE WHEN lm(i).VIA_OA = 'Y' THEN 'PKGWH002000' || LPAD(9000 + i, 5, '0') END;
    lm(i).PRINT_STATUS := CASE WHEN lm(i).STATUS IN ('7','99') AND lm(i).OA_STATUS = '3' THEN 'Y' ELSE 'N' END;
    INSERT INTO T_WMS_LOGISTICS_PICK_M VALUES lm(i);
    cnt(i) := 0;
  END LOOP;

  ------------------------------------------------------------------ T_WMS_LOGISTICS_PICK_D
  FOR i IN 1..c_ld LOOP
    p := CASE WHEN i <= c_lm THEN i ELSE ri(1, c_lm) END;
    cnt(p) := cnt(p) + 1;
    k := 6 * ri(0, c_items / 6 - 1) + 4;   -- nhom VPP
    ld(i).PICK_NO := lm(p).PICK_NO; ld(i).PICK_SEQ := cnt(p);
    ld(i).ITEM_NO := items(k); ld(i).PR_UNIT := units(k);
    ld(i).ITEM_NAME := CASE WHEN chance(3) THEN NULL ELSE 'VPP mock ' || k END;
    ld(i).REQ_QTY := ri(1, 100);
    ld(i).FINISH_QTY := CASE WHEN lm(p).OA_STATUS = '3' THEN CASE WHEN chance(20) THEN TRUNC(ld(i).REQ_QTY / 2) ELSE ld(i).REQ_QTY END
                             WHEN chance(50) THEN NULL ELSE 0 END;
    INSERT INTO T_WMS_LOGISTICS_PICK_D VALUES ld(i);
    lm_lines(p)(cnt(p)) := i;
  END LOOP;

  ------------------------------------------------------------------ MES010M
  FOR i IN 1..c_mm LOOP
    k := 6 * ri(1, c_items / 6) - 1;   -- thanh pham
    mm(i).ID := i;
    mm(i).PRODUCTION_ORDER := '11' || LPAD(9400000 + i, 8, '0');
    mm(i).SALES_ORDER := CASE WHEN chance(5) THEN NULL ELSE so_no END;
    mm(i).ORDER_DATE := TO_CHAR(d_back(90), 'YYYY-MM-DD');
    mm(i).MATERIAL_NO := items(k);
    mm(i).MATERIAL_NAME := CASE WHEN chance(5) THEN NULL ELSE 'Thanh pham mock ' || k END;
    mm(i).MATERIAL_SPECIFICATIONS := pk('4,5,5.5,6,6.5,7,7.5,8,8.5,9,9.5,10,10.5,11,12,~');
    mm(i).QTY := pk('30,60,120,240,600,1200');
    mm(i).QTY_FINISH := CASE MOD(i, 5) WHEN 0 THEN 0 WHEN 1 THEN NULL WHEN 2 THEN TRUNC(mm(i).QTY / 2) ELSE mm(i).QTY END;
    mm(i).QTY_BAD := CASE WHEN chance(70) THEN 0 WHEN chance(50) THEN NULL ELSE ri(1, 5) END;
    mm(i).QTY_BF := CASE WHEN chance(90) THEN 0 ELSE ri(1, 3) END;
    mm(i).STATUS := '7';
    mm(i).ORG := pk('4001,4001,4001,4002,4002,4003,4011,4021');
    mm(i).ORDER_TYPE := pk('ZP01,ZP01,ZP01,ZP02,ZP03');
    mm(i).UDF01 := '0090' || LPAD(372000 + CEIL(i / 5), 8, '0');
    mm(i).UDF03 := CASE WHEN chance(20) THEN NULL ELSE 'MOCKCPO' || ri(10000, 99999) END;
    mm(i).UDF10 := art;
    mm(i).UNIT := 'PR';
    mm(i).PRINT1 := mm(i).UDF10 || ' ' || mm(i).MATERIAL_SPECIFICATIONS;
    mm(i).PRINT2 := pk('Y,N');
    mm(i).CREATEBY := usr;
    mm(i).CREATEDATE := mm(i).ORDER_DATE;
    mm(i).CREATETIME := TO_CHAR(d_back(1), 'HH24:MI:SS');
    mm(i).ISDELETE := CASE WHEN MOD(i, 40) = 0 THEN 'X' END;
    mm(i).SAP_SYNC_DATE := CASE WHEN chance(10) THEN NULL ELSE d_back(30) END;
    INSERT INTO MES010M VALUES mm(i);
    cnt(i) := 0;
  END LOOP;

  ------------------------------------------------------------------ MES010A4
  cnt.DELETE;
  FOR i IN 1..c_mm LOOP cnt(i) := 0; END LOOP;
  FOR i IN 1..c_a4 LOOP
    p := MOD(i - 1, c_mm) + 1;  cnt(p) := cnt(p) + 1;
    k := 6 * ri(0, c_items / 6 - 1) + pk('1,2,2,3,6');   -- de, NL, phu lieu, mui giay
    a4(i).ID := i;
    a4(i).PRODUCTION_ORDER := mm(p).PRODUCTION_ORDER;
    a4(i).MATERIAL_NO := mm(p).MATERIAL_NO; a4(i).MATERIAL_NAME := mm(p).MATERIAL_NAME;
    a4(i).MATERIAL_NO2 := items(k); a4(i).MATERIAL_NAME2 := CASE WHEN chance(5) THEN NULL ELSE 'Lieu mock ' || k END;
    a4(i).UNIT := units(k);
    a4(i).PROCESS_NO := pk('1100,2100,2300,2400,~');
    a4(i).QTY := ROUND(DBMS_RANDOM.VALUE(0.003, 5), 3);
    a4(i).WASTAGE_RATE := CASE WHEN chance(30) THEN NULL ELSE ROUND(DBMS_RANDOM.VALUE(0, 8), 2) END;
    a4(i).QTY2 := ROUND(a4(i).QTY * mm(p).QTY, 3);
    a4(i).QTY3 := CASE MOD(i, 4) WHEN 0 THEN 0 WHEN 1 THEN NULL ELSE a4(i).QTY2 END;
    a4(i).ORG := mm(p).ORG;
    a4(i).CREATEDATE := mm(p).CREATEDATE;
    a4(i).CREATEBY := mm(p).CREATEBY;
    a4(i).UDF01 := pk('UPPER,OUTSOLE,MIDSOLE,LINING,LACE,PACKING,~');
    a4(i).UDF05 := CASE WHEN chance(20) THEN NULL ELSE pk('30201094529,30101112615,31102000001') END;
    a4(i).ISDELETE := CASE WHEN MOD(i, 20) = 0 THEN 'X' END;
    a4(i).ORDERBOM_CODE := 'BOM' || LPAD(p, 6, '0');
    a4(i).ORDERBOM_LINENO := TO_CHAR(cnt(p));
    a4(i).RESERVED_LINENO := TO_CHAR(cnt(p));
    INSERT INTO MES010A4 VALUES a4(i);
    mm_lines(p)(cnt(p)) := i;
  END LOOP;

  ------------------------------------------------------------------ WMS_ISSUE_M
  -- so phieu theo loai (tong = 1200), du 14 loai
  FOR t IN (SELECT 'A' c, 380 q FROM DUAL UNION ALL SELECT 'P',180 FROM DUAL UNION ALL SELECT 'GS',200 FROM DUAL
            UNION ALL SELECT 'G',70 FROM DUAL UNION ALL SELECT 'D',80 FROM DUAL UNION ALL SELECT 'LO',50 FROM DUAL
            UNION ALL SELECT 'XS',40 FROM DUAL UNION ALL SELECT 'E',30 FROM DUAL UNION ALL SELECT 'EP',40 FROM DUAL
            UNION ALL SELECT 'B',40 FROM DUAL UNION ALL SELECT 'C',40 FROM DUAL UNION ALL SELECT 'F',15 FROM DUAL
            UNION ALL SELECT 'H',20 FROM DUAL UNION ALL SELECT 'AU',15 FROM DUAL) LOOP
    FOR j IN 1..t.q LOOP types(types.COUNT + 1) := t.c; END LOOP;
  END LOOP;

  FOR i IN 1..c_im LOOP
    v_t := types(i);
    im(i).ISSUE_NO := 'OUTH' || LPAD(24200000 + i, 8, '0');
    im(i).ISSUE_TYPE := v_t;
    im(i).ORG_ID := pk('4001,4001,4001,4002,4003,4011,4021');
    im(i).STOC_NO := CASE im(i).ORG_ID WHEN '4002' THEN '3000' WHEN '4011' THEN '3001' ELSE '1000' END;
    a_src(i) := 0;
    IF v_t = 'A' THEN                       -- nguon: phieu linh (khong lay phieu tra)
      LOOP s := ri(1, c_pm); EXIT WHEN pm(s).PICK_TYPE = '1'; END LOOP;
      a_src(i) := s; im(i).SOURCE_NO := pm(s).PICK_NO; im(i).ORG_ID := pm(s).ORG_ID; im(i).STOC_NO := pm(s).STOC_NO;
      im(i).TRANS_TYPE := pm(s).TRANS_TYPE; im(i).DEPT_NO := pm(s).DEPT_NO; im(i).COST_CENTER := pm(s).COST_CENTER;
    ELSIF v_t = 'LO' THEN
      s := ri(1, c_lm); a_src(i) := s; im(i).SOURCE_NO := lm(s).PICK_NO; im(i).ORG_ID := '4001'; im(i).STOC_NO := '1001';
      im(i).TRANS_TYPE := 'Z01'; im(i).DEPT_NO := lm(s).DEPT_NO; im(i).COST_CENTER := lm(s).COSTCENTER_NO;
    ELSIF v_t = 'P' THEN
      s := ri(1, c_mm); a_src(i) := s; im(i).SOURCE_NO := mm(s).PRODUCTION_ORDER; im(i).ORG_ID := mm(s).ORG;
      im(i).STOC_NO := CASE mm(s).ORG WHEN '4002' THEN '3000' WHEN '4011' THEN '3001' ELSE '1000' END;
      im(i).TRANS_TYPE := '261';
    ELSIF v_t IN ('E','G','GS','EP','F') THEN  -- nguon: PO (F la gia dinh)
      LOOP
        s := ri(1, c_po);
        EXIT WHEN (v_t IN ('E','G') AND po(s).ORDER_NO LIKE '45%')
               OR (v_t = 'GS' AND po(s).ORDER_NO LIKE '45%' AND po(s).IS_MTO = 'Y')
               OR (v_t = 'EP' AND SUBSTR(po(s).ORDER_NO, 1, 2) IN ('45','60','65'))
               OR (v_t = 'F' AND SUBSTR(po(s).ORDER_NO, 1, 2) IN ('60','65','69'));
      END LOOP;
      a_src(i) := s; im(i).SOURCE_NO := po(s).ORDER_NO; im(i).ORG_ID := po(s).ORG_ID;
      im(i).STOC_NO := NVL(po(s).STOC_NO, '1000');
      im(i).TRANS_TYPE := CASE WHEN v_t IN ('E','EP','F') THEN pk('102,161') END;
      IF v_t IN ('G','GS') THEN im(i).IN_ORG_ID := CASE WHEN im(i).ORG_ID = '4001' THEN '4002' ELSE '4001' END; END IF;
    ELSE                                    -- B, C, D, H, XS, AU
      im(i).SOURCE_NO := CASE v_t WHEN 'D' THEN 'MV0AH' || LPAD(10575000 + i, 8, '0') WHEN 'XS' THEN '80' || LPAD(3127000 + i, 8, '0') END;
      im(i).TRANS_TYPE := CASE v_t WHEN 'B' THEN pk('201,Z01') WHEN 'C' THEN 'Z51' WHEN 'D' THEN '311' WHEN 'XS' THEN '601' WHEN 'H' THEN '551' ELSE '261' END;
      im(i).COST_CENTER := CASE WHEN v_t IN ('B','C','H') THEN 'C400040030' END;
      IF v_t = 'D' THEN im(i).STOC_NO := pk('1000,1010'); END IF;
    END IF;
    im(i).TRANS_REASON := CASE WHEN v_t = 'B' THEN '0001' WHEN v_t = 'H' THEN pk('0002,0005') END;
    -- trang thai: G/GS chi 7,1,2; loai khac co du 1,2,5,7,9
    v_x := ri(1, 100);
    im(i).STATUS := CASE WHEN v_t IN ('G','GS') THEN CASE WHEN v_x <= 90 THEN '7' WHEN v_x <= 94 THEN '1' ELSE '2' END
                    ELSE CASE WHEN v_x <= 80 THEN '7' WHEN v_x <= 87 THEN '1' WHEN v_x <= 91 THEN '2' WHEN v_x <= 98 THEN '5' ELSE '9' END END;
    im(i).VOUCHER_NO := CASE WHEN im(i).STATUS = '5' THEN 'OVH' || LPAD(44000000 + i, 8, '0') END;
    im(i).COL3 := CASE WHEN v_t IN ('G','GS') AND im(i).STATUS = '7' THEN 'Y' ELSE 'N' END;
    im(i).COL4 := CASE WHEN im(i).COL3 = 'Y' THEN TO_CHAR(10454000 + i) END;
    im(i).INSERT_DATE := d_back(90);
    IF a_src(i) > 0 AND v_t = 'A' THEN
      IF pm(a_src(i)).INSERT_DATE < c_today THEN im(i).INSERT_DATE := LEAST(pm(a_src(i)).INSERT_DATE + 2/24, c_today); END IF;
    END IF;
    im(i).LAST_DATE := LEAST(im(i).INSERT_DATE + ri(0, 2), c_today + 1);
    im(i).ISSUE_DATE := CASE WHEN im(i).STATUS = '1' THEN NULL ELSE TRUNC(im(i).INSERT_DATE) END;
    im(i).INSERT_USER := usr;
    IF im(i).STATUS IN ('5','7') THEN im(i).REVIEW_USER := usr; im(i).REVIEW_DATE := im(i).LAST_DATE; END IF;
    im(i).LAST_USER := CASE WHEN chance(15) THEN NULL ELSE usr END;
    im(i).CREATE_TYPE := pk('A,A,A,B,C');
    im(i).REMARK := CASE WHEN chance(6) THEN 'MOCK ghi chu xuat kho' END;
    INSERT INTO WMS_ISSUE_M VALUES im(i);
  END LOOP;

  ------------------------------------------------------------------ WMS_ISSUE_D
  cnt.DELETE;
  FOR i IN 1..c_im LOOP cnt(i) := 0; END LOOP;
  FOR i IN 1..c_id LOOP
    p := CASE WHEN i <= c_im THEN i ELSE ri(1, c_im) END;
    cnt(p) := cnt(p) + 1;  v_t := im(p).ISSUE_TYPE;  s := a_src(p);  k := ri(1, c_items);
    idt(i).ISSUE_NO := im(p).ISSUE_NO; idt(i).ISSUE_SEQ := cnt(p);
    idt(i).ORG_ID := im(p).ORG_ID; idt(i).STOC_NO := im(p).STOC_NO; idt(i).SOURCE_NO := im(p).SOURCE_NO;
    idt(i).ITEM_NO := items(k); idt(i).PR_UNIT := units(k);
    v_q := qty(5, 600);
    IF v_t = 'A' THEN
      n := pm_lines(s)(MOD(cnt(p) - 1, pm_lines(s).COUNT) + 1);
      idt(i).SOURCE_SEQ := pd(n).PICK_SEQ; idt(i).ITEM_NO := pd(n).ITEM_NO; v_q := pd(n).REQ_QTY;
    ELSIF v_t = 'LO' THEN
      n := lm_lines(s)(MOD(cnt(p) - 1, lm_lines(s).COUNT) + 1);
      idt(i).SOURCE_SEQ := ld(n).PICK_SEQ; idt(i).ITEM_NO := ld(n).ITEM_NO; v_q := ld(n).REQ_QTY;
    ELSIF v_t = 'P' THEN
      n := mm_lines(s)(MOD(cnt(p) - 1, mm_lines(s).COUNT) + 1);
      idt(i).SOURCE_SEQ := TO_NUMBER(a4(n).RESERVED_LINENO); idt(i).ITEM_NO := a4(n).MATERIAL_NO2;
      v_q := a4(n).QTY2; idt(i).P_SRC_NO := mm(s).UDF01; idt(i).P_ITEM_NO := mm(s).MATERIAL_NO;
    ELSIF v_t IN ('E','G','GS','EP','F') THEN
      idt(i).SOURCE_SEQ := po(s).ORDER_SEQ; idt(i).ITEM_NO := po(s).ITEM_NO;
    END IF;
    -- don vi theo danh muc vat tu
    FOR j IN 1..c_items LOOP
      IF items(j) = idt(i).ITEM_NO THEN idt(i).PR_UNIT := units(j); EXIT; END IF;
    END LOOP;
    idt(i).OV_QTY := CASE WHEN im(p).STATUS = '1' AND MOD(i, 2) = 0 THEN 0 ELSE v_q END;
    IF v_t IN ('G','GS') THEN idt(i).OV_QTY := GREATEST(v_q, 5); gs_lines(gs_lines.COUNT + 1) := i; END IF;
    idt(i).BATCH_NO := CASE WHEN idt(i).STOC_NO = '1001' THEN 'NB99'
                            WHEN idt(i).STOC_NO IN ('2008','3001') THEN so_no ELSE '1' END;
    idt(i).LOCATION_CODE := CASE WHEN idt(i).STOC_NO = '1001' THEN pk('A,B,C') || '-' || ri(1, 9) || '-' || ri(1, 4) || '-1' ELSE 'ALL' END;
    idt(i).NOTE := CASE WHEN chance(3) THEN 'MOCK ghi chu dong xuat' END;
    idt(i).INSERT_DATE := im(p).INSERT_DATE; idt(i).LAST_DATE := im(p).LAST_DATE;
    INSERT INTO WMS_ISSUE_D VALUES idt(i);
  END LOOP;

  ------------------------------------------------------------------ WMS_ISSUE_SALEORDER (chia dong G/GS)
  FOR j IN 1..gs_lines.COUNT LOOP
    k := gs_lines(j);
    n := TRUNC(c_iso / gs_lines.COUNT) + CASE WHEN j <= MOD(c_iso, gs_lines.COUNT) THEN 1 ELSE 0 END;
    v_sum := 0;
    FOR q IN 1..n LOOP
      v_q := CASE WHEN q < n THEN ROUND(idt(k).OV_QTY / n, 3) ELSE idt(k).OV_QTY - v_sum END;
      v_sum := v_sum + v_q;
      r_iso := NULL;
      r_iso.ISSUE_NO := idt(k).ISSUE_NO; r_iso.ISSUE_SEQ := idt(k).ISSUE_SEQ; r_iso.PLAN_SEQ := q;
      r_iso.SOURCE_NO := idt(k).SOURCE_NO; r_iso.SOURCE_SEQ := idt(k).SOURCE_SEQ;
      r_iso.OV_QTY := v_q; r_iso.SALE_ORDER := so_no; r_iso.LOCATION_CODE := idt(k).LOCATION_CODE;
      INSERT INTO WMS_ISSUE_SALEORDER VALUES r_iso;
    END LOOP;
  END LOOP;

  ------------------------------------------------------------------ WMS_ADJUST_STOC_M
  cnt.DELETE;
  FOR i IN 1..c_am LOOP
    r_am := NULL;
    r_am.ADJUST_NO := 'ADBH' || LPAD(10500000 + i, 8, '0');
    r_am.ORG_ID := '4001'; r_am.STOC_NO := pk('1000,1002,1009,1010,2008');
    r_am."TYPE" := CASE WHEN MOD(i, 20) = 0 THEN 'B' WHEN MOD(i, 25) = 1 THEN 'S' ELSE 'I' END;
    adj_type(i) := r_am."TYPE"; adj_no(i) := r_am.ADJUST_NO; adj_stoc(i) := r_am.STOC_NO;
    r_am.INSERT_DATE := d_back(180); r_am.LAST_DATE := LEAST(r_am.INSERT_DATE + ri(0, 2), c_today);
    r_am.ADJUST_DATE := CASE WHEN chance(3) THEN NULL ELSE TRUNC(r_am.INSERT_DATE) END;
    r_am.TRANS_TYPE := CASE r_am."TYPE" WHEN 'S' THEN NULL ELSE '309' END;
    r_am.STATUS := CASE WHEN MOD(i, 33) = 0 THEN '1' ELSE '7' END;
    r_am.NOTE := CASE WHEN chance(10) THEN 'MOCK ly do chuyen doi' END;
    r_am.INSERT_USER := usr; r_am.LAST_USER := CASE WHEN chance(20) THEN NULL ELSE usr END;
    r_am.MARK := CASE WHEN chance(8) THEN 'X' END;
    INSERT INTO WMS_ADJUST_STOC_M VALUES r_am;
    cnt(i) := 0;
  END LOOP;

  ------------------------------------------------------------------ WMS_ADJUST_STOC_D
  FOR i IN 1..c_ad LOOP
    p := CASE WHEN i <= c_am THEN i ELSE ri(1, c_am) END;
    cnt(p) := cnt(p) + 1;  k := ri(1, c_items - 6);
    r_ad := NULL;
    r_ad.ADJUST_NO := adj_no(p); r_ad.STOC_NO := adj_stoc(p);
    r_ad.ADJUST_SEQ := TO_CHAR(cnt(p)); r_ad.ORG_ID := '4001';
    r_ad.ITEM_NO1 := items(k);
    r_ad.ITEM_NO2 := CASE adj_type(p) WHEN 'I' THEN items(k + 6) ELSE items(k) END;
    r_ad.BATCH_NO1 := CASE adj_type(p) WHEN 'B' THEN so_no ELSE '1' END;
    r_ad.BATCH_NO2 := CASE adj_type(p) WHEN 'B' THEN so_no ELSE '1' END;
    r_ad.SHELF_NO1 := CASE adj_type(p) WHEN 'S' THEN 'A-1-1-1' ELSE 'ALL' END;
    r_ad.SHELF_NO2 := CASE adj_type(p) WHEN 'S' THEN 'B-2-1-1' ELSE 'ALL' END;
    r_ad.ADJUST_QTY := CASE WHEN MOD(i, 90) = 0 THEN NULL ELSE qty(1, 2000) END;
    r_ad.INSERT_DATE := d_back(180);
    r_ad.LAST_DATE := CASE WHEN chance(20) THEN NULL ELSE r_ad.INSERT_DATE END;
    INSERT INTO WMS_ADJUST_STOC_D VALUES r_ad;
  END LOOP;

  ------------------------------------------------------------------ WMS_STOC_LOCATION (khoa khong trung)
  FOR i IN 1..c_stk LOOP
    r_stk := NULL;
    k := MOD(i - 1, c_items) + 1;  p := TRUNC((i - 1) / c_items);   -- p = 0..3
    r_stk.ITEM_NO := items(k);
    r_stk.ORG_ID := CASE p WHEN 3 THEN '4002' ELSE '4001' END;
    r_stk.STOC_NO := CASE p WHEN 0 THEN '1000' WHEN 1 THEN '1001' WHEN 2 THEN '2008' ELSE '3000' END;
    r_stk.BATCH_NO := CASE p WHEN 1 THEN 'NB99' WHEN 2 THEN so_no ELSE CASE WHEN MOD(i, 7) = 0 THEN '60' || LPAD(843000 + i, 8, '0') ELSE '1' END END;
    r_stk.SHELF_NO := CASE p WHEN 1 THEN pk('A,B,C,D,E') || '-' || ri(1, 9) || '-' || ri(1, 4) || '-1' ELSE 'ALL' END;
    r_stk.ITEM_LRPZ := CASE WHEN itypes(k) IN ('30101','31102') THEN 'Y' WHEN chance(30) THEN NULL ELSE 'N' END;
    r_stk.STOC_QTY := CASE MOD(i, 25) WHEN 0 THEN 0 WHEN 1 THEN NULL WHEN 2 THEN 0.003 ELSE qty(0.1, 9000) END;
    IF r_stk.ITEM_LRPZ = 'Y' THEN
      r_stk.STOC_QTY_L := r_stk.STOC_QTY;
      r_stk.STOC_QTY_R := CASE WHEN MOD(i, 13) = 0 THEN GREATEST(r_stk.STOC_QTY - 1, 0) ELSE r_stk.STOC_QTY END;  -- co ca lech trai/phai
    END IF;
    r_stk.INSERT_DATE := d_back(180);
    r_stk.LAST_DATE := CASE WHEN chance(10) THEN NULL ELSE GREATEST(d_back(14), r_stk.INSERT_DATE) END;
    INSERT INTO WMS_STOC_LOCATION VALUES r_stk;
  END LOOP;

  ------------------------------------------------------------------ MMS_MATERIAL_DEFAULT_STORAGE
  FOR i IN 1..c_mms LOOP
    r_mms := NULL;
    k := MOD(i - 1, c_items) + 1;
    r_mms.ITEM_NO := items(k);
    r_mms.ORG_ID := CASE WHEN i <= c_items THEN '4001' ELSE pk('4011,4021') END;
    r_mms.WAREHOUSE_CODE := pk('1000,1001');
    r_mms.LOCATION_CODE := pk('D1,ALL');
    r_mms.UDF01 := pk('N,N,N,N,N,N,N,N,Y,~');
    r_mms.UDF02 := CASE WHEN r_mms.UDF01 = 'Y' THEN pk('1,0.5,10') END;
    r_mms.OVER_RATE := CASE WHEN r_mms.UDF01 = 'Y' THEN ri(1, 5) WHEN chance(50) THEN 0 END;
    r_mms.PACKING_QTY := CASE WHEN chance(20) THEN NULL ELSE TO_NUMBER(pk('1,10,50')) END;
    r_mms.ITEM_TYPE := CASE WHEN itypes(k) LIKE 'H%' THEN itypes(k) END;
    r_mms.CREATEBY := usr; r_mms.CREATETIME := d_back(365);
    IF chance(40) THEN r_mms.MODIFYBY := usr; r_mms.MODIFYTIME := d_back(30); END IF;
    IF r_mms.MODIFYTIME < r_mms.CREATETIME THEN r_mms.MODIFYTIME := r_mms.CREATETIME; END IF;
    INSERT INTO MMS_MATERIAL_DEFAULT_STORAGE VALUES r_mms;
  END LOOP;

  ------------------------------------------------------------------ WMS_TO_SAP_LIST
  FOR i IN 1..c_sap LOOP
    r_sap := NULL;
    v_x := MOD(i, 100);
    r_sap.GUID := 'MOCK-' || LPAD(i, 8, '0');
    r_sap.INTERFACE_NO := CASE WHEN v_x < 55 THEN 'MM036N' WHEN v_x < 82 THEN 'MM036H3' WHEN v_x < 88 THEN 'MM036P'
      WHEN v_x < 91 THEN 'MM036K' WHEN v_x < 93 THEN 'MM036F' WHEN v_x < 95 THEN 'MM036A' WHEN v_x < 97 THEN 'MM036L' ELSE 'MM036H1' END;
    k := ri(1, c_items); s := ri(1, c_id); p := ri(1, c_po);
    r_sap.ITEM_NO := items(k); r_sap.UNIT := units(k); r_sap.ORG_ID1 := '4001'; r_sap.STOC_NO1 := pk('1000,3001,1010');
    r_sap.QTY := ROUND(DBMS_RANDOM.VALUE(1, 500), 3); r_sap.BATCH_NO1 := '1';
    IF r_sap.INTERFACE_NO IN ('MM036H3','MM036H1') THEN          -- tham chieu dong phieu xuat that trong mock
      r_sap.VOUCHER_NO := idt(s).ISSUE_NO; r_sap.SOURCE_NO := idt(s).SOURCE_NO; r_sap.ITEM_NO := idt(s).ITEM_NO;
      r_sap.UNIT := idt(s).PR_UNIT; r_sap.ORG_ID1 := idt(s).ORG_ID; r_sap.STOC_NO1 := idt(s).STOC_NO;
      r_sap.QTY := idt(s).OV_QTY; r_sap.BATCH_NO1 := idt(s).BATCH_NO; r_sap.TRANS_TYPE := '261';
    ELSIF r_sap.INTERFACE_NO = 'MM036P' THEN
      r_sap.VOUCHER_NO := 'PPH' || LPAD(10072000 + i, 8, '0') || '-' || ri(1, 20); r_sap.TRANS_TYPE := '101';
    ELSIF r_sap.INTERFACE_NO IN ('MM036K','MM036L') THEN
      r_sap.VOUCHER_NO := 'ADBH' || LPAD(10500000 + ri(1, c_am), 8, '0');
      r_sap.TRANS_TYPE := CASE r_sap.INTERFACE_NO WHEN 'MM036K' THEN '301' ELSE '309' END;
      r_sap.ORG_ID2 := '4001'; r_sap.STOC_NO2 := pk('1002,1009'); r_sap.ITEM_NO2 := items(ri(1, c_items)); r_sap.BATCH_NO2 := '1';
    ELSE                                                          -- nhap kho
      r_sap.VOUCHER_NO := CASE WHEN MOD(i, 4) = 0 THEN 'IN4001' || LPAD(31380000 + i, 8, '0') ELSE 'INH' || LPAD(31380000 + i, 8, '0') END;
      r_sap.TRANS_TYPE := '101';
      r_sap.ORDER_NO := po(p).ORDER_NO; r_sap.ORDER_SEQ := po(p).ORDER_SEQ; r_sap.ITEM_NO := po(p).ITEM_NO; r_sap.UNIT := po(p).PR_UNIT;
      r_sap.VEND_NO := CASE WHEN po(p).ORDER_NO LIKE '6%' THEN '00000' || ri(90001, 90020) END;
    END IF;
    IF MOD(i, 71) = 0 THEN r_sap.VOUCHER_NO := NULL; END IF;
    r_sap.CREATE_DATE := d_back(30);
    r_sap.INSERT_DAY := TO_CHAR(r_sap.CREATE_DATE, 'YYYYMMDD'); r_sap.POST_DAY := r_sap.INSERT_DAY;
    -- to hop IS_SYNC / SAP_STATUS, gom ca truong hop mau thuan
    v_x := MOD(i * 37, 100);
    CASE
      WHEN v_x < 84 THEN r_sap.IS_SYNC := 'S'; r_sap.SAP_STATUS := 'S';
      WHEN v_x < 87 THEN r_sap.IS_SYNC := 'S'; r_sap.SAP_STATUS := 'E';
      WHEN v_x < 91 THEN r_sap.IS_SYNC := 'E'; r_sap.SAP_STATUS := 'E';
      WHEN v_x < 94 THEN r_sap.IS_SYNC := 'E'; r_sap.SAP_STATUS := 'S';
      WHEN v_x < 98 THEN r_sap.IS_SYNC := 'N'; r_sap.SAP_STATUS := NULL;
      ELSE r_sap.IS_SYNC := 'I'; r_sap.SAP_STATUS := NULL;
    END CASE;
    IF r_sap.IS_SYNC IN ('S','E') THEN
      r_sap.SYNC_DATE := r_sap.CREATE_DATE + 5/1440; r_sap.SYNC_TIMES := CASE r_sap.IS_SYNC WHEN 'E' THEN ri(1, 5) ELSE 1 END;
      r_sap.UUID := 'MOCKUUID-' || LPAD(i, 10, '0');
      r_sap.SYNC_MESSAGE := CASE WHEN r_sap.IS_SYNC = 'S' THEN '成功' WHEN r_sap.SAP_STATUS = 'S' THEN '/此参考凭证（XBLNR）的相关数据已经存在' ELSE 'MOCK loi dong bo' END;
    ELSE
      r_sap.SYNC_TIMES := CASE WHEN r_sap.IS_SYNC = 'N' THEN 0 END;
    END IF;
    IF r_sap.SAP_STATUS = 'S' THEN
      r_sap.SAP_DELIVERY_NO := '49' || LPAD(10000000 + i, 8, '0'); r_sap.SAP_YEAR := TO_CHAR(r_sap.CREATE_DATE, 'YYYY');
    ELSIF r_sap.SAP_STATUS = 'E' THEN r_sap.SAP_MESSAGE := 'MOCK SAP tu choi chung tu'; END IF;
    INSERT INTO WMS_TO_SAP_LIST VALUES r_sap;
  END LOOP;

  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Sinh mock data xong.');
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
    RAISE;
END;
/

-- Kiem tra so dong
SELECT 'BDM_PURCHASE_ORDER_ITEM' TABLE_NAME, COUNT(*) SO_DONG, 1500 KY_VONG FROM BDM_PURCHASE_ORDER_ITEM
UNION ALL SELECT 'BDM_PURCHASE_ORDER_D' TABLE_NAME, COUNT(*) SO_DONG, 2000 KY_VONG FROM BDM_PURCHASE_ORDER_D
UNION ALL SELECT 'WMS_PICK_M' TABLE_NAME, COUNT(*) SO_DONG, 800 KY_VONG FROM WMS_PICK_M
UNION ALL SELECT 'WMS_PICK_D' TABLE_NAME, COUNT(*) SO_DONG, 2000 KY_VONG FROM WMS_PICK_D
UNION ALL SELECT 'T_WMS_LOGISTICS_PICK_M' TABLE_NAME, COUNT(*) SO_DONG, 500 KY_VONG FROM T_WMS_LOGISTICS_PICK_M
UNION ALL SELECT 'T_WMS_LOGISTICS_PICK_D' TABLE_NAME, COUNT(*) SO_DONG, 1200 KY_VONG FROM T_WMS_LOGISTICS_PICK_D
UNION ALL SELECT 'MES010M' TABLE_NAME, COUNT(*) SO_DONG, 1000 KY_VONG FROM MES010M
UNION ALL SELECT 'MES010A4' TABLE_NAME, COUNT(*) SO_DONG, 2000 KY_VONG FROM MES010A4
UNION ALL SELECT 'WMS_ISSUE_M' TABLE_NAME, COUNT(*) SO_DONG, 1200 KY_VONG FROM WMS_ISSUE_M
UNION ALL SELECT 'WMS_ISSUE_D' TABLE_NAME, COUNT(*) SO_DONG, 2000 KY_VONG FROM WMS_ISSUE_D
UNION ALL SELECT 'WMS_ISSUE_SALEORDER' TABLE_NAME, COUNT(*) SO_DONG, 1000 KY_VONG FROM WMS_ISSUE_SALEORDER
UNION ALL SELECT 'WMS_ADJUST_STOC_M' TABLE_NAME, COUNT(*) SO_DONG, 500 KY_VONG FROM WMS_ADJUST_STOC_M
UNION ALL SELECT 'WMS_ADJUST_STOC_D' TABLE_NAME, COUNT(*) SO_DONG, 700 KY_VONG FROM WMS_ADJUST_STOC_D
UNION ALL SELECT 'WMS_STOC_LOCATION' TABLE_NAME, COUNT(*) SO_DONG, 2000 KY_VONG FROM WMS_STOC_LOCATION
UNION ALL SELECT 'MMS_MATERIAL_DEFAULT_STORAGE' TABLE_NAME, COUNT(*) SO_DONG, 800 KY_VONG FROM MMS_MATERIAL_DEFAULT_STORAGE
UNION ALL SELECT 'WMS_TO_SAP_LIST' TABLE_NAME, COUNT(*) SO_DONG, 2000 KY_VONG FROM WMS_TO_SAP_LIST;

-- #####################################################################
-- PHAN B. DANH MUC + CHINH DU LIEU CHO KHOP (mock-test-02.sql)
-- #####################################################################
-- BO SUNG DU LIEU DANH MUC (MOCK) - chay SAU script 16 bang giao dich, tren cung schema TEST
-- Chay ca file (F5), UTF-8 (SQL*Plus: NLS_LANG=.AL32UTF8). Chi chay 1 lan.
-- Phan 3 UPDATE du lieu giao dich mock cho khop danh muc.
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET DEFINE OFF
SET SERVEROUTPUT ON

DECLARE
  n PLS_INTEGER;
BEGIN
  IF SYS_CONTEXT('USERENV','CURRENT_SCHEMA') = 'MES00' OR USER = 'MES00'
     OR SYS_CONTEXT('USERENV','CURRENT_SCHEMA') <> USER THEN
    RAISE_APPLICATION_ERROR(-20001, 'Chi chay tren schema TEST cua chinh user, khong phai MES00');
  END IF;
  FOR t IN (SELECT COLUMN_VALUE tn FROM TABLE(SYS.ODCIVARCHAR2LIST('BDM_PURCHASE_ORDER_ITEM','WMS_PICK_M','T_WMS_LOGISTICS_PICK_M','WMS_ISSUE_M','WMS_ISSUE_D','WMS_ISSUE_SALEORDER','WMS_ADJUST_STOC_D','WMS_STOC_LOCATION','MMS_MATERIAL_DEFAULT_STORAGE','WMS_TO_SAP_LIST'))) LOOP
    SELECT COUNT(*) INTO n FROM USER_TAB_COMMENTS WHERE TABLE_NAME = t.tn AND COMMENTS LIKE '[MOCK]%';
    IF n = 0 THEN RAISE_APPLICATION_ERROR(-20002, t.tn || ': khong phai bang mock'); END IF;
  END LOOP;
END;
/

-- 1. TAO BANG DANH MUC
CREATE TABLE BASE001M (
  ID NUMBER(11) NOT NULL,
  ORG_CODE VARCHAR2(20 CHAR),
  ORG_NAME VARCHAR2(255 CHAR),
  ENABLE VARCHAR2(50 CHAR),
  CREATEBY VARCHAR2(50 CHAR),
  CREATEDATE VARCHAR2(50 CHAR),
  CREATETIME VARCHAR2(50 CHAR),
  MODIFYBY VARCHAR2(50 CHAR),
  MODIFYDATE VARCHAR2(50 CHAR),
  MODIFYTIME VARCHAR2(50 CHAR),
  DELETEBY VARCHAR2(50 CHAR),
  DELETEDATE VARCHAR2(50 CHAR),
  DELETETIME VARCHAR2(50 CHAR),
  ISDELETE VARCHAR2(50 CHAR),
  GUID VARCHAR2(50 CHAR),
  TIMESTAMP BLOB,
  SYN_TIME VARCHAR2(50 CHAR),
  ERP_SYN_TIME VARCHAR2(50 CHAR),
  ERP_DOC VARCHAR2(50 CHAR),
  UDF01 VARCHAR2(100 CHAR),
  UDF02 VARCHAR2(100 CHAR),
  UDF03 VARCHAR2(100 CHAR),
  UDF04 VARCHAR2(100 CHAR),
  UDF05 VARCHAR2(100 CHAR),
  UDF06 VARCHAR2(100 CHAR),
  UDF07 VARCHAR2(100 CHAR),
  UDF08 VARCHAR2(100 CHAR),
  UDF09 VARCHAR2(100 CHAR),
  UDF10 VARCHAR2(100 CHAR),
  CONSTRAINT PK_MOCK_M_1 PRIMARY KEY (ID)
);
COMMENT ON TABLE BASE001M IS '[MOCK] Danh mục nhà máy (ORG)';

CREATE TABLE BASE002M (
  ID NUMBER(11) NOT NULL,
  FACTORY_CODE VARCHAR2(50 CHAR),
  FACTORY_NAME VARCHAR2(255 CHAR),
  ZIP_CODE VARCHAR2(50 CHAR),
  FACTORY_PROVINCE VARCHAR2(50 CHAR),
  FACTORY_CITY VARCHAR2(50 CHAR),
  ADDRESS VARCHAR2(100 CHAR),
  ORG VARCHAR2(50 CHAR),
  ENABLE VARCHAR2(50 CHAR),
  CREATEBY VARCHAR2(50 CHAR),
  CREATEDATE VARCHAR2(50 CHAR),
  CREATETIME VARCHAR2(50 CHAR),
  MODIFYBY VARCHAR2(50 CHAR),
  MODIFYDATE VARCHAR2(50 CHAR),
  MODIFYTIME VARCHAR2(50 CHAR),
  DELETEBY VARCHAR2(50 CHAR),
  DELETEDATE VARCHAR2(50 CHAR),
  DELETETIME VARCHAR2(50 CHAR),
  ISDELETE VARCHAR2(50 CHAR),
  GUID VARCHAR2(50 CHAR),
  TIMESTAMP BLOB,
  SYN_TIME VARCHAR2(50 CHAR),
  ERP_SYN_TIME VARCHAR2(50 CHAR),
  ERP_DOC VARCHAR2(50 CHAR),
  UDF01 VARCHAR2(100 CHAR),
  UDF02 VARCHAR2(100 CHAR),
  UDF03 VARCHAR2(100 CHAR),
  UDF04 VARCHAR2(100 CHAR),
  UDF05 VARCHAR2(100 CHAR),
  UDF06 VARCHAR2(100 CHAR),
  UDF07 VARCHAR2(100 CHAR),
  UDF08 VARCHAR2(100 CHAR),
  UDF09 VARCHAR2(100 CHAR),
  UDF10 VARCHAR2(100 CHAR),
  NOTE VARCHAR2(100 CHAR),
  CONSTRAINT PK_MOCK_M_2 PRIMARY KEY (ID)
);
COMMENT ON TABLE BASE002M IS '[MOCK] Danh mục công ty (dữ liệu thật đang trống)';

CREATE TABLE BASE005M (
  ID NUMBER(12) NOT NULL,
  DEPARTMENT_CODE VARCHAR2(255 CHAR),
  DEPARTMENT_NAME VARCHAR2(255 CHAR),
  ENABLE VARCHAR2(255 CHAR),
  CREATEBY VARCHAR2(50 CHAR),
  CREATEDATE VARCHAR2(50 CHAR),
  CREATETIME VARCHAR2(50 CHAR),
  MODIFYBY VARCHAR2(50 CHAR),
  MODIFYDATE VARCHAR2(50 CHAR),
  MODIFYTIME VARCHAR2(50 CHAR),
  DELETEBY VARCHAR2(50 CHAR),
  DELETEDATE VARCHAR2(50 CHAR),
  DELETETIME VARCHAR2(50 CHAR),
  ISDELETE VARCHAR2(50 CHAR),
  GUID VARCHAR2(50 CHAR),
  TIMESTAMP BLOB,
  DEPARTMENT_PARENT NUMBER(11),
  SYN_TIME VARCHAR2(50 CHAR),
  ERP_SYN_TIME VARCHAR2(50 CHAR),
  ERP_DOC VARCHAR2(50 CHAR),
  UDF01 VARCHAR2(100 CHAR),
  UDF02 VARCHAR2(100 CHAR),
  UDF03 VARCHAR2(100 CHAR),
  UDF04 VARCHAR2(100 CHAR),
  UDF05 VARCHAR2(100 CHAR),
  UDF06 VARCHAR2(100 CHAR),
  UDF07 VARCHAR2(100 CHAR),
  UDF08 VARCHAR2(100 CHAR),
  UDF09 VARCHAR2(100 CHAR),
  UDF10 VARCHAR2(100 CHAR),
  NOTE VARCHAR2(100 CHAR),
  UDF11 VARCHAR2(100 CHAR),
  DEPARTMENT_PARENT_NAME VARCHAR2(100 CHAR),
  DEP_SAP VARCHAR2(100 CHAR),
  FACTORY_SAP VARCHAR2(100 CHAR),
  COSTCENTER_CODE VARCHAR2(100 CHAR),
  IS_L VARCHAR2(100 CHAR),
  STATUS_DATE DATE,
  END_DATE DATE,
  CONSTRAINT PK_MOCK_M_3 PRIMARY KEY (ID)
);
COMMENT ON TABLE BASE005M IS '[MOCK] Danh mục bộ phận';

CREATE TABLE MMS_WAREHOUSE_MANAGE (
  ORG_ID VARCHAR2(10) NOT NULL,
  WAREHOUSE_CODE VARCHAR2(10) NOT NULL,
  WAREHOUSE_NAME VARCHAR2(100 CHAR),
  WAREHOUSE_NAME_EN VARCHAR2(100 CHAR),
  WAREHOUSE_TYPE VARCHAR2(10 CHAR),
  WAREHOUSE_TYPE_NAME VARCHAR2(10 CHAR),
  WMS_WAREHOUSE VARCHAR2(2 CHAR),
  DEFAULT_STORAGE VARCHAR2(2 CHAR),
  WIP VARCHAR2(2 CHAR),
  STATUS VARCHAR2(2 CHAR),
  AUTO_OUT VARCHAR2(2 CHAR),
  NEW_WMS VARCHAR2(2 CHAR),
  CREATEBY VARCHAR2(20 CHAR),
  CREATETIME DATE,
  MODIFYBY VARCHAR2(20 CHAR),
  MODIFYTIME DATE,
  CONSTRAINT PK_MOCK_M_4 PRIMARY KEY (ORG_ID,WAREHOUSE_CODE)
);
COMMENT ON TABLE MMS_WAREHOUSE_MANAGE IS '[MOCK] Danh mục kho';

CREATE TABLE MMS_WAREHOUSE_SHELF_MANAGE (
  ORG_ID VARCHAR2(10) NOT NULL,
  WAREHOUSE_CODE VARCHAR2(20) NOT NULL,
  WAREHOUSE_NAME VARCHAR2(100 CHAR),
  LOCATION_CODE VARCHAR2(20) NOT NULL,
  LOCATION_NAME VARCHAR2(100 CHAR),
  STATUS VARCHAR2(4 CHAR),
  CREATEBY VARCHAR2(20 CHAR),
  CREATETIME DATE,
  MODIFYBY VARCHAR2(20 CHAR),
  MODIFYTIME DATE,
  AREA_CODE VARCHAR2(100 CHAR),
  SHELF_CODE VARCHAR2(100 CHAR),
  ZONE_CODE VARCHAR2(100 CHAR),
  LOCK_WH VARCHAR2(100 CHAR),
  REMARK VARCHAR2(100 CHAR),
  UDF01 VARCHAR2(100 CHAR),
  UDF02 VARCHAR2(100 CHAR),
  UDF03 VARCHAR2(100 CHAR),
  CONSTRAINT PK_MOCK_M_5 PRIMARY KEY (ORG_ID,WAREHOUSE_CODE,LOCATION_CODE)
);
COMMENT ON TABLE MMS_WAREHOUSE_SHELF_MANAGE IS '[MOCK] Danh mục vị trí kệ';

CREATE TABLE MMS_WAREHOUSE_KIND (
  ORG_ID VARCHAR2(10) NOT NULL,
  WAREHOUSE_TYPE VARCHAR2(10) NOT NULL,
  WAREHOUSE_TYPE_NAME VARCHAR2(100 CHAR),
  STATUS VARCHAR2(2 CHAR),
  CREATEBY VARCHAR2(20 CHAR),
  CREATETIME DATE,
  MODIFYBY VARCHAR2(20 CHAR),
  MODIFYTIME DATE,
  CONSTRAINT PK_MOCK_M_6 PRIMARY KEY (ORG_ID,WAREHOUSE_TYPE)
);
COMMENT ON TABLE MMS_WAREHOUSE_KIND IS '[MOCK] Loại kho (để trống như dữ liệu thật)';

-- 2. DU LIEU DANH MUC
-- BASE001M: 6 dong
INSERT INTO BASE001M (ID,ORG_CODE,ORG_NAME,UDF01,UDF02,UDF04,CREATEBY,CREATEDATE,CREATETIME,GUID) VALUES (1,'4001','APH Footwear','4000','MOCK 4000 COMPANY LIMITED','模拟公司4000','U1001','2024-01-15','08:00:00','MOCK-ORG-4001');
INSERT INTO BASE001M (ID,ORG_CODE,ORG_NAME,UDF01,UDF02,UDF04,CREATEBY,CREATEDATE,CREATETIME,GUID) VALUES (2,'4002','APH Bottom','4000','MOCK 4000 COMPANY LIMITED','模拟公司4000','U1001','2024-01-15','08:00:00','MOCK-ORG-4002');
INSERT INTO BASE001M (ID,ORG_CODE,ORG_NAME,UDF01,UDF02,UDF04,CREATEBY,CREATEDATE,CREATETIME,GUID) VALUES (3,'4003','APH R&D','4000','MOCK 4000 COMPANY LIMITED','模拟公司4000','U1001','2024-01-15','08:00:00','MOCK-ORG-4003');
INSERT INTO BASE001M (ID,ORG_CODE,ORG_NAME,UDF01,UDF02,UDF04,CREATEBY,CREATEDATE,CREATETIME,GUID) VALUES (4,'4004','APH2 Footwear','4000','MOCK 4000 COMPANY LIMITED','模拟公司4000','U1001','2024-01-15','08:00:00','MOCK-ORG-4004');
INSERT INTO BASE001M (ID,ORG_CODE,ORG_NAME,UDF01,UDF02,UDF04,CREATEBY,CREATEDATE,CREATETIME,GUID) VALUES (5,'4011','MEGA','4010','MOCK 4010 COMPANY LIMITED','模拟公司4010','U1001','2024-01-15','08:00:00','MOCK-ORG-4011');
INSERT INTO BASE001M (ID,ORG_CODE,ORG_NAME,UDF01,UDF02,UDF04,CREATEBY,CREATEDATE,CREATETIME,GUID) VALUES (6,'4021','TERA','4020','MOCK 4020 COMPANY LIMITED','模拟公司4020','U1001','2024-01-15','08:00:00','MOCK-ORG-4021');
-- BASE002M: 0 dong
-- BASE005M: 180 dong
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (1,'4001APC01','XA Chặt 01','1','C','Y','Y','CP','CP','4001APC01','APC01','4001','0','MOCK-DEP-0001');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (2,'4001APC02','XA Chặt 02','1','C','Y','Y','CP','CP','4001APC02','APC02','4001','0','MOCK-DEP-0002');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (3,'4001IP2FL13','XI lầu 2 Gia công 13','1','L','Y','Y','IP','IP','4001IP2FL13','IP2FL13','4001','0','MOCK-DEP-0003');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (4,'4001EPT03','Dán đế 3','1','T','Y','Y','EP','EP','4001EPT03','1','EPT03','4001','0','MOCK-DEP-0004');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (5,'4001EPT06','Dán đế 6','1','T','Y','Y','EP','EP','4001EPT06','1','EPT06','4001','0','MOCK-DEP-0005');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (6,'4001APS01','XA May 01','1','S','Y','Y','AP','AP','4001APS01','APS01','4001','0','MOCK-DEP-0006');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (7,'4001IP2FL01','XI lầu 2 Gia công 1','1','L','Y','Y','IP','IP','4001IP2FL01','IP2FL01','4001','0','MOCK-DEP-0007');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (8,'4001APC04','XA Chặt 04','1','C','Y','Y','CP','CP','4001APC04','APC04','4001','0','MOCK-DEP-0008');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (9,'4001FPA01','XF Đóng gói 01','0','1','A','Y','Y','FP','FP','4001FPA01','FPA01','4001','0','MOCK-DEP-0009');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (10,'4001EPT01','Dán đế 1','0','1','T','Y','Y','EP','EP','4001EPT01','EPT01','4001','0','MOCK-DEP-0010');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (11,'4001DPCS01','XD Chặt may 01','0','1','CS','Y','Y','DP','DP','4001DPCS01','DPCS01','4001','0','MOCK-DEP-0011');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (12,'4001APS02','XA May 02','1','S','Y','Y','AP','AP','4001APS02','APS02','4001','0','MOCK-DEP-0012');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (13,'4001IP2FL02','XI lầu 2 Gia công 2','0','1','L','Y','Y','IP','IP','4001IP2FL02','IP2FL02','4001','0','MOCK-DEP-0013');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (14,'4001APC05','XA Chặt 05','1','C','Y','Y','CP','CP','4001APC05','APC05','4001','0','MOCK-DEP-0014');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (15,'4001FPA02','XF Đóng gói 02','1','A','Y','Y','FP','FP','4001FPA02','1','FPA02','4001','0','MOCK-DEP-0015');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (16,'4001EPT02','Dán đế 2','1','T','Y','Y','EP','EP','4001EPT02','1','EPT02','4001','0','MOCK-DEP-0016');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (17,'4001DPCS02','XD Chặt may 02','1','CS','Y','Y','DP','DP','4001DPCS02','DPCS02','4001','0','MOCK-DEP-0017');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (18,'4001APS03','XA May 03','1','S','Y','Y','AP','AP','4001APS03','APS03','4001','0','MOCK-DEP-0018');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (19,'4001IP2FL03','XI lầu 2 Gia công 3','1','L','Y','Y','IP','IP','4001IP2FL03','IP2FL03','4001','0','MOCK-DEP-0019');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (20,'4001APC06','XA Chặt 06','0','1','C','Y','Y','CP','CP','4001APC06','APC06','4001','0','MOCK-DEP-0020');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (21,'4001FPA03','XF Đóng gói 03','1','A','Y','Y','FP','FP','4001FPA03','1','FPA03','4001','0','MOCK-DEP-0021');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (22,'4001EPT04','Dán đế 4','1','T','Y','Y','EP','EP','4001EPT04','1','EPT04','4001','0','MOCK-DEP-0022');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (23,'4001DPCS03','XD Chặt may 03','0','1','CS','Y','Y','DP','DP','4001DPCS03','DPCS03','4001','0','MOCK-DEP-0023');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (24,'4001APS04','XA May 04','1','S','Y','Y','AP','AP','4001APS04','APS04','4001','0','MOCK-DEP-0024');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (25,'4001IP2FL04','XI lầu 2 Gia công 4','1','L','Y','Y','IP','IP','4001IP2FL04','IP2FL04','4001','0','MOCK-DEP-0025');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (26,'4001APC07','XA Chặt 07','1','C','Y','Y','CP','CP','4001APC07','APC07','4001','0','MOCK-DEP-0026');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (27,'4001FPA04','XF Đóng gói 04','0','1','A','Y','Y','FP','FP','4001FPA04','FPA04','4001','0','MOCK-DEP-0027');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (28,'4001EPT05','Dán đế 5','1','T','Y','Y','EP','EP','4001EPT05','1','EPT05','4001','0','MOCK-DEP-0028');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (29,'4001DPCS04','XD Chặt may 04','1','CS','Y','Y','DP','DP','4001DPCS04','DPCS04','4001','0','MOCK-DEP-0029');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (30,'4001APS05','XA May 05','1','S','Y','Y','AP','AP','4001APS05','APS05','4001','0','MOCK-DEP-0030');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (31,'4001IP2FL05','XI lầu 2 Gia công 5','1','IP','IP','4001IP2FL05','IP2FL05','4001','0','MOCK-DEP-0031');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (32,'4001APC08','XA Chặt 08','0','1','C','Y','Y','CP','CP','4001APC08','APC08','4001','0','MOCK-DEP-0032');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (33,'4001FPA05','XF Đóng gói 05','1','A','Y','Y','FP','FP','4001FPA05','1','FPA05','4001','0','MOCK-DEP-0033');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,IS_L,GUID) VALUES (34,'4001EPT07','Dán đế 7','0','1','T','Y','Y','EP','EP','4001EPT07','EPT07','0','MOCK-DEP-0034');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (35,'4001DPCS05','XD Chặt may 05','0','1','CS','Y','Y','DP','DP','4001DPCS05','DPCS05','4001','0','MOCK-DEP-0035');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (36,'4001APS06','XA May 06','0','1','S','Y','Y','AP','AP','4001APS06','APS06','4001','0','MOCK-DEP-0036');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (37,'4001IP2FL06','XI lầu 2 Gia công 6','1','L','Y','Y','IP','IP','4001IP2FL06','IP2FL06','4001','0','MOCK-DEP-0037');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (38,'4001APC09','XA Chặt 09','1','C','Y','Y','CP','CP','4001APC09','APC09','4001','0','MOCK-DEP-0038');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (39,'4001FPA06','XF Đóng gói 06','0','1','A','Y','Y','FP','FP','4001FPA06','FPA06','4001','0','MOCK-DEP-0039');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (40,'4001EPT08','Dán đế 8','0','1','T','Y','Y','EP','EP','4001EPT08','EPT08','4001','0','MOCK-DEP-0040');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (41,'4001DPCS06','XD Chặt may 06','1','CS','Y','Y','DP','DP','4001DPCS06','DPCS06','4001','0','MOCK-DEP-0041');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (42,'4001APS07','XA May 07','0','1','S','Y','Y','AP','AP','4001APS07','APS07','4001','0','MOCK-DEP-0042');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (43,'4001IP2FL07','XI lầu 2 Gia công 7','1','L','Y','Y','IP','IP','4001IP2FL07','IP2FL07','4001','0','MOCK-DEP-0043');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (44,'4001APC10','XA Chặt 10','0','1','C','Y','Y','CP','CP','4001APC10','APC10','4001','0','MOCK-DEP-0044');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (45,'4001FPA07','XF Đóng gói 07','1','A','Y','Y','FP','FP','4001FPA07','1','FPA07','4001','0','MOCK-DEP-0045');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (46,'4001EPT09','Dán đế 9','1','T','Y','Y','EP','EP','4001EPT09','1','EPT09','4001','0','MOCK-DEP-0046');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (47,'4001DPCS07','XD Chặt may 07','1','CS','Y','Y','DP','DP','4001DPCS07','DPCS07','4001','0','MOCK-DEP-0047');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (48,'4001APS08','XA May 08','0','1','S','Y','Y','AP','AP','4001APS08','APS08','4001','0','MOCK-DEP-0048');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (49,'4001IP2FL08','XI lầu 2 Gia công 8','1','L','Y','Y','IP','IP','4001IP2FL08','IP2FL08','4001','0','MOCK-DEP-0049');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (50,'4001APC11','XA Chặt 11','1','C','Y','Y','CP','CP','4001APC11','APC11','4001','0','MOCK-DEP-0050');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (51,'4001FPA08','XF Đóng gói 08','1','A','Y','Y','FP','FP','4001FPA08','1','FPA08','4001','0','MOCK-DEP-0051');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (52,'4001EPT10','Dán đế 10','0','1','T','Y','Y','EP','EP','4001EPT10','EPT10','4001','0','MOCK-DEP-0052');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (53,'4001DPCS08','XD Chặt may 08','1','CS','Y','Y','DP','DP','4001DPCS08','DPCS08','4001','0','MOCK-DEP-0053');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (54,'4001APS09','XA May 09','0','1','S','Y','Y','AP','AP','4001APS09','APS09','4001','0','MOCK-DEP-0054');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (55,'4001IP2FL09','XI lầu 2 Gia công 9','1','L','Y','Y','IP','IP','4001IP2FL09','IP2FL09','4001','0','MOCK-DEP-0055');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (56,'4001APC12','XA Chặt 12','1','C','Y','Y','CP','CP','4001APC12','APC12','4001','0','MOCK-DEP-0056');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (57,'4001FPA09','XF Đóng gói 09','0','1','A','Y','Y','FP','FP','4001FPA09','FPA09','4001','0','MOCK-DEP-0057');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (58,'4001EPT11','Dán đế 11','0','1','T','Y','Y','EP','EP','4001EPT11','EPT11','4001','0','MOCK-DEP-0058');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (59,'4001DPCS09','XD Chặt may 09','0','1','CS','Y','Y','DP','DP','4001DPCS09','DPCS09','4001','0','MOCK-DEP-0059');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (60,'4001APS10','XA May 10','1','S','Y','Y','AP','AP','4001APS10','APS10','4001','0','MOCK-DEP-0060');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (61,'4001IP2FL10','XI lầu 2 Gia công 10','1','L','Y','Y','IP','IP','4001IP2FL10','IP2FL10','4001','0','MOCK-DEP-0061');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (62,'4001APC13','XA Chặt 13','0','1','CP','CP','4001APC13','APC13','4001','0','MOCK-DEP-0062');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (63,'4001FPA10','XF Đóng gói 10','1','A','Y','Y','FP','FP','4001FPA10','1','FPA10','4001','0','MOCK-DEP-0063');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (64,'4001EPT12','Dán đế 12','1','T','Y','Y','EP','EP','4001EPT12','1','EPT12','4001','0','MOCK-DEP-0064');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (65,'4001DPCS10','XD Chặt may 10','1','CS','Y','Y','DP','DP','4001DPCS10','DPCS10','4001','0','MOCK-DEP-0065');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (66,'4001APS11','XA May 11','1','S','Y','Y','AP','AP','4001APS11','APS11','4001','0','MOCK-DEP-0066');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (67,'4001IP2FL11','XI lầu 2 Gia công 11','1','L','Y','Y','IP','IP','4001IP2FL11','IP2FL11','4001','0','MOCK-DEP-0067');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (68,'4001APC14','XA Chặt 14','1','C','Y','Y','CP','CP','4001APC14','APC14','4001','0','MOCK-DEP-0068');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (69,'4001FPA11','XF Đóng gói 11','1','A','Y','Y','FP','FP','4001FPA11','1','FPA11','4001','0','MOCK-DEP-0069');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (70,'4001EPT13','Dán đế 13','1','T','Y','Y','EP','EP','4001EPT13','1','EPT13','4001','0','MOCK-DEP-0070');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (71,'4001DPCS11','XD Chặt may 11','0','1','CS','Y','Y','DP','DP','4001DPCS11','DPCS11','4001','0','MOCK-DEP-0071');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (72,'4001APS12','XA May 12','1','S','Y','Y','AP','AP','4001APS12','APS12','4001','0','MOCK-DEP-0072');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (73,'4001IP2FL12','XI lầu 2 Gia công 12','0','1','L','Y','Y','IP','IP','4001IP2FL12','IP2FL12','4001','0','MOCK-DEP-0073');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (74,'4001APC15','XA Chặt 15','1','C','Y','Y','CP','CP','4001APC15','APC15','4001','0','MOCK-DEP-0074');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (75,'4001FPA12','XF Đóng gói 12','1','A','Y','Y','FP','FP','4001FPA12','1','FPA12','4001','0','MOCK-DEP-0075');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (76,'4001EPT14','Dán đế 14','0','1','T','Y','Y','EP','EP','4001EPT14','EPT14','4001','0','MOCK-DEP-0076');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (77,'4001DPCS12','XD Chặt may 12','1','CS','Y','Y','DP','DP','4001DPCS12','DPCS12','4001','0','MOCK-DEP-0077');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (78,'4001APS13','XA May 13','1','S','Y','Y','AP','AP','4001APS13','APS13','4001','0','MOCK-DEP-0078');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (79,'4001IP2FL14','XI lầu 2 Gia công 14','1','L','Y','Y','IP','IP','4001IP2FL14','IP2FL14','4001','0','MOCK-DEP-0079');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (80,'4001APC16','XA Chặt 16','1','C','Y','Y','CP','CP','4001APC16','APC16','4001','0','MOCK-DEP-0080');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (81,'4001FPA13','XF Đóng gói 13','1','A','Y','Y','FP','FP','4001FPA13','1','FPA13','4001','0','MOCK-DEP-0081');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (82,'4001EPT15','Dán đế 15','0','1','T','Y','Y','EP','EP','4001EPT15','EPT15','4001','0','MOCK-DEP-0082');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (83,'4001DPCS13','XD Chặt may 13','1','CS','Y','Y','DP','DP','4001DPCS13','DPCS13','4001','0','MOCK-DEP-0083');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (84,'4001APS14','XA May 14','1','S','Y','Y','AP','AP','4001APS14','APS14','4001','0','MOCK-DEP-0084');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (85,'4001IP2FL15','XI lầu 2 Gia công 15','1','L','Y','Y','IP','IP','4001IP2FL15','IP2FL15','4001','0','MOCK-DEP-0085');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (86,'4001APC17','XA Chặt 17','1','C','Y','Y','CP','CP','4001APC17','APC17','4001','0','MOCK-DEP-0086');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (87,'4001FPA14','XF Đóng gói 14','0','1','A','Y','Y','FP','FP','4001FPA14','FPA14','4001','0','MOCK-DEP-0087');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (88,'4001EPT16','Dán đế 16','0','1','T','Y','Y','EP','EP','4001EPT16','EPT16','4001','0','MOCK-DEP-0088');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (89,'4001DPCS14','XD Chặt may 14','1','CS','Y','Y','DP','DP','4001DPCS14','DPCS14','4001','0','MOCK-DEP-0089');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (90,'4001APS15','XA May 15','0','1','S','Y','Y','AP','AP','4001APS15','APS15','4001','0','MOCK-DEP-0090');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (91,'4001IP2FL16','XI lầu 2 Gia công 16','0','1','L','Y','Y','IP','IP','4001IP2FL16','IP2FL16','4001','0','MOCK-DEP-0091');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (92,'4001APC18','XA Chặt 18','0','1','C','Y','Y','CP','CP','4001APC18','APC18','4001','0','MOCK-DEP-0092');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (93,'4001FPA15','XF Đóng gói 15','0','1','FP','FP','4001FPA15','FPA15','4001','0','MOCK-DEP-0093');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (94,'4001EPT17','Dán đế 17','1','T','Y','Y','EP','EP','4001EPT17','1','EPT17','4001','0','MOCK-DEP-0094');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (95,'4001DPCS15','XD Chặt may 15','0','1','CS','Y','Y','DP','DP','4001DPCS15','DPCS15','4001','0','MOCK-DEP-0095');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (96,'4001APS16','XA May 16','1','S','Y','Y','AP','AP','4001APS16','APS16','4001','0','MOCK-DEP-0096');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (97,'4001IP2FL17','XI lầu 2 Gia công 17','0','1','L','Y','Y','IP','IP','4001IP2FL17','IP2FL17','4001','0','MOCK-DEP-0097');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (98,'4001APC19','XA Chặt 19','1','C','Y','Y','CP','CP','4001APC19','APC19','4001','0','MOCK-DEP-0098');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (99,'4001FPA16','XF Đóng gói 16','1','A','Y','Y','FP','FP','4001FPA16','1','FPA16','4001','0','MOCK-DEP-0099');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (100,'4001EPT18','Dán đế 18','1','T','Y','Y','EP','EP','4001EPT18','1','EPT18','4001','0','MOCK-DEP-0100');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (101,'4001DPCS16','XD Chặt may 16','1','CS','Y','Y','DP','DP','4001DPCS16','DPCS16','4001','0','MOCK-DEP-0101');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (102,'4001APS17','XA May 17','1','S','Y','Y','AP','AP','4001APS17','APS17','4001','0','MOCK-DEP-0102');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (103,'4001IP2FL18','XI lầu 2 Gia công 18','0','1','L','Y','Y','IP','IP','4001IP2FL18','IP2FL18','4001','0','MOCK-DEP-0103');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (104,'4001APC20','XA Chặt 20','1','C','Y','Y','CP','CP','4001APC20','APC20','4001','0','MOCK-DEP-0104');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (105,'4001FPA17','XF Đóng gói 17','1','A','Y','Y','FP','FP','4001FPA17','1','FPA17','4001','0','MOCK-DEP-0105');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (106,'4001EPT19','Dán đế 19','1','T','Y','Y','EP','EP','4001EPT19','1','EPT19','4001','0','MOCK-DEP-0106');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (107,'4001DPCS17','XD Chặt may 17','0','1','CS','Y','Y','DP','DP','4001DPCS17','DPCS17','4001','0','MOCK-DEP-0107');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (108,'4001APS18','XA May 18','1','S','Y','Y','AP','AP','4001APS18','APS18','4001','0','MOCK-DEP-0108');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (109,'4001IP2FL19','XI lầu 2 Gia công 19','0','1','L','Y','Y','IP','IP','4001IP2FL19','IP2FL19','4001','0','MOCK-DEP-0109');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (110,'4001APC21','XA Chặt 21','0','1','C','Y','Y','CP','CP','4001APC21','APC21','4001','0','MOCK-DEP-0110');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (111,'4001FPA18','XF Đóng gói 18','0','1','A','Y','Y','FP','FP','4001FPA18','FPA18','4001','0','MOCK-DEP-0111');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (112,'4001EPT20','Dán đế 20','1','T','Y','Y','EP','EP','4001EPT20','1','EPT20','4001','0','MOCK-DEP-0112');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (113,'4001DPCS18','XD Chặt may 18','0','1','CS','Y','Y','DP','DP','4001DPCS18','DPCS18','4001','0','MOCK-DEP-0113');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (114,'4001APS19','XA May 19','1','S','Y','Y','AP','AP','4001APS19','APS19','4001','0','MOCK-DEP-0114');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (115,'4001IP2FL20','XI lầu 2 Gia công 20','1','L','Y','Y','IP','IP','4001IP2FL20','IP2FL20','4001','0','MOCK-DEP-0115');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (116,'4001APC22','XA Chặt 22','1','C','Y','Y','CP','CP','4001APC22','APC22','4001','0','MOCK-DEP-0116');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (117,'4001FPA19','XF Đóng gói 19','0','1','A','Y','Y','FP','FP','4001FPA19','FPA19','4001','0','MOCK-DEP-0117');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (118,'4001EPT21','Dán đế 21','1','T','Y','Y','EP','EP','4001EPT21','1','EPT21','4001','0','MOCK-DEP-0118');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (119,'4001DPCS19','XD Chặt may 19','1','CS','Y','Y','DP','DP','4001DPCS19','DPCS19','4001','0','MOCK-DEP-0119');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (120,'4001APS20','XA May 20','0','1','S','Y','Y','AP','AP','4001APS20','APS20','4001','0','MOCK-DEP-0120');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (121,'4001IP2FL21','XI lầu 2 Gia công 21','1','L','Y','Y','IP','IP','4001IP2FL21','IP2FL21','4001','0','MOCK-DEP-0121');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (122,'4001APC23','XA Chặt 23','1','C','Y','Y','CP','CP','4001APC23','APC23','4001','0','MOCK-DEP-0122');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (123,'4001FPA20','XF Đóng gói 20','0','1','A','Y','Y','FP','FP','4001FPA20','FPA20','4001','0','MOCK-DEP-0123');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (124,'4001APC03','XA Chặt 03 (cũ)','0','1','C','Y','Y','CP','CP','4001APC03','APC02','4001','0','MOCK-DEP-0124');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (125,'4002APS01','XA May 01','1','S','Y','Y','APH Bottom','APH Bottom','4002APS01','APS01','4002','0','MOCK-DEP-0125');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (126,'4002IP2FL01','XI lầu 2 Gia công 1','0','1','L','Y','Y','APH Bottom','APH Bottom','4002IP2FL01','IP2FL01','4002','0','MOCK-DEP-0126');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (127,'4002APC01','XA Chặt 01','1','C','Y','Y','APH Bottom','APH Bottom','4002APC01','APC01','4002','0','MOCK-DEP-0127');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (128,'4003APS01','XA May 01','1','S','Y','Y','APH R&D','APH R&D','4003APS01','APS01','4003','0','MOCK-DEP-0128');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (129,'4003IP2FL01','XI lầu 2 Gia công 1','1','L','Y','Y','APH R&D','APH R&D','4003IP2FL01','IP2FL01','4003','0','MOCK-DEP-0129');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (130,'4003APC01','XA Chặt 01','0','1','C','Y','Y','APH R&D','APH R&D','4003APC01','APC01','4003','0','MOCK-DEP-0130');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (131,'4004OPS01','XO XA May 01','1','S','Y','Y','OP','OP','4004OPS01','OPS01','4004','0','MOCK-DEP-0131');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (132,'4004OPL01','XO XI lầu 2 Gia công 1','0','1','L','Y','Y','OP','OP','4004OPL01','OPL01','4004','0','MOCK-DEP-0132');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (133,'4004OPC01','XO XA Chặt 01','1','C','Y','Y','OP','OP','4004OPC01','OPC01','4004','0','MOCK-DEP-0133');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (134,'4004OPA01','XO XF Đóng gói 01','1','A','Y','Y','OP','OP','4004OPA01','1','OPA01','4004','0','MOCK-DEP-0134');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (135,'4004OPT01','XO Dán đế 1','1','T','Y','Y','OP','OP','4004OPT01','1','OPT01','4004','0','MOCK-DEP-0135');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,IS_L,GUID) VALUES (136,'4004OPCS01','XO XD Chặt may 01','0','1','CS','Y','Y','OP','OP','4004OPCS01','OPCS01','0','MOCK-DEP-0136');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (137,'4004OPS02','XO XA May 02','0','1','S','Y','Y','OP','OP','4004OPS02','OPS02','4004','0','MOCK-DEP-0137');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (138,'4004OPL02','XO XI lầu 2 Gia công 2','0','1','L','Y','Y','OP','OP','4004OPL02','OPL02','4004','0','MOCK-DEP-0138');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (139,'4004OPC02','XO XA Chặt 02','1','C','Y','Y','OP','OP','4004OPC02','OPC02','4004','0','MOCK-DEP-0139');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (140,'4004OPA02','XO XF Đóng gói 02','1','A','Y','Y','OP','OP','4004OPA02','1','OPA02','4004','0','MOCK-DEP-0140');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (141,'4004OPT02','XO Dán đế 2','1','T','Y','Y','OP','OP','4004OPT02','1','OPT02','4004','0','MOCK-DEP-0141');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (142,'4004OPCS02','XO XD Chặt may 02','1','CS','Y','Y','OP','OP','4004OPCS02','OPCS02','4004','0','MOCK-DEP-0142');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (143,'4004OPS03','XO XA May 03','0','1','S','Y','Y','OP','OP','4004OPS03','OPS03','4004','0','MOCK-DEP-0143');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (144,'4004OPL03','XO XI lầu 2 Gia công 3','0','1','L','Y','Y','OP','OP','4004OPL03','OPL03','4004','0','MOCK-DEP-0144');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (145,'4004OPC03','XO XA Chặt 03','1','C','Y','Y','OP','OP','4004OPC03','OPC03','4004','0','MOCK-DEP-0145');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (146,'4004OPA03','XO XF Đóng gói 03','1','A','Y','Y','OP','OP','4004OPA03','1','OPA03','4004','0','MOCK-DEP-0146');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (147,'4004OPT03','XO Dán đế 3','1','T','Y','Y','OP','OP','4004OPT03','1','OPT03','4004','0','MOCK-DEP-0147');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (148,'4004OPCS03','XO XD Chặt may 03','1','CS','Y','Y','OP','OP','4004OPCS03','OPCS03','4004','0','MOCK-DEP-0148');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (149,'4004OPS04','XO XA May 04','1','S','Y','Y','OP','OP','4004OPS04','OPS04','4004','0','MOCK-DEP-0149');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (150,'4004OPL04','XO XI lầu 2 Gia công 4','1','L','Y','Y','OP','OP','4004OPL04','OPL04','4004','0','MOCK-DEP-0150');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (151,'4004OPC04','XO XA Chặt 04','0','1','C','Y','Y','OP','OP','4004OPC04','OPC04','4004','0','MOCK-DEP-0151');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (152,'4004OPA04','XO XF Đóng gói 04','1','A','Y','Y','OP','OP','4004OPA04','1','OPA04','4004','0','MOCK-DEP-0152');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (153,'4004OPT04','XO Dán đế 4','1','T','Y','Y','OP','OP','4004OPT04','1','OPT04','4004','0','MOCK-DEP-0153');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (154,'4004OPCS04','XO XD Chặt may 04','1','CS','Y','Y','OP','OP','4004OPCS04','OPCS04','4004','0','MOCK-DEP-0154');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (155,'4004OPS05','XO XA May 05','1','OP','OP','4004OPS05','OPS05','4004','0','MOCK-DEP-0155');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (156,'4004OPL05','XO XI lầu 2 Gia công 5','1','L','Y','Y','OP','OP','4004OPL05','OPL05','4004','0','MOCK-DEP-0156');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (157,'4004OPC05','XO XA Chặt 05','1','C','Y','Y','OP','OP','4004OPC05','OPC05','4004','0','MOCK-DEP-0157');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (158,'4004OPA05','XO XF Đóng gói 05','1','A','Y','Y','OP','OP','4004OPA05','1','OPA05','4004','0','MOCK-DEP-0158');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (159,'4004OPT05','XO Dán đế 5','1','T','Y','Y','OP','OP','4004OPT05','1','OPT05','4004','0','MOCK-DEP-0159');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (160,'4004OPCS05','XO XD Chặt may 05','1','CS','Y','Y','OP','OP','4004OPCS05','OPCS05','4004','0','MOCK-DEP-0160');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (161,'4011APS01','Mega XA May 01','1','S','Y','Y','Mega','Mega','4011APS01','APS01','4011','0','MOCK-DEP-0161');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (162,'4011IP2FL01','Mega XI lầu 2 Gia công 1','0','1','L','Y','Y','Mega','Mega','4011IP2FL01','IP2FL01','4011','0','MOCK-DEP-0162');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (163,'4011APC01','Mega XA Chặt 01','0','1','C','Y','Y','Mega','Mega','4011APC01','APC01','4011','0','MOCK-DEP-0163');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (164,'4011FPA01','Mega XF Đóng gói 01','1','A','Y','Y','Mega','Mega','4011FPA01','1','FPA01','4011','0','MOCK-DEP-0164');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (165,'4011EPT01','Mega Dán đế 1','1','T','Y','Y','Mega','Mega','4011EPT01','1','EPT01','4011','0','MOCK-DEP-0165');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (166,'4011DPCS01','Mega XD Chặt may 01','1','CS','Y','Y','Mega','Mega','4011DPCS01','DPCS01','4011','0','MOCK-DEP-0166');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (167,'4011APS02','Mega XA May 02','1','S','Y','Y','Mega','Mega','4011APS02','APS02','4011','0','MOCK-DEP-0167');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (168,'4011IP2FL02','Mega XI lầu 2 Gia công 2','1','L','Y','Y','Mega','Mega','4011IP2FL02','IP2FL02','4011','0','MOCK-DEP-0168');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (169,'4011APC02','Mega XA Chặt 02','0','1','C','Y','Y','Mega','Mega','4011APC02','APC02','4011','0','MOCK-DEP-0169');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,IS_L,GUID) VALUES (170,'4011FPA02','Mega XF Đóng gói 02','0','1','A','Y','Y','Mega','Mega','4011FPA02','FPA02','0','MOCK-DEP-0170');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (171,'4011EPT02','Mega Dán đế 2','1','T','Y','Y','Mega','Mega','4011EPT02','1','EPT02','4011','0','MOCK-DEP-0171');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (172,'4021APS01','Tera XA May 01','1','S','Y','Y','Tera','Tera','4021APS01','APS01','4021','0','MOCK-DEP-0172');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (173,'4021IP2FL01','Tera XI lầu 2 Gia công 1','1','L','Y','Y','Tera','Tera','4021IP2FL01','IP2FL01','4021','0','MOCK-DEP-0173');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (174,'4021APC01','Tera XA Chặt 01','1','C','Y','Y','Tera','Tera','4021APC01','APC01','4021','0','MOCK-DEP-0174');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,UDF11,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (175,'4021FPA01','Tera XF Đóng gói 01','1','A','Y','Y','Tera','Tera','4021FPA01','1','FPA01','4021','0','MOCK-DEP-0175');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (176,'4021EPT01','Tera Dán đế 1','0','1','T','Y','Y','Tera','Tera','4021EPT01','EPT01','4021','0','MOCK-DEP-0176');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (177,'4021DPCS01','Tera XD Chặt may 01','1','CS','Y','Y','Tera','Tera','4021DPCS01','DPCS01','4021','0','MOCK-DEP-0177');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (178,'4021APS02','Tera XA May 02','1','S','Y','Y','Tera','Tera','4021APS02','APS02','4021','0','MOCK-DEP-0178');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (179,'4021IP2FL02','Tera XI lầu 2 Gia công 2','1','L','Y','Y','Tera','Tera','4021IP2FL02','IP2FL02','4021','0','MOCK-DEP-0179');
INSERT INTO BASE005M (ID,DEPARTMENT_CODE,DEPARTMENT_NAME,ENABLE,ISDELETE,UDF01,UDF02,UDF03,UDF04,UDF05,UDF07,DEP_SAP,FACTORY_SAP,IS_L,GUID) VALUES (180,'4021APC02','Tera XA Chặt 02','0','1','C','Y','Y','Tera','Tera','4021APC02','APC02','4021','0','MOCK-DEP-0180');
-- MMS_WAREHOUSE_MANAGE: 69 dong
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,DEFAULT_STORAGE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','Raw Material Warehouse','Y','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','Stationery Warehouse','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1002','Kho nguyên liệu 2','Raw Material Warehouse 2','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1003','Kho keo','Glue Warehouse','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1007','Kho phụ kiện','Accessory Warehouse','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1008','Kho liệu đóng gói','Packing Material Warehouse','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1009','Kho mock 4001-1009','Mock Warehouse 4001-1009','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1010','Kho mock 4001-1010','Mock Warehouse 4001-1010','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1011','Kho đế1','Outsole Warehouse 1','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1018','Kho mock 4001-1018','Mock Warehouse 4001-1018','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,WIP,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1019','Kho mock 4001-1019','Mock Warehouse 4001-1019','Y','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WAREHOUSE_TYPE,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','2000','Kho thành phẩm','Finished Goods Warehouse','F','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,WIP,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','2008','Kho dán đế','Stockfit Warehouse','Y','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','3001','Kho mặt giày','Upper Warehouse','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,WIP,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','3002','Kho mock 4001-3002','Mock Warehouse 4001-3002','Y','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','5018','Kho mock 4001-5018','Mock Warehouse 4001-5018','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','9999','Kho đặc biệt','Special Warehouse','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WAREHOUSE_TYPE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1012','Kho mock 4001-1012','Mock Warehouse 4001-1012','M','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WAREHOUSE_TYPE,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','2001','Kho mock 4001-2001','Mock Warehouse 4001-2001','F','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WAREHOUSE_TYPE_NAME,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1013','Kho mock 4001-1013','Mock Warehouse 4001-1013','Y','N','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WAREHOUSE_TYPE,WAREHOUSE_TYPE_NAME,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','2002','Kho mock 4001-2002','Mock Warehouse 4001-2002','F','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WAREHOUSE_TYPE_NAME,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1014','Kho mock 4001-1014','Mock Warehouse 4001-1014','Y','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WAREHOUSE_TYPE,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','2003','Kho mock 4001-2003','Mock Warehouse 4001-2003','F','N','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1015','Kho mock 4001-1015','Mock Warehouse 4001-1015','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WAREHOUSE_TYPE,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','2004','Kho mock 4001-2004','Mock Warehouse 4001-2004','F','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1016','Kho mock 4001-1016','Mock Warehouse 4001-1016','N','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','2005','Kho mock 4001-2005','Mock Warehouse 4001-2005','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1017','Kho mock 4001-1017','Mock Warehouse 4001-1017','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','2006','Kho mock 4001-2006','Mock Warehouse 4001-2006','N','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1020','Kho mock 4001-1020','Mock Warehouse 4001-1020','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','2007','Kho mock 4001-2007','Mock Warehouse 4001-2007','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1021','Kho mock 4001-1021','Mock Warehouse 4001-1021','N','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','2009','Kho mock 4001-2009','Mock Warehouse 4001-2009','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1022','Kho mock 4001-1022','Mock Warehouse 4001-1022','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','2010','Kho mock 4001-2010','Mock Warehouse 4001-2010','N','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4001','1023','Kho mock 4001-1023','Mock Warehouse 4001-1023','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,DEFAULT_STORAGE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4002','1000','Kho nguyên liệu','Raw Material Warehouse','Y','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4002','1010','Kho mock 4002-1010','Mock Warehouse 4002-1010','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4002','3000','Kho đế','Outsole Warehouse','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4002','1012','Kho mock 4002-1012','Mock Warehouse 4002-1012','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4002','2001','Kho mock 4002-2001','Mock Warehouse 4002-2001','N','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4002','1013','Kho mock 4002-1013','Mock Warehouse 4002-1013','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4002','2002','Kho mock 4002-2002','Mock Warehouse 4002-2002','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4002','1014','Kho mock 4002-1014','Mock Warehouse 4002-1014','N','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,DEFAULT_STORAGE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4003','1000','Kho nguyên liệu','Raw Material Warehouse','Y','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4003','1010','Kho mock 4003-1010','Mock Warehouse 4003-1010','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,WIP,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4003','2008','Kho dán đế','Stockfit Warehouse','Y','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4003','1012','Kho mock 4003-1012','Mock Warehouse 4003-1012','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4003','2001','Kho mock 4003-2001','Mock Warehouse 4003-2001','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4003','1013','Kho mock 4003-1013','Mock Warehouse 4003-1013','N','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4003','2002','Kho mock 4003-2002','Mock Warehouse 4003-2002','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4003','1014','Kho mock 4003-1014','Mock Warehouse 4003-1014','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4003','2003','Kho mock 4003-2003','Mock Warehouse 4003-2003','N','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,DEFAULT_STORAGE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4004','1000','Kho nguyên liệu (4004)','Raw Material Warehouse (4004)','Y','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4004','3001','Kho mặt giày (4004)','Upper Warehouse (4004)','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4004','1012','Kho mock 4004-1012','Mock Warehouse 4004-1012','N','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4004','2001','Kho mock 4004-2001','Mock Warehouse 4004-2001','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4004','1013','禁用deleted','禁用deleted','Y','N','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4004','2002','禁用deleted','禁用deleted','N','N','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4004','1014','禁用deleted','禁用deleted','N','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4004','2003','禁用deleted','禁用deleted','Y','N','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4004','1015','禁用deleted','禁用deleted','N','N','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4004','2004','禁用deleted','禁用deleted','N','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,DEFAULT_STORAGE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4011','1000','Kho nguyên liệu (4011)','Raw Material Warehouse (4011)','Y','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4011','1001','Kho VPP (4011)','Stationery Warehouse (4011)','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4011','3001','Kho mặt giày (4011)','Upper Warehouse (4011)','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,DEFAULT_STORAGE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4021','1000','Kho nguyên liệu (4021)','Raw Material Warehouse (4021)','Y','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4021','1001','Kho VPP (4021)','Stationery Warehouse (4021)','Y','Y','N','N','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,WAREHOUSE_NAME_EN,WMS_WAREHOUSE,STATUS,AUTO_OUT,NEW_WMS,CREATEBY,CREATETIME) VALUES ('4021','3001','Kho mặt giày (4021)','Upper Warehouse (4021)','Y','Y','N','N','U1001',DATE '2025-01-10');
-- MMS_WAREHOUSE_SHELF_MANAGE: 200 dong
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C1-2-4','C1-2-4','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','P9-2-8','P9-2-8','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C1-1-1','C1-1-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C1-1-2','C1-1-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C1-2-1','C1-2-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C1-2-2','C1-2-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C2-1-1','C2-1-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C2-1-2','C2-1-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C2-2-1','C2-2-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C2-2-2','C2-2-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C3-1-1','C3-1-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C3-1-2','C3-1-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C3-2-1','C3-2-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C3-2-2','C3-2-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C4-1-1','C4-1-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C4-1-2','C4-1-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C4-2-1','C4-2-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C4-2-2','C4-2-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C5-1-1','C5-1-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C5-1-2','C5-1-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C5-2-1','C5-2-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C5-2-2','C5-2-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C6-1-1','C6-1-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C6-1-2','C6-1-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C6-2-1','C6-2-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C6-2-2','C6-2-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C7-1-1','C7-1-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C7-1-2','C7-1-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C7-2-1','C7-2-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C7-2-2','C7-2-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C8-1-1','C8-1-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C8-1-2','C8-1-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1000','Kho nguyên liệu','C8-2-1','C8-2-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','A-1-2','A-1-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','A-6-1','A-6-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','I4','I4','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','A-2-1','A-2-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','A-2-2','A-2-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','A-3-1','A-3-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','A-3-2','A-3-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','A-4-1','A-4-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','A-4-2','A-4-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','A-5-1','A-5-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','A-5-2','A-5-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','B-2-1','B-2-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','B-2-2','B-2-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','B-3-1','B-3-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','B-3-2','B-3-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','B-4-1','B-4-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','B-4-2','B-4-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','B-5-1','B-5-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','B-5-2','B-5-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','C-2-1','C-2-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','C-2-2','C-2-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','C-3-1','C-3-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','C-3-2','C-3-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','C-4-1','C-4-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','C-4-2','C-4-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','C-5-1','C-5-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','C-5-2','C-5-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','D-2-1','D-2-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','D-2-2','D-2-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','D-3-1','D-3-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','D-3-2','D-3-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','D-4-1','D-4-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','D-4-2','D-4-2','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1001','Kho VPP','D-5-1','D-5-1','Y','1668',DATE '2026-06-30');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1002','Kho nguyên liệu 2','F1-1-1','F1-1-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1002','Kho nguyên liệu 2','F1-2-1','F1-2-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1002','Kho nguyên liệu 2','F1-3-1','F1-3-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1002','Kho nguyên liệu 2','F2-1-1','F2-1-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1002','Kho nguyên liệu 2','F2-2-1','F2-2-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1002','Kho nguyên liệu 2','F2-3-1','F2-3-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1002','Kho nguyên liệu 2','F3-1-1','F3-1-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1002','Kho nguyên liệu 2','F3-2-1','F3-2-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1002','Kho nguyên liệu 2','F3-3-1','F3-3-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1003','Kho keo','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1007','Kho phụ kiện','E1-1-1','E1-1-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1007','Kho phụ kiện','E1-2-1','E1-2-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1007','Kho phụ kiện','E1-3-1','E1-3-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1007','Kho phụ kiện','E2-1-1','E2-1-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1007','Kho phụ kiện','E2-2-1','E2-2-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1007','Kho phụ kiện','E2-3-1','E2-3-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1007','Kho phụ kiện','E3-1-1','E3-1-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1007','Kho phụ kiện','E3-2-1','E3-2-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1007','Kho phụ kiện','E3-3-1','E3-3-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1007','Kho phụ kiện','E4-1-1','E4-1-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1007','Kho phụ kiện','E4-2-1','E4-2-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1007','Kho phụ kiện','E4-3-1','E4-3-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1008','Kho liệu đóng gói','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1009','Kho mock 4001-1009','G1-1-1','G1-1-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1009','Kho mock 4001-1009','G1-2-1','G1-2-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1009','Kho mock 4001-1009','G2-1-1','G2-1-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1009','Kho mock 4001-1009','G2-2-1','G2-2-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1009','Kho mock 4001-1009','G3-1-1','G3-1-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1009','Kho mock 4001-1009','G3-2-1','G3-2-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1010','Kho mock 4001-1010','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1011','Kho đế1','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1018','Kho mock 4001-1018','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1019','Kho mock 4001-1019','D1-1-1','D1-1-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1019','Kho mock 4001-1019','D1-1-2','D1-1-2','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1019','Kho mock 4001-1019','D2-1-1','D2-1-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1019','Kho mock 4001-1019','D2-1-2','D2-1-2','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1019','Kho mock 4001-1019','D3-1-1','D3-1-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1019','Kho mock 4001-1019','D3-1-2','D3-1-2','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2000','Kho thành phẩm','A','A','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2000','Kho thành phẩm','B','B','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2000','Kho thành phẩm','C','C','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2000','Kho thành phẩm','D','D','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2000','Kho thành phẩm','E','E','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2000','Kho thành phẩm','F','F','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2000','Kho thành phẩm','G','G','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2000','Kho thành phẩm','H','H','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2000','Kho thành phẩm','I','I','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2000','Kho thành phẩm','J','J','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2000','Kho thành phẩm','K','K','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2000','Kho thành phẩm','L','L','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2000','Kho thành phẩm','M','M','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2000','Kho thành phẩm','N','N','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2000','Kho thành phẩm','O','O','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2008','Kho dán đế','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,STATUS,CREATEBY,CREATETIME) VALUES ('4001','3001','Kho mặt giày','PE','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','3002','Kho mock 4001-3002','PE','Plant E','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','3002','Kho mock 4001-3002','P1O','Plant O lầu 1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','5018','Kho mock 4001-5018','5018#1-1-A1-1','5018#1-1-A1-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','5018','Kho mock 4001-5018','5018#1-1-A1-2','5018#1-1-A1-2','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','5018','Kho mock 4001-5018','5018#1-1-A1-3','5018#1-1-A1-3','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','5018','Kho mock 4001-5018','5018#1-1-A2-1','5018#1-1-A2-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','5018','Kho mock 4001-5018','5018#1-1-A2-2','5018#1-1-A2-2','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','5018','Kho mock 4001-5018','5018#1-1-A2-3','5018#1-1-A2-3','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','5018','Kho mock 4001-5018','5018#1-1-A3-1','5018#1-1-A3-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','5018','Kho mock 4001-5018','5018#1-1-A3-2','5018#1-1-A3-2','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','5018','Kho mock 4001-5018','5018#1-1-A3-3','5018#1-1-A3-3','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','5018','Kho mock 4001-5018','5018#1-1-A4-1','5018#1-1-A4-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','5018','Kho mock 4001-5018','5018#1-1-A4-2','5018#1-1-A4-2','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','5018','Kho mock 4001-5018','5018#1-1-A4-3','5018#1-1-A4-3','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','5018','Kho mock 4001-5018','5018#1-1-A5-1','5018#1-1-A5-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','5018','Kho mock 4001-5018','5018#1-1-A5-2','5018#1-1-A5-2','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','5018','Kho mock 4001-5018','5018#1-1-A5-3','5018#1-1-A5-3','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','9999','Kho đặc biệt','N1-1-1','N1-1-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','9999','Kho đặc biệt','N1-1-2','N1-1-2','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','9999','Kho đặc biệt','N2-1-1','N2-1-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','9999','Kho đặc biệt','N2-1-2','N2-1-2','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1012','Kho mock 4001-1012','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2001','Kho mock 4001-2001','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1013','Kho mock 4001-1013','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2002','Kho mock 4001-2002','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1014','Kho mock 4001-1014','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2003','Kho mock 4001-2003','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1015','Kho mock 4001-1015','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2004','Kho mock 4001-2004','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1016','Kho mock 4001-1016','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2005','Kho mock 4001-2005','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1017','Kho mock 4001-1017','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2006','Kho mock 4001-2006','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1020','Kho mock 4001-1020','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2007','Kho mock 4001-2007','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1021','Kho mock 4001-1021','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2009','Kho mock 4001-2009','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1022','Kho mock 4001-1022','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','2010','Kho mock 4001-2010','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4001','1023','Kho mock 4001-1023','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4002','1000','Kho nguyên liệu','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4002','1010','Kho mock 4002-1010','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4002','3000','Kho đế','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4002','1012','Kho mock 4002-1012','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4002','2001','Kho mock 4002-2001','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4002','1013','Kho mock 4002-1013','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4002','2002','Kho mock 4002-2002','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4002','1014','Kho mock 4002-1014','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4003','1000','Kho nguyên liệu','A1-2','A1-2','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4003','1000','Kho nguyên liệu','v2-T2','v2-T2','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4003','1000','Kho nguyên liệu','Z3-T2-1','Z3-T2-1','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4003','1000','Kho nguyên liệu','A1-3','A1-3','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4003','1000','Kho nguyên liệu','v2-T3','v2-T3','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4003','1000','Kho nguyên liệu','Z3-T2-2','Z3-T2-2','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4003','1010','Kho mock 4003-1010','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4003','2008','Kho dán đế','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4003','1012','Kho mock 4003-1012','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4003','2001','Kho mock 4003-2001','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4003','1013','Kho mock 4003-1013','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4003','2002','Kho mock 4003-2002','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4003','1014','Kho mock 4003-1014','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4003','2003','Kho mock 4003-2003','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4004','1000','Kho nguyên liệu (4004)','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4004','3001','Kho mặt giày (4004)','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4004','1012','Kho mock 4004-1012','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4004','2001','Kho mock 4004-2001','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4004','1013','禁用deleted','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4004','2002','禁用deleted','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4004','1014','禁用deleted','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4004','2003','禁用deleted','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4004','1015','禁用deleted','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4004','2004','禁用deleted','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4011','1000','Kho nguyên liệu (4011)','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4011','1001','Kho VPP (4011)','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4011','3001','Kho mặt giày (4011)','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4021','1000','Kho nguyên liệu (4021)','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4021','1001','Kho VPP (4021)','ALL','ALL','Y','U1001',DATE '2025-01-10');
INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID,WAREHOUSE_CODE,WAREHOUSE_NAME,LOCATION_CODE,LOCATION_NAME,STATUS,CREATEBY,CREATETIME) VALUES ('4021','3001','Kho mặt giày (4021)','ALL','ALL','Y','U1001',DATE '2025-01-10');
-- MMS_WAREHOUSE_KIND: 0 dong
COMMIT;

-- 3. CHINH DU LIEU GIAO DICH CHO KHOP DANH MUC (rollback neu loi)
DECLARE
  -- kho khong co trong danh muc: 4002/4000 -> 3000, con lai -> 1000. NULL giu nguyen
  PROCEDURE fix_wh(tab VARCHAR2, c_org VARCHAR2, c_wh VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE
      'UPDATE ' || tab || ' x SET ' || c_wh || ' = CASE WHEN x.' || c_org || ' = ''4002'' AND x.' || c_wh ||
      ' = ''4000'' THEN ''3000'' ELSE ''1000'' END WHERE x.' || c_org || ' IS NOT NULL AND x.' || c_wh ||
      ' IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_MANAGE w WHERE w.ORG_ID = x.' || c_org ||
      ' AND w.WAREHOUSE_CODE = x.' || c_wh || ')';
    DBMS_OUTPUT.PUT_LINE(tab || '.' || c_wh || ': ' || SQL%ROWCOUNT);
  END;
  -- vi tri khong co trong kho: chon 1 ke co that, on dinh theo gia tri seed
  PROCEDURE fix_loc(tab VARCHAR2, c_org VARCHAR2, c_wh VARCHAR2, c_loc VARCHAR2, c_seed VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE
      'UPDATE ' || tab || ' x SET ' || c_loc || ' = (SELECT s.LOCATION_CODE FROM (' ||
      'SELECT ORG_ID, WAREHOUSE_CODE, LOCATION_CODE, ' ||
      'ROW_NUMBER() OVER (PARTITION BY ORG_ID, WAREHOUSE_CODE ORDER BY LOCATION_CODE) - 1 RN, ' ||
      'COUNT(*) OVER (PARTITION BY ORG_ID, WAREHOUSE_CODE) CNT FROM MMS_WAREHOUSE_SHELF_MANAGE) s ' ||
      'WHERE s.ORG_ID = x.' || c_org || ' AND s.WAREHOUSE_CODE = x.' || c_wh ||
      ' AND s.RN = MOD(ORA_HASH(x.' || c_seed || '), s.CNT)) ' ||
      'WHERE x.' || c_loc || ' IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_SHELF_MANAGE m WHERE m.ORG_ID = x.' ||
      c_org || ' AND m.WAREHOUSE_CODE = x.' || c_wh || ' AND m.LOCATION_CODE = x.' || c_loc || ')';
    DBMS_OUTPUT.PUT_LINE(tab || '.' || c_loc || ': ' || SQL%ROWCOUNT);
  END;
  -- DEPT_NO = DEP_SAP cua bo phan dang hoat dong, cung nha may. NULL giu nguyen
  PROCEDURE fix_dept(tab VARCHAR2, c_key VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE
      'UPDATE ' || tab || ' x SET DEPT_NO = (SELECT d.DEP_SAP FROM (' ||
      'SELECT FACTORY_SAP, DEP_SAP, ROW_NUMBER() OVER (PARTITION BY FACTORY_SAP ORDER BY DEP_SAP) - 1 RN, ' ||
      'COUNT(*) OVER (PARTITION BY FACTORY_SAP) CNT FROM BASE005M WHERE ENABLE = ''1'' AND ISDELETE IS NULL) d ' ||
      'WHERE d.FACTORY_SAP = x.ORG_ID AND d.RN = MOD(ORA_HASH(x.' || c_key || '), d.CNT)) ' ||
      'WHERE x.DEPT_NO IS NOT NULL';
    DBMS_OUTPUT.PUT_LINE(tab || '.DEPT_NO: ' || SQL%ROWCOUNT);
  END;
BEGIN
  fix_wh('BDM_PURCHASE_ORDER_ITEM','ORG_ID','STOC_NO');
  fix_wh('WMS_PICK_M','ORG_ID','STOC_NO');
  fix_wh('WMS_ISSUE_M','ORG_ID','STOC_NO');
  fix_wh('WMS_ISSUE_D','ORG_ID','STOC_NO');
  fix_wh('WMS_TO_SAP_LIST','ORG_ID1','STOC_NO1');
  fix_wh('WMS_TO_SAP_LIST','ORG_ID2','STOC_NO2');

  fix_dept('WMS_PICK_M','PICK_NO');
  fix_dept('T_WMS_LOGISTICS_PICK_M','PICK_NO');
  fix_dept('WMS_ISSUE_M','ISSUE_NO');
  -- phieu xuat loai A, LO lay lai bo phan cua phieu nguon
  UPDATE WMS_ISSUE_M i SET DEPT_NO = (SELECT p.DEPT_NO FROM WMS_PICK_M p WHERE p.PICK_NO = i.SOURCE_NO)
   WHERE i.ISSUE_TYPE = 'A';
  UPDATE WMS_ISSUE_M i SET DEPT_NO = (SELECT p.DEPT_NO FROM T_WMS_LOGISTICS_PICK_M p WHERE p.PICK_NO = i.SOURCE_NO)
   WHERE i.ISSUE_TYPE = 'LO';

  -- hai vi du lay tu du lieu that (ap cho 2 phieu linh mock dau tien cua 4001)
  FOR r IN (SELECT PICK_NO, ROWNUM RN FROM (SELECT PICK_NO FROM WMS_PICK_M
             WHERE ORG_ID = '4001' AND TRANS_TYPE = '261' ORDER BY PICK_NO) WHERE ROWNUM <= 2) LOOP
    UPDATE WMS_PICK_M SET STOC_NO = CASE r.RN WHEN 1 THEN '1011' ELSE '1003' END, DEPT_NO = 'EPT03'
     WHERE PICK_NO = r.PICK_NO;
    UPDATE WMS_ISSUE_M SET STOC_NO = CASE r.RN WHEN 1 THEN '1011' ELSE '1003' END, DEPT_NO = 'EPT03'
     WHERE ISSUE_TYPE = 'A' AND SOURCE_NO = r.PICK_NO;
  END LOOP;
  UPDATE WMS_ISSUE_D d SET STOC_NO = (SELECT m.STOC_NO FROM WMS_ISSUE_M m WHERE m.ISSUE_NO = d.ISSUE_NO);

  fix_loc('WMS_ISSUE_D','ORG_ID','STOC_NO','LOCATION_CODE','ITEM_NO');
  UPDATE WMS_ISSUE_SALEORDER s SET LOCATION_CODE =
    (SELECT d.LOCATION_CODE FROM WMS_ISSUE_D d WHERE d.ISSUE_NO = s.ISSUE_NO AND d.ISSUE_SEQ = s.ISSUE_SEQ);
  fix_loc('WMS_STOC_LOCATION','ORG_ID','STOC_NO','SHELF_NO','ITEM_NO');
  fix_loc('MMS_MATERIAL_DEFAULT_STORAGE','ORG_ID','WAREHOUSE_CODE','LOCATION_CODE','ITEM_NO');
  fix_loc('WMS_ADJUST_STOC_D','ORG_ID','STOC_NO','SHELF_NO1','ITEM_NO1');
  -- loai khac S: vi tri sau = vi tri truoc. Loai S (doi vi tri): chon ke khac neu kho co tu 2 ke
  UPDATE WMS_ADJUST_STOC_D d SET SHELF_NO2 = SHELF_NO1
   WHERE NOT EXISTS (SELECT 1 FROM WMS_ADJUST_STOC_M h WHERE h.ADJUST_NO = d.ADJUST_NO AND h."TYPE" = 'S');
  UPDATE WMS_ADJUST_STOC_D d SET SHELF_NO2 = (SELECT NVL(
      MIN(CASE WHEN m.LOCATION_CODE > d.SHELF_NO1 THEN m.LOCATION_CODE END), MIN(m.LOCATION_CODE))
      FROM MMS_WAREHOUSE_SHELF_MANAGE m WHERE m.ORG_ID = d.ORG_ID AND m.WAREHOUSE_CODE = d.STOC_NO)
   WHERE EXISTS (SELECT 1 FROM WMS_ADJUST_STOC_M h WHERE h.ADJUST_NO = d.ADJUST_NO AND h."TYPE" = 'S');

  -- dong SAP xuat kho (MM036H1/H3) dong bo lai kho tu dong phieu xuat
  -- VOUCHER_NO co nhieu dong chi tiet, nen khop them ma lieu, lo va so luong
  UPDATE WMS_TO_SAP_LIST s SET STOC_NO1 = NVL((SELECT MIN(d.STOC_NO) FROM WMS_ISSUE_D d
      WHERE d.ISSUE_NO = s.VOUCHER_NO AND d.ITEM_NO = s.ITEM_NO AND d.OV_QTY = s.QTY), s.STOC_NO1)
   WHERE s.INTERFACE_NO IN ('MM036H1','MM036H3');
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Xong.');
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE(DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
    RAISE;
END;
/

-- 4. KIEM TRA: moi dong SO_LOI phai = 0
SELECT 'BASE005M_ORG' KIEM_TRA, COUNT(*) SO_LOI FROM BASE005M d
 WHERE d.FACTORY_SAP IS NOT NULL AND NOT EXISTS (SELECT 1 FROM BASE001M o WHERE o.ORG_CODE = d.FACTORY_SAP)
UNION ALL SELECT 'KHO_ORG', COUNT(*) FROM MMS_WAREHOUSE_MANAGE w
 WHERE NOT EXISTS (SELECT 1 FROM BASE001M o WHERE o.ORG_CODE = w.ORG_ID)
UNION ALL SELECT 'SHELF_KHO', COUNT(*) FROM MMS_WAREHOUSE_SHELF_MANAGE s
 WHERE NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_MANAGE w WHERE w.ORG_ID = s.ORG_ID AND w.WAREHOUSE_CODE = s.WAREHOUSE_CODE)
UNION ALL SELECT 'BDM_PURCHASE_ORDER_ITEM.STOC_NO', COUNT(*) FROM BDM_PURCHASE_ORDER_ITEM x
 WHERE x.STOC_NO IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_MANAGE w WHERE w.ORG_ID = x.ORG_ID AND w.WAREHOUSE_CODE = x.STOC_NO)
UNION ALL SELECT 'WMS_PICK_M.STOC_NO', COUNT(*) FROM WMS_PICK_M x
 WHERE x.STOC_NO IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_MANAGE w WHERE w.ORG_ID = x.ORG_ID AND w.WAREHOUSE_CODE = x.STOC_NO)
UNION ALL SELECT 'T_WMS_LOGISTICS_PICK_M.STOC_NO', COUNT(*) FROM T_WMS_LOGISTICS_PICK_M x
 WHERE x.STOC_NO IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_MANAGE w WHERE w.ORG_ID = x.ORG_ID AND w.WAREHOUSE_CODE = x.STOC_NO)
UNION ALL SELECT 'WMS_ISSUE_M.STOC_NO', COUNT(*) FROM WMS_ISSUE_M x
 WHERE x.STOC_NO IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_MANAGE w WHERE w.ORG_ID = x.ORG_ID AND w.WAREHOUSE_CODE = x.STOC_NO)
UNION ALL SELECT 'WMS_ISSUE_D.STOC_NO', COUNT(*) FROM WMS_ISSUE_D x
 WHERE x.STOC_NO IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_MANAGE w WHERE w.ORG_ID = x.ORG_ID AND w.WAREHOUSE_CODE = x.STOC_NO)
UNION ALL SELECT 'WMS_ADJUST_STOC_M.STOC_NO', COUNT(*) FROM WMS_ADJUST_STOC_M x
 WHERE x.STOC_NO IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_MANAGE w WHERE w.ORG_ID = x.ORG_ID AND w.WAREHOUSE_CODE = x.STOC_NO)
UNION ALL SELECT 'WMS_ADJUST_STOC_D.STOC_NO', COUNT(*) FROM WMS_ADJUST_STOC_D x
 WHERE x.STOC_NO IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_MANAGE w WHERE w.ORG_ID = x.ORG_ID AND w.WAREHOUSE_CODE = x.STOC_NO)
UNION ALL SELECT 'WMS_STOC_LOCATION.STOC_NO', COUNT(*) FROM WMS_STOC_LOCATION x
 WHERE x.STOC_NO IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_MANAGE w WHERE w.ORG_ID = x.ORG_ID AND w.WAREHOUSE_CODE = x.STOC_NO)
UNION ALL SELECT 'MMS_MATERIAL_DEFAULT_STORAGE.WAREHOUSE_CODE', COUNT(*) FROM MMS_MATERIAL_DEFAULT_STORAGE x
 WHERE x.WAREHOUSE_CODE IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_MANAGE w WHERE w.ORG_ID = x.ORG_ID AND w.WAREHOUSE_CODE = x.WAREHOUSE_CODE)
UNION ALL SELECT 'WMS_TO_SAP_LIST.STOC_NO1', COUNT(*) FROM WMS_TO_SAP_LIST x
 WHERE x.STOC_NO1 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_MANAGE w WHERE w.ORG_ID = x.ORG_ID1 AND w.WAREHOUSE_CODE = x.STOC_NO1)
UNION ALL SELECT 'WMS_TO_SAP_LIST.STOC_NO2', COUNT(*) FROM WMS_TO_SAP_LIST x
 WHERE x.STOC_NO2 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_MANAGE w WHERE w.ORG_ID = x.ORG_ID2 AND w.WAREHOUSE_CODE = x.STOC_NO2)
UNION ALL SELECT 'WMS_ISSUE_D.LOCATION_CODE', COUNT(*) FROM WMS_ISSUE_D x
 WHERE x.LOCATION_CODE IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_SHELF_MANAGE m WHERE m.ORG_ID = x.ORG_ID AND m.WAREHOUSE_CODE = x.STOC_NO AND m.LOCATION_CODE = x.LOCATION_CODE)
UNION ALL SELECT 'WMS_STOC_LOCATION.SHELF_NO', COUNT(*) FROM WMS_STOC_LOCATION x
 WHERE x.SHELF_NO IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_SHELF_MANAGE m WHERE m.ORG_ID = x.ORG_ID AND m.WAREHOUSE_CODE = x.STOC_NO AND m.LOCATION_CODE = x.SHELF_NO)
UNION ALL SELECT 'MMS_MATERIAL_DEFAULT_STORAGE.LOCATION_CODE', COUNT(*) FROM MMS_MATERIAL_DEFAULT_STORAGE x
 WHERE x.LOCATION_CODE IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_SHELF_MANAGE m WHERE m.ORG_ID = x.ORG_ID AND m.WAREHOUSE_CODE = x.WAREHOUSE_CODE AND m.LOCATION_CODE = x.LOCATION_CODE)
UNION ALL SELECT 'WMS_ADJUST_STOC_D.SHELF_NO1', COUNT(*) FROM WMS_ADJUST_STOC_D x
 WHERE x.SHELF_NO1 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_SHELF_MANAGE m WHERE m.ORG_ID = x.ORG_ID AND m.WAREHOUSE_CODE = x.STOC_NO AND m.LOCATION_CODE = x.SHELF_NO1)
UNION ALL SELECT 'WMS_ADJUST_STOC_D.SHELF_NO2', COUNT(*) FROM WMS_ADJUST_STOC_D x
 WHERE x.SHELF_NO2 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_SHELF_MANAGE m WHERE m.ORG_ID = x.ORG_ID AND m.WAREHOUSE_CODE = x.STOC_NO AND m.LOCATION_CODE = x.SHELF_NO2)
UNION ALL SELECT 'WMS_PICK_M.DEPT_NO', COUNT(*) FROM WMS_PICK_M x
 WHERE x.DEPT_NO IS NOT NULL AND NOT EXISTS (SELECT 1 FROM BASE005M d WHERE d.FACTORY_SAP = x.ORG_ID AND d.DEP_SAP = x.DEPT_NO AND d.ISDELETE IS NULL)
UNION ALL SELECT 'T_WMS_LOGISTICS_PICK_M.DEPT_NO', COUNT(*) FROM T_WMS_LOGISTICS_PICK_M x
 WHERE x.DEPT_NO IS NOT NULL AND NOT EXISTS (SELECT 1 FROM BASE005M d WHERE d.FACTORY_SAP = x.ORG_ID AND d.DEP_SAP = x.DEPT_NO AND d.ISDELETE IS NULL)
UNION ALL SELECT 'WMS_ISSUE_M.DEPT_NO', COUNT(*) FROM WMS_ISSUE_M x
 WHERE x.DEPT_NO IS NOT NULL AND NOT EXISTS (SELECT 1 FROM BASE005M d WHERE d.FACTORY_SAP = x.ORG_ID AND d.DEP_SAP = x.DEPT_NO AND d.ISDELETE IS NULL)
UNION ALL SELECT 'MES010M.ORG', COUNT(*) FROM MES010M x
 WHERE NOT EXISTS (SELECT 1 FROM BASE001M o WHERE o.ORG_CODE = x.ORG)
UNION ALL SELECT 'MES010A4.ORG', COUNT(*) FROM MES010A4 x
 WHERE NOT EXISTS (SELECT 1 FROM BASE001M o WHERE o.ORG_CODE = x.ORG);

-- #####################################################################
-- PHAN B2. MO HINH PO 45 <-> PHIEU XUAT G/GS (cap nhat sau khi doi chieu tai lieu thiet ke SJ-EMES va code form WMS)
--   - Them bang BDM_PURCHASE_ORDER_M (dau PO; INTERFACE_NO='STO' = chuyen giao lien xuong)
--   - Y nghia ORG_ID: PO_M.ORG_ID = xuong GIAO; PO_ITEM.ORG_ID/STOC_NO = xuong/kho NHAN;
--       WMS_ISSUE_M.ORG_ID = xuong PHAT, IN_ORG_ID = xuong NHAN  -> dong bo cho khop nhau
--   - BATCH_NO dong xuat G/GS = SO neu IS_MTO='Y', nguoc lai = so PO
--   - SL xuat khong vuot ORD_QTY (con lai khong am)
--   - WMS_ISSUE_SALEORDER dung lai tu WMS_ISSUE_D + BDM_PURCHASE_ORDER_D (cung khoa ORDER_NO, ORDER_SEQ, PLAN_SEQ, SALES_ORDER)
-- Phai chay SAU phan A, phan B va TRUOC phan C (phan C sinh phieu nhap/bien dong tu du lieu da chinh nay).
-- Tai lieu: MA TRANG THAI/INTERFACE_NO khac 'STO' va ORDER_TYPE la GIA DINH cua mock.
-- #####################################################################
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET DEFINE OFF
SET SERVEROUTPUT ON

DECLARE
  n PLS_INTEGER;
BEGIN
  IF SYS_CONTEXT('USERENV','CURRENT_SCHEMA') = 'MES00' OR USER = 'MES00'
     OR SYS_CONTEXT('USERENV','CURRENT_SCHEMA') <> USER THEN
    RAISE_APPLICATION_ERROR(-20001, 'Chi chay tren schema TEST cua chinh user, khong phai MES00');
  END IF;
  FOR t IN (SELECT COLUMN_VALUE tn FROM TABLE(SYS.ODCIVARCHAR2LIST('WMS_ISSUE_M','WMS_ISSUE_D','WMS_ISSUE_SALEORDER',
      'WMS_TO_SAP_LIST','BDM_PURCHASE_ORDER_ITEM','BDM_PURCHASE_ORDER_D','MMS_WAREHOUSE_MANAGE','MMS_WAREHOUSE_SHELF_MANAGE'))) LOOP
    SELECT COUNT(*) INTO n FROM USER_TAB_COMMENTS WHERE TABLE_NAME = t.tn AND COMMENTS LIKE '[MOCK]%';
    IF n = 0 THEN RAISE_APPLICATION_ERROR(-20002, t.tn || ': thieu hoac khong phai bang mock'); END IF;
  END LOOP;
END;
/

-- B2.1 BANG BDM_PURCHASE_ORDER_M (cot lay tu tai lieu thiet ke CSDL; bo cot du phong)
CREATE TABLE BDM_PURCHASE_ORDER_M (
  ORDER_NO      VARCHAR2(20) NOT NULL,
  ORG_ID        VARCHAR2(20),
  VEND_NO       VARCHAR2(20) NOT NULL,
  ORD_DATE      DATE,
  ORDER_TYPE    VARCHAR2(4),
  STATUS        VARCHAR2(2),
  INTERFACE_NO  VARCHAR2(20) NOT NULL,
  SEND_PARTY    VARCHAR2(20),
  MRP_CODE      VARCHAR2(20),
  CUR_NO        VARCHAR2(10),
  REMARK        VARCHAR2(500),
  INSERT_DATE   DATE,
  LAST_DATE     DATE,
  CONSTRAINT PK_MOCK_PO_M PRIMARY KEY (ORDER_NO)
);
COMMENT ON TABLE BDM_PURCHASE_ORDER_M IS '[MOCK] Dau don thu mua / don dieu phoi (PO45 STO dong bo tu SAP qua ZMM032)';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_M.ORDER_NO IS 'Số PO';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_M.ORG_ID IS 'Nhà máy giao hàng của đơn điều phối (NULL với PO mua ngoài trong mock)';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_M.VEND_NO IS 'Mã nhà máy / NCC';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_M.ORD_DATE IS 'Ngày đặt hàng';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_M.ORDER_TYPE IS 'Loại đơn (mock: UB = STO, NB = PO mua ngoài — GIẢ ĐỊNH)';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_M.STATUS IS 'Trạng thái';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_M.INTERFACE_NO IS 'Loại giao diện. STO = chuyển giao liên xưởng (mock: PO mua ngoài = PO, GIẢ ĐỊNH)';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_M.SEND_PARTY IS 'Bên mua';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_M.MRP_CODE IS 'Mã tổng hợp MRP';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_M.CUR_NO IS 'Tiền tệ';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_M.REMARK IS 'Ghi chú';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_M.INSERT_DATE IS 'Ngày tạo bản ghi';
COMMENT ON COLUMN BDM_PURCHASE_ORDER_M.LAST_DATE IS 'Ngày sửa cuối';

-- B2.2 DONG BO XUONG GIAO/NHAN, KHO, PO_M cho cac PO 45 (STO)
DECLARE
  v_s     VARCHAR2(20);   -- xuong giao/phat
  v_r     VARCHAR2(20);   -- xuong nhan
  v_first VARCHAR2(20);
  v_ws    VARCHAR2(20);   -- kho phat
  v_wr    VARCHAR2(20);   -- kho nhan
  v_loc   VARCHAR2(20);   -- vi tri kho phat
  n       NUMBER;
  -- kho mac dinh cua moi xuong (khop MMS_WAREHOUSE_MANAGE)
  FUNCTION wh(p_org VARCHAR2) RETURN VARCHAR2 IS
  BEGIN RETURN CASE p_org WHEN '4002' THEN '3000' WHEN '4011' THEN '3001' WHEN '4021' THEN '3001' ELSE '1000' END; END;
  -- vi tri: 'ALL' neu kho co, nguoc lai ke nho nhat cua kho
  FUNCTION loc(p_org VARCHAR2, p_wh VARCHAR2) RETURN VARCHAR2 IS
    v VARCHAR2(20);
  BEGIN
    SELECT CASE WHEN SUM(CASE WHEN LOCATION_CODE = 'ALL' THEN 1 ELSE 0 END) > 0 THEN 'ALL' ELSE MIN(LOCATION_CODE) END
      INTO v FROM MMS_WAREHOUSE_SHELF_MANAGE WHERE ORG_ID = p_org AND WAREHOUSE_CODE = p_wh;
    RETURN NVL(v, 'ALL');
  END;
BEGIN
  FOR po IN (SELECT DISTINCT ORDER_NO FROM BDM_PURCHASE_ORDER_ITEM WHERE ORDER_NO LIKE '45%' ORDER BY ORDER_NO) LOOP
    SELECT MIN(ISSUE_NO) INTO v_first FROM WMS_ISSUE_M WHERE SOURCE_NO = po.ORDER_NO AND ISSUE_TYPE IN ('G','GS');
    IF v_first IS NOT NULL THEN
      -- PO da co phieu giao: lay xuong phat/nhan cua phieu dau tien lam chuan
      SELECT ORG_ID, IN_ORG_ID INTO v_s, v_r FROM WMS_ISSUE_M WHERE ISSUE_NO = v_first;
    ELSE
      -- PO chua giao: xuong nhan = ORG_ID dong dau, xuong giao chon on dinh theo so PO, khac xuong nhan
      SELECT ORG_ID INTO v_r FROM BDM_PURCHASE_ORDER_ITEM
       WHERE ORDER_NO = po.ORDER_NO AND ORDER_SEQ = (SELECT MIN(ORDER_SEQ) FROM BDM_PURCHASE_ORDER_ITEM WHERE ORDER_NO = po.ORDER_NO);
      n := MOD(TO_NUMBER(SUBSTR(po.ORDER_NO, 3)), 4);
      v_s := SUBSTR('4002401140214001', n * 4 + 1, 4);
      IF v_s = v_r THEN v_s := SUBSTR('4002401140214001', MOD(n + 1, 4) * 4 + 1, 4); END IF;
    END IF;

    v_ws := wh(v_s); v_wr := wh(v_r); v_loc := loc(v_s, v_ws);
    -- phieu G/GS cua PO nay: ve cung (xuong phat, xuong nhan); neu doi xuong phat thi doi kho/vi tri/dong SAP theo
    UPDATE WMS_ISSUE_D SET ORG_ID = v_s, STOC_NO = v_ws, LOCATION_CODE = v_loc
     WHERE ISSUE_NO IN (SELECT ISSUE_NO FROM WMS_ISSUE_M WHERE SOURCE_NO = po.ORDER_NO AND ISSUE_TYPE IN ('G','GS') AND ORG_ID <> v_s);
    UPDATE WMS_TO_SAP_LIST SET ORG_ID1 = v_s, STOC_NO1 = v_ws
     WHERE VOUCHER_NO IN (SELECT ISSUE_NO FROM WMS_ISSUE_M WHERE SOURCE_NO = po.ORDER_NO AND ISSUE_TYPE IN ('G','GS') AND ORG_ID <> v_s);
    UPDATE WMS_ISSUE_M SET STOC_NO = CASE WHEN ORG_ID <> v_s THEN v_ws ELSE STOC_NO END, ORG_ID = v_s, IN_ORG_ID = v_r
     WHERE SOURCE_NO = po.ORDER_NO AND ISSUE_TYPE IN ('G','GS');

    -- dong PO: moi dong cua PO cung xuong nhan + kho nhan
    UPDATE BDM_PURCHASE_ORDER_ITEM SET ORG_ID = v_r, STOC_NO = v_wr WHERE ORDER_NO = po.ORDER_NO;

    -- dau PO (STO)
    INSERT INTO BDM_PURCHASE_ORDER_M (ORDER_NO, ORG_ID, VEND_NO, ORD_DATE, ORDER_TYPE, STATUS, INTERFACE_NO, INSERT_DATE, LAST_DATE)
    SELECT po.ORDER_NO, v_s, v_s, TRUNC(MIN(INSERT_DATE)), 'UB', '7', 'STO', MIN(INSERT_DATE), MAX(LAST_DATE)
      FROM BDM_PURCHASE_ORDER_ITEM WHERE ORDER_NO = po.ORDER_NO;
  END LOOP;

  -- PO mua ngoai (khong phai 45): dau PO khong co xuong giao
  INSERT INTO BDM_PURCHASE_ORDER_M (ORDER_NO, ORG_ID, VEND_NO, ORD_DATE, ORDER_TYPE, STATUS, INTERFACE_NO, INSERT_DATE, LAST_DATE)
  SELECT ORDER_NO, NULL, 'MOCKV' || LPAD(MOD(TO_NUMBER(SUBSTR(ORDER_NO, 3)), 9000) + 1000, 4, '0'),
         TRUNC(MIN(INSERT_DATE)), 'NB', '7', 'PO', MIN(INSERT_DATE), MAX(LAST_DATE)
    FROM BDM_PURCHASE_ORDER_ITEM WHERE ORDER_NO NOT LIKE '45%' GROUP BY ORDER_NO;

  -- phieu tra NCC (E) / tra hang PO (EP) tren PO 45: xuat tu xuong NHAN cua PO -> theo ORG_ID/STOC_NO moi cua PO
  FOR m IN (SELECT i.ISSUE_NO, p.ORG_ID, p.STOC_NO
              FROM WMS_ISSUE_M i
              JOIN (SELECT ORDER_NO, MIN(ORG_ID) ORG_ID, MIN(STOC_NO) STOC_NO FROM BDM_PURCHASE_ORDER_ITEM WHERE ORDER_NO LIKE '45%' GROUP BY ORDER_NO) p
                ON p.ORDER_NO = i.SOURCE_NO
             WHERE i.ISSUE_TYPE IN ('E','EP') AND (i.ORG_ID <> p.ORG_ID OR NVL(i.STOC_NO, '~') <> p.STOC_NO)) LOOP
    v_loc := loc(m.ORG_ID, m.STOC_NO);
    UPDATE WMS_ISSUE_D SET ORG_ID = m.ORG_ID, STOC_NO = m.STOC_NO, LOCATION_CODE = v_loc WHERE ISSUE_NO = m.ISSUE_NO;
    UPDATE WMS_TO_SAP_LIST SET ORG_ID1 = m.ORG_ID, STOC_NO1 = m.STOC_NO WHERE VOUCHER_NO = m.ISSUE_NO;
    UPDATE WMS_ISSUE_M SET ORG_ID = m.ORG_ID, STOC_NO = m.STOC_NO WHERE ISSUE_NO = m.ISSUE_NO;
  END LOOP;
END;
/

-- B2.3 BATCH_NO dong xuat G/GS: SO neu IS_MTO = 'Y', nguoc lai = so PO (theo code WMS)
UPDATE WMS_ISSUE_D d
   SET BATCH_NO = (SELECT CASE p.IS_MTO WHEN 'Y' THEN NVL(p.SALES_ORDER, p.ORDER_NO) ELSE p.ORDER_NO END
                     FROM BDM_PURCHASE_ORDER_ITEM p WHERE p.ORDER_NO = d.SOURCE_NO AND p.ORDER_SEQ = d.SOURCE_SEQ)
 WHERE EXISTS (SELECT 1 FROM WMS_ISSUE_M m WHERE m.ISSUE_NO = d.ISSUE_NO AND m.ISSUE_TYPE IN ('G','GS'))
   AND EXISTS (SELECT 1 FROM BDM_PURCHASE_ORDER_ITEM p WHERE p.ORDER_NO = d.SOURCE_NO AND p.ORDER_SEQ = d.SOURCE_SEQ);

-- B2.4 SL xuat G/GS: tong cac phieu cua 1 dong PO <= 90% ORD_QTY (con lai khong am)
MERGE INTO WMS_ISSUE_D d
USING (
  SELECT x.ISSUE_NO, x.ISSUE_SEQ, ROUND(x.OV_QTY * LEAST(1, 0.9 * p.ORD_QTY / NULLIF(t.s, 0)), 3) NEW_QTY
    FROM WMS_ISSUE_D x
    JOIN WMS_ISSUE_M m ON m.ISSUE_NO = x.ISSUE_NO AND m.ISSUE_TYPE IN ('G','GS')
    JOIN BDM_PURCHASE_ORDER_ITEM p ON p.ORDER_NO = x.SOURCE_NO AND p.ORDER_SEQ = x.SOURCE_SEQ
    JOIN (SELECT d2.SOURCE_NO, d2.SOURCE_SEQ, SUM(d2.OV_QTY) s
            FROM WMS_ISSUE_D d2 JOIN WMS_ISSUE_M m2 ON m2.ISSUE_NO = d2.ISSUE_NO AND m2.ISSUE_TYPE IN ('G','GS')
           GROUP BY d2.SOURCE_NO, d2.SOURCE_SEQ) t
      ON t.SOURCE_NO = x.SOURCE_NO AND t.SOURCE_SEQ = x.SOURCE_SEQ
) u ON (d.ISSUE_NO = u.ISSUE_NO AND d.ISSUE_SEQ = u.ISSUE_SEQ)
WHEN MATCHED THEN UPDATE SET d.OV_QTY = u.NEW_QTY WHERE d.OV_QTY <> u.NEW_QTY;

-- B2.5 WMS_ISSUE_SALEORDER: dung lai tu WMS_ISSUE_D chia theo cac dong ke hoach BDM_PURCHASE_ORDER_D
--   (chia ty le theo ORD_QTY, dong cuoi nhan phan du => tong = OV_QTY cua dong phieu).
--   Dong G tren PO khong MTO khong co dong BDM_PURCHASE_ORDER_D (khong co SO de chia) => khong co dong SALEORDER.
DELETE FROM WMS_ISSUE_SALEORDER;
INSERT INTO WMS_ISSUE_SALEORDER (ISSUE_NO, ISSUE_SEQ, PLAN_SEQ, SOURCE_NO, SOURCE_SEQ, OV_QTY, SALE_ORDER, LOCATION_CODE)
SELECT ISSUE_NO, ISSUE_SEQ, PLAN_SEQ, SOURCE_NO, SOURCE_SEQ,
       CASE WHEN PLAN_SEQ = MAX_PLAN THEN OV_QTY - (SUM_SH - SH_QTY) ELSE SH_QTY END,
       SALES_ORDER, LOCATION_CODE
  FROM (
    SELECT s1.*, SUM(SH_QTY) OVER (PARTITION BY ISSUE_NO, ISSUE_SEQ) SUM_SH
      FROM (
        SELECT d.ISSUE_NO, d.ISSUE_SEQ, x.PLAN_SEQ, d.SOURCE_NO, d.SOURCE_SEQ, d.OV_QTY, x.SALES_ORDER, NVL(d.LOCATION_CODE, 'ALL') LOCATION_CODE,
               MAX(x.PLAN_SEQ) OVER (PARTITION BY d.ISSUE_NO, d.ISSUE_SEQ) MAX_PLAN,
               ROUND(d.OV_QTY * x.ORD_QTY / SUM(x.ORD_QTY) OVER (PARTITION BY d.ISSUE_NO, d.ISSUE_SEQ), 3) SH_QTY
          FROM WMS_ISSUE_D d
          JOIN WMS_ISSUE_M m ON m.ISSUE_NO = d.ISSUE_NO AND m.ISSUE_TYPE IN ('G','GS')
          JOIN BDM_PURCHASE_ORDER_D x ON x.ORDER_NO = d.SOURCE_NO AND x.ORDER_SEQ = d.SOURCE_SEQ
      ) s1
  );

-- B2.6 KIEM TRA NHAT QUAN (loi thi dung va ROLLBACK)
DECLARE
  n PLS_INTEGER;
  PROCEDURE chk(p_name VARCHAR2, p_sql VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE p_sql INTO n;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_name, 64) || ' = ' || n);
    IF n <> 0 THEN RAISE_APPLICATION_ERROR(-20010, 'B2 kiem tra that bai: ' || p_name || ' (' || n || ')'); END IF;
  END;
BEGIN
  chk('PO 45 co dong PO khac xuong nhan nhau', 'SELECT COUNT(*) FROM (SELECT ORDER_NO FROM BDM_PURCHASE_ORDER_ITEM WHERE ORDER_NO LIKE ''45%'' GROUP BY ORDER_NO HAVING COUNT(DISTINCT ORG_ID) > 1)');
  chk('PO 45 khong co dong dau PO_M (STO)', 'SELECT COUNT(DISTINCT ORDER_NO) FROM BDM_PURCHASE_ORDER_ITEM p WHERE ORDER_NO LIKE ''45%'' AND NOT EXISTS (SELECT 1 FROM BDM_PURCHASE_ORDER_M h WHERE h.ORDER_NO = p.ORDER_NO AND h.INTERFACE_NO = ''STO'')');
  chk('PO_M.ORG_ID trung xuong nhan cua PO (STO)', 'SELECT COUNT(*) FROM BDM_PURCHASE_ORDER_M h JOIN BDM_PURCHASE_ORDER_ITEM p ON p.ORDER_NO = h.ORDER_NO WHERE h.INTERFACE_NO = ''STO'' AND h.ORG_ID = p.ORG_ID');
  chk('Phieu G/GS: ORG_ID khac PO_M.ORG_ID', 'SELECT COUNT(*) FROM WMS_ISSUE_M m JOIN BDM_PURCHASE_ORDER_M h ON h.ORDER_NO = m.SOURCE_NO WHERE m.ISSUE_TYPE IN (''G'',''GS'') AND m.ORG_ID <> h.ORG_ID');
  chk('Phieu G/GS: IN_ORG_ID khac PO_ITEM.ORG_ID', 'SELECT COUNT(*) FROM WMS_ISSUE_M m WHERE m.ISSUE_TYPE IN (''G'',''GS'') AND NOT EXISTS (SELECT 1 FROM BDM_PURCHASE_ORDER_ITEM p WHERE p.ORDER_NO = m.SOURCE_NO AND p.ORG_ID = m.IN_ORG_ID)');
  chk('Phieu G/GS: ISSUE_D khac ORG_ID/STOC_NO cua phieu', 'SELECT COUNT(*) FROM WMS_ISSUE_D d JOIN WMS_ISSUE_M m ON m.ISSUE_NO = d.ISSUE_NO WHERE m.ISSUE_TYPE IN (''G'',''GS'',''E'',''EP'') AND (d.ORG_ID <> m.ORG_ID OR d.STOC_NO <> m.STOC_NO)');
  chk('Dong xuat G/GS: kho khong ton tai trong MMS_WAREHOUSE_MANAGE', 'SELECT COUNT(*) FROM WMS_ISSUE_M m WHERE m.ISSUE_TYPE IN (''G'',''GS'',''E'',''EP'') AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_MANAGE w WHERE w.ORG_ID = m.ORG_ID AND w.WAREHOUSE_CODE = m.STOC_NO)');
  chk('Dong xuat G/GS/E/EP: vi tri khong ton tai trong kho', 'SELECT COUNT(*) FROM WMS_ISSUE_D d JOIN WMS_ISSUE_M m ON m.ISSUE_NO = d.ISSUE_NO WHERE m.ISSUE_TYPE IN (''G'',''GS'',''E'',''EP'') AND d.LOCATION_CODE IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_SHELF_MANAGE s WHERE s.ORG_ID = d.ORG_ID AND s.WAREHOUSE_CODE = d.STOC_NO AND s.LOCATION_CODE = d.LOCATION_CODE)');
  chk('SALEORDER khong khop BDM_PURCHASE_ORDER_D (4 khoa)', 'SELECT COUNT(*) FROM WMS_ISSUE_SALEORDER s WHERE NOT EXISTS (SELECT 1 FROM BDM_PURCHASE_ORDER_D x WHERE x.ORDER_NO = s.SOURCE_NO AND x.ORDER_SEQ = s.SOURCE_SEQ AND x.PLAN_SEQ = s.PLAN_SEQ AND x.SALES_ORDER = s.SALE_ORDER)');
  chk('SALEORDER khong noi duoc ISSUE_D (ISSUE_NO, ISSUE_SEQ)', 'SELECT COUNT(*) FROM WMS_ISSUE_SALEORDER s WHERE NOT EXISTS (SELECT 1 FROM WMS_ISSUE_D d WHERE d.ISSUE_NO = s.ISSUE_NO AND d.ISSUE_SEQ = s.ISSUE_SEQ AND d.SOURCE_NO = s.SOURCE_NO AND d.SOURCE_SEQ = s.SOURCE_SEQ)');
  chk('Tong SALEORDER <> OV_QTY cua dong ISSUE_D', 'SELECT COUNT(*) FROM (SELECT d.ISSUE_NO, d.ISSUE_SEQ FROM WMS_ISSUE_D d JOIN WMS_ISSUE_SALEORDER s ON s.ISSUE_NO = d.ISSUE_NO AND s.ISSUE_SEQ = d.ISSUE_SEQ GROUP BY d.ISSUE_NO, d.ISSUE_SEQ, d.OV_QTY HAVING ABS(SUM(s.OV_QTY) - d.OV_QTY) > 0.0005)');
  chk('Con lai am (STATUS 7) theo dong ke hoach PO_D', 'SELECT COUNT(*) FROM BDM_PURCHASE_ORDER_D x JOIN (SELECT s.SOURCE_NO, s.SOURCE_SEQ, s.SALE_ORDER, SUM(s.OV_QTY) q FROM WMS_ISSUE_SALEORDER s JOIN WMS_ISSUE_M m ON m.ISSUE_NO = s.ISSUE_NO AND m.STATUS = ''7'' GROUP BY s.SOURCE_NO, s.SOURCE_SEQ, s.SALE_ORDER) t ON t.SOURCE_NO = x.ORDER_NO AND t.SOURCE_SEQ = x.ORDER_SEQ AND t.SALE_ORDER = x.SALES_ORDER WHERE t.q > x.ORD_QTY');
  chk('BATCH_NO G/GS sai quy tac (SO neu MTO, nguoc lai so PO)', 'SELECT COUNT(*) FROM WMS_ISSUE_D d JOIN WMS_ISSUE_M m ON m.ISSUE_NO = d.ISSUE_NO AND m.ISSUE_TYPE IN (''G'',''GS'') JOIN BDM_PURCHASE_ORDER_ITEM p ON p.ORDER_NO = d.SOURCE_NO AND p.ORDER_SEQ = d.SOURCE_SEQ WHERE d.BATCH_NO <> CASE p.IS_MTO WHEN ''Y'' THEN NVL(p.SALES_ORDER, p.ORDER_NO) ELSE p.ORDER_NO END');
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('PHAN B2 xong, COMMIT.');
END;
/

-- #####################################################################
-- PHAN C. WMS_INSTOCK / WMS_TRANS (mock-test-04-wms-trans-m-d.sql)
-- #####################################################################
-- MOCK WMS_INSTOCK_M/D + WMS_TRANS_M/D, sinh tu phieu mock dang co
-- Thu tu: phan A -> phan B -> phan C. Chi chay 1 lan, schema TEST.
-- Co UPDATE nhe WMS_ISSUE_M va WMS_TO_SAP_LIST (buoc B0, B1)
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET DEFINE OFF

DECLARE
  n PLS_INTEGER;
BEGIN
  IF SYS_CONTEXT('USERENV','CURRENT_SCHEMA') = 'MES00' OR USER = 'MES00'
     OR SYS_CONTEXT('USERENV','CURRENT_SCHEMA') <> USER THEN
    RAISE_APPLICATION_ERROR(-20001, 'Chi chay tren schema TEST cua chinh user, khong phai MES00');
  END IF;
  FOR t IN (SELECT COLUMN_VALUE tn FROM TABLE(SYS.ODCIVARCHAR2LIST('WMS_ISSUE_M','WMS_ISSUE_D','WMS_TO_SAP_LIST',
      'WMS_PICK_M','MES010M','BDM_PURCHASE_ORDER_ITEM','WMS_ADJUST_STOC_M','WMS_ADJUST_STOC_D',
      'MMS_WAREHOUSE_MANAGE','MMS_WAREHOUSE_SHELF_MANAGE'))) LOOP
    SELECT COUNT(*) INTO n FROM USER_TAB_COMMENTS WHERE TABLE_NAME = t.tn AND COMMENTS LIKE '[MOCK]%';
    IF n = 0 THEN RAISE_APPLICATION_ERROR(-20002, t.tn || ': thieu hoac khong phai bang mock'); END IF;
  END LOOP;
END;
/

-- TAO BANG
CREATE TABLE WMS_INSTOCK_M (
  INSTOCK_NO     VARCHAR2(20) NOT NULL,
  ORG_ID         VARCHAR2(20) NOT NULL,
  STOC_NO        VARCHAR2(20) NOT NULL,
  INSTOCK_TYPE   VARCHAR2(2),
  INSTOCK_DATE   DATE,
  SOURCE_NO      VARCHAR2(20),
  DEPT_NO        VARCHAR2(20),
  TRANS_TYPE     VARCHAR2(8),
  P_SRC_NO       VARCHAR2(20),
  REMARK         VARCHAR2(300),
  STATUS         VARCHAR2(2),
  INSERT_USER    VARCHAR2(20),
  INSERT_DATE    DATE NOT NULL,
  REVIEW_USER    VARCHAR2(20),
  REVIEW_DATE    DATE,
  LAST_USER      VARCHAR2(20),
  LAST_DATE      DATE NOT NULL,
  CREATE_TYPE    VARCHAR2(8),
  COL1           VARCHAR2(20),
  COL2           VARCHAR2(20),
  COL3           VARCHAR2(40),
  COL4           VARCHAR2(40),
  COL5           NUMBER(20,4),
  COL6           NUMBER(20,4),
  CONSTRAINT PK_MOCK_T_1 PRIMARY KEY (INSTOCK_NO)
);
COMMENT ON TABLE WMS_INSTOCK_M IS '[MOCK] Phiếu nhập kho - header';

CREATE TABLE WMS_INSTOCK_D (
  INSTOCK_NO     VARCHAR2(20) NOT NULL,
  INSTOCK_SEQ    NUMBER(15) NOT NULL,
  ORG_ID         VARCHAR2(20) NOT NULL,
  STOC_NO        VARCHAR2(20) NOT NULL,
  SOURCE_NO      VARCHAR2(20),
  SOURCE_SEQ     NUMBER(15),
  ITEM_NO        VARCHAR2(30),
  PR_UNIT        VARCHAR2(8),
  BATCH_NO       VARCHAR2(20),
  LOCATION_CODE  VARCHAR2(20),
  IV_QTY         NUMBER(14,4),
  NOTE           VARCHAR2(300),
  INSERT_DATE    DATE,
  LAST_DATE      DATE,
  COL1           VARCHAR2(20),
  COL2           VARCHAR2(20),
  COL3           VARCHAR2(40),
  COL4           VARCHAR2(40),
  COL5           NUMBER(20,4),
  COL6           NUMBER(20,4),
  CONSTRAINT PK_MOCK_T_2 PRIMARY KEY (INSTOCK_NO, INSTOCK_SEQ)
);
COMMENT ON TABLE WMS_INSTOCK_D IS '[MOCK] Phiếu nhập kho - chi tiết';

CREATE TABLE WMS_TRANS_M (
  TRANS_NO       VARCHAR2(20) NOT NULL,
  ORG_ID         VARCHAR2(20) NOT NULL,
  STOC_NO        VARCHAR2(30),
  TRANS_DATE     DATE,
  TRANS_TYPE     VARCHAR2(8),
  SRC_NO         VARCHAR2(20),
  SRC_TYPE       VARCHAR2(2),
  DEPT_NO        VARCHAR2(20),
  P_SRC_NO       VARCHAR2(20),
  OPERATE_TYPE   VARCHAR2(1),
  NOTE           VARCHAR2(300),
  INOUT_PZ       VARCHAR2(4),
  INSERT_USER    VARCHAR2(20),
  INSERT_DATE    DATE,
  LAST_USER      VARCHAR2(20),
  LAST_DATE      DATE,
  COL1           VARCHAR2(20),
  COL2           VARCHAR2(20),
  COL3           VARCHAR2(20),
  COL4           VARCHAR2(40),
  COL5           VARCHAR2(40),
  COST_CENTER    VARCHAR2(20),
  SAP_VOUCHER    VARCHAR2(20),
  CONSTRAINT PK_MOCK_T_3 PRIMARY KEY (TRANS_NO)
);
COMMENT ON TABLE WMS_TRANS_M IS '[MOCK] Sổ biến động tồn kho - header';

CREATE TABLE WMS_TRANS_D (
  TRANS_NO       VARCHAR2(20) NOT NULL,
  TRANS_SEQ      NUMBER NOT NULL,
  ORG_ID         VARCHAR2(20) NOT NULL,
  STOC_NO        VARCHAR2(30),
  BATCH_NO       VARCHAR2(20) NOT NULL,
  SRC_NO         VARCHAR2(20),
  SRC_SEQ        NUMBER,
  ITEM_NO        VARCHAR2(30),
  UNIT           VARCHAR2(8),
  TRANS_QTY      NUMBER(20,6),
  IN_QTY         NUMBER(20,6),
  OUT_QTY        NUMBER(20,6),
  LOCATION_CODE  VARCHAR2(20),
  NOTE           VARCHAR2(300),
  INOUT_PZ       VARCHAR2(4),
  INSERT_DATE    DATE,
  LAST_DATE      DATE,
  COL1           VARCHAR2(20),
  COL2           VARCHAR2(20),
  COL3           VARCHAR2(20),
  COL4           VARCHAR2(40),
  COL5           VARCHAR2(40),
  CONSTRAINT PK_MOCK_T_4 PRIMARY KEY (TRANS_NO, TRANS_SEQ)
);
COMMENT ON TABLE WMS_TRANS_D IS '[MOCK] Sổ biến động tồn kho - chi tiết';

-- DU LIEU
-- B0. Dong bo nhe du lieu cu
-- Phieu xuat G (chuyen kho giua 2 nha may) da hoan tat: gan movement type 301
UPDATE WMS_ISSUE_M SET TRANS_TYPE = '301' WHERE ISSUE_TYPE = 'G' AND STATUS = '7';
-- Dong SAP xuat kho: TRANS_TYPE lay theo phieu xuat
UPDATE WMS_TO_SAP_LIST SET TRANS_TYPE = (SELECT i.TRANS_TYPE FROM WMS_ISSUE_M i WHERE i.ISSUE_NO = WMS_TO_SAP_LIST.VOUCHER_NO)
 WHERE INTERFACE_NO IN ('MM036H1','MM036H3')
   AND EXISTS (SELECT 1 FROM WMS_ISSUE_M i WHERE i.ISSUE_NO = WMS_TO_SAP_LIST.VOUCHER_NO);

-- B1. Phieu nhap theo PO: dung so INH dang co trong hang doi SAP
INSERT INTO WMS_INSTOCK_M (INSTOCK_NO, ORG_ID, STOC_NO, INSTOCK_TYPE, INSTOCK_DATE, SOURCE_NO, TRANS_TYPE, P_SRC_NO,
  STATUS, INSERT_USER, INSERT_DATE, LAST_DATE, CREATE_TYPE)
SELECT s.VOUCHER_NO, p.ORG_ID, NVL(p.STOC_NO, '1000'), 'A', TRUNC(s.CREATE_DATE), NULL, '101', s.ORDER_NO,
  '7', 'U' || TO_CHAR(1001 + MOD(s.ORDER_SEQ, 30)), s.CREATE_DATE, s.CREATE_DATE, 'B'
FROM WMS_TO_SAP_LIST s
JOIN BDM_PURCHASE_ORDER_ITEM p ON p.ORDER_NO = s.ORDER_NO AND p.ORDER_SEQ = s.ORDER_SEQ
WHERE s.VOUCHER_NO LIKE 'INH%';

INSERT INTO WMS_INSTOCK_D (INSTOCK_NO, INSTOCK_SEQ, ORG_ID, STOC_NO, SOURCE_NO, SOURCE_SEQ, ITEM_NO, PR_UNIT,
  BATCH_NO, LOCATION_CODE, IV_QTY, INSERT_DATE, LAST_DATE)
SELECT h.INSTOCK_NO, 1, h.ORG_ID, h.STOC_NO, s.ORDER_NO, s.ORDER_SEQ, s.ITEM_NO, s.UNIT, '1',
  (SELECT CASE WHEN SUM(CASE WHEN l.LOCATION_CODE = 'ALL' THEN 1 ELSE 0 END) > 0 THEN 'ALL' ELSE MIN(l.LOCATION_CODE) END
     FROM MMS_WAREHOUSE_SHELF_MANAGE l WHERE l.ORG_ID = h.ORG_ID AND l.WAREHOUSE_CODE = h.STOC_NO),
  s.QTY, h.INSERT_DATE, h.LAST_DATE
FROM WMS_INSTOCK_M h JOIN WMS_TO_SAP_LIST s ON s.VOUCHER_NO = h.INSTOCK_NO;

-- dong SAP phai cung nha may, kho voi phieu nhap
UPDATE WMS_TO_SAP_LIST SET
  ORG_ID1  = (SELECT h.ORG_ID  FROM WMS_INSTOCK_M h WHERE h.INSTOCK_NO = WMS_TO_SAP_LIST.VOUCHER_NO),
  STOC_NO1 = (SELECT h.STOC_NO FROM WMS_INSTOCK_M h WHERE h.INSTOCK_NO = WMS_TO_SAP_LIST.VOUCHER_NO)
WHERE VOUCHER_NO IN (SELECT INSTOCK_NO FROM WMS_INSTOCK_M);

-- B2. Phieu nhap 301 tai nha may nhan cua phieu xuat G (so INH32xxxxxx)
INSERT INTO WMS_INSTOCK_M (INSTOCK_NO, ORG_ID, STOC_NO, INSTOCK_TYPE, INSTOCK_DATE, SOURCE_NO, TRANS_TYPE, P_SRC_NO,
  STATUS, INSERT_USER, INSERT_DATE, LAST_DATE, CREATE_TYPE)
SELECT 'INH32' || LPAD(ROW_NUMBER() OVER (ORDER BY i.ISSUE_NO), 6, '0'), i.IN_ORG_ID,
  CASE i.IN_ORG_ID WHEN '4002' THEN '3000' ELSE '1000' END, 'D', TRUNC(i.LAST_DATE), i.ISSUE_NO, '301', i.SOURCE_NO,
  '7', i.INSERT_USER, i.LAST_DATE, i.LAST_DATE, 'B'
FROM WMS_ISSUE_M i
WHERE i.ISSUE_TYPE = 'G' AND i.STATUS = '7' AND i.IN_ORG_ID IS NOT NULL
  AND EXISTS (SELECT 1 FROM WMS_ISSUE_D d WHERE d.ISSUE_NO = i.ISSUE_NO AND d.OV_QTY > 0);

INSERT INTO WMS_INSTOCK_D (INSTOCK_NO, INSTOCK_SEQ, ORG_ID, STOC_NO, SOURCE_NO, SOURCE_SEQ, ITEM_NO, PR_UNIT,
  BATCH_NO, LOCATION_CODE, IV_QTY, INSERT_DATE, LAST_DATE)
SELECT h.INSTOCK_NO, ROW_NUMBER() OVER (PARTITION BY h.INSTOCK_NO ORDER BY d.ISSUE_SEQ), h.ORG_ID, h.STOC_NO,
  d.ISSUE_NO, d.ISSUE_SEQ, d.ITEM_NO, d.PR_UNIT, d.BATCH_NO,
  (SELECT CASE WHEN SUM(CASE WHEN l.LOCATION_CODE = 'ALL' THEN 1 ELSE 0 END) > 0 THEN 'ALL' ELSE MIN(l.LOCATION_CODE) END
     FROM MMS_WAREHOUSE_SHELF_MANAGE l WHERE l.ORG_ID = h.ORG_ID AND l.WAREHOUSE_CODE = h.STOC_NO),
  d.OV_QTY, h.INSERT_DATE, h.LAST_DATE
FROM WMS_INSTOCK_M h JOIN WMS_ISSUE_D d ON d.ISSUE_NO = h.SOURCE_NO
WHERE h.INSTOCK_TYPE = 'D' AND d.OV_QTY > 0;

-- T1. OUT: moi phieu xuat hoan tat (STATUS = 7) -> 1 phieu OV (14 ky tu)
INSERT INTO WMS_TRANS_M (TRANS_NO, ORG_ID, STOC_NO, TRANS_DATE, TRANS_TYPE, SRC_NO, DEPT_NO, P_SRC_NO, OPERATE_TYPE,
  INOUT_PZ, INSERT_USER, INSERT_DATE, LAST_DATE, COST_CENTER)
SELECT 'OV' || i.STOC_NO || LPAD(44600000 + ROW_NUMBER() OVER (ORDER BY i.ISSUE_NO), 8, '0'),
  i.ORG_ID, i.STOC_NO, TRUNC(i.INSERT_DATE), i.TRANS_TYPE, i.ISSUE_NO,
  CASE WHEN i.TRANS_TYPE = '541' THEN
         NVL((SELECT SUBSTR(p.VEND_NO, 5) FROM WMS_PICK_M p WHERE p.PICK_NO = i.SOURCE_NO), i.DEPT_NO)
       ELSE i.DEPT_NO END,
  CASE WHEN i.ISSUE_TYPE IN ('A','P','LO','E','EP','F','G','GS') THEN i.SOURCE_NO END,
  i.CREATE_TYPE, 'OUT',
  CASE WHEN i.CREATE_TYPE = 'C' AND i.DEPT_NO IS NOT NULL THEN LOWER(i.ORG_ID || i.DEPT_NO) ELSE i.INSERT_USER END,
  i.INSERT_DATE, i.INSERT_DATE,
  CASE WHEN i.TRANS_TYPE IN ('201','Z01','Z09','Z31','Z81') THEN NVL(i.COST_CENTER, 'C400040030') END
FROM WMS_ISSUE_M i
WHERE i.STATUS = '7' AND EXISTS (SELECT 1 FROM WMS_ISSUE_D d WHERE d.ISSUE_NO = i.ISSUE_NO AND d.OV_QTY > 0);

INSERT INTO WMS_TRANS_D (TRANS_NO, TRANS_SEQ, ORG_ID, STOC_NO, BATCH_NO, SRC_NO, SRC_SEQ, ITEM_NO, UNIT,
  TRANS_QTY, IN_QTY, OUT_QTY, LOCATION_CODE, INOUT_PZ, INSERT_DATE, LAST_DATE)
SELECT m.TRANS_NO, ROW_NUMBER() OVER (PARTITION BY m.TRANS_NO ORDER BY d.ISSUE_SEQ), m.ORG_ID, m.STOC_NO,
  NVL(d.BATCH_NO, '1'), m.SRC_NO, d.ISSUE_SEQ, d.ITEM_NO, d.PR_UNIT, d.OV_QTY, 0, d.OV_QTY,
  NVL(d.LOCATION_CODE, 'ALL'), 'OUT', m.INSERT_DATE, m.LAST_DATE
FROM WMS_TRANS_M m JOIN WMS_ISSUE_D d ON d.ISSUE_NO = m.SRC_NO
WHERE m.INOUT_PZ = 'OUT' AND d.OV_QTY > 0;

-- T2. IN tu phieu nhap INH (IVH, 11 ky tu)
INSERT INTO WMS_TRANS_M (TRANS_NO, ORG_ID, STOC_NO, TRANS_DATE, TRANS_TYPE, SRC_NO, P_SRC_NO, OPERATE_TYPE,
  INOUT_PZ, INSERT_USER, INSERT_DATE, LAST_DATE)
SELECT 'IVH' || LPAD(44600000 + ROW_NUMBER() OVER (ORDER BY h.INSTOCK_NO), 8, '0'), h.ORG_ID, h.STOC_NO,
  h.INSTOCK_DATE, h.TRANS_TYPE, h.INSTOCK_NO, h.P_SRC_NO, h.CREATE_TYPE, 'IN', h.INSERT_USER, h.INSERT_DATE, h.LAST_DATE
FROM WMS_INSTOCK_M h;

INSERT INTO WMS_TRANS_D (TRANS_NO, TRANS_SEQ, ORG_ID, STOC_NO, BATCH_NO, SRC_NO, SRC_SEQ, ITEM_NO, UNIT,
  TRANS_QTY, IN_QTY, OUT_QTY, LOCATION_CODE, INOUT_PZ, INSERT_DATE, LAST_DATE)
SELECT m.TRANS_NO, d.INSTOCK_SEQ, m.ORG_ID, m.STOC_NO, d.BATCH_NO, m.SRC_NO, d.INSTOCK_SEQ, d.ITEM_NO, d.PR_UNIT,
  d.IV_QTY, d.IV_QTY, 0, d.LOCATION_CODE, 'IN', m.INSERT_DATE, m.LAST_DATE
FROM WMS_TRANS_M m JOIN WMS_INSTOCK_D d ON d.INSTOCK_NO = m.SRC_NO
WHERE m.INOUT_PZ = 'IN' AND d.IV_QTY > 0;

-- T3. IN quet thanh pham tu lenh san xuat (SRC_NO = IN40 + 10 so, OPERATE_TYPE A)
INSERT INTO WMS_TRANS_M (TRANS_NO, ORG_ID, STOC_NO, TRANS_DATE, TRANS_TYPE, SRC_NO, P_SRC_NO, OPERATE_TYPE,
  INOUT_PZ, INSERT_USER, INSERT_DATE, LAST_DATE)
SELECT 'IV' || CASE m.ORG WHEN '4001' THEN '2000' WHEN '4002' THEN '3000' ELSE '1000' END || LPAD(44700000 + m.ID, 8, '0'),
  m.ORG, CASE m.ORG WHEN '4001' THEN '2000' WHEN '4002' THEN '3000' ELSE '1000' END,
  TO_DATE(m.CREATEDATE, 'YYYY-MM-DD'), '101', 'IN4002' || LPAD(m.ID, 8, '0'), m.PRODUCTION_ORDER, 'A', 'IN',
  m.CREATEBY, TO_DATE(m.CREATEDATE, 'YYYY-MM-DD') + 15/24, TO_DATE(m.CREATEDATE, 'YYYY-MM-DD') + 15/24
FROM MES010M m WHERE m.QTY_FINISH > 0 AND m.ISDELETE IS NULL;

INSERT INTO WMS_TRANS_D (TRANS_NO, TRANS_SEQ, ORG_ID, STOC_NO, BATCH_NO, SRC_NO, SRC_SEQ, ITEM_NO, UNIT,
  TRANS_QTY, IN_QTY, OUT_QTY, LOCATION_CODE, INOUT_PZ, INSERT_DATE, LAST_DATE)
SELECT t.TRANS_NO, 1, t.ORG_ID, t.STOC_NO, '1', t.SRC_NO, 1, m.MATERIAL_NO, m.UNIT, m.QTY_FINISH, m.QTY_FINISH, 0,
  (SELECT CASE WHEN SUM(CASE WHEN l.LOCATION_CODE = 'ALL' THEN 1 ELSE 0 END) > 0 THEN 'ALL' ELSE MIN(l.LOCATION_CODE) END
     FROM MMS_WAREHOUSE_SHELF_MANAGE l WHERE l.ORG_ID = t.ORG_ID AND l.WAREHOUSE_CODE = t.STOC_NO),
  'IN', t.INSERT_DATE, t.LAST_DATE
FROM WMS_TRANS_M t JOIN MES010M m ON m.PRODUCTION_ORDER = t.P_SRC_NO
WHERE t.SRC_NO LIKE 'IN4002%';

-- T4-OUT. Dieu chinh ton ADBH
INSERT INTO WMS_TRANS_M (TRANS_NO, ORG_ID, STOC_NO, TRANS_DATE, TRANS_TYPE, SRC_NO, OPERATE_TYPE,
  INOUT_PZ, INSERT_USER, INSERT_DATE, LAST_DATE)
SELECT 'OVH' || LPAD(44800000 + ROW_NUMBER() OVER (ORDER BY a.ADJUST_NO), 8, '0'), a.ORG_ID, a.STOC_NO,
  TRUNC(a.INSERT_DATE), a.TRANS_TYPE, a.ADJUST_NO, 'B', 'OUT', a.INSERT_USER, a.INSERT_DATE, a.INSERT_DATE
FROM WMS_ADJUST_STOC_M a
WHERE a.STATUS = '7' AND EXISTS (SELECT 1 FROM WMS_ADJUST_STOC_D d WHERE d.ADJUST_NO = a.ADJUST_NO AND d.ADJUST_QTY > 0);

INSERT INTO WMS_TRANS_D (TRANS_NO, TRANS_SEQ, ORG_ID, STOC_NO, BATCH_NO, SRC_NO, SRC_SEQ, ITEM_NO, UNIT,
  TRANS_QTY, IN_QTY, OUT_QTY, LOCATION_CODE, INOUT_PZ, INSERT_DATE, LAST_DATE)
SELECT m.TRANS_NO, ROW_NUMBER() OVER (PARTITION BY m.TRANS_NO ORDER BY TO_NUMBER(d.ADJUST_SEQ)), m.ORG_ID, m.STOC_NO,
  NVL(d.BATCH_NO1, '1'), m.SRC_NO, TO_NUMBER(d.ADJUST_SEQ), d.ITEM_NO1,
  (SELECT MIN(x.PR_UNIT) FROM WMS_ISSUE_D x WHERE x.ITEM_NO = d.ITEM_NO1),
  d.ADJUST_QTY, 0, d.ADJUST_QTY, NVL(d.SHELF_NO1, 'ALL'), 'OUT', m.INSERT_DATE, m.LAST_DATE
FROM WMS_TRANS_M m JOIN WMS_ADJUST_STOC_D d ON d.ADJUST_NO = m.SRC_NO
WHERE m.INOUT_PZ = 'OUT' AND d.ADJUST_QTY > 0;

-- T4-IN. Dieu chinh ton ADBH
INSERT INTO WMS_TRANS_M (TRANS_NO, ORG_ID, STOC_NO, TRANS_DATE, TRANS_TYPE, SRC_NO, OPERATE_TYPE,
  INOUT_PZ, INSERT_USER, INSERT_DATE, LAST_DATE)
SELECT 'IVH' || LPAD(44900000 + ROW_NUMBER() OVER (ORDER BY a.ADJUST_NO), 8, '0'), a.ORG_ID, a.STOC_NO,
  TRUNC(a.INSERT_DATE), a.TRANS_TYPE, a.ADJUST_NO, 'B', 'IN', a.INSERT_USER, a.INSERT_DATE, a.INSERT_DATE
FROM WMS_ADJUST_STOC_M a
WHERE a.STATUS = '7' AND EXISTS (SELECT 1 FROM WMS_ADJUST_STOC_D d WHERE d.ADJUST_NO = a.ADJUST_NO AND d.ADJUST_QTY > 0);

INSERT INTO WMS_TRANS_D (TRANS_NO, TRANS_SEQ, ORG_ID, STOC_NO, BATCH_NO, SRC_NO, SRC_SEQ, ITEM_NO, UNIT,
  TRANS_QTY, IN_QTY, OUT_QTY, LOCATION_CODE, INOUT_PZ, INSERT_DATE, LAST_DATE)
SELECT m.TRANS_NO, ROW_NUMBER() OVER (PARTITION BY m.TRANS_NO ORDER BY TO_NUMBER(d.ADJUST_SEQ)), m.ORG_ID, m.STOC_NO,
  NVL(d.BATCH_NO2, '1'), m.SRC_NO, TO_NUMBER(d.ADJUST_SEQ), d.ITEM_NO2,
  (SELECT MIN(x.PR_UNIT) FROM WMS_ISSUE_D x WHERE x.ITEM_NO = d.ITEM_NO2),
  d.ADJUST_QTY, d.ADJUST_QTY, 0, NVL(d.SHELF_NO2, 'ALL'), 'IN', m.INSERT_DATE, m.LAST_DATE
FROM WMS_TRANS_M m JOIN WMS_ADJUST_STOC_D d ON d.ADJUST_NO = m.SRC_NO
WHERE m.INOUT_PZ = 'IN' AND d.ADJUST_QTY > 0;

-- T5. SAP_VOUCHER: chi lay tu dong hang doi SAP thanh cong cua dung phieu goc
UPDATE WMS_TRANS_M SET SAP_VOUCHER = (
  SELECT MIN(s.SAP_DELIVERY_NO) FROM WMS_TO_SAP_LIST s
   WHERE s.VOUCHER_NO = WMS_TRANS_M.SRC_NO AND s.SAP_STATUS = 'S'
     AND ((WMS_TRANS_M.SRC_NO LIKE 'OUTH%' AND s.INTERFACE_NO IN ('MM036H1','MM036H3'))
       OR (WMS_TRANS_M.SRC_NO LIKE 'INH%')
       OR (WMS_TRANS_M.SRC_NO LIKE 'ADBH%' AND s.INTERFACE_NO = 'MM036L' AND WMS_TRANS_M.TRANS_TYPE = '309')));

COMMIT;

-- KIEM TRA: moi SO_LOI phai = 0
SELECT 'HEADER_KHONG_CO_DONG' KIEM_TRA, COUNT(*) SO_LOI FROM WMS_TRANS_M m WHERE NOT EXISTS (SELECT 1 FROM WMS_TRANS_D d WHERE d.TRANS_NO = m.TRANS_NO)
UNION ALL SELECT 'D_LECH_HEADER' KIEM_TRA, COUNT(*) SO_LOI FROM WMS_TRANS_D d LEFT JOIN WMS_TRANS_M m ON m.TRANS_NO = d.TRANS_NO WHERE m.TRANS_NO IS NULL OR m.ORG_ID <> d.ORG_ID OR m.STOC_NO <> d.STOC_NO OR m.INOUT_PZ <> d.INOUT_PZ
UNION ALL SELECT 'SAI_IN_OUT_QTY' KIEM_TRA, COUNT(*) SO_LOI FROM WMS_TRANS_D WHERE TRANS_QTY <= 0 OR (INOUT_PZ = 'IN' AND (IN_QTY <> TRANS_QTY OR OUT_QTY <> 0)) OR (INOUT_PZ = 'OUT' AND (OUT_QTY <> TRANS_QTY OR IN_QTY <> 0))
UNION ALL SELECT 'KHO' KIEM_TRA, COUNT(*) SO_LOI FROM WMS_TRANS_M m WHERE NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_MANAGE w WHERE w.ORG_ID = m.ORG_ID AND w.WAREHOUSE_CODE = m.STOC_NO)
UNION ALL SELECT 'VI_TRI' KIEM_TRA, COUNT(*) SO_LOI FROM WMS_TRANS_D d WHERE d.LOCATION_CODE <> 'ALL' AND NOT EXISTS (SELECT 1 FROM MMS_WAREHOUSE_SHELF_MANAGE s WHERE s.ORG_ID = d.ORG_ID AND s.WAREHOUSE_CODE = d.STOC_NO AND s.LOCATION_CODE = d.LOCATION_CODE)
UNION ALL SELECT 'SRC_OUTH' KIEM_TRA, COUNT(*) SO_LOI FROM WMS_TRANS_M m WHERE m.SRC_NO LIKE 'OUTH%' AND NOT EXISTS (SELECT 1 FROM WMS_ISSUE_M i WHERE i.ISSUE_NO = m.SRC_NO)
UNION ALL SELECT 'SRC_INH' KIEM_TRA, COUNT(*) SO_LOI FROM WMS_TRANS_M m WHERE m.SRC_NO LIKE 'INH%' AND NOT EXISTS (SELECT 1 FROM WMS_INSTOCK_M h WHERE h.INSTOCK_NO = m.SRC_NO)
UNION ALL SELECT 'P_SRC_C10' KIEM_TRA, COUNT(*) SO_LOI FROM WMS_TRANS_M m WHERE m.P_SRC_NO LIKE 'C10%' AND NOT EXISTS (SELECT 1 FROM WMS_PICK_M p WHERE p.PICK_NO = m.P_SRC_NO)
UNION ALL SELECT 'P_SRC_LENH_SX' KIEM_TRA, COUNT(*) SO_LOI FROM WMS_TRANS_M m WHERE m.P_SRC_NO LIKE '11%' AND NOT EXISTS (SELECT 1 FROM MES010M p WHERE p.PRODUCTION_ORDER = m.P_SRC_NO)
UNION ALL SELECT 'LECH_SL_XUAT' KIEM_TRA, COUNT(*) SO_LOI FROM (SELECT SRC_NO, SUM(OUT_QTY) Q FROM WMS_TRANS_D WHERE SRC_NO LIKE 'OUTH%' GROUP BY SRC_NO) t JOIN (SELECT ISSUE_NO, SUM(OV_QTY) Q FROM WMS_ISSUE_D WHERE OV_QTY > 0 GROUP BY ISSUE_NO) i ON i.ISSUE_NO = t.SRC_NO WHERE ABS(t.Q - i.Q) > 0.0001
UNION ALL SELECT 'LECH_CAP_ADBH' KIEM_TRA, COUNT(*) SO_LOI FROM (SELECT SRC_NO FROM WMS_TRANS_D WHERE SRC_NO LIKE 'ADBH%' GROUP BY SRC_NO HAVING ABS(SUM(IN_QTY) - SUM(OUT_QTY)) > 0.0001) x
UNION ALL SELECT 'LECH_CAP_301' KIEM_TRA, COUNT(*) SO_LOI FROM WMS_INSTOCK_M h WHERE h.INSTOCK_TYPE = 'D' AND ABS((SELECT SUM(IN_QTY) FROM WMS_TRANS_D WHERE SRC_NO = h.INSTOCK_NO) - (SELECT SUM(OUT_QTY) FROM WMS_TRANS_D WHERE SRC_NO = h.SOURCE_NO)) > 0.0001;

-- THONG KE phan bo
SELECT ORG_ID, COUNT(*) SO_PHIEU, ROUND(100 * RATIO_TO_REPORT(COUNT(*)) OVER (), 1) PHAN_TRAM
  FROM WMS_TRANS_M GROUP BY ORG_ID ORDER BY ORG_ID;
SELECT SUBSTR(SRC_NO, 1, 4) NGUON, TRANS_TYPE, INOUT_PZ, OPERATE_TYPE, COUNT(*) SO_PHIEU,
       COUNT(SAP_VOUCHER) CO_SAP_VOUCHER, COUNT(DEPT_NO) CO_DEPT, COUNT(COST_CENTER) CO_COST_CENTER
  FROM WMS_TRANS_M GROUP BY SUBSTR(SRC_NO, 1, 4), TRANS_TYPE, INOUT_PZ, OPERATE_TYPE ORDER BY 1, 2, 3, 4;


-- #####################################################################
-- NGUỒN: mock-roll-cases.sql
-- #####################################################################
-- =====================================================================
-- Quản lý theo cuộn (WMS 2027): tạo bảng + nạp case 1-7 vào MES_TEST (MOCK)
-- Chạy SAU mock-test-data.sql. Chạy lại được: chỉ xoá dữ liệu demo của chính nó
-- (mã liệu 4040100514, chứng từ *-DEMO-*, phiếu nhận SL100017100722).
-- Theo tài liệu thiết kế bản 07/12. Bảng/giá trị ghi [GIẢ ĐỊNH] KHÔNG lấy từ định nghĩa thật.
-- Các bảng thiết kế mới + T_WMS_TRANSCONFIG bị DROP và tạo lại mỗi lần chạy.
-- ORG_ID=4001, STOC_NO=4001 theo tài liệu; mã lô/kệ/phiếu là minh hoạ.
-- =====================================================================
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
ALTER SESSION SET CURRENT_SCHEMA = MES_TEST;
SET SERVEROUTPUT ON SIZE UNLIMITED FEEDBACK OFF LINESIZE 200

-- ---------- 1. Bảng hiện có nhưng thiếu trong mock ----------
-- T_WMS_TRANSCONFIG: cấu trúc THẬT theo tài liệu thiết kế 07/12 (3 cột).
DROP TABLE IF EXISTS T_WMS_TRANSCONFIG PURGE;
CREATE TABLE T_WMS_TRANSCONFIG (
  CODE_NO VARCHAR2(10) NOT NULL PRIMARY KEY, TCODE_NO VARCHAR2(10), IS_OPEN VARCHAR2(2));
-- Các bảng dưới: cột [GIẢ ĐỊNH], chỉ đủ để chạy case; phải đối chiếu DB thật.
CREATE TABLE IF NOT EXISTS WMS_RCPT_M (
  CHK_NO VARCHAR2(20) PRIMARY KEY, ORG_ID VARCHAR2(20) NOT NULL, STOC_NO VARCHAR2(30), RCPT_DATE DATE);
CREATE TABLE IF NOT EXISTS WMS_RCPT_D (
  CHK_NO VARCHAR2(20), CHK_SEQ NUMBER(6,1), ITEM_NO VARCHAR2(30), BATCH_NO VARCHAR2(20),
  PR_UNIT VARCHAR2(8), RCPT_QTY NUMBER(20,6), PRIMARY KEY (CHK_NO, CHK_SEQ));
CREATE TABLE IF NOT EXISTS WMS_RCPT_LABLE (
  LABLE_ID VARCHAR2(20) PRIMARY KEY, CHK_NO VARCHAR2(20), CHK_SEQ NUMBER(6,1),
  LABLE_SEQ NUMBER, LABLE_TOTAL NUMBER, LABLE_QTY NUMBER(20,6));
CREATE TABLE IF NOT EXISTS WMS_STOC_M (
  ORG_ID VARCHAR2(20), STOC_NO VARCHAR2(30), ITEM_NO VARCHAR2(30),
  IN_QTY NUMBER(20,6), OUT_QTY NUMBER(20,6), STOC_QTY NUMBER(20,6),
  PRIMARY KEY (ORG_ID, STOC_NO, ITEM_NO));
CREATE TABLE IF NOT EXISTS WMS_STOC_BATCH (
  ORG_ID VARCHAR2(20), STOC_NO VARCHAR2(30), ITEM_NO VARCHAR2(30), BATCH_NO VARCHAR2(20),
  IN_QTY NUMBER(20,6), OUT_QTY NUMBER(20,6), STOC_QTY NUMBER(20,6),
  PRIMARY KEY (ORG_ID, STOC_NO, ITEM_NO, BATCH_NO));

-- ---------- 2. Bảng mới theo tài liệu thiết kế 07/12 ----------
-- Chỉ chứa dữ liệu demo nên tạo lại mỗi lần chạy, để luôn khớp bản thiết kế mới nhất.
DROP TABLE IF EXISTS WMS_STOC_LABEL PURGE;
DROP TABLE IF EXISTS WMS_RELABEL_LOG PURGE;
DROP TABLE IF EXISTS WMS_LABEL_CUTOFF PURGE;
DROP TABLE IF EXISTS WMS_PICK_TASK_M PURGE;
DROP TABLE IF EXISTS WMS_PICK_TASK_D PURGE;
DROP TABLE IF EXISTS WMS_CUT_TASK PURGE;
DROP TABLE IF EXISTS WMS_PUTAWAY_TASK PURGE;
DROP TABLE IF EXISTS WMS_HANDOVER_SIGN PURGE;

CREATE TABLE WMS_STOC_LABEL (
  LABLE_ID VARCHAR2(20) PRIMARY KEY, ORG_ID VARCHAR2(20) NOT NULL, STOC_NO VARCHAR2(30) NOT NULL,
  ITEM_NO VARCHAR2(30) NOT NULL, BATCH_NO VARCHAR2(20) NOT NULL, LOCATION_CODE VARCHAR2(20) NOT NULL,
  WORK_ZONE VARCHAR2(10) CHECK (WORK_ZONE IN ('CUT','DONE')),
  PR_UNIT VARCHAR2(8) NOT NULL, INITIAL_QTY NUMBER(20,6) NOT NULL,
  REMAIN_QTY NUMBER(20,6) NOT NULL CHECK (REMAIN_QTY >= 0), RCPT_DATE DATE NOT NULL,
  SOURCE_TYPE VARCHAR2(8) NOT NULL CHECK (SOURCE_TYPE IN ('SCM','RELABEL','CUT','RETURN')),
  PARENT_LABLE_ID VARCHAR2(20), CHK_NO VARCHAR2(20), CHK_SEQ NUMBER(6,1),
  STATUS VARCHAR2(10) NOT NULL CHECK (STATUS IN ('AVAILABLE','LOCKED','ISSUED','BLOCKED','EMPTY')),
  LOCK_REF VARCHAR2(20), LAST_SRC_NO VARCHAR2(20),
  INSERT_USER VARCHAR2(20), INSERT_DATE DATE, LAST_USER VARCHAR2(20), LAST_DATE DATE);
CREATE INDEX IX_STOC_LABEL_FIFO ON WMS_STOC_LABEL (ORG_ID, STOC_NO, ITEM_NO, STATUS, RCPT_DATE);
CREATE INDEX IX_STOC_LABEL_LOC ON WMS_STOC_LABEL (ORG_ID, STOC_NO, ITEM_NO, BATCH_NO, LOCATION_CODE);

CREATE TABLE WMS_RELABEL_LOG (
  RELABEL_ID VARCHAR2(20) PRIMARY KEY, ORG_ID VARCHAR2(20) NOT NULL, STOC_NO VARCHAR2(30) NOT NULL,
  OLD_LABLE_ID VARCHAR2(20) NOT NULL, NEW_LABLE_ID VARCHAR2(20) NOT NULL, ITEM_NO VARCHAR2(30) NOT NULL,
  BATCH_NO VARCHAR2(20) NOT NULL, LOCATION_CODE VARCHAR2(20) NOT NULL, QTY NUMBER(20,6) NOT NULL,
  OLD_REMAIN_BEFORE NUMBER(20,6) NOT NULL, OLD_REMAIN_AFTER NUMBER(20,6) NOT NULL,
  STATUS VARCHAR2(2) NOT NULL CHECK (STATUS IN ('OK','CX')), DEVICE_ID VARCHAR2(30),
  INSERT_USER VARCHAR2(20) NOT NULL, INSERT_DATE DATE NOT NULL,
  CHECK (QTY > 0 AND QTY <= OLD_REMAIN_BEFORE));

CREATE TABLE WMS_LABEL_CUTOFF (
  ORG_ID VARCHAR2(20), STOC_NO VARCHAR2(30), ITEM_GROUP VARCHAR2(20), CUTOFF_DATE DATE NOT NULL,
  RELABEL_DONE VARCHAR2(1) NOT NULL CHECK (RELABEL_DONE IN ('Y','N')),
  INSERT_USER VARCHAR2(20), INSERT_DATE DATE, LAST_DATE DATE,
  PRIMARY KEY (ORG_ID, STOC_NO, ITEM_GROUP));

CREATE TABLE WMS_PICK_TASK_M (
  TASK_NO VARCHAR2(20) PRIMARY KEY, ORG_ID VARCHAR2(20) NOT NULL, STOC_NO VARCHAR2(30) NOT NULL,
  WAVE_NO VARCHAR2(20), WAVE_TIME DATE NOT NULL, ITEM_GROUP VARCHAR2(20), ASSIGN_USER VARCHAR2(20),
  STATUS VARCHAR2(2) NOT NULL CHECK (STATUS IN ('0','1','2','3','9')),
  START_TIME DATE, FINISH_TIME DATE,
  INSERT_USER VARCHAR2(20), INSERT_DATE DATE, LAST_USER VARCHAR2(20), LAST_DATE DATE);

CREATE TABLE WMS_PICK_TASK_D (
  TASK_NO VARCHAR2(20) NOT NULL, TASK_SEQ NUMBER(6) NOT NULL, PICK_NO VARCHAR2(20) NOT NULL,
  PICK_SEQ NUMBER(15) NOT NULL, ITEM_NO VARCHAR2(30) NOT NULL, BATCH_NO VARCHAR2(20) NOT NULL,
  LOCATION_CODE VARCHAR2(20) NOT NULL, LABLE_ID VARCHAR2(20), PLAN_QTY NUMBER(20,6) NOT NULL,
  CUT_FLAG VARCHAR2(1) NOT NULL CHECK (CUT_FLAG IN ('Y','N')), PICK_ORDER NUMBER(6),
  PICKED_QTY NUMBER(20,6), SCAN_TIME DATE,
  STATUS VARCHAR2(2) NOT NULL CHECK (STATUS IN ('0','1','2','3','9')),
  ISSUE_NO VARCHAR2(20), ISSUE_SEQ NUMBER(15), INSERT_DATE DATE, LAST_DATE DATE,
  PRIMARY KEY (TASK_NO, TASK_SEQ));

CREATE TABLE WMS_CUT_TASK (
  CUT_NO VARCHAR2(20) PRIMARY KEY, ORG_ID VARCHAR2(20) NOT NULL, STOC_NO VARCHAR2(30) NOT NULL,
  TASK_NO VARCHAR2(20) NOT NULL, TASK_SEQ NUMBER(6) NOT NULL, LABLE_ID VARCHAR2(20) NOT NULL,
  ITEM_NO VARCHAR2(30) NOT NULL, BATCH_NO VARCHAR2(20) NOT NULL, BEFORE_QTY NUMBER(20,6) NOT NULL,
  CUT_QTY NUMBER(20,6) NOT NULL, ACTUAL_CUT_QTY NUMBER(20,6), REMAIN_QTY NUMBER(20,6),
  DIFF_QTY NUMBER(20,6), OUT_LABLE_ID VARCHAR2(20), CUT_USER VARCHAR2(20), CUT_TIME DATE,
  DEVICE_ID VARCHAR2(30), STATUS VARCHAR2(2) NOT NULL CHECK (STATUS IN ('0','1','2','9')),
  INSERT_DATE DATE, LAST_DATE DATE);

CREATE TABLE WMS_PUTAWAY_TASK (
  PUTAWAY_NO VARCHAR2(20) PRIMARY KEY, ORG_ID VARCHAR2(20) NOT NULL, STOC_NO VARCHAR2(30) NOT NULL,
  SRC_TYPE VARCHAR2(8) NOT NULL CHECK (SRC_TYPE IN ('QIP','CUT','RETURN')), SRC_NO VARCHAR2(20),
  BATCH_REF VARCHAR2(50), LABLE_ID VARCHAR2(20) NOT NULL, ITEM_NO VARCHAR2(30) NOT NULL,
  BATCH_NO VARCHAR2(20) NOT NULL, QTY NUMBER(20,6) NOT NULL,
  AREA_TYPE VARCHAR2(8) NOT NULL CHECK (AREA_TYPE IN ('NORMAL','REJECT')),
  SUGGEST_LOCATION VARCHAR2(20), ACTUAL_LOCATION VARCHAR2(20), ASSIGN_USER VARCHAR2(20),
  FINISH_TIME DATE, STATUS VARCHAR2(2) NOT NULL CHECK (STATUS IN ('0','1','9')),
  INSERT_DATE DATE, LAST_DATE DATE);

CREATE TABLE WMS_HANDOVER_SIGN (
  SIGN_NO VARCHAR2(20) PRIMARY KEY, ORG_ID VARCHAR2(20) NOT NULL, ISSUE_NO VARCHAR2(20) NOT NULL,
  TASK_NO VARCHAR2(20), GIVE_USER VARCHAR2(20) NOT NULL, RECV_USER VARCHAR2(20) NOT NULL,
  RECV_DEPT VARCHAR2(20) NOT NULL, RESULT VARCHAR2(2) NOT NULL CHECK (RESULT IN ('OK','DF')),
  SIGN_TIME DATE NOT NULL, SIGN_FILE VARCHAR2(200), DEVICE_ID VARCHAR2(30), NOTE VARCHAR2(300),
  INSERT_DATE DATE);

DECLARE
  PROCEDURE add_col(p_sql VARCHAR2) IS
    e_exists EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_exists, -1430);
  BEGIN
    EXECUTE IMMEDIATE p_sql;
  EXCEPTION WHEN e_exists THEN NULL;
  END;
BEGIN
  add_col('ALTER TABLE WMS_ISSUE_D ADD (LABLE_ID VARCHAR2(20))');
  add_col('ALTER TABLE WMS_TRANS_D ADD (LABLE_ID VARCHAR2(20))');
  add_col('ALTER TABLE WMS_STOC_LOCATION ADD (LOCK_QTY NUMBER(20,6))');
END;
/

-- ---------- 3. Nạp case 1-7, đối chiếu sau mỗi case ----------
DECLARE
  c_org  CONSTANT VARCHAR2(4)  := '4001';
  c_wh   CONSTANT VARCHAR2(4)  := '4001';
  c_item CONSTANT VARCHAR2(10) := '4040100514';
  c_user CONSTANT VARCHAR2(10) := 'DEMO';

  PROCEDURE check_case(p_case VARCHAR2) IS
    v_bad NUMBER := 0;
  BEGIN
    DBMS_OUTPUT.PUT_LINE('--- ' || p_case);
    FOR r IN (
      SELECT NVL(s.BATCH_NO, l.BATCH_NO) batch_no, NVL(s.SHELF_NO, l.LOCATION_CODE) shelf,
             NVL(s.STOC_QTY, 0) stoc, NVL(l.q, 0) roll
      FROM (SELECT * FROM WMS_STOC_LOCATION WHERE ORG_ID = c_org AND STOC_NO = c_wh AND ITEM_NO = c_item) s
      FULL OUTER JOIN (
        SELECT BATCH_NO, LOCATION_CODE, SUM(REMAIN_QTY) q FROM WMS_STOC_LABEL
        WHERE ORG_ID = c_org AND STOC_NO = c_wh AND ITEM_NO = c_item
          AND STATUS IN ('AVAILABLE','LOCKED','BLOCKED')
        GROUP BY BATCH_NO, LOCATION_CODE) l
      ON l.BATCH_NO = s.BATCH_NO AND l.LOCATION_CODE = s.SHELF_NO
      ORDER BY 1, 2)
    LOOP
      DBMS_OUTPUT.PUT_LINE('  ' || r.batch_no || ' ' || r.shelf || '  ton=' || r.stoc ||
                           '  cuon=' || r.roll || '  nhan_cu=' || (r.stoc - r.roll));
      IF r.stoc - r.roll < 0 THEN v_bad := v_bad + 1; END IF;
    END LOOP;
    -- Tổng tồn theo mã / lô / vị trí phải bằng nhau
    FOR r IN (
      SELECT (SELECT NVL(SUM(STOC_QTY),0) FROM WMS_STOC_M WHERE ITEM_NO = c_item) m,
             (SELECT NVL(SUM(STOC_QTY),0) FROM WMS_STOC_BATCH WHERE ITEM_NO = c_item) b,
             (SELECT NVL(SUM(STOC_QTY),0) FROM WMS_STOC_LOCATION WHERE ITEM_NO = c_item) l FROM DUAL)
    LOOP
      IF r.m <> r.l OR r.b <> r.l THEN v_bad := v_bad + 1; END IF;
      DBMS_OUTPUT.PUT_LINE('  tong: STOC_M=' || r.m || ' STOC_BATCH=' || r.b || ' STOC_LOCATION=' || r.l);
    END LOOP;
    IF v_bad > 0 THEN RAISE_APPLICATION_ERROR(-20001, 'Lech ton o ' || p_case); END IF;
  END;

  -- Cộng/trừ tồn ở cả 3 mức (p_qty > 0 nhập, < 0 xuất)
  PROCEDURE move_stock(p_batch VARCHAR2, p_shelf VARCHAR2, p_qty NUMBER, p_date DATE) IS
    v_in NUMBER := GREATEST(p_qty, 0);
    v_out NUMBER := GREATEST(-p_qty, 0);
  BEGIN
    MERGE INTO WMS_STOC_LOCATION t USING DUAL
      ON (t.ORG_ID = c_org AND t.STOC_NO = c_wh AND t.ITEM_NO = c_item AND t.BATCH_NO = p_batch AND t.SHELF_NO = p_shelf)
      WHEN MATCHED THEN UPDATE SET t.STOC_QTY = t.STOC_QTY + p_qty, t.LAST_DATE = p_date
      WHEN NOT MATCHED THEN INSERT (ORG_ID, STOC_NO, ITEM_NO, BATCH_NO, SHELF_NO, STOC_QTY, INSERT_DATE, LAST_DATE, LOCK_QTY)
        VALUES (c_org, c_wh, c_item, p_batch, p_shelf, p_qty, p_date, p_date, 0);
    MERGE INTO WMS_STOC_BATCH t USING DUAL
      ON (t.ORG_ID = c_org AND t.STOC_NO = c_wh AND t.ITEM_NO = c_item AND t.BATCH_NO = p_batch)
      WHEN MATCHED THEN UPDATE SET t.IN_QTY = t.IN_QTY + v_in, t.OUT_QTY = t.OUT_QTY + v_out, t.STOC_QTY = t.STOC_QTY + p_qty
      WHEN NOT MATCHED THEN INSERT VALUES (c_org, c_wh, c_item, p_batch, v_in, v_out, p_qty);
    MERGE INTO WMS_STOC_M t USING DUAL
      ON (t.ORG_ID = c_org AND t.STOC_NO = c_wh AND t.ITEM_NO = c_item)
      WHEN MATCHED THEN UPDATE SET t.IN_QTY = t.IN_QTY + v_in, t.OUT_QTY = t.OUT_QTY + v_out, t.STOC_QTY = t.STOC_QTY + p_qty
      WHEN NOT MATCHED THEN INSERT VALUES (c_org, c_wh, c_item, v_in, v_out, p_qty);
  END;

  PROCEDURE issue_head(p_no VARCHAR2, p_type VARCHAR2, p_src VARCHAR2, p_trans VARCHAR2, p_date DATE, p_in_org VARCHAR2 DEFAULT NULL) IS
  BEGIN
    INSERT INTO WMS_ISSUE_M (ISSUE_NO, ORG_ID, STOC_NO, ISSUE_TYPE, ISSUE_DATE, SOURCE_NO, TRANS_TYPE, STATUS,
                             INSERT_USER, INSERT_DATE, LAST_DATE, CREATE_TYPE, IN_ORG_ID)
    VALUES (p_no, c_org, c_wh, p_type, p_date, p_src, p_trans, '7', c_user, p_date, p_date, 'B', p_in_org);
    INSERT INTO WMS_TRANS_M (TRANS_NO, ORG_ID, STOC_NO, TRANS_DATE, TRANS_TYPE, SRC_NO, INOUT_PZ, INSERT_USER, INSERT_DATE)
    VALUES ('T' || p_no, c_org, c_wh, p_date, p_trans, p_no, 'OUT', c_user, p_date);
    INSERT INTO WMS_TO_SAP_LIST (INTERFACE_NO, GUID, SOURCE_NO, TRANS_TYPE, CREATE_DATE, IS_SYNC)
    VALUES ('DEMO', 'G-' || p_no, p_no, p_trans, p_date, 'N');
  END;

  PROCEDURE issue_line(p_no VARCHAR2, p_seq NUMBER, p_src VARCHAR2, p_src_seq NUMBER, p_batch VARCHAR2,
                       p_shelf VARCHAR2, p_qty NUMBER, p_date DATE, p_lable VARCHAR2 DEFAULT NULL) IS
  BEGIN
    INSERT INTO WMS_ISSUE_D (ISSUE_NO, ISSUE_SEQ, ORG_ID, STOC_NO, SOURCE_NO, SOURCE_SEQ, ITEM_NO, PR_UNIT,
                             BATCH_NO, LOCATION_CODE, OV_QTY, INSERT_DATE, LAST_DATE, LABLE_ID)
    VALUES (p_no, p_seq, c_org, c_wh, p_src, p_src_seq, c_item, 'YD', p_batch, p_shelf, p_qty, p_date, p_date, p_lable);
    INSERT INTO WMS_TRANS_D (TRANS_NO, TRANS_SEQ, ORG_ID, STOC_NO, BATCH_NO, SRC_NO, SRC_SEQ, ITEM_NO, UNIT,
                             TRANS_QTY, OUT_QTY, LOCATION_CODE, INOUT_PZ, INSERT_DATE, LAST_DATE, LABLE_ID)
    VALUES ('T' || p_no, p_seq, c_org, c_wh, p_batch, p_no, p_seq, c_item, 'YD',
            p_qty, p_qty, p_shelf, 'OUT', p_date, p_date, p_lable);
    move_stock(p_batch, p_shelf, -p_qty, p_date);
    IF p_lable IS NOT NULL THEN
      UPDATE WMS_STOC_LABEL
         SET REMAIN_QTY = REMAIN_QTY - p_qty,
             STATUS = CASE WHEN REMAIN_QTY - p_qty = 0 THEN 'ISSUED' ELSE 'AVAILABLE' END,
             LOCK_REF = NULL, LAST_SRC_NO = p_no, LAST_DATE = p_date
       WHERE LABLE_ID = p_lable;
    END IF;
  END;

  PROCEDURE pick(p_no VARCHAR2, p_trans VARCHAR2, p_qty NUMBER, p_date DATE) IS
  BEGIN
    INSERT INTO WMS_PICK_M (PICK_NO, ORG_ID, STOC_NO, PICK_TYPE, TRANS_TYPE, REQ_DATE, STATUS, INSERT_USER, INSERT_DATE, LAST_DATE, INTERFACE_NO)
    VALUES (p_no, c_org, c_wh, '1', p_trans, p_date, '7', c_user, p_date, p_date, 'DEMO');
    INSERT INTO WMS_PICK_D (PICK_NO, PICK_SEQ, ITEM_NO, REQ_QTY, ALLOW_QTY, FINISH_QTY, INSERT_USER, INSERT_DATE, LAST_DATE)
    VALUES (p_no, 1, c_item, p_qty, p_qty, p_qty, c_user, p_date, p_date);
  END;

  PROCEDURE roll(p_id VARCHAR2, p_batch VARCHAR2, p_shelf VARCHAR2, p_qty NUMBER, p_rcpt DATE,
                 p_type VARCHAR2, p_parent VARCHAR2, p_date DATE) IS
  BEGIN
    INSERT INTO WMS_STOC_LABEL (LABLE_ID, ORG_ID, STOC_NO, ITEM_NO, BATCH_NO, LOCATION_CODE, PR_UNIT,
                                INITIAL_QTY, REMAIN_QTY, RCPT_DATE, SOURCE_TYPE, PARENT_LABLE_ID, STATUS, INSERT_USER, INSERT_DATE)
    VALUES (p_id, c_org, c_wh, c_item, p_batch, p_shelf, 'YD', p_qty, p_qty, p_rcpt, p_type, p_parent, 'AVAILABLE', c_user, p_date);
  END;
BEGIN
  -- Dọn dữ liệu demo cũ
  DELETE FROM WMS_PUTAWAY_TASK WHERE PUTAWAY_NO LIKE '%-DEMO-%';
  DELETE FROM WMS_CUT_TASK WHERE CUT_NO LIKE '%-DEMO-%';
  DELETE FROM WMS_RELABEL_LOG WHERE ITEM_NO = c_item;
  DELETE FROM WMS_STOC_LABEL WHERE ITEM_NO = c_item;
  DELETE FROM WMS_LABEL_CUTOFF WHERE ORG_ID = c_org AND STOC_NO = c_wh;
  DELETE FROM WMS_STOC_LOCATION WHERE ITEM_NO = c_item;
  DELETE FROM WMS_STOC_BATCH WHERE ITEM_NO = c_item;
  DELETE FROM WMS_STOC_M WHERE ITEM_NO = c_item;
  DELETE FROM WMS_ISSUE_SALEORDER WHERE ISSUE_NO LIKE 'OUTH-DEMO-%';
  DELETE FROM WMS_ISSUE_D WHERE ISSUE_NO LIKE 'OUTH-DEMO-%';
  DELETE FROM WMS_ISSUE_M WHERE ISSUE_NO LIKE 'OUTH-DEMO-%';
  DELETE FROM WMS_TRANS_D WHERE TRANS_NO LIKE 'T%-DEMO-%';
  DELETE FROM WMS_TRANS_M WHERE TRANS_NO LIKE 'T%-DEMO-%';
  DELETE FROM WMS_TO_SAP_LIST WHERE GUID LIKE 'G-%-DEMO-%';
  DELETE FROM WMS_PICK_D WHERE PICK_NO LIKE '%-DEMO-%' AND ITEM_NO = c_item;
  DELETE FROM WMS_PICK_M WHERE PICK_NO LIKE '%-DEMO-%' AND INTERFACE_NO = 'DEMO';
  DELETE FROM WMS_RCPT_LABLE WHERE CHK_NO IN ('SL100017100722','RC-DEMO-L01','RC-DEMO-L02');
  DELETE FROM WMS_RCPT_D WHERE CHK_NO IN ('SL100017100722','RC-DEMO-L01','RC-DEMO-L02');
  DELETE FROM WMS_RCPT_M WHERE CHK_NO IN ('SL100017100722','RC-DEMO-L01','RC-DEMO-L02');

  -- Danh mục kho/kệ cho case
  MERGE INTO MMS_WAREHOUSE_MANAGE t USING DUAL ON (t.ORG_ID = c_org AND t.WAREHOUSE_CODE = c_wh)
    WHEN NOT MATCHED THEN INSERT (ORG_ID, WAREHOUSE_CODE, WAREHOUSE_NAME) VALUES (c_org, c_wh, '[DEMO] Kho vải 4001');
  FOR s IN (SELECT COLUMN_VALUE loc FROM TABLE(SYS.ODCIVARCHAR2LIST('A-01-01','A-02-01','B-01-01'))) LOOP
    MERGE INTO MMS_WAREHOUSE_SHELF_MANAGE t USING DUAL
      ON (t.ORG_ID = c_org AND t.WAREHOUSE_CODE = c_wh AND t.LOCATION_CODE = s.loc)
      WHEN NOT MATCHED THEN INSERT (ORG_ID, WAREHOUSE_CODE, LOCATION_CODE) VALUES (c_org, c_wh, s.loc);
  END LOOP;
  -- Cặp mã theo tài liệu (261/262, 541/542, 201/202; 301, 309 tắt). Z51: [GIẢ ĐỊNH] mở, chưa rõ mã đảo.
  INSERT INTO T_WMS_TRANSCONFIG VALUES ('261', '262', 'Y');
  INSERT INTO T_WMS_TRANSCONFIG VALUES ('541', '542', 'Y');
  INSERT INTO T_WMS_TRANSCONFIG VALUES ('201', '202', 'Y');
  INSERT INTO T_WMS_TRANSCONFIG VALUES ('301', NULL, 'N');
  INSERT INTO T_WMS_TRANSCONFIG VALUES ('309', NULL, 'N');
  INSERT INTO T_WMS_TRANSCONFIG VALUES ('Z51', NULL, 'Y');

  -- CASE 1: tem bản sao (12.076 hiểu là mười hai nghìn không trăm bảy mươi sáu YD)
  INSERT INTO WMS_RCPT_M VALUES ('SL100017100722', c_org, c_wh, NULL);
  INSERT INTO WMS_RCPT_D VALUES ('SL100017100722', 10, NULL, NULL, 'YD', 12076);
  INSERT INTO WMS_RCPT_LABLE
    SELECT 'OLD-SL722-' || LPAD(LEVEL, 2, '0'), 'SL100017100722', 10, LEVEL, 60, 12076 FROM DUAL CONNECT BY LEVEL <= 60;
  FOR r IN (SELECT 'L01' b, 'A-01-01' s, 520 q, DATE '2026-10-15' d FROM DUAL UNION ALL
            SELECT 'L02', 'A-02-01', 300, DATE '2026-11-20' FROM DUAL) LOOP
    INSERT INTO WMS_RCPT_M VALUES ('RC-DEMO-' || r.b, c_org, c_wh, r.d);
    INSERT INTO WMS_RCPT_D VALUES ('RC-DEMO-' || r.b, 1, c_item, r.b, 'YD', r.q);
    INSERT INTO WMS_RCPT_LABLE VALUES ('OLD-DEMO-' || r.b, 'RC-DEMO-' || r.b, 1, 1, 1, r.q);
    move_stock(r.b, r.s, r.q, r.d);
  END LOOP;
  check_case('Case 1: ton dau');

  -- CASE 2: phát nội bộ 261
  pick('C-DEMO-01', '261', 200, DATE '2026-12-08');
  issue_head('OUTH-DEMO-01', 'A', 'C-DEMO-01', '261', DATE '2026-12-08');
  issue_line('OUTH-DEMO-01', 1, 'C-DEMO-01', 1, 'L01', 'A-01-01', 200, DATE '2026-12-08');
  check_case('Case 2: phat 200 tu L01');

  -- CASE 3: cut-off + 3 cuộn SCM
  INSERT INTO WMS_LABEL_CUTOFF VALUES (c_org, c_wh, 'VAI', DATE '2026-12-10', 'N', c_user, DATE '2026-12-10', NULL);
  move_stock('L03', 'B-01-01', 155, DATE '2026-12-10');
  roll('261210107010000101', 'L03', 'B-01-01', 50, DATE '2026-12-10', 'SCM', NULL, DATE '2026-12-10');
  roll('261210107010000102', 'L03', 'B-01-01', 60, DATE '2026-12-10', 'SCM', NULL, DATE '2026-12-10');
  roll('261210107010000103', 'L03', 'B-01-01', 45, DATE '2026-12-10', 'SCM', NULL, DATE '2026-12-10');
  check_case('Case 3: nhap L03');

  -- CASE 4: đổi nhãn 2 cuộn L02 (không phát sinh giao dịch tồn)
  roll('261212400100000001', 'L02', 'A-02-01', 100, DATE '2026-11-20', 'RELABEL', 'OLD-DEMO-L02', DATE '2026-12-12');
  roll('261212400100000002', 'L02', 'A-02-01', 120, DATE '2026-11-20', 'RELABEL', 'OLD-DEMO-L02', DATE '2026-12-12');
  INSERT INTO WMS_RELABEL_LOG VALUES ('RL-DEMO-01', c_org, c_wh, 'OLD-DEMO-L02', '261212400100000001', c_item, 'L02', 'A-02-01', 100, 300, 200, 'OK', NULL, c_user, DATE '2026-12-12');
  INSERT INTO WMS_RELABEL_LOG VALUES ('RL-DEMO-02', c_org, c_wh, 'OLD-DEMO-L02', '261212400100000002', c_item, 'L02', 'A-02-01', 120, 200, 80, 'OK', NULL, c_user, DATE '2026-12-12');
  check_case('Case 4: doi nhan L02');

  -- CASE 5: liên xưởng Z51 = phát theo phiếu lĩnh (ISSUE_TYPE A). Không có SO nên không ghi WMS_ISSUE_SALEORDER.
  -- Quan hệ Z51 <-> PO 45 STO (GS) CHƯA XÁC NHẬN. IN_ORG_ID 4002 là xưởng nhận minh hoạ.
  pick('Z51-DEMO-01', 'Z51', 500, DATE '2026-12-13');
  issue_head('OUTH-DEMO-02', 'A', 'Z51-DEMO-01', 'Z51', DATE '2026-12-13', '4002');
  issue_line('OUTH-DEMO-02', 1, 'Z51-DEMO-01', 1, 'L01', 'A-01-01', 320, DATE '2026-12-13');
  issue_line('OUTH-DEMO-02', 2, 'Z51-DEMO-01', 1, 'L02', 'A-02-01', 80, DATE '2026-12-13');
  issue_line('OUTH-DEMO-02', 3, 'Z51-DEMO-01', 1, 'L02', 'A-02-01', 100, DATE '2026-12-13', '261212400100000001');
  check_case('Case 5: phat lien xuong 500');

  -- CASE 6: trả liệu 30 YD (262), cấp nhãn mới
  roll('261215400100000001', 'L01', 'A-01-01', 30, DATE '2026-10-15', 'RETURN', NULL, DATE '2026-12-15');
  INSERT INTO WMS_TRANS_M (TRANS_NO, ORG_ID, STOC_NO, TRANS_DATE, TRANS_TYPE, SRC_NO, INOUT_PZ, INSERT_USER, INSERT_DATE)
  VALUES ('TR-DEMO-01', c_org, c_wh, DATE '2026-12-15', '262', 'OUTH-DEMO-01', 'IN', c_user, DATE '2026-12-15');
  INSERT INTO WMS_TRANS_D (TRANS_NO, TRANS_SEQ, ORG_ID, STOC_NO, BATCH_NO, SRC_NO, SRC_SEQ, ITEM_NO, UNIT, TRANS_QTY, IN_QTY, LOCATION_CODE, INOUT_PZ, INSERT_DATE, LABLE_ID)
  VALUES ('TR-DEMO-01', 1, c_org, c_wh, 'L01', 'OUTH-DEMO-01', 1, c_item, 'YD', 30, 30, 'A-01-01', 'IN', DATE '2026-12-15', '261215400100000001');
  move_stock('L01', 'A-01-01', 30, DATE '2026-12-15');
  check_case('Case 6: tra 30 ve L01');

  -- GIẢ ĐỊNH của case 7: L01 (30) và L02 (120) đã phát hết ở phiếu trước
  pick('C-DEMO-02', '261', 150, DATE '2026-12-16');
  issue_head('OUTH-DEMO-03', 'A', 'C-DEMO-02', '261', DATE '2026-12-16');
  issue_line('OUTH-DEMO-03', 1, 'C-DEMO-02', 1, 'L01', 'A-01-01', 30, DATE '2026-12-16', '261215400100000001');
  issue_line('OUTH-DEMO-03', 2, 'C-DEMO-02', 1, 'L02', 'A-02-01', 120, DATE '2026-12-16', '261212400100000002');
  UPDATE WMS_LABEL_CUTOFF SET RELABEL_DONE = 'Y', LAST_DATE = DATE '2026-12-16' WHERE ORG_ID = c_org AND STOC_NO = c_wh;
  check_case('Truoc case 7: phat het L01, L02');

  -- CASE 7: tác vụ soạn hàng -> khoá cuộn -> lấy nguyên …101, cắt 50 từ …102 -> phát -> ký -> chờ cất phần thừa
  pick('C-DEMO-03', '261', 100, DATE '2026-12-17');
  INSERT INTO WMS_PICK_TASK_M (TASK_NO, ORG_ID, STOC_NO, WAVE_NO, WAVE_TIME, ITEM_GROUP, ASSIGN_USER, STATUS, INSERT_USER, INSERT_DATE)
  VALUES ('TASK-DEMO-01', c_org, c_wh, 'WAVE-DEMO-01', DATE '2026-12-17' + 8/24, 'VAI', c_user, '0', c_user, DATE '2026-12-17');
  INSERT INTO WMS_PICK_TASK_D (TASK_NO, TASK_SEQ, PICK_NO, PICK_SEQ, ITEM_NO, BATCH_NO, LOCATION_CODE, LABLE_ID, PLAN_QTY, CUT_FLAG, PICK_ORDER, STATUS, INSERT_DATE)
  VALUES ('TASK-DEMO-01', 1, 'C-DEMO-03', 1, c_item, 'L03', 'B-01-01', '261210107010000101', 50, 'N', 1, '0', DATE '2026-12-17');
  INSERT INTO WMS_PICK_TASK_D (TASK_NO, TASK_SEQ, PICK_NO, PICK_SEQ, ITEM_NO, BATCH_NO, LOCATION_CODE, LABLE_ID, PLAN_QTY, CUT_FLAG, PICK_ORDER, STATUS, INSERT_DATE)
  VALUES ('TASK-DEMO-01', 2, 'C-DEMO-03', 1, c_item, 'L03', 'B-01-01', '261210107010000102', 50, 'Y', 2, '2', DATE '2026-12-17');
  UPDATE WMS_STOC_LABEL SET STATUS = 'LOCKED', LOCK_REF = 'TASK-DEMO-01'
   WHERE LABLE_ID IN ('261210107010000101', '261210107010000102');
  check_case('Case 7a: tao tac vu, khoa 2 cuon');

  -- Soạn: …101 đến khu hoàn tất, …102 đến khu cắt (LOCATION_CODE giữ B-01-01)
  UPDATE WMS_PICK_TASK_M SET STATUS = '1', START_TIME = DATE '2026-12-17' + 9/24 WHERE TASK_NO = 'TASK-DEMO-01';
  UPDATE WMS_STOC_LABEL SET WORK_ZONE = 'DONE' WHERE LABLE_ID = '261210107010000101';
  UPDATE WMS_STOC_LABEL SET WORK_ZONE = 'CUT' WHERE LABLE_ID = '261210107010000102';
  INSERT INTO WMS_CUT_TASK (CUT_NO, ORG_ID, STOC_NO, TASK_NO, TASK_SEQ, LABLE_ID, ITEM_NO, BATCH_NO, BEFORE_QTY,
                            CUT_QTY, ACTUAL_CUT_QTY, REMAIN_QTY, DIFF_QTY, OUT_LABLE_ID, CUT_USER, CUT_TIME, STATUS, INSERT_DATE)
  VALUES ('CUT-DEMO-01', c_org, c_wh, 'TASK-DEMO-01', 2, '261210107010000102', c_item, 'L03', 60,
          50, 50, 10, 60 - 50 - 10, '261217400100000001', c_user, DATE '2026-12-17' + 10/24, '2', DATE '2026-12-17');

  -- Xác nhận phát (mốc trừ tồn giai đoạn đầu)
  issue_head('OUTH-DEMO-04', 'A', 'C-DEMO-03', '261', DATE '2026-12-17');
  issue_line('OUTH-DEMO-04', 1, 'C-DEMO-03', 1, 'L03', 'B-01-01', 50, DATE '2026-12-17', '261210107010000101');
  issue_line('OUTH-DEMO-04', 2, 'C-DEMO-03', 1, 'L03', 'B-01-01', 50, DATE '2026-12-17', '261210107010000102');
  -- Nhãn A (phần giao 50 YD) ghi vào WMS_STOC_LABEL với STATUS ISSUED; dòng phát mang nhãn A
  INSERT INTO WMS_STOC_LABEL (LABLE_ID, ORG_ID, STOC_NO, ITEM_NO, BATCH_NO, LOCATION_CODE, WORK_ZONE, PR_UNIT,
                              INITIAL_QTY, REMAIN_QTY, RCPT_DATE, SOURCE_TYPE, PARENT_LABLE_ID, STATUS, LAST_SRC_NO, INSERT_USER, INSERT_DATE)
  VALUES ('261217400100000001', c_org, c_wh, c_item, 'L03', 'B-01-01', 'DONE', 'YD',
          50, 0, DATE '2026-12-10', 'CUT', '261210107010000102', 'ISSUED', 'OUTH-DEMO-04', c_user, DATE '2026-12-17');
  UPDATE WMS_ISSUE_D SET LABLE_ID = '261217400100000001' WHERE ISSUE_NO = 'OUTH-DEMO-04' AND ISSUE_SEQ = 2;
  UPDATE WMS_TRANS_D SET LABLE_ID = '261217400100000001' WHERE TRANS_NO = 'TOUTH-DEMO-04' AND TRANS_SEQ = 2;
  UPDATE WMS_PICK_TASK_D SET STATUS = '1', PICKED_QTY = 50, SCAN_TIME = DATE '2026-12-17' + 9.5/24, ISSUE_NO = 'OUTH-DEMO-04', ISSUE_SEQ = 1
   WHERE TASK_NO = 'TASK-DEMO-01' AND TASK_SEQ = 1;
  UPDATE WMS_PICK_TASK_D SET STATUS = '3', PICKED_QTY = 50, SCAN_TIME = DATE '2026-12-17' + 10/24, ISSUE_NO = 'OUTH-DEMO-04', ISSUE_SEQ = 2
   WHERE TASK_NO = 'TASK-DEMO-01' AND TASK_SEQ = 2;
  UPDATE WMS_PICK_TASK_M SET STATUS = '2', FINISH_TIME = DATE '2026-12-17' + 10.5/24 WHERE TASK_NO = 'TASK-DEMO-01';

  -- Ký bàn giao (giai đoạn sau), rồi tác vụ cất phần thừa …102 (10 YD) về kệ, đang chờ
  INSERT INTO WMS_HANDOVER_SIGN (SIGN_NO, ORG_ID, ISSUE_NO, TASK_NO, GIVE_USER, RECV_USER, RECV_DEPT, RESULT, SIGN_TIME, INSERT_DATE)
  VALUES ('SIGN-DEMO-01', c_org, 'OUTH-DEMO-04', 'TASK-DEMO-01', c_user, 'XUONG-DEMO', 'DEPT-DEMO', 'OK', DATE '2026-12-17' + 11/24, DATE '2026-12-17');
  UPDATE WMS_PICK_TASK_M SET STATUS = '3' WHERE TASK_NO = 'TASK-DEMO-01';
  INSERT INTO WMS_PUTAWAY_TASK (PUTAWAY_NO, ORG_ID, STOC_NO, SRC_TYPE, SRC_NO, LABLE_ID, ITEM_NO, BATCH_NO, QTY, AREA_TYPE, SUGGEST_LOCATION, STATUS, INSERT_DATE)
  VALUES ('PA-DEMO-01', c_org, c_wh, 'CUT', 'CUT-DEMO-01', '261210107010000102', c_item, 'L03', 10, 'NORMAL', 'B-01-01', '0', DATE '2026-12-17');
  check_case('Case 7b: cat vai, phat 100');

  -- Mọi phiếu xuất demo phải tra được trong T_WMS_TRANSCONFIG (như WMS_POST_DAL khi post)
  DECLARE v_miss NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_miss FROM WMS_ISSUE_M m
     WHERE m.ISSUE_NO LIKE 'OUTH-DEMO-%'
       AND NOT EXISTS (SELECT 1 FROM T_WMS_TRANSCONFIG c WHERE c.CODE_NO = m.TRANS_TYPE AND c.IS_OPEN = 'Y');
    IF v_miss > 0 THEN RAISE_APPLICATION_ERROR(-20002, v_miss || ' phieu xuat demo khong co trong T_WMS_TRANSCONFIG'); END IF;
    DBMS_OUTPUT.PUT_LINE('--- Phieu xuat demo deu co cau hinh TRANSCONFIG mo');
  END;

  COMMIT;
  DBMS_OUTPUT.PUT_LINE('XONG: da commit.');
END;
/

-- Câu đối chiếu đúng như tài liệu: phải ra 0 dòng
SET FEEDBACK ON
WITH s AS (
    SELECT ORG_ID, STOC_NO, ITEM_NO, BATCH_NO, SHELF_NO AS LOCATION_CODE, STOC_QTY
    FROM WMS_STOC_LOCATION
), l AS (
    SELECT ORG_ID, STOC_NO, ITEM_NO, BATCH_NO, LOCATION_CODE, SUM(REMAIN_QTY) AS ROLL_QTY
    FROM WMS_STOC_LABEL
    WHERE STATUS IN ('AVAILABLE', 'LOCKED', 'BLOCKED')
    GROUP BY ORG_ID, STOC_NO, ITEM_NO, BATCH_NO, LOCATION_CODE
)
SELECT ORG_ID, STOC_NO, ITEM_NO, BATCH_NO, LOCATION_CODE,
       NVL(s.STOC_QTY, 0)                         AS STOC_QTY,
       NVL(l.ROLL_QTY, 0)                         AS ROLL_QTY,
       NVL(s.STOC_QTY, 0) - NVL(l.ROLL_QTY, 0)    AS OLD_REMAIN
FROM s FULL OUTER JOIN l USING (ORG_ID, STOC_NO, ITEM_NO, BATCH_NO, LOCATION_CODE)
WHERE NVL(s.STOC_QTY, 0) - NVL(l.ROLL_QTY, 0) < 0;


-- #####################################################################
-- NGUỒN: mock-issue-sim.sql
-- #####################################################################
-- =====================================================================
-- Giả lập phát liệu: cơ chế hiện tại (LOT) so với sau khi quản lý theo cuộn (ROLL)
-- Chạy SAU mock-test-data.sql và mock-roll-cases.sql (cần bảng *_LABEL, T_WMS_TRANSCONFIG...).
-- Package PKG_ISSUE_SIM ghi dữ liệu thật vào MES_TEST (như một lần phát liệu), nhưng phần
-- so sánh bên dưới luôn ROLLBACK về savepoint. Chỉ phần dựng kịch bản (mã liệu 4040100777) được commit.
-- Quy tắc LOT lấy từ mô tả phát liệu FIFO theo lô; quy tắc ROLL theo case 5/7 của tài liệu thiết kế.
-- Ngày nhận đầu tiên của lô: MIN(WMS_RCPT_M.RCPT_DATE) và MIN(WMS_STOC_LABEL.RCPT_DATE) [GIẢ ĐỊNH:
-- WMS_RCPT_LABLE trong mock không có cột ngày/lô].
-- =====================================================================
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
ALTER SESSION SET CURRENT_SCHEMA = MES_TEST;
SET SERVEROUTPUT ON SIZE UNLIMITED FEEDBACK OFF LINESIZE 200

CREATE OR REPLACE PACKAGE PKG_ISSUE_SIM AS
  -- p_mode: 'LOT' (hiện tại) hoặc 'ROLL' (sau khi quản lý theo cuộn)
  PROCEDURE issue(p_pick_no VARCHAR2, p_issue_no VARCHAR2, p_mode VARCHAR2, p_date DATE);
END PKG_ISSUE_SIM;
/

CREATE OR REPLACE PACKAGE BODY PKG_ISSUE_SIM AS
  g_org   VARCHAR2(20);
  g_stoc  VARCHAR2(30);
  g_no    VARCHAR2(20);
  g_trans VARCHAR2(8);
  g_date  DATE;
  g_seq   NUMBER;

  PROCEDURE take_stock(p_item VARCHAR2, p_batch VARCHAR2, p_shelf VARCHAR2, p_qty NUMBER) IS
    v_left NUMBER;
  BEGIN
    UPDATE WMS_STOC_LOCATION SET STOC_QTY = STOC_QTY - p_qty, LAST_DATE = g_date
     WHERE ORG_ID = g_org AND STOC_NO = g_stoc AND ITEM_NO = p_item AND BATCH_NO = p_batch AND SHELF_NO = p_shelf
     RETURNING STOC_QTY INTO v_left;
    IF v_left < 0 THEN RAISE_APPLICATION_ERROR(-20013, 'Ton am o ' || p_batch || '/' || p_shelf); END IF;
    UPDATE WMS_STOC_BATCH SET STOC_QTY = STOC_QTY - p_qty, OUT_QTY = NVL(OUT_QTY, 0) + p_qty
     WHERE ORG_ID = g_org AND STOC_NO = g_stoc AND ITEM_NO = p_item AND BATCH_NO = p_batch;
    UPDATE WMS_STOC_M SET STOC_QTY = STOC_QTY - p_qty, OUT_QTY = NVL(OUT_QTY, 0) + p_qty
     WHERE ORG_ID = g_org AND STOC_NO = g_stoc AND ITEM_NO = p_item;
  END;

  PROCEDURE add_line(p_item VARCHAR2, p_src_seq NUMBER, p_batch VARCHAR2, p_shelf VARCHAR2,
                     p_qty NUMBER, p_lable VARCHAR2, p_note VARCHAR2) IS
  BEGIN
    g_seq := g_seq + 1;
    INSERT INTO WMS_ISSUE_D (ISSUE_NO, ISSUE_SEQ, ORG_ID, STOC_NO, SOURCE_NO, SOURCE_SEQ, ITEM_NO, PR_UNIT,
                             BATCH_NO, LOCATION_CODE, OV_QTY, INSERT_DATE, LAST_DATE, LABLE_ID)
    VALUES (g_no, g_seq, g_org, g_stoc, NULL, p_src_seq, p_item, 'YD', p_batch, p_shelf, p_qty, g_date, g_date, p_lable);
    INSERT INTO WMS_TRANS_D (TRANS_NO, TRANS_SEQ, ORG_ID, STOC_NO, BATCH_NO, SRC_NO, SRC_SEQ, ITEM_NO, UNIT,
                             TRANS_QTY, OUT_QTY, LOCATION_CODE, INOUT_PZ, INSERT_DATE, LAST_DATE, LABLE_ID)
    VALUES ('T' || g_no, g_seq, g_org, g_stoc, p_batch, g_no, g_seq, p_item, 'YD',
            p_qty, p_qty, p_shelf, 'OUT', g_date, g_date, p_lable);
    take_stock(p_item, p_batch, p_shelf, p_qty);
    DBMS_OUTPUT.PUT_LINE('    dong ' || g_seq || ': ' || RPAD(p_batch, 4) || RPAD(p_shelf, 9) || LPAD(p_qty, 6) ||
                         '  nhan=' || NVL(p_lable, '(nhan cu / theo lo)') || p_note);
  END;

  PROCEDURE issue(p_pick_no VARCHAR2, p_issue_no VARCHAR2, p_mode VARCHAR2, p_date DATE) IS
    v_need NUMBER;
    v_take NUMBER;
    v_old  NUMBER;
    v_n    NUMBER;
  BEGIN
    IF p_mode NOT IN ('LOT', 'ROLL') THEN RAISE_APPLICATION_ERROR(-20010, 'p_mode phai la LOT hoac ROLL'); END IF;
    g_no := p_issue_no; g_date := p_date; g_seq := 0;
    SELECT ORG_ID, STOC_NO, TRANS_TYPE INTO g_org, g_stoc, g_trans FROM WMS_PICK_M WHERE PICK_NO = p_pick_no;

    -- TRANS_TYPE lấy từ phiếu lĩnh, phải là mã chiều xuất đang mở
    SELECT COUNT(*) INTO v_n FROM T_WMS_TRANSCONFIG WHERE CODE_NO = g_trans AND IS_OPEN = 'Y';
    IF g_trans IS NULL OR v_n = 0 THEN
      RAISE_APPLICATION_ERROR(-20011, 'TRANS_TYPE ' || NVL(g_trans, '(rong)') || ' khong co trong T_WMS_TRANSCONFIG (IS_OPEN=Y)');
    END IF;

    INSERT INTO WMS_ISSUE_M (ISSUE_NO, ORG_ID, STOC_NO, ISSUE_TYPE, ISSUE_DATE, SOURCE_NO, TRANS_TYPE, STATUS,
                             INSERT_USER, INSERT_DATE, LAST_DATE, CREATE_TYPE)
    VALUES (g_no, g_org, g_stoc, 'A', g_date, p_pick_no, g_trans, '7', 'SIM', g_date, g_date, 'B');
    INSERT INTO WMS_TRANS_M (TRANS_NO, ORG_ID, STOC_NO, TRANS_DATE, TRANS_TYPE, SRC_NO, INOUT_PZ, INSERT_USER, INSERT_DATE)
    VALUES ('T' || g_no, g_org, g_stoc, g_date, g_trans, g_no, 'OUT', 'SIM', g_date);
    INSERT INTO WMS_TO_SAP_LIST (INTERFACE_NO, GUID, SOURCE_NO, TRANS_TYPE, CREATE_DATE, IS_SYNC)
    VALUES ('SIM', 'G-' || g_no, g_no, g_trans, g_date, 'N');

    FOR ln IN (SELECT PICK_SEQ, ITEM_NO, REQ_QTY - NVL(FINISH_QTY, 0) need
                 FROM WMS_PICK_D WHERE PICK_NO = p_pick_no AND REQ_QTY - NVL(FINISH_QTY, 0) > 0
                ORDER BY PICK_SEQ) LOOP
      v_need := ln.need;
      DBMS_OUTPUT.PUT_LINE('  dong linh ' || ln.PICK_SEQ || ' can ' || v_need);
      -- Lô theo FIFO: ngày nhận ĐẦU TIÊN của lô, rồi BATCH_NO, SHELF_NO
      FOR lot IN (
        SELECT s.BATCH_NO, s.SHELF_NO, s.STOC_QTY, NVL(s.LOCK_QTY, 0) lk
          FROM WMS_STOC_LOCATION s
         WHERE s.ORG_ID = g_org AND s.STOC_NO = g_stoc AND s.ITEM_NO = ln.ITEM_NO AND s.STOC_QTY > 0
         ORDER BY LEAST(
                    NVL((SELECT MIN(m.RCPT_DATE) FROM WMS_RCPT_D d JOIN WMS_RCPT_M m ON m.CHK_NO = d.CHK_NO
                          WHERE d.ITEM_NO = s.ITEM_NO AND d.BATCH_NO = s.BATCH_NO AND m.ORG_ID = s.ORG_ID), DATE '9999-12-31'),
                    NVL((SELECT MIN(l.RCPT_DATE) FROM WMS_STOC_LABEL l
                          WHERE l.ORG_ID = s.ORG_ID AND l.STOC_NO = s.STOC_NO AND l.ITEM_NO = s.ITEM_NO
                            AND l.BATCH_NO = s.BATCH_NO), DATE '9999-12-31')),
                  s.BATCH_NO, s.SHELF_NO
           FOR UPDATE OF s.STOC_QTY) LOOP
        EXIT WHEN v_need <= 0;
        IF p_mode = 'LOT' THEN
          v_take := LEAST(v_need, lot.STOC_QTY - lot.lk);
          IF v_take > 0 THEN
            add_line(ln.ITEM_NO, ln.PICK_SEQ, lot.BATCH_NO, lot.SHELF_NO, v_take, NULL, NULL);
            v_need := v_need - v_take;
          END IF;
        ELSE
          -- Phần nhãn cũ = tồn lô - Σ cuộn còn lại (AVAILABLE/LOCKED/BLOCKED); LOCK_QTY khoá phần nhãn cũ
          SELECT lot.STOC_QTY - NVL(SUM(REMAIN_QTY), 0) INTO v_old FROM WMS_STOC_LABEL
           WHERE ORG_ID = g_org AND STOC_NO = g_stoc AND ITEM_NO = ln.ITEM_NO
             AND BATCH_NO = lot.BATCH_NO AND LOCATION_CODE = lot.SHELF_NO
             AND STATUS IN ('AVAILABLE', 'LOCKED', 'BLOCKED');
          v_take := LEAST(v_need, GREATEST(v_old - lot.lk, 0));
          IF v_take > 0 THEN
            add_line(ln.ITEM_NO, ln.PICK_SEQ, lot.BATCH_NO, lot.SHELF_NO, v_take, NULL, NULL);
            v_need := v_need - v_take;
          END IF;
          FOR r IN (SELECT LABLE_ID, REMAIN_QTY FROM WMS_STOC_LABEL
                     WHERE ORG_ID = g_org AND STOC_NO = g_stoc AND ITEM_NO = ln.ITEM_NO
                       AND BATCH_NO = lot.BATCH_NO AND LOCATION_CODE = lot.SHELF_NO
                       AND STATUS = 'AVAILABLE' AND REMAIN_QTY > 0
                     ORDER BY LABLE_ID FOR UPDATE) LOOP
            EXIT WHEN v_need <= 0;
            v_take := LEAST(v_need, r.REMAIN_QTY);
            add_line(ln.ITEM_NO, ln.PICK_SEQ, lot.BATCH_NO, lot.SHELF_NO, v_take, r.LABLE_ID,
                     CASE WHEN v_take < r.REMAIN_QTY THEN '  <-- CAN CAT (con ' || (r.REMAIN_QTY - v_take) || ')' END);
            UPDATE WMS_STOC_LABEL
               SET REMAIN_QTY = REMAIN_QTY - v_take,
                   STATUS = CASE WHEN REMAIN_QTY - v_take = 0 THEN 'ISSUED' ELSE 'AVAILABLE' END,
                   WORK_ZONE = CASE WHEN REMAIN_QTY - v_take > 0 THEN 'CUT' ELSE WORK_ZONE END,
                   LAST_SRC_NO = g_no, LAST_DATE = g_date
             WHERE LABLE_ID = r.LABLE_ID;
            v_need := v_need - v_take;
          END LOOP;
        END IF;
      END LOOP;
      IF v_need > 0 THEN
        RAISE_APPLICATION_ERROR(-20012, 'Thieu ton ' || ln.ITEM_NO || ': con thieu ' || v_need || ' (khong phat mot phan)');
      END IF;
      UPDATE WMS_PICK_D SET FINISH_QTY = NVL(FINISH_QTY, 0) + ln.need
       WHERE PICK_NO = p_pick_no AND PICK_SEQ = ln.PICK_SEQ;
    END LOOP;
  END issue;
END PKG_ISSUE_SIM;
/
SHOW ERRORS PACKAGE BODY PKG_ISSUE_SIM

-- ---------- Dựng kịch bản (commit): mã liệu 4040100777, kho 4001 ----------
DECLARE
  c_item CONSTANT VARCHAR2(10) := '4040100777';
  PROCEDURE lot(p_batch VARCHAR2, p_shelf VARCHAR2, p_qty NUMBER, p_rcpt DATE) IS
  BEGIN
    INSERT INTO WMS_RCPT_M VALUES ('RC-SIM-' || p_batch, '4001', '4001', p_rcpt);
    INSERT INTO WMS_RCPT_D VALUES ('RC-SIM-' || p_batch, 1, c_item, p_batch, 'YD', p_qty);
    INSERT INTO WMS_STOC_LOCATION (ORG_ID, STOC_NO, ITEM_NO, BATCH_NO, SHELF_NO, STOC_QTY, INSERT_DATE, LAST_DATE, LOCK_QTY)
    VALUES ('4001', '4001', c_item, p_batch, p_shelf, p_qty, p_rcpt, p_rcpt, 0);
    INSERT INTO WMS_STOC_BATCH VALUES ('4001', '4001', c_item, p_batch, p_qty, 0, p_qty);
  END;
  PROCEDURE roll(p_id VARCHAR2, p_batch VARCHAR2, p_shelf VARCHAR2, p_qty NUMBER, p_rcpt DATE, p_type VARCHAR2) IS
  BEGIN
    INSERT INTO WMS_STOC_LABEL (LABLE_ID, ORG_ID, STOC_NO, ITEM_NO, BATCH_NO, LOCATION_CODE, PR_UNIT, INITIAL_QTY,
                                REMAIN_QTY, RCPT_DATE, SOURCE_TYPE, STATUS, INSERT_USER, INSERT_DATE)
    VALUES (p_id, '4001', '4001', c_item, p_batch, p_shelf, 'YD', p_qty, p_qty, p_rcpt, p_type, 'AVAILABLE', 'SIM', p_rcpt);
  END;
BEGIN
  DELETE FROM WMS_ISSUE_D WHERE ISSUE_NO LIKE 'OUTH-SIM-%';
  DELETE FROM WMS_ISSUE_M WHERE ISSUE_NO LIKE 'OUTH-SIM-%';
  DELETE FROM WMS_TRANS_D WHERE TRANS_NO LIKE 'TOUTH-SIM-%';
  DELETE FROM WMS_TRANS_M WHERE TRANS_NO LIKE 'TOUTH-SIM-%';
  DELETE FROM WMS_TO_SAP_LIST WHERE GUID LIKE 'G-OUTH-SIM-%';
  DELETE FROM WMS_PICK_D WHERE PICK_NO LIKE 'P-SIM-%';
  DELETE FROM WMS_PICK_M WHERE PICK_NO LIKE 'P-SIM-%';
  DELETE FROM WMS_STOC_LABEL WHERE ITEM_NO = c_item;
  DELETE FROM WMS_STOC_LOCATION WHERE ITEM_NO = c_item;
  DELETE FROM WMS_STOC_BATCH WHERE ITEM_NO = c_item;
  DELETE FROM WMS_STOC_M WHERE ITEM_NO = c_item;
  DELETE FROM WMS_RCPT_D WHERE CHK_NO LIKE 'RC-SIM-%';
  DELETE FROM WMS_RCPT_M WHERE CHK_NO LIKE 'RC-SIM-%';
  -- S01: 500 = nhãn cũ 300 + 2 cuộn đổi nhãn (120, 80); S02: 400 toàn nhãn cũ; S03: 3 cuộn SCM (155)
  lot('S01', 'A-05-01', 500, DATE '2026-11-01');
  roll('SIM-S01-R1', 'S01', 'A-05-01', 120, DATE '2026-11-01', 'RELABEL');
  roll('SIM-S01-R2', 'S01', 'A-05-01', 80, DATE '2026-11-01', 'RELABEL');
  lot('S02', 'A-05-02', 400, DATE '2026-11-10');
  lot('S03', 'B-05-01', 155, DATE '2026-12-01');
  roll('SIM-S03-R1', 'S03', 'B-05-01', 50, DATE '2026-12-01', 'SCM');
  roll('SIM-S03-R2', 'S03', 'B-05-01', 60, DATE '2026-12-01', 'SCM');
  roll('SIM-S03-R3', 'S03', 'B-05-01', 45, DATE '2026-12-01', 'SCM');
  INSERT INTO WMS_STOC_M VALUES ('4001', '4001', c_item, 1055, 0, 1055);
  -- Ba yêu cầu: A 650 (vượt lô S01), B 380 (cần cắt cuộn), C 1100 (thiếu tồn), D mã biến động tắt
  FOR r IN (SELECT 'P-SIM-A' n, '261' t, 650 q FROM DUAL UNION ALL SELECT 'P-SIM-B', '261', 380 FROM DUAL
            UNION ALL SELECT 'P-SIM-C', '261', 1100 FROM DUAL UNION ALL SELECT 'P-SIM-D', '301', 100 FROM DUAL) LOOP
    INSERT INTO WMS_PICK_M (PICK_NO, ORG_ID, STOC_NO, PICK_TYPE, TRANS_TYPE, REQ_DATE, STATUS, INSERT_USER, INSERT_DATE, LAST_DATE, INTERFACE_NO)
    VALUES (r.n, '4001', '4001', '1', r.t, DATE '2026-12-20', '1', 'SIM', DATE '2026-12-20', DATE '2026-12-20', 'SIM');
    INSERT INTO WMS_PICK_D (PICK_NO, PICK_SEQ, ITEM_NO, REQ_QTY, ALLOW_QTY, FINISH_QTY, INSERT_USER, INSERT_DATE, LAST_DATE)
    VALUES (r.n, 1, c_item, r.q, r.q, 0, 'SIM', DATE '2026-12-20', DATE '2026-12-20');
  END LOOP;
  COMMIT;
END;
/

-- ---------- So sánh: mỗi lần chạy xong đều ROLLBACK về savepoint ----------
DECLARE
  c_item CONSTANT VARCHAR2(10) := '4040100777';
  v_total NUMBER;
  PROCEDURE recon IS
  BEGIN
    FOR r IN (
      SELECT s.BATCH_NO b, s.SHELF_NO sh, s.STOC_QTY q,
             NVL((SELECT SUM(REMAIN_QTY) FROM WMS_STOC_LABEL l WHERE l.ITEM_NO = s.ITEM_NO AND l.BATCH_NO = s.BATCH_NO
                    AND l.LOCATION_CODE = s.SHELF_NO AND l.STATUS IN ('AVAILABLE', 'LOCKED', 'BLOCKED')), 0) roll
        FROM WMS_STOC_LOCATION s WHERE s.ITEM_NO = c_item ORDER BY 1, 2) LOOP
      DBMS_OUTPUT.PUT_LINE('    ton ' || r.b || ' ' || RPAD(r.sh, 9) || 'lo=' || LPAD(r.q, 4) || '  cuon=' || LPAD(r.roll, 4) ||
                           '  nhan_cu=' || LPAD(r.q - r.roll, 4) || CASE WHEN r.q - r.roll < 0 THEN '   <-- LECH (am)' END);
    END LOOP;
  END;
BEGIN
  FOR p IN (SELECT 'P-SIM-A' n, 'A: lĩnh 650 YD' d FROM DUAL UNION ALL SELECT 'P-SIM-B', 'B: lĩnh 380 YD (cuộn bị cắt dở)' FROM DUAL
            UNION ALL SELECT 'P-SIM-C', 'C: lĩnh 1100 YD (tồn chỉ 1055)' FROM DUAL
            UNION ALL SELECT 'P-SIM-D', 'D: lĩnh 100 YD, TRANS_TYPE 301 (đang tắt)' FROM DUAL) LOOP
    DBMS_OUTPUT.PUT_LINE('=== ' || p.d);
    FOR m IN (SELECT 'LOT' md, 'HIEN TAI (theo lo)' tx FROM DUAL UNION ALL SELECT 'ROLL', 'SAU KHI QUAN LY THEO CUON' FROM DUAL) LOOP
      DBMS_OUTPUT.PUT_LINE('  -- ' || m.tx);
      SAVEPOINT sp;
      BEGIN
        PKG_ISSUE_SIM.issue(p.n, 'OUTH-SIM-1', m.md, DATE '2026-12-20');
        recon;
      EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('    LOI: ' || SQLERRM);
      END;
      ROLLBACK TO sp;
    END LOOP;
  END LOOP;
  SELECT SUM(STOC_QTY) INTO v_total FROM WMS_STOC_LOCATION WHERE ITEM_NO = c_item;
  DBMS_OUTPUT.PUT_LINE('=== Sau khi ROLLBACK, ton goc: ' || v_total || ' (phai = 1055)');
END;
/


-- #####################################################################
-- NGUỒN: mock-roll-testseed.sql
-- #####################################################################
-- =====================================================================
-- DỮ LIỆU KIỂM THỬ cho ứng dụng WinForms "phát liệu theo lô -> theo cuộn" (MES_TEST, MOCK)
-- Khác mock-roll-cases.sql (nạp TRẠNG THÁI SAU case 1-7): script này nạp TRẠNG THÁI TRƯỚC từng case,
-- để ứng dụng tự chạy phân bổ / soạn hàng / cắt / phát rồi so với "kết quả mong đợi" (xem
-- mock-roll-testseed.md). Mỗi kịch bản dùng mã liệu riêng (9990000001..17) nên chạy độc lập nhau.
--
-- THỨ TỰ CHẠY: mock-test-data.sql -> mock-roll-cases.sql -> script này.
--   (mock-roll-cases.sql DROP/CREATE lại các bảng cuộn nên xoá mất dữ liệu của script này.)
-- CHẠY LẠI = RESET: xoá sạch dữ liệu của chính nó (mã liệu 99900000xx, kho T*, chứng từ *-TST-*) rồi nạp lại.
-- Tuỳ chọn chế độ cho 'Reset dữ liệu test': đổi c_relabel_roll_wh ở đầu khối PL/SQL ('Y'/'N') cho kho TROLL.
--
-- [GIẢ ĐỊNH] cần chốt với bạn:
--   * T_ITEM_GROUP_MOCK (ITEM_NO -> ITEM_GROUP): DB mock không có bảng danh mục vật tư có nhóm vật tư.
--   * Ngày nhận đầu tiên của lô = MIN(WMS_RCPT_M.RCPT_DATE) nối WMS_RCPT_D theo (STOC_NO, ITEM_NO, BATCH_NO).
--   * Tồn cuộn: STOC_QTY lô = nhãn cũ còn lại + Σ REMAIN_QTY cuộn AVAILABLE/LOCKED/BLOCKED (kể cả cuộn ở khu CUT).
-- =====================================================================
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
ALTER SESSION SET CURRENT_SCHEMA = MES_TEST;
SET SERVEROUTPUT ON SIZE UNLIMITED FEEDBACK OFF LINESIZE 200

CREATE TABLE IF NOT EXISTS T_ITEM_GROUP_MOCK (
  ITEM_NO VARCHAR2(30) PRIMARY KEY, ITEM_GROUP VARCHAR2(20) NOT NULL, ITEM_NAME VARCHAR2(100));

DECLARE
  c_org  CONSTANT VARCHAR2(4)  := '4001';
  c_user CONSTANT VARCHAR2(10) := 'TST';
  -- Chế độ cuộn của kho TROLL / nhóm VAI (đổi 'N' để thử "kho chưa chuyển")
  c_relabel_roll_wh CONSTANT VARCHAR2(1) := 'Y';
  d DATE := DATE '2026-12-16';

  PROCEDURE grp(p_item VARCHAR2, p_group VARCHAR2, p_name VARCHAR2) IS
  BEGIN
    INSERT INTO T_ITEM_GROUP_MOCK VALUES (p_item, p_group, p_name);
  END;

  -- Lô + vị trí: tồn, ngày nhận đầu, cùng phiếu nhận + tem cũ (bản sao theo dòng nhận)
  PROCEDURE lot(p_wh VARCHAR2, p_item VARCHAR2, p_batch VARCHAR2, p_shelf VARCHAR2, p_qty NUMBER, p_rcpt DATE,
                p_lock NUMBER DEFAULT 0) IS
    v_chk VARCHAR2(20) := 'RC-TST-' || SUBSTR(p_item, -2) || p_batch;
  BEGIN
    INSERT INTO WMS_STOC_LOCATION (ORG_ID, STOC_NO, ITEM_NO, BATCH_NO, SHELF_NO, STOC_QTY, INSERT_DATE, LAST_DATE, LOCK_QTY)
    VALUES (c_org, p_wh, p_item, p_batch, p_shelf, p_qty, p_rcpt, p_rcpt, p_lock);
    INSERT INTO WMS_RCPT_M VALUES (v_chk, c_org, p_wh, p_rcpt);
    INSERT INTO WMS_RCPT_D VALUES (v_chk, 1, p_item, p_batch, 'YD', p_qty);
    -- tem cũ: LABLE_QTY = RCPT_QTY cả dòng, lặp trên mọi tem (đúng bản chất tem sao chép)
    INSERT INTO WMS_RCPT_LABLE SELECT 'OLD-' || SUBSTR(v_chk, 4) || '-' || LPAD(LEVEL, 2, '0'), v_chk, 1, LEVEL, 2, p_qty
      FROM DUAL CONNECT BY LEVEL <= 2;
  END;

  -- Cuộn (WMS_STOC_LABEL)
  PROCEDURE roll(p_id VARCHAR2, p_wh VARCHAR2, p_item VARCHAR2, p_batch VARCHAR2, p_shelf VARCHAR2,
                 p_init NUMBER, p_remain NUMBER, p_rcpt DATE, p_status VARCHAR2 DEFAULT 'AVAILABLE',
                 p_zone VARCHAR2 DEFAULT NULL, p_type VARCHAR2 DEFAULT 'SCM', p_lock VARCHAR2 DEFAULT NULL) IS
  BEGIN
    INSERT INTO WMS_STOC_LABEL (LABLE_ID, ORG_ID, STOC_NO, ITEM_NO, BATCH_NO, LOCATION_CODE, WORK_ZONE, PR_UNIT,
                                INITIAL_QTY, REMAIN_QTY, RCPT_DATE, SOURCE_TYPE, STATUS, LOCK_REF, INSERT_USER, INSERT_DATE)
    VALUES (p_id, c_org, p_wh, p_item, p_batch, p_shelf, p_zone, 'YD', p_init, p_remain, p_rcpt, p_type, p_status, p_lock, c_user, p_rcpt);
  END;

  PROCEDURE pk(p_no VARCHAR2, p_wh VARCHAR2, p_type VARCHAR2, p_trans VARCHAR2, p_remark VARCHAR2,
               p_order VARCHAR2 DEFAULT NULL) IS
  BEGIN
    INSERT INTO WMS_PICK_M (PICK_NO, ORG_ID, STOC_NO, PICK_TYPE, DEPT_NO, COST_CENTER, TRANS_TYPE, REQ_DATE, REMARK, STATUS,
                            INSERT_USER, INSERT_DATE, LAST_DATE, INTERFACE_NO, ORDER_NO)
    VALUES (p_no, c_org, p_wh, p_type, 'PP2L21', 'C400040023', p_trans, d, p_remark, '7', c_user, d, d, 'TEST', p_order);
  END;
  PROCEDURE pd(p_no VARCHAR2, p_seq NUMBER, p_item VARCHAR2, p_req NUMBER, p_fin NUMBER DEFAULT 0,
               p_so VARCHAR2 DEFAULT NULL, p_po VARCHAR2 DEFAULT NULL, p_del VARCHAR2 DEFAULT NULL) IS
  BEGIN
    INSERT INTO WMS_PICK_D (PICK_NO, PICK_SEQ, RESERVED_NO, RESERVED_SEQ, ITEM_NO, REQ_QTY, ALLOW_QTY, FINISH_QTY,
                            INSERT_USER, INSERT_DATE, LAST_DATE, COL3, PRODUCTION_ORDER, IS_DELETE)
    VALUES (p_no, p_seq, '29' || SUBSTR(p_no, -4), p_seq, p_item, p_req, p_req, p_fin, c_user, d, d, p_so, p_po, p_del);
  END;
BEGIN
  -- ============ DỌN DỮ LIỆU CŨ CỦA SCRIPT NÀY ============
  DELETE FROM WMS_HANDOVER_SIGN WHERE ISSUE_NO LIKE '%-TST-%' OR SIGN_NO LIKE '%-TST-%';
  DELETE FROM WMS_PUTAWAY_TASK WHERE ITEM_NO LIKE '99900000%';
  DELETE FROM WMS_CUT_TASK WHERE ITEM_NO LIKE '99900000%';
  DELETE FROM WMS_PICK_TASK_D WHERE ITEM_NO LIKE '99900000%' OR TASK_NO LIKE 'TASK-TST-%';
  DELETE FROM WMS_PICK_TASK_M WHERE TASK_NO LIKE 'TASK-TST-%';
  DELETE FROM WMS_RELABEL_LOG WHERE ITEM_NO LIKE '99900000%';
  DELETE FROM WMS_STOC_LABEL WHERE ITEM_NO LIKE '99900000%';
  DELETE FROM WMS_LABEL_CUTOFF WHERE STOC_NO IN ('TLOT','TROLL','TGATE','TMIX','TREC');
  DELETE FROM WMS_TRANS_D WHERE TRANS_NO LIKE 'T%-TST-%' OR ITEM_NO LIKE '99900000%';
  DELETE FROM WMS_TRANS_M WHERE TRANS_NO LIKE 'T%-TST-%';
  DELETE FROM WMS_ISSUE_SALEORDER WHERE ISSUE_NO LIKE '%-TST-%';
  DELETE FROM WMS_ISSUE_D WHERE ISSUE_NO LIKE '%-TST-%' OR ITEM_NO LIKE '99900000%';
  DELETE FROM WMS_ISSUE_M WHERE ISSUE_NO LIKE '%-TST-%';
  DELETE FROM WMS_TO_SAP_LIST WHERE GUID LIKE 'G-%-TST-%';
  DELETE FROM WMS_PICK_D WHERE PICK_NO LIKE '%-TST-%';
  DELETE FROM WMS_PICK_M WHERE PICK_NO LIKE '%-TST-%';
  DELETE FROM WMS_ADJUST_STOC_D WHERE ADJUST_NO LIKE '%-TST-%';
  DELETE FROM WMS_ADJUST_STOC_M WHERE ADJUST_NO LIKE '%-TST-%';
  DELETE FROM WMS_RCPT_LABLE WHERE CHK_NO LIKE 'RC-TST-%';
  DELETE FROM WMS_RCPT_D WHERE CHK_NO LIKE 'RC-TST-%';
  DELETE FROM WMS_RCPT_M WHERE CHK_NO LIKE 'RC-TST-%';
  DELETE FROM WMS_STOC_LOCATION WHERE ITEM_NO LIKE '99900000%';
  DELETE FROM WMS_STOC_BATCH WHERE ITEM_NO LIKE '99900000%';
  DELETE FROM WMS_STOC_M WHERE ITEM_NO LIKE '99900000%';
  DELETE FROM T_ITEM_GROUP_MOCK WHERE ITEM_NO LIKE '99900000%';
  DELETE FROM MMS_WAREHOUSE_SHELF_MANAGE WHERE ORG_ID = c_org AND WAREHOUSE_CODE IN ('TLOT','TROLL','TGATE','TMIX','TREC');
  DELETE FROM MMS_WAREHOUSE_MANAGE WHERE ORG_ID = c_org AND WAREHOUSE_CODE IN ('TLOT','TROLL','TGATE','TMIX','TREC');

  -- ============ DANH MỤC: kho, kệ, TRANS_TYPE, nhóm vật tư ============
  FOR w IN (SELECT 'TLOT' c, '[TEST] Kho chế độ LÔ (RELABEL_DONE=N)' n FROM DUAL UNION ALL
            SELECT 'TROLL', '[TEST] Kho chế độ CUỘN (RELABEL_DONE=Y)' FROM DUAL UNION ALL
            SELECT 'TGATE', '[TEST] Kho kiểm tra điều kiện chuyển chế độ' FROM DUAL UNION ALL
            SELECT 'TMIX',  '[TEST] Kho 1 phiếu nhiều nhóm vật tư' FROM DUAL UNION ALL
            SELECT 'TREC',  '[TEST] Kho đối chiếu lệch' FROM DUAL) LOOP
    INSERT INTO MMS_WAREHOUSE_MANAGE (ORG_ID, WAREHOUSE_CODE, WAREHOUSE_NAME) VALUES (c_org, w.c, w.n);
    FOR s IN (SELECT COLUMN_VALUE loc FROM TABLE(SYS.ODCIVARCHAR2LIST('A-01-01','A-02-01','A-05-01','A-05-02','B-05-01','CUT-01','DONE-01'))) LOOP
      INSERT INTO MMS_WAREHOUSE_SHELF_MANAGE (ORG_ID, WAREHOUSE_CODE, LOCATION_CODE) VALUES (c_org, w.c, s.loc);
    END LOOP;
  END LOOP;
  -- TRANS_TYPE: 261/262, 541/542, 201/202 mở; 301, 309 tắt; Z51 mở (giả định); '999' CỐ Ý không có (để thử lỗi)
  MERGE INTO T_WMS_TRANSCONFIG t USING (SELECT 'Z51' c, CAST(NULL AS VARCHAR2(10)) tc, 'Y' o FROM DUAL) s ON (t.CODE_NO = s.c)
    WHEN NOT MATCHED THEN INSERT (CODE_NO, TCODE_NO, IS_OPEN) VALUES (s.c, s.tc, s.o);

  -- Nhóm vật tư (VAI = vải, DA = da, PU, PHU = phụ liệu không cấu hình cut-off)
  grp('9990000001','VAI','Vải A - FIFO theo lô');            grp('9990000002','VAI','Vải B - nhãn cũ + cuộn đổi nhãn');
  grp('9990000003','VAI','Vải C - trả liệu chế độ lô');       grp('9990000004','VAI','Vải D - còn nhãn cũ (cổng chuyển)');
  grp('9990000005','DA', 'Da E - có phiếu điều chỉnh chờ duyệt'); grp('9990000006','PU', 'PU F - đủ điều kiện chuyển');
  grp('9990000007','VAI','Vải G - Case 7 cắt cuộn');          grp('9990000008','VAI','Vải H - FIFO cuộn qua 2 lô');
  grp('9990000009','VAI','Vải I - trả liệu chế độ cuộn');     grp('9990000010','VAI','Vải J - liên xưởng chế độ cuộn');
  grp('9990000011','VAI','Vải K - phiếu nhiều nhóm (cuộn)');  grp('9990000012','DA', 'Da L - phiếu nhiều nhóm (lô)');
  grp('9990000013','VAI','Vải M - LOCK_QTY');                 grp('9990000014','VAI','Vải N - đối chiếu lệch');
  grp('9990000015','PHU','Phụ liệu O - không có cut-off');    grp('9990000016','VAI','Vải P - tranh chấp lô');
  grp('9990000017','VAI','Vải Q - tranh chấp cuộn');

  -- ============ CUT-OFF ============
  -- Kho LOT: VAI=N. Kho TROLL: VAI=Y (tham số). TGATE: cả 3 nhóm N. TMIX: VAI=Y, DA=N. TREC: VAI=N. Nhóm PHU: KHÔNG có dòng.
  INSERT INTO WMS_LABEL_CUTOFF VALUES (c_org, 'TLOT',  'VAI', DATE '2026-12-01', 'N', c_user, d, d);
  INSERT INTO WMS_LABEL_CUTOFF VALUES (c_org, 'TROLL', 'VAI', DATE '2026-12-01', c_relabel_roll_wh, c_user, d, d);
  INSERT INTO WMS_LABEL_CUTOFF VALUES (c_org, 'TGATE', 'VAI', DATE '2026-12-01', 'N', c_user, d, d);
  INSERT INTO WMS_LABEL_CUTOFF VALUES (c_org, 'TGATE', 'DA',  DATE '2026-12-01', 'N', c_user, d, d);
  INSERT INTO WMS_LABEL_CUTOFF VALUES (c_org, 'TGATE', 'PU',  DATE '2026-12-01', 'N', c_user, d, d);
  INSERT INTO WMS_LABEL_CUTOFF VALUES (c_org, 'TMIX',  'VAI', DATE '2026-12-01', 'Y', c_user, d, d);
  INSERT INTO WMS_LABEL_CUTOFF VALUES (c_org, 'TMIX',  'DA',  DATE '2026-12-01', 'N', c_user, d, d);
  INSERT INTO WMS_LABEL_CUTOFF VALUES (c_org, 'TREC',  'VAI', DATE '2026-12-01', 'N', c_user, d, d);

  -- ======================================================================
  -- A. CHẾ ĐỘ LÔ — FIFO theo ngày nhận ĐẦU (Case 2). Bẫy: BATCH_NO tăng dần KHÔNG trùng thứ tự ngày.
  --    TST-B nhận 15/10 (cũ nhất) nhưng BATCH_NO lớn hơn TST-A nhận 20/11.
  -- ======================================================================
  lot('TLOT','9990000001','TST-B','A-01-01',520, DATE '2026-10-15');
  lot('TLOT','9990000001','TST-A','A-02-01',300, DATE '2026-11-20');
  pk('PK-TST-A1','TLOT','1','261','A1: cần 200 -> lấy từ TST-B (+1 dòng IS_DELETE=X phải bỏ qua)');
  pd('PK-TST-A1',1,'9990000001',200); pd('PK-TST-A1',2,'9990000001',9999,0,NULL,NULL,'X');
  pk('PK-TST-A2','TLOT','1','261','A2: cần 700 -> TST-B 520 + TST-A 180; có SO nên ghi WMS_ISSUE_SALEORDER');
  pd('PK-TST-A2',1,'9990000001',700,0,'1000TST001','1100TST001');
  pk('PK-TST-A3','TLOT','1','261','A3: cần 900 > tồn 820 -> CHẶN (thiếu tồn)');
  pd('PK-TST-A3',1,'9990000001',900);
  pk('PK-TST-A4','TLOT','1','301','A4: TRANS_TYPE 301 IS_OPEN=N -> báo lỗi');
  pd('PK-TST-A4',1,'9990000001',100);
  pk('PK-TST-A5','TLOT','1',NULL,'A5: TRANS_TYPE rỗng -> báo lỗi');
  pd('PK-TST-A5',1,'9990000001',100);
  pk('PK-TST-A6','TLOT','1','999','A6: TRANS_TYPE 999 không có trong T_WMS_TRANSCONFIG -> báo lỗi');
  pd('PK-TST-A6',1,'9990000001',100);
  pk('PK-TST-A7','TLOT','1','261','A7: đã phát một phần REQ 300, FINISH 100 -> số cần = 200');
  pd('PK-TST-A7',1,'9990000001',300,100);

  -- ======================================================================
  -- B. CHẾ ĐỘ LÔ + cuộn đổi nhãn một phần — liên xưởng Z51 (Case 5).
  --    L01: nhãn cũ 320. L02: 300 = nhãn cũ 120 + cuộn L02-R001 (60) + L02-R002 (120).
  --    Phiếu 500 -> 320 (L01) + 120 (nhãn cũ L02) + 60 (cuộn L02-R001, hết -> ISSUED). Sổ không lệch.
  -- ======================================================================
  lot('TLOT','9990000002','L01','A-01-01',320, DATE '2026-10-15');
  lot('TLOT','9990000002','L02','A-02-01',300, DATE '2026-11-20');
  roll('B-L02-R001','TLOT','9990000002','L02','A-02-01', 60, 60, DATE '2026-11-20', 'AVAILABLE', NULL, 'RELABEL');
  roll('B-L02-R002','TLOT','9990000002','L02','A-02-01',120,120, DATE '2026-11-20', 'AVAILABLE', NULL, 'RELABEL');
  pk('PK-TST-B1','TLOT','1','Z51','B1: liên xưởng Z51 cần 500 (kho nhận 4002)');
  pd('PK-TST-B1',1,'9990000002',500);

  -- ======================================================================
  -- C. CHẾ ĐỘ LÔ — trả liệu (Case 6): cộng vào lô gốc L01, KHÔNG tạo cuộn. Tồn L01 = 320 (đã phát 200 trước đó).
  -- ======================================================================
  lot('TLOT','9990000003','L01','A-01-01',320, DATE '2026-10-15');
  pk('PK-TST-C0','TLOT','1','261','C0: phiếu lĩnh gốc đã phát 200 (lịch sử)'); pd('PK-TST-C0',1,'9990000003',200,200);
  INSERT INTO WMS_ISSUE_M (ISSUE_NO, ORG_ID, STOC_NO, ISSUE_TYPE, ISSUE_DATE, SOURCE_NO, TRANS_TYPE, STATUS, INSERT_USER, INSERT_DATE, LAST_DATE, CREATE_TYPE)
    VALUES ('OUTH-TST-C0', c_org, 'TLOT', 'A', d - 5, 'PK-TST-C0', '261', '7', c_user, d - 5, d - 5, 'B');
  INSERT INTO WMS_ISSUE_D (ISSUE_NO, ISSUE_SEQ, ORG_ID, STOC_NO, SOURCE_NO, SOURCE_SEQ, ITEM_NO, PR_UNIT, BATCH_NO, LOCATION_CODE, OV_QTY, INSERT_DATE, LAST_DATE)
    VALUES ('OUTH-TST-C0', 1, c_org, 'TLOT', 'PK-TST-C0', 1, '9990000003', 'YD', 'L01', 'A-01-01', 200, d - 5, d - 5);
  pk('PK-TST-C1','TLOT','2','262','C1: trả 30 YD về lô L01 (đảo của 261)','PK-TST-C0');
  pd('PK-TST-C1',1,'9990000003',30,0,NULL,NULL,NULL);

  -- ======================================================================
  -- D. CỔNG CHUYỂN CHẾ ĐỘ (kho TGATE, cả 3 nhóm RELABEL_DONE=N): chỉ NHÓM PU được đặt 'Y'.
  --    VAI: lô G01 tồn 400 = cuộn 250 + nhãn cũ 150 -> CHẶN.  DA: nhãn cũ 0 nhưng có phiếu điều chỉnh chờ duyệt -> CHẶN.
  --    PU: nhãn cũ 0, không phiếu chờ -> ĐƯỢC.
  -- ======================================================================
  lot('TGATE','9990000004','G01','A-01-01',400, DATE '2026-11-01');
  roll('D-G01-R001','TGATE','9990000004','G01','A-01-01',150,150, DATE '2026-11-01', 'AVAILABLE', NULL, 'RELABEL');
  roll('D-G01-R002','TGATE','9990000004','G01','A-01-01',100,100, DATE '2026-11-01', 'AVAILABLE', NULL, 'RELABEL');
  lot('TGATE','9990000004','G02','A-02-01',200, DATE '2026-11-10');
  roll('D-G02-R001','TGATE','9990000004','G02','A-02-01',120,120, DATE '2026-11-10', 'AVAILABLE', NULL, 'RELABEL');
  roll('D-G02-R002','TGATE','9990000004','G02','A-02-01', 80, 80, DATE '2026-11-10', 'AVAILABLE', NULL, 'RELABEL');
  lot('TGATE','9990000005','E01','A-01-01',100, DATE '2026-11-01');
  roll('D-E01-R001','TGATE','9990000005','E01','A-01-01',100,100, DATE '2026-11-01', 'AVAILABLE', NULL, 'RELABEL');
  INSERT INTO WMS_ADJUST_STOC_M (ADJUST_NO, ORG_ID, STOC_NO, TYPE, ADJUST_DATE, TRANS_TYPE, NOTE, STATUS, INSERT_USER, INSERT_DATE, LAST_USER, LAST_DATE)
    VALUES ('ADJ-TST-01', c_org, 'TGATE', 'I', d, '309', 'Phiếu điều chỉnh CHỜ DUYỆT của mã 9990000005', '1', c_user, d, c_user, d);
  INSERT INTO WMS_ADJUST_STOC_D (ADJUST_NO, ADJUST_SEQ, ORG_ID, STOC_NO, ITEM_NO1, BATCH_NO1, SHELF_NO1, ADJUST_QTY, INSERT_DATE, LAST_DATE)
    VALUES ('ADJ-TST-01', '1', c_org, 'TGATE', '9990000005', 'E01', 'A-01-01', -5, d, d);
  lot('TGATE','9990000006','F01','A-01-01',90, DATE '2026-11-01');
  roll('D-F01-R001','TGATE','9990000006','F01','A-01-01',50,50, DATE '2026-11-01', 'AVAILABLE', NULL, 'RELABEL');
  roll('D-F01-R002','TGATE','9990000006','F01','A-01-01',40,40, DATE '2026-11-01', 'AVAILABLE', NULL, 'RELABEL');

  -- ======================================================================
  -- E. CHẾ ĐỘ CUỘN — Case 7 + các ca quét lỗi (kho TROLL). Mã 9990000007.
  --    Lô R7: 50 (nhận 01/11) + 60 (05/11) + 80 (01/12). Cần 100 -> nguyên 50, cắt 50 từ 60, nhãn B còn 10.
  --    Lô R7X (không được chọn): cuộn LOCKED bởi task khác, BLOCKED, ở khu CUT, ISSUED, EMPTY.
  -- ======================================================================
  lot('TROLL','9990000007','R7','A-05-01',190, DATE '2026-11-01');
  roll('E-R7-001','TROLL','9990000007','R7','A-05-01',50,50, DATE '2026-11-01');
  roll('E-R7-002','TROLL','9990000007','R7','A-05-01',60,60, DATE '2026-11-05');
  roll('E-R7-003','TROLL','9990000007','R7','A-05-01',80,80, DATE '2026-12-01');
  lot('TROLL','9990000007','R7X','A-05-02',100, DATE '2026-11-02');
  roll('E-R7X-LCK','TROLL','9990000007','R7X','A-05-02',40,40, DATE '2026-11-02', 'LOCKED',  NULL,    'SCM', 'TASK-TST-OTHER');
  roll('E-R7X-BLK','TROLL','9990000007','R7X','A-05-02',25,25, DATE '2026-11-02', 'BLOCKED', NULL);
  roll('E-R7X-CUT','TROLL','9990000007','R7X','A-05-02',35,35, DATE '2026-11-02', 'AVAILABLE','CUT');
  roll('E-R7X-ISS','TROLL','9990000007','R7X','A-05-02',30, 0, DATE '2026-11-02', 'ISSUED');
  roll('E-R7X-EMP','TROLL','9990000007','R7X','A-05-02',20, 0, DATE '2026-11-02', 'EMPTY');
  INSERT INTO WMS_RCPT_LABLE VALUES ('OLD-TST-SCAN-01', 'RC-TST-07R7', 1, 9, 9, 190);  -- tem cũ để thử "quét tem cũ -> chặn"
  pk('PK-TST-X9','TROLL','1','261','X9: phiếu khác đang giữ cuộn E-R7X-LCK'); pd('PK-TST-X9',1,'9990000007',40);
  INSERT INTO WMS_PICK_TASK_M (TASK_NO, ORG_ID, STOC_NO, WAVE_NO, WAVE_TIME, ITEM_GROUP, ASSIGN_USER, STATUS, INSERT_USER, INSERT_DATE)
    VALUES ('TASK-TST-OTHER', c_org, 'TROLL', 'WV-TST', d, 'VAI', c_user, '1', c_user, d);
  INSERT INTO WMS_PICK_TASK_D (TASK_NO, TASK_SEQ, PICK_NO, PICK_SEQ, ITEM_NO, BATCH_NO, LOCATION_CODE, LABLE_ID, PLAN_QTY, CUT_FLAG, PICK_ORDER, STATUS, INSERT_DATE)
    VALUES ('TASK-TST-OTHER', 1, 'PK-TST-X9', 1, '9990000007', 'R7X', 'A-05-02', 'E-R7X-LCK', 40, 'N', 1, '1', d);
  pk('PK-TST-E1','TROLL','1','261','E1 (Case 7): cần 100 -> nguyên E-R7-001 (50) + cắt 50 từ E-R7-002, nhãn B còn 10'); pd('PK-TST-E1',1,'9990000007',100);
  pk('PK-TST-E2','TROLL','1','261','E2: cần 190 -> 3 cuộn nguyên, không cắt');                                       pd('PK-TST-E2',1,'9990000007',190);
  pk('PK-TST-E3','TROLL','1','261','E3: cần 400 > khả dụng 190 -> CHẶN thiếu tồn');                                   pd('PK-TST-E3',1,'9990000007',400);
  pk('PK-TST-E4','TROLL','1','261','E4: cần 40 -> cắt 40 từ E-R7-001, nhãn B còn 10');                                 pd('PK-TST-E4',1,'9990000007',40);

  -- ======================================================================
  -- F. CHẾ ĐỘ CUỘN — FIFO theo RCPT_DATE xuyên 2 lô. Mã 9990000008.
  --    Thứ tự: F02-R001 (20/10) -> F01-R001 (01/11) -> F01-R002 (05/11) -> F01-R003 (01/12).
  --    Cần 100 -> F02-R001 70 nguyên + cắt 30 từ F01-R001 (còn 20). BATCH_NO tăng dần KHÔNG phải thứ tự FIFO.
  -- ======================================================================
  lot('TROLL','9990000008','F01','A-05-01',190, DATE '2026-11-01');
  roll('F-F01-R001','TROLL','9990000008','F01','A-05-01',50,50, DATE '2026-11-01');
  roll('F-F01-R002','TROLL','9990000008','F01','A-05-01',60,60, DATE '2026-11-05');
  roll('F-F01-R003','TROLL','9990000008','F01','A-05-01',80,80, DATE '2026-12-01');
  lot('TROLL','9990000008','F02','B-05-01',70, DATE '2026-10-20');
  roll('F-F02-R001','TROLL','9990000008','F02','B-05-01',70,70, DATE '2026-10-20');
  pk('PK-TST-F1','TROLL','1','261','F1: cần 100 -> F02-R001 (70) + cắt 30 từ F01-R001'); pd('PK-TST-F1',1,'9990000008',100);

  -- ======================================================================
  -- G. CHẾ ĐỘ CUỘN — trả liệu (Case 6 cuộn): tạo cuộn RETURN, giữ BATCH_NO + RCPT_DATE của lô gốc G01 (01/11) + putaway.
  -- ======================================================================
  lot('TROLL','9990000009','G01','A-05-01',130, DATE '2026-11-01');
  roll('G-G01-R001','TROLL','9990000009','G01','A-05-01',90,90, DATE '2026-11-01');
  roll('G-G01-R002','TROLL','9990000009','G01','A-05-01',40,40, DATE '2026-11-01');
  pk('PK-TST-G1','TROLL','2','262','G1: trả 30 YD của lô G01 (đảo 261)'); pd('PK-TST-G1',1,'9990000009',30);

  -- ======================================================================
  -- H. CHẾ ĐỘ CUỘN — liên xưởng Z51: phiếu giao liệt kê LABLE_ID (3 cuộn x 60 = 180).
  -- ======================================================================
  lot('TROLL','9990000010','H01','A-05-01',180, DATE '2026-11-01');
  roll('H-H01-R001','TROLL','9990000010','H01','A-05-01',60,60, DATE '2026-11-01');
  roll('H-H01-R002','TROLL','9990000010','H01','A-05-01',60,60, DATE '2026-11-01');
  roll('H-H01-R003','TROLL','9990000010','H01','A-05-01',60,60, DATE '2026-11-01');
  pk('PK-TST-H1','TROLL','1','Z51','H1: liên xưởng Z51 cần 180 -> 3 cuộn nguyên, phiếu giao có LABLE_ID'); pd('PK-TST-H1',1,'9990000010',180);

  -- ======================================================================
  -- I. MỘT PHIẾU NHIỀU NHÓM (kho TMIX): dòng 1 mã VAI (chế độ CUỘN), dòng 2 mã DA (chế độ LÔ).
  --    Dòng 1 cần 40: cuộn I-R001 (30) nguyên + cắt 10 từ I-R002 (50). Dòng 2 cần 40 từ lô D01 (100), LABLE_ID trống.
  -- ======================================================================
  lot('TMIX','9990000011','K01','A-05-01',80, DATE '2026-11-01');
  roll('I-K01-R001','TMIX','9990000011','K01','A-05-01',30,30, DATE '2026-11-01');
  roll('I-K01-R002','TMIX','9990000011','K01','A-05-01',50,50, DATE '2026-11-05');
  lot('TMIX','9990000012','D01','A-02-01',100, DATE '2026-11-01');
  pk('PK-TST-I1','TMIX','1','261','I1: 2 dòng, 2 nhóm vật tư, 2 chế độ khác nhau');
  pd('PK-TST-I1',1,'9990000011',40); pd('PK-TST-I1',2,'9990000012',40);

  -- ======================================================================
  -- J. LOCK_QTY (chế độ lô): lô M01 tồn 200, đã giữ 150 -> khả dụng 50. J1 cần 100 -> thiếu (chặn / phát một phần nếu bật); J2 cần 50 -> đủ.
  -- ======================================================================
  lot('TLOT','9990000013','M01','A-01-01',200, DATE '2026-11-01', 150);
  pk('PK-TST-J1','TLOT','1','261','J1: cần 100 > khả dụng 50 (tồn 200 - LOCK 150)'); pd('PK-TST-J1',1,'9990000013',100);
  pk('PK-TST-J2','TLOT','1','261','J2: cần 50 = khả dụng');                           pd('PK-TST-J2',1,'9990000013',50);

  -- ======================================================================
  -- K. ĐỐI CHIẾU: lô Q01 tồn 100 nhưng cuộn 130 -> nhãn cũ = -30 (ĐỎ); lô Q02 tồn 200, cuộn 150 -> nhãn cũ 50 (bình thường).
  --    Cũng dùng để thử tra cứu theo mã/lô/vị trí và % đã đổi nhãn (Σ cuộn / tồn lô).
  -- ======================================================================
  lot('TREC','9990000014','Q01','A-01-01',100, DATE '2026-11-01');
  roll('K-Q01-R001','TREC','9990000014','Q01','A-01-01',70,70, DATE '2026-11-01','AVAILABLE',NULL,'RELABEL');
  roll('K-Q01-R002','TREC','9990000014','Q01','A-01-01',60,60, DATE '2026-11-01','AVAILABLE',NULL,'RELABEL');
  lot('TREC','9990000014','Q02','A-02-01',200, DATE '2026-11-10');
  roll('K-Q02-R001','TREC','9990000014','Q02','A-02-01',150,150, DATE '2026-11-10','AVAILABLE',NULL,'RELABEL');

  -- ======================================================================
  -- L. Nhóm KHÔNG có cấu hình cut-off -> chế độ LÔ. Mã 9990000015 (nhóm PHU) ở kho TLOT.
  -- ======================================================================
  lot('TLOT','9990000015','P01','A-01-01',100, DATE '2026-11-01');
  pk('PK-TST-L1','TLOT','1','261','L1: nhóm PHU không có WMS_LABEL_CUTOFF -> chế độ LÔ'); pd('PK-TST-L1',1,'9990000015',60);

  -- ======================================================================
  -- M/N. TRANH CHẤP: hai cửa sổ cùng phân bổ. Lô M01(100) / cuộn N-R001(100) chỉ đủ cho MỘT phiếu 100.
  -- ======================================================================
  lot('TLOT','9990000016','C01','A-01-01',100, DATE '2026-11-01');
  pk('PK-TST-M1','TLOT','1','261','M1: cần 100 (tranh chấp với M2)'); pd('PK-TST-M1',1,'9990000016',100);
  pk('PK-TST-M2','TLOT','1','261','M2: cần 100 (tranh chấp với M1)'); pd('PK-TST-M2',1,'9990000016',100);
  lot('TROLL','9990000017','N01','A-05-01',100, DATE '2026-11-01');
  roll('N-N01-R001','TROLL','9990000017','N01','A-05-01',100,100, DATE '2026-11-01');
  pk('PK-TST-N1','TROLL','1','261','N1: cần 100 (tranh chấp với N2)'); pd('PK-TST-N1',1,'9990000017',100);
  pk('PK-TST-N2','TROLL','1','261','N2: cần 100 (tranh chấp với N1)'); pd('PK-TST-N2',1,'9990000017',100);

  -- ============ TỔNG HỢP TỒN LÔ -> TỒN THEO LÔ (WMS_STOC_BATCH) -> TỒN THEO MÃ (WMS_STOC_M) ============
  INSERT INTO WMS_STOC_BATCH (ORG_ID, STOC_NO, ITEM_NO, BATCH_NO, IN_QTY, OUT_QTY, STOC_QTY)
    SELECT ORG_ID, STOC_NO, ITEM_NO, BATCH_NO, SUM(STOC_QTY), 0, SUM(STOC_QTY)
      FROM WMS_STOC_LOCATION WHERE ITEM_NO LIKE '99900000%' GROUP BY ORG_ID, STOC_NO, ITEM_NO, BATCH_NO;
  INSERT INTO WMS_STOC_M (ORG_ID, STOC_NO, ITEM_NO, IN_QTY, OUT_QTY, STOC_QTY)
    SELECT ORG_ID, STOC_NO, ITEM_NO, SUM(STOC_QTY), 0, SUM(STOC_QTY)
      FROM WMS_STOC_LOCATION WHERE ITEM_NO LIKE '99900000%' GROUP BY ORG_ID, STOC_NO, ITEM_NO;
  -- C: tồn lô đã phát 200 trước đó -> IN 520 / OUT 200 (khớp phiếu xuất lịch sử OUTH-TST-C0)
  UPDATE WMS_STOC_BATCH SET IN_QTY = 520, OUT_QTY = 200 WHERE ITEM_NO = '9990000003';
  UPDATE WMS_STOC_M     SET IN_QTY = 520, OUT_QTY = 200 WHERE ITEM_NO = '9990000003';
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Da nap du lieu kiem thu (kho TLOT/TROLL/TGATE/TMIX/TREC, ma 9990000001..17).');
END;
/

-- ---------- KIỂM TRA SAU KHI NẠP ----------
PROMPT === 1. Tồn lô vs Σ cuộn (nhãn cũ = tồn - cuộn). Chỉ mã 9990000014 / lô Q01 được phép ÂM (cố ý) ===
COL batch_no FOR A8
COL shelf FOR A8
SELECT NVL(s.ITEM_NO, l.ITEM_NO) item_no, NVL(s.BATCH_NO, l.BATCH_NO) batch_no, NVL(s.SHELF_NO, l.LOCATION_CODE) shelf,
       NVL(s.STOC_QTY, 0) ton, NVL(l.q, 0) cuon, NVL(s.STOC_QTY, 0) - NVL(l.q, 0) nhan_cu
  FROM (SELECT * FROM WMS_STOC_LOCATION WHERE ITEM_NO LIKE '99900000%') s
  FULL OUTER JOIN (SELECT ITEM_NO, BATCH_NO, LOCATION_CODE, SUM(REMAIN_QTY) q FROM WMS_STOC_LABEL
                    WHERE ITEM_NO LIKE '99900000%' AND STATUS IN ('AVAILABLE','LOCKED','BLOCKED')
                    GROUP BY ITEM_NO, BATCH_NO, LOCATION_CODE) l
    ON l.ITEM_NO = s.ITEM_NO AND l.BATCH_NO = s.BATCH_NO AND l.LOCATION_CODE = s.SHELF_NO
 WHERE NVL(s.STOC_QTY, 0) - NVL(l.q, 0) < 0
 ORDER BY 1, 2;
PROMPT === 2. Tổng STOC_M = STOC_BATCH = STOC_LOCATION theo mã (kỳ vọng 0 dòng) ===
SELECT l.ITEM_NO, l.q ton_loc, b.q ton_batch, m.q ton_m
  FROM (SELECT ITEM_NO, SUM(STOC_QTY) q FROM WMS_STOC_LOCATION WHERE ITEM_NO LIKE '99900000%' GROUP BY ITEM_NO) l
  JOIN (SELECT ITEM_NO, SUM(STOC_QTY) q FROM WMS_STOC_BATCH WHERE ITEM_NO LIKE '99900000%' GROUP BY ITEM_NO) b ON b.ITEM_NO = l.ITEM_NO
  JOIN (SELECT ITEM_NO, SUM(STOC_QTY) q FROM WMS_STOC_M WHERE ITEM_NO LIKE '99900000%' GROUP BY ITEM_NO) m ON m.ITEM_NO = l.ITEM_NO
 WHERE l.q <> b.q OR l.q <> m.q;
PROMPT === 3. Số phiếu lĩnh / dòng / cuộn đã nạp ===
SELECT (SELECT COUNT(*) FROM WMS_PICK_M WHERE PICK_NO LIKE '%-TST-%') pick_m,
       (SELECT COUNT(*) FROM WMS_PICK_D WHERE PICK_NO LIKE '%-TST-%') pick_d,
       (SELECT COUNT(*) FROM WMS_STOC_LABEL WHERE ITEM_NO LIKE '99900000%') cuon,
       (SELECT COUNT(*) FROM WMS_STOC_LOCATION WHERE ITEM_NO LIKE '99900000%') lo_vitri FROM DUAL;


-- Hết.
EXIT
