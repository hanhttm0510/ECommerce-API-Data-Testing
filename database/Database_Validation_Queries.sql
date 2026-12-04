/* =====================================================================
   verify-queries.sql - Query kiểm tra DB sau khi chạy test API
   DBMS : SQL Server | Database: EcommerceTestDB

   CÁCH DÙNG
   - Chạy seed-data.sql để reset dữ liệu -> gọi API theo test case -> chạy
     đúng đoạn query của test case đó (bôi đen đoạn cần chạy rồi F5).
   - Các query dạng assertion trả về cột Result = PASS / FAIL.
     Giá trị mong đợi giả định dữ liệu vừa reset bằng seed-data.sql và bạn chỉ
     chạy 1 test case trước khi kiểm tra (nếu chạy nhiều case liên tiếp, hãy
     reset lại seed hoặc tự điều chỉnh số mong đợi).
   - Mục 0 và mục 1 dùng được ở mọi thời điểm.

   MỤC LỤC
   0. Trạng thái nhanh
   1. Kiểm tra toàn vẹn dữ liệu (chạy sau MỖI phiên test)
   2. So sánh DB trước/sau (cho case lỗi: DB phải không đổi)
   3. Product  (PRD-xx)
   4. Order    (ORD-xx)
   5. Inventory / đồng thời (INV-xx)
   6. Security (SEC-xx)
   ===================================================================== */

USE EcommerceTestDB;
GO

/* =====================================================================
   0. TRẠNG THÁI NHANH
   ===================================================================== */
-- 10 đơn hàng mới nhất
SELECT TOP (10) OrderId, CustomerId, Status, TotalAmount, CreatedAt, CancelledAt
FROM   dbo.Orders ORDER BY OrderId DESC;

-- 20 dòng log tồn kho mới nhất
SELECT TOP (20) LogId, ProductId, OrderId, ChangeQty, StockAfter, Reason, CreatedAt
FROM   dbo.InventoryLogs ORDER BY LogId DESC;

-- Tồn kho hiện tại
SELECT ProductId, Sku, Name, Price, Stock, IsActive FROM dbo.Products ORDER BY ProductId;
GO

/* =====================================================================
   1. KIỂM TRA TOÀN VẸN DỮ LIỆU - chạy sau mỗi phiên test
      Cột Violations phải = 0 ở mọi dòng. Dòng nào > 0 là có bug (hoặc dữ liệu
      do bạn sửa tay / tạo bằng API mà không ghi log INITIAL).
   ===================================================================== */
SELECT 'G1 Tồn kho âm' AS CheckName, COUNT(*) AS Violations
FROM   dbo.Products WHERE Stock < 0

UNION ALL
SELECT 'G2 Tồn kho lệch so với tổng log (vw_StockReconciliation)', COUNT(*)
FROM   dbo.vw_StockReconciliation WHERE Diff <> 0

UNION ALL
SELECT 'G3 TotalAmount khác tổng LineTotal', COUNT(*)
FROM  (SELECT o.OrderId
       FROM   dbo.Orders o
       JOIN   dbo.OrderItems oi ON oi.OrderId = o.OrderId
       GROUP BY o.OrderId, o.TotalAmount
       HAVING o.TotalAmount <> SUM(oi.LineTotal)) x

UNION ALL
SELECT 'G4 Đơn hàng không có OrderItems', COUNT(*)
FROM   dbo.Orders o
WHERE  NOT EXISTS (SELECT 1 FROM dbo.OrderItems oi WHERE oi.OrderId = o.OrderId)

UNION ALL
SELECT 'G5 Log ORDER_CREATED không khớp số lượng trong đơn', COUNT(*)
FROM  (SELECT oi.OrderId, oi.ProductId
       FROM   dbo.OrderItems oi
       OUTER APPLY (SELECT SUM(ChangeQty) AS Logged
                    FROM   dbo.InventoryLogs l
                    WHERE  l.OrderId = oi.OrderId AND l.ProductId = oi.ProductId
                      AND  l.Reason = 'ORDER_CREATED') lg
       GROUP BY oi.OrderId, oi.ProductId, lg.Logged
       HAVING -ISNULL(lg.Logged, 0) <> SUM(oi.Quantity)) x

UNION ALL
SELECT 'G6 Hoàn kho (ORDER_CANCELLED) không khớp đơn đã hủy / đơn chưa hủy bị hoàn kho', COUNT(*)
FROM  (SELECT oi.OrderId, oi.ProductId
       FROM   dbo.OrderItems oi
       JOIN   dbo.Orders o ON o.OrderId = oi.OrderId
       OUTER APPLY (SELECT SUM(ChangeQty) AS Refunded
                    FROM   dbo.InventoryLogs l
                    WHERE  l.OrderId = oi.OrderId AND l.ProductId = oi.ProductId
                      AND  l.Reason = 'ORDER_CANCELLED') rf
       GROUP BY oi.OrderId, oi.ProductId, o.Status, rf.Refunded
       HAVING ISNULL(rf.Refunded, 0) <> CASE WHEN o.Status = 'CANCELLED' THEN SUM(oi.Quantity) ELSE 0 END) x

UNION ALL
SELECT 'G7 Status và CancelledAt không nhất quán', COUNT(*)
FROM   dbo.Orders
WHERE  (Status = 'CANCELLED' AND CancelledAt IS NULL)
    OR (Status <> 'CANCELLED' AND CancelledAt IS NOT NULL)

UNION ALL
SELECT 'G8 StockAfter của log mới nhất khác Stock hiện tại', COUNT(*)
FROM   dbo.Products p
CROSS APPLY (SELECT TOP (1) StockAfter FROM dbo.InventoryLogs l
             WHERE l.ProductId = p.ProductId ORDER BY l.LogId DESC) last_log
WHERE  last_log.StockAfter <> p.Stock;
GO

/* =====================================================================
   2. SO SÁNH DB TRƯỚC / SAU
      Dùng cho test case lỗi (400/404/409/401/403): dữ liệu phải KHÔNG đổi.
      Chạy bước A và B trong CÙNG MỘT cửa sổ SSMS (bảng #Snap là bảng tạm
      của phiên làm việc).
   ===================================================================== */
-- Bước A: chụp trạng thái TRƯỚC khi gọi API
IF OBJECT_ID('tempdb..#Snap') IS NOT NULL DROP TABLE #Snap;
SELECT (SELECT COUNT(*)              FROM dbo.Products)      AS Products,
       (SELECT COUNT(*)              FROM dbo.Orders)        AS Orders,
       (SELECT COUNT(*)              FROM dbo.OrderItems)    AS OrderItems,
       (SELECT COUNT(*)              FROM dbo.InventoryLogs) AS Logs,
       (SELECT SUM(Stock)            FROM dbo.Products)      AS TotalStock,
       (SELECT CHECKSUM_AGG(CHECKSUM(ProductId, Price, Stock, IsActive, Name))
                                     FROM dbo.Products)      AS ProductsChecksum
INTO #Snap;

-- >>> Gọi API tại đây <<<

-- Bước B: so sánh SAU khi gọi API
SELECT CASE WHEN s.Products         = (SELECT COUNT(*)   FROM dbo.Products)
             AND s.Orders           = (SELECT COUNT(*)   FROM dbo.Orders)
             AND s.OrderItems       = (SELECT COUNT(*)   FROM dbo.OrderItems)
             AND s.Logs             = (SELECT COUNT(*)   FROM dbo.InventoryLogs)
             AND s.TotalStock       = (SELECT SUM(Stock) FROM dbo.Products)
             AND s.ProductsChecksum = (SELECT CHECKSUM_AGG(CHECKSUM(ProductId, Price, Stock, IsActive, Name))
                                       FROM dbo.Products)
            THEN 'PASS - DB không thay đổi'
            ELSE 'FAIL - DB đã bị thay đổi' END AS Result
FROM #Snap s;

-- Cách khác: so với trạng thái chuẩn ngay sau seed-data.sql.
-- Trả về các sản phẩm có tồn kho khác seed (không có dòng nào = tồn kho giữ nguyên)
SELECT v.ProductId, v.ExpectedStock, p.Stock AS ActualStock
FROM  (VALUES (1,98),(2,50),(3,29),(4,37),(5,20),(6,60),
              (7,80),(8,5),(9,1),(10,0),(11,10),(12,15)) v(ProductId, ExpectedStock)
JOIN   dbo.Products p ON p.ProductId = v.ProductId
WHERE  p.Stock <> v.ExpectedStock;

-- Số lượng bản ghi chuẩn sau seed: Orders=3, OrderItems=4, InventoryLogs=16, Products=12
SELECT (SELECT COUNT(*) FROM dbo.Orders)        AS Orders,        -- 3
       (SELECT COUNT(*) FROM dbo.OrderItems)    AS OrderItems,    -- 4
       (SELECT COUNT(*) FROM dbo.InventoryLogs) AS InventoryLogs, -- 16
       (SELECT COUNT(*) FROM dbo.Products)      AS Products;      -- 12
GO

/* =====================================================================
   3. PRODUCT (PRD-xx)
   ===================================================================== */

-- PRD-01: tạo sản phẩm hợp lệ (sku NEW-001)
SELECT ProductId, Sku, Name, Price, Stock, IsActive, CategoryId, CreatedAt
FROM   dbo.Products WHERE Sku = 'NEW-001';

SELECT CASE WHEN COUNT(*) = 1 AND MAX(Price) = 150000 AND MAX(Stock) = 100
             AND MIN(CAST(IsActive AS INT)) = 1
            THEN 'PASS' ELSE 'FAIL' END AS [PRD-01]
FROM   dbo.Products WHERE Sku = 'NEW-001';

-- PRD-02 .. PRD-07, PRD-20, PRD-21, PRD-22, PRD-25, PRD-26 (request bị từ chối):
-- dùng mục 2 (so sánh trước/sau). Hoặc kiểm tra riêng không có SKU rác:
SELECT COUNT(*) AS Rows_Should_Be_0
FROM   dbo.Products WHERE Sku IN ('NEW-002','NEW-003','NEW-004','NEW-005','NEW-006','NEW-007',
                                  'NEW-020','NEW-021','NEW-022');

-- PRD-08: tên tiếng Việt + ký tự đặc biệt lưu đúng từng ký tự (so sánh nhị phân)
SELECT CASE WHEN Name COLLATE Latin1_General_BIN2 = N'Áo dài lụa – Đặc biệt "Hà Nội" <b>&</b>'
            THEN 'PASS' ELSE 'FAIL - sai encoding/ký tự' END AS [PRD-08], Name
FROM   dbo.Products WHERE Sku = 'NEW-008';

-- PRD-09: so sánh dữ liệu GET /api/products/1 với DB
SELECT ProductId, Sku, Name, Description, Price, Stock, IsActive, CategoryId
FROM   dbo.Products WHERE ProductId = 1;

-- PRD-11: cập nhật giá sản phẩm 1 -> 200000
SELECT CASE WHEN Price = 200000 THEN 'PASS' ELSE 'FAIL' END AS [PRD-11], Price, UpdatedAt
FROM   dbo.Products WHERE ProductId = 1;

-- PRD-13: xóa sản phẩm đã có trong đơn -> bản ghi còn, đơn cũ còn nguyên
SELECT CASE WHEN EXISTS (SELECT 1 FROM dbo.Products WHERE ProductId = 1)
             AND EXISTS (SELECT 1 FROM dbo.OrderItems WHERE ProductId = 1)
            THEN 'PASS' ELSE 'FAIL' END AS [PRD-13],
       (SELECT IsActive FROM dbo.Products WHERE ProductId = 1) AS IsActive_Hien_Tai;

-- PRD-14: phân trang page=2, pageSize=5 -> kỳ vọng ID 6..10, tổng 12
SELECT ProductId FROM dbo.Products ORDER BY ProductId OFFSET 5 ROWS FETCH NEXT 5 ROWS ONLY;
SELECT COUNT(*) AS TotalCount FROM dbo.Products;               -- 12 (nếu chưa tạo thêm)

-- PRD-16 (kỳ vọng 200), PRD-17 (kỳ vọng 0.01), PRD-18 (kỳ vọng 0)
SELECT 'PRD-16 LEN(Name)=200' AS CheckName, CASE WHEN LEN(Name) = 200 THEN 'PASS' ELSE 'FAIL' END AS Result
FROM   dbo.Products WHERE Sku = 'NEW-016'
UNION ALL
SELECT 'PRD-17 Price=0.01', CASE WHEN Price = 0.01 THEN 'PASS' ELSE 'FAIL' END
FROM   dbo.Products WHERE Sku = 'NEW-017'
UNION ALL
SELECT 'PRD-18 Stock=0', CASE WHEN Stock = 0 THEN 'PASS' ELSE 'FAIL' END
FROM   dbo.Products WHERE Sku = 'NEW-018';

-- PRD-19: SKU trùng -> vẫn chỉ 1 sản phẩm TEE-001
SELECT CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END AS [PRD-19], COUNT(*) AS SoBanGhi
FROM   dbo.Products WHERE Sku = 'TEE-001';

-- PRD-23: lọc theo categoryId = 4 -> 5 sản phẩm (ID 8..12) khi dữ liệu mới seed
SELECT CASE WHEN COUNT(*) = 5 THEN 'PASS' ELSE 'FAIL' END AS [PRD-23], COUNT(*) AS SoBanGhi
FROM   dbo.Products WHERE CategoryId = 4;

-- PRD-24: xóa sản phẩm chưa có đơn (thay @sku bằng SKU sản phẩm bạn vừa tạo rồi xóa)
DECLARE @sku VARCHAR(50) = 'NEW-001';
SELECT CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Sku = @sku)
              OR EXISTS     (SELECT 1 FROM dbo.Products WHERE Sku = @sku AND IsActive = 0)
            THEN 'PASS (xóa cứng hoặc xóa mềm)' ELSE 'FAIL' END AS [PRD-24];
GO

/* =====================================================================
   4. ORDER (ORD-xx)  - giả định dữ liệu vừa seed, mỗi lần chạy 1 test case
   ===================================================================== */

-- ORD-01: đơn 1 sản phẩm (SP6 x3)
DECLARE @oid INT = (SELECT MAX(OrderId) FROM dbo.Orders);
SELECT 'ORD-01 Orders: PENDING, Total=2670000' AS CheckName,
       CASE WHEN Status = 'PENDING' AND TotalAmount = 2670000 THEN 'PASS' ELSE 'FAIL' END AS Result,
       CONCAT(Status, ' / ', TotalAmount) AS Actual
FROM   dbo.Orders WHERE OrderId = @oid
UNION ALL
SELECT 'ORD-01 OrderItems: 1 dòng, Qty=3, UnitPrice=890000',
       CASE WHEN COUNT(*) = 1 AND MAX(Quantity) = 3 AND MAX(UnitPrice) = 890000 THEN 'PASS' ELSE 'FAIL' END,
       CONCAT('rows=', COUNT(*))
FROM   dbo.OrderItems WHERE OrderId = @oid
UNION ALL
SELECT 'ORD-01 Stock SP6 = 57',
       CASE WHEN Stock = 57 THEN 'PASS' ELSE 'FAIL' END, CAST(Stock AS VARCHAR(20))
FROM   dbo.Products WHERE ProductId = 6
UNION ALL
SELECT 'ORD-01 Log: -3, StockAfter=57, ORDER_CREATED',
       CASE WHEN COUNT(*) = 1 AND MAX(ChangeQty) = -3 AND MAX(StockAfter) = 57
             AND MAX(Reason) = 'ORDER_CREATED' THEN 'PASS' ELSE 'FAIL' END,
       CONCAT('rows=', COUNT(*))
FROM   dbo.InventoryLogs WHERE OrderId = @oid;

-- ORD-02: đơn nhiều sản phẩm (SP6 x2, SP7 x5)
DECLARE @oid2 INT = (SELECT MAX(OrderId) FROM dbo.Orders);
SELECT 'ORD-02 Total=4380000, 2 dòng item' AS CheckName,
       CASE WHEN o.TotalAmount = 4380000 AND (SELECT COUNT(*) FROM dbo.OrderItems WHERE OrderId = @oid2) = 2
            THEN 'PASS' ELSE 'FAIL' END AS Result
FROM   dbo.Orders o WHERE o.OrderId = @oid2
UNION ALL
SELECT 'ORD-02 Stock SP6=58, SP7=75',
       CASE WHEN MAX(CASE WHEN ProductId = 6 THEN Stock END) = 58
             AND MAX(CASE WHEN ProductId = 7 THEN Stock END) = 75 THEN 'PASS' ELSE 'FAIL' END
FROM   dbo.Products WHERE ProductId IN (6, 7);

-- ORD-03: đặt đúng bằng tồn kho (SP8 x5)
SELECT 'ORD-03 Stock SP8 = 0' AS CheckName, CASE WHEN Stock = 0 THEN 'PASS' ELSE 'FAIL' END AS Result
FROM   dbo.Products WHERE ProductId = 8
UNION ALL
SELECT 'ORD-03 Log -5, StockAfter=0',
       CASE WHEN COUNT(*) = 1 AND MAX(ChangeQty) = -5 AND MAX(StockAfter) = 0 THEN 'PASS' ELSE 'FAIL' END
FROM   dbo.InventoryLogs WHERE ProductId = 8 AND Reason = 'ORDER_CREATED';

-- ORD-04, ORD-05..09, ORD-11, ORD-15, ORD-20..23: request bị từ chối -> DB phải bằng trạng thái seed
-- (dùng mục 2). Riêng ORD-11 (rollback) kiểm tra thêm: SP6 KHÔNG bị trừ.
SELECT 'ORD-11 SP6 vẫn = 60 (không bị trừ)' AS CheckName,
       CASE WHEN Stock = 60 THEN 'PASS' ELSE 'FAIL - mất rollback' END AS Result
FROM   dbo.Products WHERE ProductId = 6
UNION ALL
SELECT 'ORD-04/11 Không phát sinh đơn/log mới',
       CASE WHEN (SELECT COUNT(*) FROM dbo.Orders) = 3
             AND (SELECT COUNT(*) FROM dbo.InventoryLogs) = 16 THEN 'PASS' ELSE 'FAIL' END;

-- ORD-10: cùng SP lặp 2 dòng (SP6 x2 + x3) -> gộp thành 1 dòng Qty=5
DECLARE @oid10 INT = (SELECT MAX(OrderId) FROM dbo.Orders);
SELECT 'ORD-10 Gộp 1 dòng Qty=5, Stock SP6=55' AS CheckName,
       CASE WHEN (SELECT COUNT(*) FROM dbo.OrderItems WHERE OrderId = @oid10) = 1
             AND (SELECT MAX(Quantity) FROM dbo.OrderItems WHERE OrderId = @oid10) = 5
             AND (SELECT Stock FROM dbo.Products WHERE ProductId = 6) = 55
            THEN 'PASS' ELSE 'FAIL' END AS Result;

-- ORD-14: đơn cũ giữ giá lúc đặt (sau khi đổi giá SP6 thành 1000000)
DECLARE @oid14 INT = (SELECT MAX(OrderId) FROM dbo.Orders);
SELECT 'ORD-14 UnitPrice vẫn 890000' AS CheckName,
       CASE WHEN oi.UnitPrice = 890000 AND (SELECT Price FROM dbo.Products WHERE ProductId = 6) = 1000000
            THEN 'PASS' ELSE 'FAIL' END AS Result
FROM   dbo.OrderItems oi WHERE oi.OrderId = @oid14;

-- ORD-16: hủy đơn #3 (PENDING, SP4 x3): kho 37 -> 40
SELECT 'ORD-16 Đơn #3 CANCELLED + CancelledAt' AS CheckName,
       CASE WHEN Status = 'CANCELLED' AND CancelledAt IS NOT NULL THEN 'PASS' ELSE 'FAIL' END AS Result
FROM   dbo.Orders WHERE OrderId = 3
UNION ALL
SELECT 'ORD-16 Stock SP4 = 40',
       CASE WHEN Stock = 40 THEN 'PASS' ELSE 'FAIL' END
FROM   dbo.Products WHERE ProductId = 4
UNION ALL
SELECT 'ORD-16 Log +3, ORDER_CANCELLED',
       CASE WHEN COUNT(*) = 1 AND MAX(ChangeQty) = 3 THEN 'PASS' ELSE 'FAIL' END
FROM   dbo.InventoryLogs WHERE OrderId = 3 AND Reason = 'ORDER_CANCELLED';

-- ORD-17: hủy đơn #2 đã hủy lần nữa -> không cộng kho lần 2
SELECT 'ORD-17 Stock SP2 vẫn = 50' AS CheckName,
       CASE WHEN Stock = 50 THEN 'PASS' ELSE 'FAIL - hoàn kho 2 lần' END AS Result
FROM   dbo.Products WHERE ProductId = 2
UNION ALL
SELECT 'ORD-17 Chỉ có 1 log ORDER_CANCELLED cho đơn #2',
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END
FROM   dbo.InventoryLogs WHERE OrderId = 2 AND Reason = 'ORDER_CANCELLED';

-- ORD-19: tổng tiền thập phân (SP5 x3, giá 99999.99) -> 299999.97
DECLARE @oid19 INT = (SELECT MAX(OrderId) FROM dbo.Orders);
SELECT CASE WHEN TotalAmount = 299999.97 THEN 'PASS' ELSE 'FAIL' END AS [ORD-19], TotalAmount
FROM   dbo.Orders WHERE OrderId = @oid19;

-- ORD-24: dữ liệu để đối chiếu GET /api/orders/1
SELECT o.OrderId, o.CustomerId, o.Status, o.TotalAmount, oi.ProductId, oi.Quantity, oi.UnitPrice, oi.LineTotal
FROM   dbo.Orders o JOIN dbo.OrderItems oi ON oi.OrderId = o.OrderId
WHERE  o.OrderId = 1;

-- ORD-26: tổng tiền khớp chi tiết + CreatedAt gần hiện tại (<= 1 phút)
DECLARE @oid26 INT = (SELECT MAX(OrderId) FROM dbo.Orders);
SELECT CASE WHEN o.TotalAmount = x.Calc AND DATEDIFF(SECOND, o.CreatedAt, SYSDATETIME()) <= 60
            THEN 'PASS' ELSE 'FAIL' END AS [ORD-26], o.TotalAmount, x.Calc AS TongTuChiTiet
FROM   dbo.Orders o
CROSS APPLY (SELECT SUM(Quantity * UnitPrice) AS Calc FROM dbo.OrderItems WHERE OrderId = o.OrderId) x
WHERE  o.OrderId = @oid26;

-- ORD-27: hủy đơn #1 (SP1 x2, SP3 x1): SP1 98 -> 100, SP3 29 -> 30
SELECT 'ORD-27 Đơn #1 CANCELLED' AS CheckName,
       CASE WHEN Status = 'CANCELLED' THEN 'PASS' ELSE 'FAIL' END AS Result
FROM   dbo.Orders WHERE OrderId = 1
UNION ALL
SELECT 'ORD-27 Stock SP1=100, SP3=30',
       CASE WHEN MAX(CASE WHEN ProductId = 1 THEN Stock END) = 100
             AND MAX(CASE WHEN ProductId = 3 THEN Stock END) = 30 THEN 'PASS' ELSE 'FAIL' END
FROM   dbo.Products WHERE ProductId IN (1, 3)
UNION ALL
SELECT 'ORD-27 2 dòng log hoàn kho (dương)',
       CASE WHEN COUNT(*) = 2 AND MIN(ChangeQty) > 0 THEN 'PASS' ELSE 'FAIL' END
FROM   dbo.InventoryLogs WHERE OrderId = 1 AND Reason = 'ORDER_CANCELLED';

-- ORD-29: đặt SP8 x5 -> hủy -> đặt lại x5: kho kết thúc = 0, có đúng 3 log phát sinh
SELECT 'ORD-29 Stock SP8 = 0' AS CheckName,
       CASE WHEN Stock = 0 THEN 'PASS' ELSE 'FAIL' END AS Result
FROM   dbo.Products WHERE ProductId = 8
UNION ALL
SELECT 'ORD-29 Đúng 3 log phát sinh (-5, +5, -5)',
       CASE WHEN COUNT(*) = 3 AND SUM(ChangeQty) = -5 THEN 'PASS' ELSE 'FAIL' END
FROM   dbo.InventoryLogs WHERE ProductId = 8 AND Reason <> 'INITIAL';
GO

/* =====================================================================
   5. INVENTORY / ĐỒNG THỜI (INV-xx, ORD-12)
   ===================================================================== */

-- INV-01 / INV-02: xem log của 1 đơn (đặt @oid là đơn cần kiểm tra)
DECLARE @oidInv INT = (SELECT MAX(OrderId) FROM dbo.Orders);
SELECT LogId, ProductId, OrderId, ChangeQty, StockAfter, Reason, CreatedAt
FROM   dbo.InventoryLogs WHERE OrderId = @oidInv ORDER BY LogId;

-- INV-03 / INV-09: đối soát toàn bộ -> xem mục 1 (G2, G5, G6)
SELECT * FROM dbo.vw_StockReconciliation WHERE Diff <> 0;     -- phải 0 dòng

-- ORD-12: 2 request đồng thời, SP9 tồn kho 1 -> kho = 0, đúng 1 đơn mới, đúng 1 log
SELECT 'ORD-12 Stock SP9 = 0 (không âm)' AS CheckName,
       CASE WHEN Stock = 0 THEN 'PASS' ELSE 'FAIL' END AS Result, CAST(Stock AS VARCHAR(20)) AS Actual
FROM   dbo.Products WHERE ProductId = 9
UNION ALL
SELECT 'ORD-12 Đúng 1 đơn mới chứa SP9',
       CASE WHEN COUNT(DISTINCT OrderId) = 1 THEN 'PASS' ELSE 'FAIL - bán lố hàng' END,
       CONCAT('orders=', COUNT(DISTINCT OrderId))
FROM   dbo.OrderItems WHERE ProductId = 9
UNION ALL
SELECT 'ORD-12 Đúng 1 log -1 của SP9',
       CASE WHEN COUNT(*) = 1 AND SUM(ChangeQty) = -1 THEN 'PASS' ELSE 'FAIL' END,
       CONCAT('logs=', COUNT(*))
FROM   dbo.InventoryLogs WHERE ProductId = 9 AND Reason = 'ORDER_CREATED';

-- INV-04: 10 request tranh SP8 (tồn 5) -> đúng 5 đơn thành công, kho = 0
SELECT 'INV-04 Stock SP8 = 0' AS CheckName,
       CASE WHEN Stock = 0 THEN 'PASS' ELSE 'FAIL' END AS Result, CAST(Stock AS VARCHAR(20)) AS Actual
FROM   dbo.Products WHERE ProductId = 8
UNION ALL
SELECT 'INV-04 Đúng 5 đơn chứa SP8',
       CASE WHEN COUNT(DISTINCT OrderId) = 5 THEN 'PASS' ELSE 'FAIL' END,
       CONCAT('orders=', COUNT(DISTINCT OrderId))
FROM   dbo.OrderItems WHERE ProductId = 8
UNION ALL
SELECT 'INV-04 Không có sản phẩm nào Stock < 0',
       CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END, CONCAT('violations=', COUNT(*))
FROM   dbo.Products WHERE Stock < 0;

-- INV-05: SP10 hết hàng -> không có đơn nào chứa SP10
SELECT CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END AS [INV-05], COUNT(*) AS DonChuaSP10
FROM   dbo.OrderItems WHERE ProductId = 10;

-- INV-06: chuỗi đặt SP8 x4, x1, x1 -> kho cuối = 0, log: -4, -1
SELECT CASE WHEN (SELECT Stock FROM dbo.Products WHERE ProductId = 8) = 0
             AND (SELECT COUNT(*) FROM dbo.InventoryLogs WHERE ProductId = 8 AND Reason = 'ORDER_CREATED') = 2
             AND (SELECT SUM(ChangeQty) FROM dbo.InventoryLogs WHERE ProductId = 8 AND Reason = 'ORDER_CREATED') = -5
            THEN 'PASS' ELSE 'FAIL' END AS [INV-06];

-- INV-07: giá trị Stock để đối chiếu với GET /api/products/6 (kỳ vọng 57 sau ORD-01)
SELECT ProductId, Stock FROM dbo.Products WHERE ProductId = 6;

-- INV-08: hủy đồng thời đơn #3 -> chỉ hoàn kho 1 lần (SP4: 37 -> 40)
SELECT 'INV-08 Stock SP4 = 40 (hoàn đúng 1 lần)' AS CheckName,
       CASE WHEN Stock = 40 THEN 'PASS' ELSE 'FAIL' END AS Result, CAST(Stock AS VARCHAR(20)) AS Actual
FROM   dbo.Products WHERE ProductId = 4
UNION ALL
SELECT 'INV-08 Chỉ 1 log ORDER_CANCELLED cho đơn #3',
       CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END, CONCAT('logs=', COUNT(*))
FROM   dbo.InventoryLogs WHERE OrderId = 3 AND Reason = 'ORDER_CANCELLED';

-- INV-10: sau PUT stock = 70 cho SP6
SELECT CASE WHEN Stock = 70 THEN 'PASS' ELSE 'FAIL' END AS [INV-10], Stock FROM dbo.Products WHERE ProductId = 6;
SELECT TOP (3) * FROM dbo.InventoryLogs WHERE ProductId = 6 ORDER BY LogId DESC;  -- có MANUAL_ADJUST nếu spec yêu cầu
GO

/* =====================================================================
   6. SECURITY (SEC-xx)
   ===================================================================== */

-- SEC-01, SEC-02, SEC-08, SEC-10, SEC-11: request bị chặn -> DB không đổi (mục 2)

-- SEC-03: SQL injection - bảng Products còn nguyên, chuỗi lưu như dữ liệu thường
SELECT 'SEC-03 Bảng Products còn tồn tại' AS CheckName,
       CASE WHEN OBJECT_ID('dbo.Products', 'U') IS NOT NULL THEN 'PASS' ELSE 'FAIL - bảng bị xóa!' END AS Result
UNION ALL
SELECT 'SEC-03 Không mất dữ liệu seed (>= 12 sản phẩm)',
       CASE WHEN COUNT(*) >= 12 THEN 'PASS' ELSE 'FAIL' END
FROM   dbo.Products
UNION ALL
SELECT 'SEC-03 Name lưu nguyên chuỗi đã gửi (nếu API chấp nhận)',
       CASE WHEN COUNT(*) = 1 THEN 'PASS' WHEN COUNT(*) = 0 THEN 'N/A - API từ chối (400)' ELSE 'FAIL' END
FROM   dbo.Products WHERE Sku = 'SQLI-1' AND Name = N'''; DROP TABLE Products; --';

-- SEC-05: XSS - xem tên đã lưu (nguyên văn hoặc đã làm sạch theo spec)
SELECT Sku, Name FROM dbo.Products WHERE Sku = 'XSS-1';

-- SEC-06: IDOR - đơn #1 của khách 1 không bị khách 2 hủy
SELECT 'SEC-06 Đơn #1 vẫn CONFIRMED' AS CheckName,
       CASE WHEN Status = 'CONFIRMED' THEN 'PASS' ELSE 'FAIL - hủy được đơn người khác' END AS Result
FROM   dbo.Orders WHERE OrderId = 1
UNION ALL
SELECT 'SEC-06 Stock SP1=98, SP3=29 không đổi',
       CASE WHEN MAX(CASE WHEN ProductId = 1 THEN Stock END) = 98
             AND MAX(CASE WHEN ProductId = 3 THEN Stock END) = 29 THEN 'PASS' ELSE 'FAIL' END
FROM   dbo.Products WHERE ProductId IN (1, 3);

-- SEC-07: client gửi unitPrice=1 / totalAmount=1 -> server phải dùng giá DB (890000)
DECLARE @oid07 INT = (SELECT MAX(OrderId) FROM dbo.Orders);
SELECT 'SEC-07 UnitPrice = 890000' AS CheckName,
       CASE WHEN MAX(UnitPrice) = 890000 THEN 'PASS' ELSE 'FAIL - tin giá do client gửi' END AS Result,
       CAST(MAX(UnitPrice) AS VARCHAR(30)) AS Actual
FROM   dbo.OrderItems WHERE OrderId = @oid07
UNION ALL
SELECT 'SEC-07 TotalAmount = 890000',
       CASE WHEN TotalAmount = 890000 THEN 'PASS' ELSE 'FAIL' END, CAST(TotalAmount AS VARCHAR(30))
FROM   dbo.Orders WHERE OrderId = @oid07;
GO
