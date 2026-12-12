# 
ECommerce-API-Data-Testing

API quản lý **sản phẩm, đơn hàng và tồn kho** (tự động trừ kho khi tạo đơn, hoàn kho khi hủy đơn), kèm **bộ 77 test case** và **Test Console** chạy trên trình duyệt. Dự án dùng làm hệ thống mục tiêu (system under test) cho portfolio QA/Tester.

## Tính năng
- Sản phẩm: CRUD, SKU duy nhất, danh mục, ngừng bán, phân trang, lọc theo danh mục, tìm theo từ khóa.
- Đơn hàng: tạo đơn nhiều dòng, tính tổng tiền, trừ kho trong một transaction (có thể rollback), hủy đơn và hoàn kho, `Idempotency-Key`.
- Tồn kho: nhật ký `InventoryLogs`, view đối soát `vw_StockReconciliation`, khóa dòng chống bán vượt kho khi nhiều request đồng thời.
- Bảo mật: đăng nhập JWT, phân quyền Admin/Customer, chống SQL injection (truy vấn tham số hóa), giới hạn tốc độ, chỉ nhận JSON.

## Công nghệ
Node.js 18+, Express, SQL Server (mssql), JWT.

## Cấu trúc
```
├── src/            API (app.js, auth.js, validate.js, db.js, server.js)
├── public/         Test Console (index.html)
├── scripts/        reset-db.js (nạp lại schema + dữ liệu mẫu)
├── docs/           Test-Cases.xlsx (77 test case + Bug Report)
├── schema.sql      Tạo bảng, view
├── seed-data.sql   Dữ liệu mẫu khớp test case
└── .env.example    Mẫu cấu hình
```

## Cài đặt và chạy
1. Cài Node.js 18+ và SQL Server (Express/Developer). Bật đăng nhập SQL Server authentication và TCP/IP.
2. `npm install`
3. Copy `.env.example` thành `.env`, sửa thông tin kết nối DB (`DB_SERVER`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`).
4. `npm run reset-db` (tạo database, bảng và dữ liệu mẫu). Hoặc chạy `schema.sql` rồi `seed-data.sql` trong SSMS.
5. `npm start`, mở http://localhost:3000

## Test Console
Mở http://localhost:3000 để dùng giao diện test:
- **Kiểm tra tự động:** chạy 26 kiểm tra (xác thực, phân quyền, validation, trừ kho, hủy đơn, 405/415) và hiện PASS/FAIL.
- **Sản phẩm / Đơn hàng:** gọi API bằng form, ô trống không được gửi, giá trị sai kiểu được gửi nguyên dạng để test validation.
- **API Console:** gửi request tùy ý, chọn token hiện tại, không token hoặc token tùy chỉnh, chọn Content-Type.

## Tài khoản (mật khẩu: `Test@12345`)
| Email | Vai trò |
|---|---|
| admin@shop.test | Admin |
| customer1@shop.test, customer2@shop.test, customer3@shop.test, customer4@shop.test | Customer (customerId 1 đến 4) |
| customer5@shop.test | Customer (bị khóa, customerId 5) |

Đăng nhập: `POST /api/auth/login` rồi gửi header `Authorization: Bearer <token>`.

## API
| Method | Path | Quyền | Mã trả về |
|---|---|---|---|
| POST | /api/auth/login | công khai | 200 / 400 / 401 |
| GET | /api/products?page&pageSize&categoryId&keyword | công khai | 200 / 400 |
| GET | /api/products/:id | công khai | 200 / 400 / 404 |
| POST | /api/products | Admin | 201 / 400 / 401 / 403 / 409 / 415 |
| PUT | /api/products/:id | Admin | 200 / 400 / 404 |
| DELETE | /api/products/:id | Admin | 204 / 404 / 409 |
| POST | /api/orders | đăng nhập | 201 / 400 / 403 / 404 / 409 |
| GET | /api/orders, /api/orders/:id | đăng nhập (khách chỉ xem đơn của mình) | 200 / 403 / 404 |
| PUT | /api/orders/:id/cancel | đăng nhập (khách chỉ hủy đơn của mình) | 200 / 403 / 404 / 409 |

## Tài liệu test
`docs/Test-Cases.xlsx` gồm 77 test case (Product 26, Order 29, Inventory 10, Security 12), sheet Summary và Bug Report.

Cách chạy:
1. Chạy `npm run reset-db` trước mỗi nhóm test để tồn kho về đúng dữ liệu mẫu.
2. Chạy smoke test và case P1 trước, rồi P2, P3.
3. Mỗi case: gửi request (Test Console hoặc Postman), so sánh với Expected, rồi chạy câu SQL ở cột DB Verification.
4. Ghi Status, Actual Result, Bug ID vào file Excel.

Các lựa chọn cho case phụ thuộc spec:

| Case | Hệ thống xử lý |
|---|---|
| PRD-13 | Xóa sản phẩm đã có trong đơn: 409 |
| PRD-20 | Giá quá 2 chữ số thập phân: 400 |
| PRD-21 | `categoryId` không tồn tại: 400 |
| PRD-24 | Xóa sản phẩm chưa có đơn: xóa cứng, 204 |
| ORD-10 | Hai dòng cùng `productId`: gộp số lượng |
| ORD-13 | Hỗ trợ `Idempotency-Key`, gửi lại trả 200 kèm `Idempotent-Replay: true` |
| ORD-18, SEC-06 | Truy cập hoặc hủy đơn của khách khác: 403 |
| INV-10 | PUT đổi stock ghi log `MANUAL_ADJUST` |
| SEC-10, SEC-11 | Body không phải JSON: 415. Method không hỗ trợ: 405 |

Mẹo cho case đặc biệt:
- **SEC-02 (token hết hạn):** đặt `JWT_EXPIRES=1s` trong `.env`, khởi động lại, lấy token rồi đợi 2 giây. Test xong đặt lại `1h`.
- **SEC-12 (rate limit):** mặc định 50 request/giây cho mỗi IP, vượt ngưỡng trả 429. Đặt `RATE_LIMIT_PER_SEC=0` để tắt.
- **Case đồng thời (ORD-12, INV-04, INV-08):** dùng JMeter hoặc script đa luồng để gửi song song.
- Thời gian trong DB là giờ UTC (`SYSUTCDATETIME`).

## SQL đối soát
```sql
SELECT * FROM vw_StockReconciliation WHERE Diff <> 0;     -- phải trả 0 dòng
SELECT * FROM Products WHERE Stock < 0;                   -- phải trả 0 dòng
SELECT o.OrderId FROM Orders o JOIN OrderItems i ON i.OrderId = o.OrderId
GROUP BY o.OrderId, o.TotalAmount HAVING o.TotalAmount <> SUM(i.LineTotal);  -- phải trả 0 dòng
```

## Lưu ý
Dự án phục vụ học tập và portfolio. Mật khẩu được băm bằng SHA-256 (không muối) và tài khoản mẫu dùng chung một mật khẩu, không dùng cách này cho hệ thống thật.

## License
MIT
