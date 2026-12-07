USE OrderInventoryDB;
GO
INSERT INTO Customers (FullName, Email, IsActive) VALUES
(N'Nguyễn Văn An',          'customer1@shop.test', 1),
(N'Trần Thị Bình',          'customer2@shop.test', 1),
(N'Lê Văn Cường',           'customer3@shop.test', 1),
(N'Phạm Thị Dung',          'customer4@shop.test', 1),
(N'Hoàng Văn Em (bị khóa)', 'customer5@shop.test', 0);

-- Mật khẩu tất cả tài khoản: Test@12345
INSERT INTO Users (Email, PasswordHash, Role, CustomerId) VALUES
('admin@shop.test',     CONVERT(CHAR(64), HASHBYTES('SHA2_256', 'Test@12345'), 2), 'Admin',    NULL),
('customer1@shop.test', CONVERT(CHAR(64), HASHBYTES('SHA2_256', 'Test@12345'), 2), 'Customer', 1),
('customer2@shop.test', CONVERT(CHAR(64), HASHBYTES('SHA2_256', 'Test@12345'), 2), 'Customer', 2),
('customer3@shop.test', CONVERT(CHAR(64), HASHBYTES('SHA2_256', 'Test@12345'), 2), 'Customer', 3),
('customer4@shop.test', CONVERT(CHAR(64), HASHBYTES('SHA2_256', 'Test@12345'), 2), 'Customer', 4),
('customer5@shop.test', CONVERT(CHAR(64), HASHBYTES('SHA2_256', 'Test@12345'), 2), 'Customer', 5);

INSERT INTO Categories (Name) VALUES (N'Áo'), (N'Quần'), (N'Giày dép'), (N'Phụ kiện');

-- Stock hiện tại của SP1, SP2, SP3, SP4 đã phản ánh các đơn #1-#3 bên dưới
INSERT INTO Products (Sku, Name, Price, Stock, OpeningStock, CategoryId, IsActive) VALUES
('TEE-001',     N'Áo thun cotton',        250000.00,  98, 100, 1, 1),  -- 1
('SHIRT-001',   N'Áo sơ mi trắng',        350000.00,  50,  50, 1, 1),  -- 2
('JEAN-001',    N'Quần jean cao cấp',    1000000.00,  29,  30, 2, 1),  -- 3
('PANT-001',    N'Quần kaki',             400000.00,  37,  40, 2, 1),  -- 4
('SANDAL-001',  N'Dép sandal',             99999.99, 200, 200, 3, 1),  -- 5
('SNEAKER-001', N'Giày sneaker',          890000.00,  60,  60, 3, 1),  -- 6
('LOAFER-001',  N'Giày lười',             520000.00,  80,  80, 3, 1),  -- 7
('BAG-001',     N'Balo laptop',           600000.00,   5,   5, 4, 1),  -- 8  (tồn 5)
('CAP-001',     N'Mũ lưỡi trai',          120000.00,   1,   1, 4, 1),  -- 9  (tồn 1)
('BELT-001',    N'Thắt lưng da',          300000.00,   0,   0, 4, 1),  -- 10 (hết hàng)
('COAT-OLD',    N'Áo khoác (ngừng bán)',  700000.00,  10,  10, 4, 0),  -- 11 (ngừng bán)
('WALLET-001',  N'Ví da',                 450000.00,  30,  30, 4, 1);  -- 12

INSERT INTO Orders (CustomerId, Status, TotalAmount, CancelledAt) VALUES
(1, 'CONFIRMED', 1500000.00, NULL),                 -- #1: SP1 x2 + SP3 x1
(1, 'CANCELLED',  700000.00, SYSUTCDATETIME()),     -- #2: SP2 x2 (đã hủy, đã hoàn kho)
(1, 'PENDING',   1200000.00, NULL);                 -- #3: SP4 x3

INSERT INTO OrderItems (OrderId, ProductId, Quantity, UnitPrice) VALUES
(1, 1, 2,  250000.00),
(1, 3, 1, 1000000.00),
(2, 2, 2,  350000.00),
(3, 4, 3,  400000.00);

INSERT INTO InventoryLogs (ProductId, OrderId, ChangeQty, StockAfter, Reason) VALUES
(1, 1, -2, 98, 'ORDER_CREATED'),
(3, 1, -1, 29, 'ORDER_CREATED'),
(2, 2, -2, 48, 'ORDER_CREATED'),
(2, 2,  2, 50, 'ORDER_CANCELLED'),
(4, 3, -3, 37, 'ORDER_CREATED');
GO
