# 📋 TEST PLAN: E-COMMERCE ORDER & INVENTORY API SYSTEM

| Thông tin tài liệu | Chi tiết |
| :--- | :--- |
| **Dự án** | E-commerce Order & Inventory API System |
| **File Path** | `docs/TestPlan.md` |
| **Phiên bản** | v2.0 (cập nhật theo bộ 77 test case) |
| **Ngày cập nhật** | 08/12/2026 |
| **Trạng thái** | Ready for Execution |
| **Tác giả** | Trần Thị Mỹ Hạnh (Tester) |

---

## 1. GIỚI THIỆU & MỤC TIÊU KIỂM THỬ (INTRODUCTION & OBJECTIVES)

### 1.1. Tổng quan hệ thống
Hệ thống E-commerce cung cấp các dịch vụ RESTful API (Node.js, Express, SQL Server) xử lý các nghiệp vụ cốt lõi:

| Module | Endpoint chính | Nghiệp vụ |
| :--- | :--- | :--- |
| Xác thực | `POST /api/auth/login` | Đăng nhập, cấp JWT, phân quyền Admin / Customer |
| Sản phẩm | `/api/products` | Xem, tạo, sửa, xóa sản phẩm; SKU duy nhất; phân trang, lọc theo danh mục, tìm theo từ khóa |
| Đơn hàng | `/api/orders`, `/api/orders/{id}/cancel` | Tạo đơn nhiều dòng, tự động trừ tồn kho, hủy đơn và hoàn kho, `Idempotency-Key` |
| Tồn kho | `InventoryLogs`, `vw_StockReconciliation` | Ghi nhật ký mọi thay đổi tồn kho, đối soát tồn kho |

### 1.2. Mục tiêu kiểm thử
* **Tính đúng đắn chức năng (Functional Accuracy):** Xác minh các API trả về đúng mã trạng thái HTTP (200, 201, 204, 400, 401, 403, 404, 405, 409, 415, 429) và cấu trúc JSON Response theo đặc tả.
* **Đối soát dữ liệu tầng Database (Data Integrity):** Đảm bảo dữ liệu nhất quán giữa API và Database. Mọi đơn hàng phải ghi đúng vào `Orders`, `OrderItems`; tồn kho trong `Products.Stock` phải được trừ khi đặt đơn, hoàn lại khi hủy đơn, và mỗi thay đổi phải có dòng log trong `InventoryLogs`.
* **Xử lý biên & ngoại lệ (Boundary & Negative Testing):** Đảm bảo hệ thống chặn các request thiếu xác thực, sai quyền, dữ liệu sai định dạng, số lượng bằng 0 / số âm / vượt tồn kho, và rollback toàn bộ đơn khi một dòng hàng thất bại.
* **Tính đúng khi nhiều request đồng thời (Concurrency):** Đảm bảo tồn kho không bị âm và một đơn không bị hủy hai lần khi nhiều request chạy cùng lúc.
* **Bảo mật cơ bản (Security):** Kiểm tra xác thực, phân quyền, truy cập đơn của người khác (IDOR), SQL Injection, XSS, mass assignment, Content-Type, HTTP method và giới hạn tần suất.
* **Tự động hóa kiểm thử (Automation & Regression):** Đóng gói bộ script trên Postman/Newman để phục vụ kiểm thử hồi quy (Regression Testing).

---

## 2. PHẠM VI KIỂM THỬ (SCOPE OF TESTING)

### 2.1. Trong phạm vi (In-Scope)
* **Authentication & Authorization:** Đăng nhập thành công/thất bại, cấp JWT, token hết hạn hoặc sai chữ ký, phân quyền Admin / Customer, khách chỉ truy cập được đơn của mình.
* **Product Module (`/api/products`):** Tạo, xem, sửa, xóa; validation (`name`, `price`, `stock`, `sku`, `categoryId`); SKU trùng; xóa sản phẩm đã có trong đơn; phân trang, lọc theo `categoryId`, tìm theo `keyword`.
* **Order Module (`/api/orders`):** Đặt hàng một hoặc nhiều sản phẩm, giá trị biên của `quantity`, hết hàng, sản phẩm ngừng bán, khách bị khóa, giữ giá tại thời điểm đặt, tính tổng tiền, hủy đơn và hoàn kho, idempotency.
* **Inventory Module:** Ghi log tồn kho (`ORDER_CREATED`, `ORDER_CANCELLED`, `MANUAL_ADJUST`), đối soát tồn kho, đặt và hủy đồng thời.
* **Security Testing:** SQL Injection, XSS, mass assignment, IDOR, `415 Unsupported Media Type`, `405 Method Not Allowed`, `429 Too Many Requests`.
* **Database Testing (SQL Verification):** Truy vấn trực tiếp SQL Server để kiểm tra dữ liệu trước và sau khi gọi API.

### 2.2. Ngoài phạm vi (Out-of-Scope)
* Giao diện người dùng (UI/Frontend). Test Console đi kèm project chỉ là công cụ hỗ trợ test, không phải đối tượng kiểm thử.
* Kiểm thử hiệu năng tải cao (Performance / Stress Testing quy mô lớn). Chỉ kiểm thử đồng thời quy mô nhỏ (2 đến 10 request).
* Tích hợp thanh toán trực tuyến thực tế (Payment Gateway).
* Đăng ký tài khoản, quên mật khẩu, làm mới token (hệ thống chưa có các chức năng này).

---

## 3. CHIẾN LƯỢC & KỸ THUẬT KIỂM THỬ (TEST STRATEGY)

* **Phân tích giá trị biên (Boundary Value Analysis - BVA):** Áp dụng cho `quantity` (`0`, `-1`, `1`, `max_stock`, `max_stock + 1`, `2147483647`), `price` (`0`, `0.01`, `-1`, 3 chữ số thập phân), `stock` (`-1`, `0`) và độ dài `name` (`200`, `201` ký tự).
* **Phân vùng tương đương (Equivalence Partitioning):** Nhóm dữ liệu hợp lệ (token hợp lệ, ID tồn tại) và không hợp lệ (token sai hoặc hết hạn, ID không tồn tại, sai kiểu dữ liệu, JSON sai định dạng).
* **Kiểm thử chuyển trạng thái (State Transition Testing):** Vòng đời đơn hàng `PENDING`, `CONFIRMED`, `CANCELLED` (hủy đơn đã hủy, hủy rồi đặt lại).
* **Kiểm thử đồng thời (Concurrency Testing):** Gửi song song 2 đến 10 request tới cùng một sản phẩm hoặc cùng một đơn (TC_ORD_12, TC_INV_04, TC_INV_08) bằng JMeter hoặc script đa luồng.
* **Kiểm thử bảo mật cơ bản (Security Testing):** Thử các payload tấn công thường gặp và kiểm tra thông báo lỗi không lộ thông tin nhạy cảm.
* **Đối soát dữ liệu (Database Data Reconciliation):** Dùng `SELECT`, `JOIN`, `GROUP BY` và view `vw_StockReconciliation` để đối soát sau các bước chạy API.
* **API Automation Scripting:** Dùng Postman Assertions (JavaScript) kiểm tra HTTP status, response time, cấu trúc body, và tự động lưu biến môi trường (token, ID) giữa các request.

### 3.1. Phân bổ test case

Tổng cộng **77 test case**, chi tiết tại [`TEST-CASES.md`](TEST-CASES.md) và [`Test-Cases.xlsx`](Test-Cases.xlsx).

| Module | Tổng | P1 | P2 | P3 |
| :--- | ---: | ---: | ---: | ---: |
| Product (`TC_PRD_01-26`) | 26 | 11 | 13 | 2 |
| Order (`TC_ORD_01-29`) | 29 | 18 | 10 | 1 |
| Inventory (`TC_INV_01-10`) | 10 | 6 | 3 | 1 |
| Security (`TC_SEC_01-12`) | 12 | 7 | 2 | 3 |
| **Tổng** | **77** | **42** | **28** | **7** |

| Loại test | Functional | Negative | Boundary | Security | Tổng |
| :--- | ---: | ---: | ---: | ---: | ---: |
| Số case | 25 | 23 | 15 | 14 | 77 |

---

## 4. MÔI TRƯỜNG & CÔNG CỤ KIỂM THỬ (TEST ENVIRONMENT & TOOLS)

| Hạng mục | Công cụ / Công nghệ |
| :--- | :--- |
| **Hệ thống được test** | Order & Inventory API (Node.js 18+, Express), chạy tại `http://localhost:3000` |
| **Hệ điều hành** | Windows |
| **API Client & Automation** | Postman v10+, Newman (CLI Runner), Test Console của project (`http://localhost:3000`) |
| **Test đồng thời** | JMeter hoặc script đa luồng |
| **Database Engine** | SQL Server Express |
| **Database GUI Client** | SQL Server Management Studio (SSMS) |
| **Test Documentation** | Markdown (`.md`), Excel (`.xlsx`) |
| **Version Control & Portfolio** | Git, GitHub Public Repository |

### 4.1. Dữ liệu và tài khoản test
* **Dữ liệu mẫu:** `seed-data.sql` gồm 12 sản phẩm, 4 danh mục, 5 khách hàng (khách 5 bị khóa), đơn #1 `CONFIRMED`, #2 `CANCELLED`, #3 `PENDING`.
* **Reset dữ liệu:** chạy `npm run reset-db` trước mỗi nhóm test để tồn kho về đúng số mà test case giả định.
* **Tài khoản** (mật khẩu `Test@12345`):

| Email | Vai trò | Dùng cho |
| :--- | :--- | :--- |
| `admin@shop.test` | Admin | Tạo, sửa, xóa sản phẩm |
| `customer1@shop.test` | Customer (id 1) | Tạo, xem, hủy đơn của chính mình |
| `customer2@shop.test` | Customer (id 2) | Test truy cập đơn của khách khác (IDOR) |

### 4.2. Cấu hình hỗ trợ test
* Test token hết hạn (`TC_SEC_02`): đặt `JWT_EXPIRES=1s` trong `.env`.
* Test giới hạn tần suất (`TC_SEC_12`): mặc định 50 request/giây mỗi IP. Đặt `RATE_LIMIT_PER_SEC=0` để tắt khi chạy các nhóm test khác.

---

## 5. QUY TRÌNH THỰC THI & QUẢN LÝ LỖI (EXECUTION & DEFECT MANAGEMENT)

### 5.1. Quy trình thực thi
1. Chạy `npm run reset-db` để nạp lại dữ liệu mẫu.
2. Chạy smoke test: tab "Kiểm tra tự động" của Test Console, hoặc các case `TC_PRD_01`, `TC_PRD_09`, `TC_ORD_01`.
3. Thực thi theo thứ tự ưu tiên: P1, rồi P2, rồi P3. Reset dữ liệu giữa các nhóm test.
4. Với mỗi case: gửi request, so sánh kết quả với Expected Result, rồi chạy câu SQL đối chiếu DB trong SSMS (các câu SQL nằm ở cột DB Verification của `Test-Cases.xlsx`).
5. Ghi **Actual Result** và **Status** (✅ Pass, ❌ Fail, ⛔ Blocked) vào bộ test case.
6. Khi có lỗi: ghi vào sheet Bug Report, cập nhật Bug ID cho case tương ứng.
7. Sau khi dev sửa lỗi: chạy lại case lỗi và bộ regression bằng Newman.
8. Cập nhật số liệu tổng hợp trong [`TEST-SUMMARY.md`](TEST-SUMMARY.md).

### 5.2. Mức độ nghiêm trọng của lỗi

| Mức độ | Mô tả | Ví dụ |
| :--- | :--- | :--- |
| **Critical** | Mất hoặc sai dữ liệu, lỗ hổng bảo mật | Tồn kho âm, bán vượt kho, sai tổng tiền, xem hoặc hủy được đơn của người khác, bỏ qua xác thực |
| **Major** | Chức năng chính sai nhưng không mất dữ liệu | Trả sai mã trạng thái cho lỗi nghiệp vụ, không rollback đúng |
| **Minor** | Sai lệch nhỏ, có cách khắc phục | Thông báo lỗi thiếu rõ ràng, sai thứ tự sắp xếp |
| **Trivial** | Lỗi hình thức | Sai chính tả trong thông báo |

Quy ước Bug ID: `BUG-001`, `BUG-002`, ...

---

## 6. TIÊU CHÍ VÀO / RA KIỂM THỬ (ENTRY & EXIT CRITERIA)

### 6.1. Tiêu chí bắt đầu (Entry Criteria)
* Danh sách API Endpoints và cấu trúc bảng Database đã được xác định (`schema.sql`).
* Môi trường Server Test và Database Test đã chạy, đã nạp dữ liệu mẫu (`seed-data.sql`), đăng nhập được các tài khoản test.
* Bộ **77 Test Cases** đã biên soạn xong tại `docs/TEST-CASES.md` và `docs/Test-Cases.xlsx`.

### 6.2. Tiêu chí hoàn thành (Exit Criteria)
* 100% test case P1 (42 case: tạo đơn, trừ kho, hủy đơn, phân quyền) đã được thực thi và PASS.
* 100% test case P2 và P3 đã được thực thi; các case FAIL đều có Bug ID tương ứng.
* Không còn lỗi Critical hoặc Blocker gây mất mát dữ liệu hoặc tính toán sai tồn kho.
* Truy vấn đối soát `SELECT * FROM vw_StockReconciliation WHERE Diff <> 0` trả về 0 dòng sau khi chạy toàn bộ bộ test.
* Báo cáo kết quả (`TEST-SUMMARY.md`), Postman Collection và SQL Validation Script đã được upload lên GitHub.

---

## 7. RỦI RO & GIẢ ĐỊNH (RISKS & ASSUMPTIONS)

| Rủi ro | Cách giảm thiểu |
| :--- | :--- |
| Dữ liệu bị thay đổi giữa các lần test làm sai kết quả | Chạy `npm run reset-db` trước mỗi nhóm test |
| Case đồng thời cho kết quả không ổn định | Gửi request thật sự song song (JMeter hoặc script đa luồng), chạy lặp lại nhiều lần |
| Giới hạn tần suất làm các request test bị chặn | Đặt `RATE_LIMIT_PER_SEC=0` khi không test `TC_SEC_12` |
| Token hết hạn giữa chừng khi test dài | Dùng biến môi trường Postman để tự đăng nhập lại ở đầu mỗi lần chạy |

**Giả định theo spec** (các case có nhiều kết quả hợp lệ đã được chốt một lựa chọn):

| Case | Quy tắc áp dụng |
| :--- | :--- |
| `TC_PRD_13` | Xóa sản phẩm đã có trong đơn: `409 Conflict` |
| `TC_PRD_20` | `price` quá 2 chữ số thập phân: `400` |
| `TC_PRD_24` | Xóa sản phẩm chưa có đơn: xóa cứng, `204` |
| `TC_ORD_10` | Hai dòng cùng `productId` được gộp lại |
| `TC_ORD_13` | Gửi lại cùng `Idempotency-Key` trả `200` kèm đơn cũ |
| `TC_ORD_18`, `TC_SEC_06` | Truy cập hoặc hủy đơn của khách khác: `403` |

---

## 8. SẢN PHẨM BÀN GIAO (DELIVERABLES)

| # | Sản phẩm | Mô tả | Trạng thái |
| :-: | :--- | :--- | :--- |
| 1 | `docs/TestPlan.md` | Kế hoạch kiểm thử chi tiết (tài liệu này) | ✅ Hoàn thành |
| 2 | `docs/TEST-CASES.md` | Bộ 77 Test Cases dạng bảng Markdown (Positive, Negative, Boundary, Security, Data Validation) | ✅ Hoàn thành |
| 3 | `docs/Test-Cases.xlsx` | Bản Excel chi tiết, có Priority, Preconditions, DB Verification, Summary, Bug Report | ✅ Hoàn thành |
| 4 | `docs/TEST-SUMMARY.md` | Báo cáo tổng hợp kết quả thực thi và danh sách bug | ⏳ Cập nhật sau khi chạy test |
| 5 | `postman/ECommerce_API.postman_collection.json` | Postman Collection tích hợp JavaScript Assertions | ⏳ Dự kiến |
| 6 | `postman/Env.postman_environment.json` | Cấu hình biến môi trường Postman | ⏳ Dự kiến |
| 7 | `database/Database_Validation_Queries.sql` | Script SQL kiểm thử dữ liệu tầng DB | ⏳ Dự kiến |
| 8 | `README.md` | Hướng dẫn cài đặt, thực thi và tổng quan dự án | ✅ Hoàn thành |
