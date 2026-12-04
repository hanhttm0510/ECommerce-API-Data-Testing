/* =====================================================================
   Seed data cho EcommerceTestDB
   Chạy SAU schema.sql. Chạy lại được nhiều lần: xóa dữ liệu cũ rồi nạp lại,
   ID cố định để test case tham chiếu ổn định (dùng như "reset data" trước
   mỗi lần chạy test).

   BẢNG ÁNH XẠ ID <-> TEST CASE
   ---------------------------------------------------------------------
   Customers
     1  Nguyễn Văn An     (active)  - khách chính để test
     2  Trần Thị Bình     (active)
     3  Lê Minh Cường     (active)
     4  Phạm Thu Dung     (active)
     5  Hoàng Văn Em      (BỊ KHÓA) - đặt hàng phải lỗi (50003)

   Products (tồn kho SAU khi seed xong, đã tính các đơn mẫu bên dưới)
     1  TEE-001        150,000        98   (sau đơn #1)
     2  JEAN-001       450,000        50   (đơn #2 bị hủy -> đã hoàn kho)
     3  SHOE-001     1,200,000        29   (sau đơn #1)
     4  BAG-001        350,000        37   (sau đơn #3)
     5  HAT-001         99,999.99     20   -> ORD-19 (số thập phân)
     6  EAR-001        890,000        60
     7  PWR-001        520,000        80
     8  TEST-STOCK5     10,000         5   -> ORD-03, ORD-04 (biên tồn kho)
     9  TEST-STOCK1     10,000         1   -> ORD-12 (race condition)
    10  TEST-ZERO       10,000         0   -> hết hàng
    11  TEST-INACTIVE   10,000        10   -> ORD-08 (ngừng bán, IsActive=0)
    12  TEST-UNICODE 2,500,000        15   -> PRD-08 (tiếng Việt, ký tự đặc biệt)

   Orders mẫu
     #1 CONFIRMED  khách 1  SP1x2 + SP3x1 = 1,500,000
     #2 CANCELLED  khách 2  SP2x1          =   450,000
     #3 PENDING    khách 1  SP4x3          = 1,050,000   -> dùng test hủy đơn
   ===================================================================== */

USE EcommerceTestDB;
GO
SET NOCOUNT ON;
GO

/* ---------- 1. Xóa dữ liệu cũ (đúng thứ tự khóa ngoại) ---------- */
DELETE FROM dbo.InventoryLogs;
DELETE FROM dbo.OrderItems;
DELETE FROM dbo.Orders;
DELETE FROM dbo.Products;
DELETE FROM dbo.Categories;
DELETE FROM dbo.Customers;
GO

/* Reset identity về 0 (chỉ khi bảng đã từng có dữ liệu, tránh ID đầu tiên = 0) */
IF EXISTS (SELECT 1 FROM sys.identity_columns WHERE object_id = OBJECT_ID('dbo.Orders') AND last_value IS NOT NULL)
    DBCC CHECKIDENT ('dbo.Orders', RESEED, 0) WITH NO_INFOMSGS;
IF EXISTS (SELECT 1 FROM sys.identity_columns WHERE object_id = OBJECT_ID('dbo.OrderItems') AND last_value IS NOT NULL)
    DBCC CHECKIDENT ('dbo.OrderItems', RESEED, 0) WITH NO_INFOMSGS;
IF EXISTS (SELECT 1 FROM sys.identity_columns WHERE object_id = OBJECT_ID('dbo.InventoryLogs') AND last_value IS NOT NULL)
    DBCC CHECKIDENT ('dbo.InventoryLogs', RESEED, 0) WITH NO_INFOMSGS;
GO

/* ---------- 2. Customers ---------- */
SET IDENTITY_INSERT dbo.Customers ON;
INSERT dbo.Customers (CustomerId, FullName, Email, Phone, IsActive) VALUES
 (1, N'Nguyễn Văn An',  'an.nguyen@example.com',   '0901000001', 1),
 (2, N'Trần Thị Bình',  'binh.tran@example.com',   '0901000002', 1),
 (3, N'Lê Minh Cường',  'cuong.le@example.com',    '0901000003', 1),
 (4, N'Phạm Thu Dung',  'dung.pham@example.com',   '0901000004', 1),
 (5, N'Hoàng Văn Em',   'em.hoang@example.com',    '0901000005', 0);
SET IDENTITY_INSERT dbo.Customers OFF;
DBCC CHECKIDENT ('dbo.Customers', RESEED, 5) WITH NO_INFOMSGS;
GO

/* ---------- 3. Categories ---------- */
SET IDENTITY_INSERT dbo.Categories ON;
INSERT dbo.Categories (CategoryId, Name) VALUES
 (1, N'Thời trang'),
 (2, N'Phụ kiện'),
 (3, N'Điện tử'),
 (4, N'Dữ liệu kiểm thử');
SET IDENTITY_INSERT dbo.Categories OFF;
DBCC CHECKIDENT ('dbo.Categories', RESEED, 4) WITH NO_INFOMSGS;
GO

/* ---------- 4. Products (tồn kho GỐC trước khi tạo đơn mẫu) ---------- */
SET IDENTITY_INSERT dbo.Products ON;
INSERT dbo.Products (ProductId, CategoryId, Sku, Name, Description, Price, Stock, IsActive) VALUES
 ( 1, 1, 'TEE-001',        N'Áo thun cotton basic',        N'Áo thun cotton 100%, nhiều màu',        150000.00, 100, 1),
 ( 2, 1, 'JEAN-001',       N'Quần jean slim fit',          N'Quần jean nam co giãn',                 450000.00,  50, 1),
 ( 3, 2, 'SHOE-001',       N'Giày sneaker trắng',          N'Giày sneaker da tổng hợp',             1200000.00,  30, 1),
 ( 4, 2, 'BAG-001',        N'Balo laptop chống nước',      N'Balo 15.6 inch, chống nước',            350000.00,  40, 1),
 ( 5, 2, 'HAT-001',        N'Mũ lưỡi trai',                N'Mũ lưỡi trai - giá lẻ để test thập phân', 99999.99, 20, 1),
 ( 6, 3, 'EAR-001',        N'Tai nghe Bluetooth',          N'Tai nghe không dây chống ồn',           890000.00,  60, 1),
 ( 7, 3, 'PWR-001',        N'Sạc dự phòng 10000mAh',       N'Sạc nhanh 20W',                         520000.00,  80, 1),
 ( 8, 4, 'TEST-STOCK5',    N'[TEST] Sản phẩm tồn kho 5',   N'Dùng test biên tồn kho',                 10000.00,   5, 1),
 ( 9, 4, 'TEST-STOCK1',    N'[TEST] Sản phẩm tồn kho 1',   N'Dùng test race condition',               10000.00,   1, 1),
 (10, 4, 'TEST-ZERO',      N'[TEST] Sản phẩm hết hàng',    N'Tồn kho = 0',                            10000.00,   0, 1),
 (11, 4, 'TEST-INACTIVE',  N'[TEST] Sản phẩm ngừng bán',   N'IsActive = 0',                           10000.00,  10, 0),
 (12, 4, 'TEST-UNICODE',   N'Áo dài lụa – Đặc biệt "Hà Nội" <b>&</b>', N'Tên có dấu tiếng Việt và ký tự đặc biệt', 2500000.00, 15, 1);
SET IDENTITY_INSERT dbo.Products OFF;
DBCC CHECKIDENT ('dbo.Products', RESEED, 12) WITH NO_INFOMSGS;
GO

/* ---------- 5. Log tồn kho ban đầu (để đối soát vw_StockReconciliation = 0) ---------- */
INSERT dbo.InventoryLogs (ProductId, OrderId, ChangeQty, StockAfter, Reason)
SELECT ProductId, NULL, Stock, Stock, 'INITIAL'
FROM   dbo.Products
WHERE  Stock > 0;
GO

/* ---------- 6. Đơn hàng mẫu (tạo qua stored procedure để dữ liệu nhất quán) ---------- */
DECLARE @items dbo.OrderItemType, @oid INT;

-- Đơn #1: khách 1 - SP1 x2, SP3 x1 -> CONFIRMED
INSERT @items VALUES (1, 2), (3, 1);
EXEC dbo.sp_CreateOrder @CustomerId = 1, @Items = @items, @OrderId = @oid OUTPUT;
UPDATE dbo.Orders SET Status = 'CONFIRMED', UpdatedAt = GETDATE() WHERE OrderId = @oid;

-- Đơn #2: khách 2 - SP2 x1 -> tạo xong rồi HỦY (có sẵn đơn CANCELLED để test)
DELETE FROM @items;
INSERT @items VALUES (2, 1);
EXEC dbo.sp_CreateOrder @CustomerId = 2, @Items = @items, @OrderId = @oid OUTPUT;
EXEC dbo.sp_CancelOrder @OrderId = @oid;

-- Đơn #3: khách 1 - SP4 x3 -> giữ PENDING
DELETE FROM @items;
INSERT @items VALUES (4, 3);
EXEC dbo.sp_CreateOrder @CustomerId = 1, @Items = @items, @OrderId = @oid OUTPUT;
GO

/* ---------- 7. Kiểm tra nhanh sau khi seed ---------- */
SELECT 'Customers'     AS TableName, COUNT(*) AS Total FROM dbo.Customers     UNION ALL   -- 5
SELECT 'Categories',                 COUNT(*)          FROM dbo.Categories    UNION ALL   -- 4
SELECT 'Products',                   COUNT(*)          FROM dbo.Products      UNION ALL   -- 12
SELECT 'Orders',                     COUNT(*)          FROM dbo.Orders        UNION ALL   -- 3
SELECT 'OrderItems',                 COUNT(*)          FROM dbo.OrderItems    UNION ALL   -- 4
SELECT 'InventoryLogs',              COUNT(*)          FROM dbo.InventoryLogs;             -- 11 INITIAL + 4 trừ + 1 hoàn = 16

SELECT OrderId, CustomerId, Status, TotalAmount FROM dbo.Orders ORDER BY OrderId;
SELECT ProductId, Sku, Stock FROM dbo.Products ORDER BY ProductId;

-- Phải trả về 0 dòng (tồn kho khớp tổng log)
SELECT * FROM dbo.vw_StockReconciliation WHERE Diff <> 0;
GO
