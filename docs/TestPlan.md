# 📋 TEST PLAN: E-COMMERCE ORDER & INVENTORY API SYSTEM

| Thông tin tài liệu | Chi tiết |
| :--- | :--- |
| **Dự án** | E-commerce Order & Inventory API System |
| **File Path** | `docs/TestPlan.md` |
| **Phiên bản** | v1.0 |
| **Trạng thái** | Ready for Execution |
| **Tác giả** | Trần Thị Mỹ Hạnh (QA / Data & API Tester) |

---

## 1. GIỚI THIỆU & MỤC TIÊU KIỂM THỬ (INTRODUCTION & OBJECTIVES)

### 1.1. Tổng quan hệ thống
Hệ thống E-commerce cung cấp các dịch vụ RESTful API xử lý các nghiệp vụ cốt lõi: xác thực tài khoản (`/api/v1/auth`), tra cứu sản phẩm (`/api/v1/products`), tạo đơn hàng (`/api/v1/orders`) và quản lý số lượng tồn kho tự động.

### 1.2. Mục tiêu kiểm thử
* **Tính đúng đắn chức năng (Functional Accuracy):** Xác minh các API endpoint trả về đúng mã trạng thái HTTP (200, 201, 400, 401, 404, 422) và cấu trúc JSON Response theo đặc tả.
* **Đối soát dữ liệu tầng Database (Data Integrity):** Đảm bảo tính toàn vẹn dữ liệu giữa API Request và Database. Xác nhận mọi giao dịch đặt hàng đều ghi đúng vào bảng `orders`, `order_items` và tự động trừ số lượng tồn kho trong bảng `inventory`.
* **Xử lý biên & ngoại lệ (Boundary & Negative Testing):** Đảm bảo hệ thống chặn thành công các request thiếu xác thực token, dữ liệu sai định dạng, đặt số lượng bằng 0 / số âm / vượt quá số lượng kho.
* **Tự động hóa kiểm thử (Automation & Regression):** Đóng gói bộ script kiểm thử tự động trên Postman/Newman để phục vụ kiểm thử hồi dịch (Regression Testing).

---

## 2. PHẠM VI KIỂM THỬ (SCOPE OF TESTING)

### 2.1. Trong phạm vi (In-Scope)
* **Authentication Module (`/api/v1/auth`):** Đăng nhập thành công/thất bại, cấp phát JWT Token, kiểm tra token hết hạn hoặc không hợp lệ.
* **Product Catalog Module (`/api/v1/products`):** Tra cứu danh sách sản phẩm, xem chi tiết sản phẩm theo ID, lọc theo danh mục (Category).
* **Order & Inventory Module (`/api/v1/orders`):** Đặt hàng thành công, xử lý lỗi hết hàng, kiểm tra giới hạn số lượng (BVA).
* **Database Testing (SQL Verification):** Truy vấn trực tiếp SQL Server/PostgreSQL/MySQL để kiểm tra tính nhất quán dữ liệu trước và sau khi gọi API.

### 2.2. Ngoài phạm vi (Out-of-Scope)
* Giao diện người dùng (UI/Frontend).
* Kiểm thử hiệu năng tải cao (Performance / Stress Testing quy mô lớn).
* Tích hợp thanh toán trực tuyến thực tế (Payment Gateway).

---

## 3. CHIẾN LƯỢC & KỸ THUẬT KIỂM THỬ (TEST STRATEGY)

* **Phân tích giá trị biên (Boundary Value Analysis - BVA):** Áp dụng cho trường số lượng đặt hàng (`quantity`: `0`, `-1`, `1`, `max_stock`, `max_stock + 1`).
* **Phân vùng tương đương (Equivalence Partitioning):** Kiểm tra các nhóm dữ liệu hợp lệ (Valid Token, Valid IDs) và không hợp lệ (Invalid Token, Non-existent IDs, Invalid Data Types).
* **API Automation Scripting:** Sử dụng Postman Assertions (JavaScript) kiểm tra HTTP status, response time, response body schema và cơ chế trích xuất biến môi trường tự động (Environment Variables Chaining).
* **Database Data Reconciliation (SQL Testing):** Sử dụng các câu lệnh `SELECT`, `JOIN`, `GROUP BY` để đối soát dữ liệu trên cơ sở dữ liệu sau các bước chạy API.

---

## 4. MÔI TRƯỜNG & CÔNG CỤ KIỂM THỬ (TEST ENVIRONMENT & TOOLS)

| Hạng mục | Công cụ / Công nghệ |
| :--- | :--- |
| **API Client & Automation** | Postman v10+, Newman (CLI Runner) |
| **Database Engine** | SQL Server / PostgreSQL / MySQL |
| **Database GUI Client** | SSMS / DBeaver |
| **Test Documentation** | Markdown (`.md`), Excel (`.xlsx`) |
| **Version Control & Portfolio** | Git, GitHub Public Repository |

---

## 5. TIÊU CHÍ VÀO / RA KIỂM THỬ (ENTRY & EXIT CRITERIA)

### 5.1. Tiêu chí bắt đầu (Entry Criteria)
* Danh sách API Endpoints và tài liệu cấu trúc bảng Database đã được xác định.
* Môi trường Server Test và Database Test đã được khởi tạo dữ liệu mẫu (Product, Customer, Stock).
* Bộ Test Cases (18 Test Cases) đã biên soạn xong tại `docs/TestCases.md`.

### 5.2. Tiêu chí hoàn thành (Exit Criteria)
* 100% các Test Cases ưu tiên cao (Positive flows, Order creation, Stock deduction) đã được thực thi và PASS.
* Không còn lỗi nghiêm trọng (Critical / Blocker) gây mất mát dữ liệu hoặc tính toán sai tồn kho.
* File Báo cáo kết quả Postman Collection và bộ SQL Validation Script đã được upload hoàn thiện lên GitHub.

---

## 6. SAN PHẨM BÀN GIAO (DELIVERABLES)

1. `docs/TestPlan.md` — Kế hoạch kiểm thử chi tiết.
2. `docs/TestCases.md` — Bộ 18 Test Cases bao gồm Positive, Negative, BVA và Data Validation.
3. `postman/ECommerce_API.postman_collection.json` — Postman Collection tích hợp sẵn JavaScript Assertions.
4. `postman/Env.postman_environment.json` — Cấu hình biến môi trường Postman.
5. `database/Database_Validation_Queries.sql` — Script SQL kiểm thử dữ liệu tầng DB.
6. `README.md` — Tài liệu hướng dẫn thực thi và tổng quan dự án.
