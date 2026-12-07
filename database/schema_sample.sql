
IF DB_ID('OrderInventoryDB') IS NULL CREATE DATABASE OrderInventoryDB;
GO
USE OrderInventoryDB;
GO
DROP VIEW  IF EXISTS vw_StockReconciliation;
DROP TABLE IF EXISTS IdempotencyKeys;
DROP TABLE IF EXISTS InventoryLogs;
DROP TABLE IF EXISTS OrderItems;
DROP TABLE IF EXISTS Orders;
DROP TABLE IF EXISTS Products;
DROP TABLE IF EXISTS Categories;
DROP TABLE IF EXISTS Users;
DROP TABLE IF EXISTS Customers;
GO
CREATE TABLE Customers (
    CustomerId INT IDENTITY(1,1) PRIMARY KEY,
    FullName   NVARCHAR(100) NOT NULL,
    Email      NVARCHAR(150) NOT NULL UNIQUE,
    IsActive   BIT NOT NULL DEFAULT 1,
    CreatedAt  DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE TABLE Users (
    UserId       INT IDENTITY(1,1) PRIMARY KEY,
    Email        NVARCHAR(150) NOT NULL UNIQUE,
    PasswordHash CHAR(64) NOT NULL,                       -- SHA-256 hex (chỉ dùng cho demo/test)
    Role         NVARCHAR(20) NOT NULL CHECK (Role IN ('Admin','Customer')),
    CustomerId   INT NULL REFERENCES Customers(CustomerId)
);
CREATE TABLE Categories (
    CategoryId INT IDENTITY(1,1) PRIMARY KEY,
    Name       NVARCHAR(100) NOT NULL UNIQUE
);
CREATE TABLE Products (
    ProductId    INT IDENTITY(1,1) PRIMARY KEY,
    Sku          NVARCHAR(50)  NOT NULL CONSTRAINT UQ_Products_Sku UNIQUE,
    Name         NVARCHAR(200) NOT NULL,
    Price        DECIMAL(18,2) NOT NULL CONSTRAINT CK_Products_Price CHECK (Price > 0),
    Stock        INT NOT NULL CONSTRAINT CK_Products_Stock CHECK (Stock >= 0),
    OpeningStock INT NOT NULL,                            -- tồn kho ban đầu, dùng để đối soát
    CategoryId   INT NULL REFERENCES Categories(CategoryId),
    IsActive     BIT NOT NULL DEFAULT 1,
    CreatedAt    DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    UpdatedAt    DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE TABLE Orders (
    OrderId     INT IDENTITY(1,1) PRIMARY KEY,
    CustomerId  INT NOT NULL REFERENCES Customers(CustomerId),
    Status      NVARCHAR(20) NOT NULL CONSTRAINT CK_Orders_Status CHECK (Status IN ('PENDING','CONFIRMED','CANCELLED')),
    TotalAmount DECIMAL(18,2) NOT NULL,
    CreatedAt   DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    CancelledAt DATETIME2 NULL
);
CREATE TABLE OrderItems (
    OrderItemId INT IDENTITY(1,1) PRIMARY KEY,
    OrderId     INT NOT NULL REFERENCES Orders(OrderId),
    ProductId   INT NOT NULL REFERENCES Products(ProductId),
    Quantity    INT NOT NULL CONSTRAINT CK_OrderItems_Qty CHECK (Quantity > 0),
    UnitPrice   DECIMAL(18,2) NOT NULL,
    LineTotal   AS (Quantity * UnitPrice) PERSISTED
);
CREATE TABLE InventoryLogs (
    LogId      INT IDENTITY(1,1) PRIMARY KEY,
    ProductId  INT NOT NULL REFERENCES Products(ProductId),
    OrderId    INT NULL REFERENCES Orders(OrderId),
    ChangeQty  INT NOT NULL,
    StockAfter INT NOT NULL,
    Reason     NVARCHAR(30) NOT NULL,                     -- ORDER_CREATED | ORDER_CANCELLED | MANUAL_ADJUST
    CreatedAt  DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE TABLE IdempotencyKeys (
    KeyValue  NVARCHAR(100) PRIMARY KEY,
    OrderId   INT NOT NULL REFERENCES Orders(OrderId),
    CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
);
GO
-- Diff <> 0 nghĩa là tồn kho hiện tại không khớp OpeningStock + tổng thay đổi trong log
CREATE VIEW vw_StockReconciliation AS
SELECT p.ProductId, p.Sku, p.OpeningStock,
       ISNULL(l.TotalChange, 0)                       AS TotalChange,
       p.OpeningStock + ISNULL(l.TotalChange, 0)      AS ExpectedStock,
       p.Stock                                        AS ActualStock,
       p.Stock - (p.OpeningStock + ISNULL(l.TotalChange, 0)) AS Diff
FROM Products p
LEFT JOIN (SELECT ProductId, SUM(ChangeQty) AS TotalChange FROM InventoryLogs GROUP BY ProductId) l
       ON l.ProductId = p.ProductId;
GO
