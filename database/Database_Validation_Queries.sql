-- ===============================================================================
-- DỰ ÁN: E-COMMERCE ORDER & INVENTORY API SYSTEM
-- MỤC ĐÍCH: KIỂM THỬ TÍNH TOÀN VẸN VÀ ĐỐI SOÁT DỮ LIỆU TẦNG DATABASE (SQL SERVER)
-- TÁC GIẢ: TRẦN THỊ MỸ HẠNH (TESTER)
-- ===============================================================================

USE ECommerceDB;
GO

-- 1. KHỞI TẠO VÀ KIỂM TRA DỮ LIỆU BAN ĐẦU KHONG SẢN PHẨM KHỔ (PRE-TEST STATE)
DECLARE @TestProductID INT = 101;
DECLARE @InitialStock INT;

SELECT @InitialStock = stock_quantity 
FROM inventory 
WHERE product_id = @TestProductID;

PRINT N'---> Số lượng tồn kho ban đầu của sản phẩm ' + CAST(@TestProductID AS VARCHAR) + N' là: ' + CAST(@InitialStock AS VARCHAR);
GO

-- 2. VERIFY ĐƠN HÀNG VỪA TẠO TỪ API (TC_DB_01 & TC_DB_02)
DECLARE @TargetOrderID INT = 5001; -- Nhập Order ID lấy từ Response API

PRINT N'=== CHECK BẢNG ORDERS ===';
SELECT 
    order_id,
    user_id,
    total_amount,
    status,
    created_at
FROM orders 
WHERE order_id = @TargetOrderID;

PRINT N'=== CHECK BẢNG ORDER_ITEMS ===';
SELECT 
    item_id,
    order_id,
    product_id,
    quantity,
    unit_price,
    (quantity * unit_price) AS subtotal
FROM order_items
WHERE order_id = @TargetOrderID;
GO

-- 3. KIỂM TRA ĐỐI SOÁT TRỪ TỒN KHO KHO HÀNG (TC_DB_03)
DECLARE @ProductID INT = 101;
DECLARE @OrderID INT = 5001;

SELECT 
    p.product_id,
    p.product_name,
    i.stock_quantity AS current_stock,
    oi.quantity AS ordered_quantity,
    (i.stock_quantity + oi.quantity) AS stock_before_order
FROM inventory i
JOIN products p ON i.product_id = p.product_id
JOIN order_items oi ON oi.product_id = p.product_id
WHERE p.product_id = @ProductID AND oi.order_id = @OrderID;
GO

-- 4. BÁO CÁO TỔNG HỢP GIAO DỊCH VÀ BẤT THƯỜNG TRỪ TỒN KHO (DATA AUDIT QUERY)
SELECT 
    o.order_id,
    o.user_id,
    oi.product_id,
    oi.quantity,
    i.stock_quantity AS current_inventory,
    o.created_at
FROM orders o
INNER JOIN order_items oi ON o.order_id = oi.order_id
INNER JOIN inventory i ON oi.product_id = i.product_id
WHERE o.created_at >= CAST(GETDATE() AS DATE)
ORDER BY o.created_at DESC;
GO
