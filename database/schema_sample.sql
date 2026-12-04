/* =====================================================================
   E-commerce Order & Inventory API - Test Database
   DBMS   : SQL Server 2016 trở lên (dùng DROP IF EXISTS, THROW)
   Cách chạy: mở bằng SSMS -> Execute (F5). Script chạy lại được nhiều lần
              (sẽ XÓA và tạo lại toàn bộ object trong EcommerceTestDB).
   Thứ tự : 1) schema.sql   2) seed-data.sql

   Mã lỗi nghiệp vụ trong stored procedure (THROW):
     50001  Giỏ hàng rỗng
     50002  Số lượng phải > 0
     50003  Khách hàng không tồn tại hoặc đã bị khóa
     50004  Sản phẩm không tồn tại
     50005  Sản phẩm đã ngừng bán
     50006  Không đủ tồn kho
     50007  Đơn hàng không tồn tại
     50008  Đơn hàng đã bị hủy trước đó
   ===================================================================== */

USE master;
GO
IF DB_ID(N'EcommerceTestDB') IS NULL
    CREATE DATABASE EcommerceTestDB;
GO
USE EcommerceTestDB;
GO

/* ---------- 0. Dọn dẹp (đúng thứ tự phụ thuộc) ---------- */
DROP VIEW      IF EXISTS dbo.vw_StockReconciliation;
DROP PROCEDURE IF EXISTS dbo.sp_CancelOrder;
DROP PROCEDURE IF EXISTS dbo.sp_CreateOrder;
DROP TABLE     IF EXISTS dbo.InventoryLogs;
DROP TABLE     IF EXISTS dbo.OrderItems;
DROP TABLE     IF EXISTS dbo.Orders;
DROP TABLE     IF EXISTS dbo.Products;
DROP TABLE     IF EXISTS dbo.Categories;
DROP TABLE     IF EXISTS dbo.Customers;
DROP TYPE      IF EXISTS dbo.OrderItemType;
GO

/* ---------- 1. Bảng ---------- */
CREATE TABLE dbo.Customers (
    CustomerId  INT IDENTITY(1,1) NOT NULL,
    FullName    NVARCHAR(100) NOT NULL,
    Email       VARCHAR(150)  NOT NULL,
    Phone       VARCHAR(20)   NULL,
    IsActive   SMALLINT        NOT NULL CONSTRAINT DF_Customers_IsActive  DEFAULT (1),
    CreatedAt   DATETIME  NOT NULL CONSTRAINT DF_Customers_CreatedAt DEFAULT (GETDATE()),
    CONSTRAINT PK_Customers       PRIMARY KEY (CustomerId),
    CONSTRAINT UQ_Customers_Email UNIQUE (Email),
    CONSTRAINT CK_Customers_Email CHECK (Email LIKE '%_@_%._%')
);

CREATE TABLE dbo.Categories (
    CategoryId  INT IDENTITY(1,1) NOT NULL,
    Name        NVARCHAR(100)     NOT NULL,
    CONSTRAINT PK_Categories      PRIMARY KEY (CategoryId),
    CONSTRAINT UQ_Categories_Name UNIQUE (Name)
);

CREATE TABLE dbo.Products (
    ProductId   INT IDENTITY(1,1) NOT NULL,
    CategoryId  INT               NULL,
    Sku         VARCHAR(50)       NOT NULL,
    Name        NVARCHAR(200)     NOT NULL,
    Description NVARCHAR(1000)    NULL,
    Price       DECIMAL(18,2)     NOT NULL,
    Stock       SMALLINT               NOT NULL CONSTRAINT DF_Products_Stock     DEFAULT (0),
    IsActive    BIT               NOT NULL CONSTRAINT DF_Products_IsActive  DEFAULT (1),
    CreatedAt  DATETIME    NOT NULL CONSTRAINT DF_Products_CreatedAt DEFAULT (GETDATE()),
    UpdatedAt  DATETIME     NOT NULL CONSTRAINT DF_Products_UpdatedAt DEFAULT (GETDATE()),
    RowVer      ROWVERSION,
    CONSTRAINT PK_Products          PRIMARY KEY (ProductId),
    CONSTRAINT UQ_Products_Sku      UNIQUE (Sku),
    CONSTRAINT FK_Products_Category FOREIGN KEY (CategoryId) REFERENCES dbo.Categories(CategoryId),
    CONSTRAINT CK_Products_Price    CHECK (Price > 0),
    CONSTRAINT CK_Products_Stock    CHECK (Stock >= 0)          -- tồn kho không bao giờ âm
);

CREATE TABLE dbo.Orders (
    OrderId      INT IDENTITY(1,1) NOT NULL,
    CustomerId   INT               NOT NULL,
    Status       VARCHAR(20)       NOT NULL CONSTRAINT DF_Orders_Status    DEFAULT ('PENDING'),
    TotalAmount  DECIMAL(18,2)     NOT NULL CONSTRAINT DF_Orders_Total     DEFAULT (0),
    CreatedAt    DATETIME     NOT NULL CONSTRAINT DF_Orders_CreatedAt DEFAULT (GETDATE()),
    UpdatedAt    DATETIME      NOT NULL CONSTRAINT DF_Orders_UpdatedAt DEFAULT (GETDATE()),
    CancelledAt  DATETIME      NULL,
    CONSTRAINT PK_Orders          PRIMARY KEY (OrderId),
    CONSTRAINT FK_Orders_Customer FOREIGN KEY (CustomerId) REFERENCES dbo.Customers(CustomerId),
    CONSTRAINT CK_Orders_Status   CHECK (Status IN ('PENDING','CONFIRMED','CANCELLED')),
    CONSTRAINT CK_Orders_Total    CHECK (TotalAmount >= 0)
);

CREATE TABLE dbo.OrderItems (
    OrderItemId INT IDENTITY(1,1) NOT NULL,
    OrderId     INT               NOT NULL,
    ProductId   INT               NOT NULL,
    Quantity    INT               NOT NULL,
    UnitPrice   DECIMAL(18,2)     NOT NULL,                      -- giá tại thời điểm đặt
    LineTotal   AS (CONVERT(DECIMAL(18,2), Quantity * UnitPrice)) PERSISTED,
    CONSTRAINT PK_OrderItems         PRIMARY KEY (OrderItemId),
    CONSTRAINT FK_OrderItems_Order   FOREIGN KEY (OrderId)   REFERENCES dbo.Orders(OrderId),
    CONSTRAINT FK_OrderItems_Product FOREIGN KEY (ProductId) REFERENCES dbo.Products(ProductId),
    CONSTRAINT CK_OrderItems_Qty     CHECK (Quantity > 0),
    CONSTRAINT CK_OrderItems_Price   CHECK (UnitPrice > 0)
);

CREATE TABLE dbo.InventoryLogs (
    LogId       INT IDENTITY(1,1) NOT NULL,
    ProductId   INT               NOT NULL,
    OrderId     INT               NULL,
    ChangeQty   INT               NOT NULL,   -- âm: trừ kho, dương: nhập/hoàn kho
    StockAfter  INT               NOT NULL,   -- tồn kho sau thay đổi
    Reason      VARCHAR(30)       NOT NULL,
    CreatedAt   DATETIME2(0)      NOT NULL CONSTRAINT DF_InvLogs_CreatedAt DEFAULT (SYSDATETIME()),
    CONSTRAINT PK_InventoryLogs         PRIMARY KEY (LogId),
    CONSTRAINT FK_InvLogs_Product       FOREIGN KEY (ProductId) REFERENCES dbo.Products(ProductId),
    CONSTRAINT FK_InvLogs_Order         FOREIGN KEY (OrderId)   REFERENCES dbo.Orders(OrderId),
    CONSTRAINT CK_InvLogs_ChangeQty     CHECK (ChangeQty <> 0),
    CONSTRAINT CK_InvLogs_StockAfter    CHECK (StockAfter >= 0),
    CONSTRAINT CK_InvLogs_Reason        CHECK (Reason IN ('INITIAL','ORDER_CREATED','ORDER_CANCELLED','MANUAL_ADJUST'))
);
GO

/* ---------- 2. Index ---------- */
CREATE INDEX IX_Products_CategoryId  ON dbo.Products (CategoryId);
CREATE INDEX IX_Products_IsActive    ON dbo.Products (IsActive) INCLUDE (Name, Price, Stock);
CREATE INDEX IX_Orders_CustomerId    ON dbo.Orders (CustomerId, CreatedAt DESC);
CREATE INDEX IX_OrderItems_OrderId   ON dbo.OrderItems (OrderId);
CREATE INDEX IX_OrderItems_ProductId ON dbo.OrderItems (ProductId);
CREATE INDEX IX_InvLogs_ProductId    ON dbo.InventoryLogs (ProductId, CreatedAt);
CREATE INDEX IX_InvLogs_OrderId      ON dbo.InventoryLogs (OrderId);
GO

/* ---------- 3. Kiểu bảng dùng cho giỏ hàng ---------- */
CREATE TYPE dbo.OrderItemType AS TABLE (
    ProductId INT NOT NULL,
    Quantity  INT NOT NULL
);
GO

/* ---------- 4. View đối soát tồn kho ----------
   Diff = Stock hiện tại - tổng ChangeQty trong InventoryLogs.
   Dữ liệu đúng thì Diff = 0 cho mọi sản phẩm.
   (Sản phẩm tạo bằng API mà không ghi log INITIAL sẽ lệch - đó là dữ liệu
    mong đợi, hoặc là bug cần báo tùy spec của bạn.) */
CREATE VIEW dbo.vw_StockReconciliation
AS
SELECT  p.ProductId,
        p.Sku,
        p.Stock                                   AS CurrentStock,
        ISNULL(SUM(l.ChangeQty), 0)               AS LogTotal,
        p.Stock - ISNULL(SUM(l.ChangeQty), 0)     AS Diff
FROM    dbo.Products p
LEFT JOIN dbo.InventoryLogs l ON l.ProductId = p.ProductId
GROUP BY p.ProductId, p.Sku, p.Stock;
GO

/* ---------- 5. sp_CreateOrder ----------
   Tạo đơn + trừ kho + ghi log trong 1 transaction.
   - Gộp các dòng trùng sản phẩm.
   - Khóa dòng sản phẩm (UPDLOCK, HOLDLOCK) để tránh race condition (ORD-12).
   - Lỗi bất kỳ -> ROLLBACK toàn bộ (ORD-11).

   Ví dụ gọi:
       DECLARE @items dbo.OrderItemType, @oid INT;
       INSERT @items VALUES (1, 2), (3, 1);
       EXEC dbo.sp_CreateOrder @CustomerId = 1, @Items = @items, @OrderId = @oid OUTPUT;
       SELECT @oid AS NewOrderId;
*/
CREATE PROCEDURE dbo.sp_CreateOrder
    @CustomerId INT,
    @Items      dbo.OrderItemType READONLY,
    @OrderId    INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @OrderId = NULL;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM @Items)
            THROW 50001, N'Giỏ hàng rỗng.', 1;

        IF EXISTS (SELECT 1 FROM @Items WHERE Quantity <= 0)
            THROW 50002, N'Số lượng phải lớn hơn 0.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Customers WHERE CustomerId = @CustomerId AND IsActive = 1)
            THROW 50003, N'Khách hàng không tồn tại hoặc đã bị khóa.', 1;

        DECLARE @Merged TABLE (ProductId INT PRIMARY KEY, Quantity BIGINT NOT NULL);
        DECLARE @Locked TABLE (ProductId INT PRIMARY KEY, Price DECIMAL(18,2) NOT NULL,
                               Stock INT NOT NULL, IsActive BIT NOT NULL);
        DECLARE @NewOrderId INT;

        INSERT @Merged (ProductId, Quantity)
        SELECT ProductId, SUM(CAST(Quantity AS BIGINT))
        FROM   @Items
        GROUP BY ProductId;

        BEGIN TRAN;

        INSERT @Locked (ProductId, Price, Stock, IsActive)
        SELECT p.ProductId, p.Price, p.Stock, p.IsActive
        FROM   dbo.Products p WITH (UPDLOCK, HOLDLOCK)
        WHERE  p.ProductId IN (SELECT ProductId FROM @Merged);

        IF EXISTS (SELECT 1 FROM @Merged m
                   WHERE NOT EXISTS (SELECT 1 FROM @Locked l WHERE l.ProductId = m.ProductId))
            THROW 50004, N'Sản phẩm không tồn tại.', 1;

        IF EXISTS (SELECT 1 FROM @Locked WHERE IsActive = 0)
            THROW 50005, N'Sản phẩm đã ngừng bán.', 1;

        IF EXISTS (SELECT 1 FROM @Merged m JOIN @Locked l ON l.ProductId = m.ProductId
                   WHERE l.Stock < m.Quantity)
            THROW 50006, N'Không đủ tồn kho.', 1;

        INSERT dbo.Orders (CustomerId, Status, TotalAmount)
        VALUES (@CustomerId, 'PENDING', 0);
        SET @NewOrderId = SCOPE_IDENTITY();

        INSERT dbo.OrderItems (OrderId, ProductId, Quantity, UnitPrice)
        SELECT @NewOrderId, m.ProductId, CAST(m.Quantity AS INT), l.Price
        FROM   @Merged m
        JOIN   @Locked l ON l.ProductId = m.ProductId;

        UPDATE p
        SET    p.Stock     = p.Stock - CAST(m.Quantity AS INT),
               p.UpdatedAt = SYSDATETIME()
        FROM   dbo.Products p
        JOIN   @Merged m ON m.ProductId = p.ProductId;

        INSERT dbo.InventoryLogs (ProductId, OrderId, ChangeQty, StockAfter, Reason)
        SELECT m.ProductId, @NewOrderId, -CAST(m.Quantity AS INT), p.Stock, 'ORDER_CREATED'
        FROM   @Merged m
        JOIN   dbo.Products p ON p.ProductId = m.ProductId;

        UPDATE dbo.Orders
        SET    TotalAmount = (SELECT SUM(LineTotal) FROM dbo.OrderItems WHERE OrderId = @NewOrderId)
        WHERE  OrderId = @NewOrderId;

        COMMIT TRAN;

        SET @OrderId = @NewOrderId;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH
END;
GO

/* ---------- 6. sp_CancelOrder ----------
   Hủy đơn + hoàn kho + ghi log. Hủy lần 2 sẽ báo lỗi 50008 (không cộng kho 2 lần).

   Ví dụ gọi:  EXEC dbo.sp_CancelOrder @OrderId = 3;
*/
CREATE PROCEDURE dbo.sp_CancelOrder
    @OrderId INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        DECLARE @Status VARCHAR(20) = NULL;

        BEGIN TRAN;

        SELECT @Status = Status
        FROM   dbo.Orders WITH (UPDLOCK, HOLDLOCK)
        WHERE  OrderId = @OrderId;

        IF @Status IS NULL
            THROW 50007, N'Đơn hàng không tồn tại.', 1;

        IF @Status = 'CANCELLED'
            THROW 50008, N'Đơn hàng đã bị hủy trước đó.', 1;

        UPDATE dbo.Orders
        SET    Status      = 'CANCELLED',
               CancelledAt = SYSDATETIME(),
               UpdatedAt   = SYSDATETIME()
        WHERE  OrderId = @OrderId;

        UPDATE p
        SET    p.Stock     = p.Stock + oi.Quantity,
               p.UpdatedAt = SYSDATETIME()
        FROM   dbo.Products p
        JOIN  (SELECT ProductId, SUM(Quantity) AS Quantity
               FROM   dbo.OrderItems
               WHERE  OrderId = @OrderId
               GROUP BY ProductId) oi ON oi.ProductId = p.ProductId;

        INSERT dbo.InventoryLogs (ProductId, OrderId, ChangeQty, StockAfter, Reason)
        SELECT oi.ProductId, @OrderId, oi.Quantity, p.Stock, 'ORDER_CANCELLED'
        FROM  (SELECT ProductId, SUM(Quantity) AS Quantity
               FROM   dbo.OrderItems
               WHERE  OrderId = @OrderId
               GROUP BY ProductId) oi
        JOIN   dbo.Products p ON p.ProductId = oi.ProductId;

        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH
END;
GO

PRINT N'Tạo schema EcommerceTestDB thành công.';
GO
