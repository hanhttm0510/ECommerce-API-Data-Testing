# 🧪 TEST CASES: E-COMMERCE PRODUCT, ORDER & INVENTORY API

| Thông tin tài liệu | Chi tiết |
| :--- | :--- |
| **Dự án** | E-commerce Order & Inventory API System |
| **File Path** | `docs/TestCases.md` |
| **Tổng số Test Cases** | 64 (20 Product + 22 Order + 22 Inventory & DB) |
| **Nhóm kiểm thử** | Functional, Boundary, Negative, Security |

---

## Quy ước chung
* **Type:**
  * `Functional`: Kiểm thử luồng nghiệp vụ đúng đặc tả.
  * `Boundary`: Kiểm thử giá trị biên (BVA), giới hạn số lượng/phân trang/đồng thời.
  * `Negative`: Kiểm thử dữ liệu sai, thiếu trường, sai trạng thái, dữ liệu không tồn tại.
  * `Security`: Kiểm thử xác thực/phân quyền (`401`/`403`), IDOR/BOLA, SQLi, XSS, giả mạo dữ liệu/trạng thái.
* **Dữ liệu mẫu chuẩn:**
  * Token hợp lệ: `Bearer <valid_jwt_token>` (có quyền `user` hoặc `admin`).
  * Sản phẩm: `P001` (giá `100.00`, kho `50`, active), `P002` (giá `250.00`, kho `10`, active), `P_OUT` (kho `0`, active), `P_INACTIVE` (ngừng kinh doanh).
  * Khách hàng: `CUST_01` (active), `CUST_02` (active), `CUST_LOCKED` (bị khóa).

---

## 1. API SẢN PHẨM — `/api/v1/products` (20 Test Cases)

| TC ID | Endpoint | Type | Test Scenario | Input / Request | Expected Result | Actual Result | Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **TC_PROD_01** | `GET /products` | Functional | Lấy danh sách sản phẩm thành công | Auth header hợp lệ, `GET /api/v1/products` | `200 OK`, trả về danh sách sản phẩm và thông tin phân trang. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_02** | `GET /products` | Functional | Lọc sản phẩm theo danh mục hợp lệ | `GET /api/v1/products?category=electronics` | `200 OK`, chỉ trả về sản phẩm thuộc danh mục `electronics`. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_03** | `GET /products` | Functional | Tìm kiếm sản phẩm theo từ khóa tên | `GET /api/v1/products?search=iPhone` | `200 OK`, trả về các sản phẩm khớp từ khóa `iPhone`. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_04** | `GET /products/{id}` | Functional | Xem chi tiết sản phẩm theo ID hợp lệ | `GET /api/v1/products/P001` | `200 OK`, trả về `id`, `name`, `price`, `stock_quantity`. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_05** | `POST /products` | Functional | Tạo mới sản phẩm hợp lệ (Admin) | Admin token + `{ "sku": "P100", "name": "Mouse", "price": 25.0, "stock_quantity": 30 }` | `201 Created`, trả về sản phẩm mới và lưu đúng vào DB. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_06** | `PUT /products/{id}` | Functional | Cập nhật thông tin sản phẩm thành công | Admin token + `PUT /api/v1/products/P001` với `{ "price": 120.0 }` | `200 OK`, giá sản phẩm cập nhật thành `120.0`. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_07** | `DELETE /products/{id}` | Functional | Xóa sản phẩm không phát sinh đơn hàng | Admin token + `DELETE /api/v1/products/P_TEMP` | `200 OK` hoặc `204 No Content`, sản phẩm không còn khả dụng. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_08** | `GET /products` | Boundary | Phân trang với `page=1, limit=1` (biên dưới) | `GET /api/v1/products?page=1&limit=1` | `200 OK`, trả về đúng 1 bản ghi. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_09** | `GET /products` | Boundary | Phân trang với `limit` tối đa (`100`) | `GET /api/v1/products?page=1&limit=100` | `200 OK`, trả về tối đa 100 bản ghi. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_10** | `POST /products` | Boundary | Tạo sản phẩm với `price = 0.01` | `{ "sku": "P101", "name": "Sticker", "price": 0.01, "stock_quantity": 10 }` | `201 Created`, lưu chính xác giá trị `0.01`. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_11** | `POST /products` | Boundary | Tạo sản phẩm với `stock_quantity = 0` | `{ "sku": "P102", "name": "Preorder", "price": 50.0, "stock_quantity": 0 }` | `201 Created`, tồn kho bằng `0`. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_12** | `GET /products/{id}` | Negative | Xem chi tiết sản phẩm với ID không tồn tại | `GET /api/v1/products/P999999` | `404 Not Found`, thông báo lỗi rõ ràng. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_13** | `POST /products` | Negative | Tạo sản phẩm trùng `sku` đã tồn tại | `{ "sku": "P001", "name": "Duplicate", "price": 10.0, "stock_quantity": 5 }` | `409 Conflict` hoặc `400 Bad Request`, báo trùng SKU. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_14** | `POST /products` | Negative | Tạo sản phẩm với `price` âm hoặc bằng `0` | `{ "sku": "P103", "name": "InvalidPrice", "price": -10, "stock_quantity": 5 }` | `400 Bad Request` hoặc `422 Unprocessable Entity`. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_15** | `POST /products` | Negative | Truyền sai kiểu dữ liệu (`stock_quantity` là chuỗi) | `{ "sku": "P104", "name": "Item", "price": 20, "stock_quantity": "ten" }` | `400 Bad Request` hoặc `422 Unprocessable Entity`. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_16** | `POST /products` | Negative | Thiếu trường bắt buộc (`name` hoặc `price`) | `{ "sku": "P105", "stock_quantity": 10 }` | `400 Bad Request` hoặc `422 Unprocessable Entity`. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_17** | `POST /products` | Security | User thường gọi API tạo sản phẩm | User token + `POST /api/v1/products` | `403 Forbidden`, từ chối truy cập. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_18** | `DELETE /products/{id}` | Security | Xóa sản phẩm khi thiếu Token | Không có Header `Authorization` + `DELETE /api/v1/products/P001` | `401 Unauthorized`. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_19** | `GET /products` | Security | Thử SQL Injection qua tham số `search` | `GET /api/v1/products?search=' OR 1=1 --` | Không rò rỉ dữ liệu bất thường hoặc lỗi DB; xử lý an toàn. | *Chưa chạy* | ⚪ To do |
| **TC_PROD_20** | `POST /products` | Security | Thử XSS payload trong trường `name` | `{ "sku": "P106", "name": "<script>alert(1)</script>", "price": 15, "stock_quantity": 5 }` | Không thực thi script; dữ liệu được xử lý an toàn. | *Chưa chạy* | ⚪ To do |

---

## 2. API ĐƠN HÀNG — `/api/v1/orders` (22 Test Cases)

| TC ID | Endpoint | Type | Test Scenario | Input / Request | Expected Result | Actual Result | Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **TC_ORD_01** | `POST /orders` | Functional | Tạo đơn hàng 1 sản phẩm thành công | `{ "customer_id": "CUST_01", "items": [{"product_id": "P001", "quantity": 2}] }` | `201 Created`, trả về `order_id`, tổng tiền `200.00`. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_02** | `POST /orders` | Functional | Tạo đơn hàng nhiều sản phẩm trong 1 đơn | `{ "customer_id": "CUST_01", "items": [{"product_id": "P001", "quantity": 1}, {"product_id": "P002", "quantity": 2}] }` | `201 Created`, lưu đủ 2 dòng item, tổng tiền `600.00`. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_03** | `GET /orders/{id}` | Functional | Xem chi tiết đơn hàng theo ID hợp lệ | `GET /api/v1/orders/{order_id}` (chủ đơn/Admin) | `200 OK`, trả về chi tiết đơn hàng và items. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_04** | `GET /orders` | Functional | Lấy danh sách đơn hàng của khách hàng | `GET /api/v1/orders?customer_id=CUST_01` | `200 OK`, trả về các đơn hàng thuộc `CUST_01`. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_05** | `PATCH /orders/{id}/cancel` | Functional | Hủy đơn hàng khi đang ở trạng thái `PENDING` | `PATCH /api/v1/orders/{order_id}/cancel` | `200 OK`, trạng thái chuyển sang `CANCELLED`. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_06** | `POST /orders` | Boundary | Đặt hàng với `quantity = 1` (biên dưới hợp lệ) | `{ "customer_id": "CUST_01", "items": [{"product_id": "P001", "quantity": 1}] }` | `201 Created`, đặt hàng thành công. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_07** | `POST /orders` | Boundary | Đặt hàng với `quantity = 0` (dưới biên) | `{ "customer_id": "CUST_01", "items": [{"product_id": "P001", "quantity": 0}] }` | `400 Bad Request` hoặc `422 Unprocessable Entity`. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_08** | `POST /orders` | Boundary | Đặt hàng với `quantity = -1` (số âm) | `{ "customer_id": "CUST_01", "items": [{"product_id": "P001", "quantity": -1}] }` | `400 Bad Request` hoặc `422 Unprocessable Entity`. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_09** | `POST /orders` | Boundary | Đặt hàng với `quantity` bằng đúng tồn kho (`10`) | `{ "customer_id": "CUST_01", "items": [{"product_id": "P002", "quantity": 10}] }` | `201 Created`, đặt thành công toàn bộ kho. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_10** | `POST /orders` | Boundary | Đặt hàng với `quantity` vượt tồn kho 1 đơn vị (`11` khi kho `10`) | `{ "customer_id": "CUST_01", "items": [{"product_id": "P002", "quantity": 11}] }` | `400 Bad Request`, thông báo không đủ tồn kho. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_11** | `POST /orders` | Boundary | Đặt hàng với số lượng thập phân (`quantity: 1.5`) | `{ "customer_id": "CUST_01", "items": [{"product_id": "P001", "quantity": 1.5}] }` | `400 Bad Request` hoặc `422 Unprocessable Entity`. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_12** | `POST /orders` | Negative | Đặt hàng với danh sách `items` rỗng `[]` | `{ "customer_id": "CUST_01", "items": [] }` | `400 Bad Request` hoặc `422 Unprocessable Entity`. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_13** | `POST /orders` | Negative | Đặt hàng với `product_id` không tồn tại | `{ "customer_id": "CUST_01", "items": [{"product_id": "NO_SUCH_ID", "quantity": 1}] }` | `404 Not Found` hoặc `400 Bad Request`. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_14** | `POST /orders` | Negative | Đặt hàng với sản phẩm ngừng kinh doanh (`P_INACTIVE`) | `{ "customer_id": "CUST_01", "items": [{"product_id": "P_INACTIVE", "quantity": 1}] }` | `400 Bad Request`, báo sản phẩm không khả dụng. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_15** | `POST /orders` | Negative | Đặt hàng với `customer_id` không tồn tại | `{ "customer_id": "CUST_9999", "items": [{"product_id": "P001", "quantity": 1}] }` | `404 Not Found` hoặc `400 Bad Request`. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_16** | `POST /orders` | Negative | Gửi JSON sai cú pháp | Body raw lỗi cú pháp `{ "customer_id": "CUST_01", ` | `400 Bad Request`. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_17** | `PATCH /orders/{id}/cancel` | Negative | Hủy đơn hàng đã `COMPLETED` hoặc `CANCELLED` | `PATCH /api/v1/orders/{closed_order_id}/cancel` | `400 Bad Request` hoặc `409 Conflict`. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_18** | `POST /orders` | Security | Tạo đơn hàng khi thiếu Token | Không có Header `Authorization` | `401 Unauthorized`. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_19** | `POST /orders` | Security | Tạo đơn hàng với Token hết hạn / sai chữ ký | Header `Authorization: Bearer <invalid_or_expired_token>` | `401 Unauthorized`. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_20** | `GET /orders/{id}` | Security | Kiểm tra BOLA/IDOR: User A xem đơn của User B | Token `CUST_01` + `GET /api/v1/orders/{order_of_CUST_02}` | `403 Forbidden` hoặc `404 Not Found`. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_21** | `POST /orders` | Security | Client gửi kèm giá/tổng tiền giả mạo (`total_amount: 0.01`) | `{ "customer_id": "CUST_01", "items": [{"product_id": "P001", "quantity": 2}], "total_amount": 0.01 }` | Hệ thống tính giá theo DB (`200.00`) hoặc từ chối. | *Chưa chạy* | ⚪ To do |
| **TC_ORD_22** | `POST /orders` | Security | Đặt hàng bằng tài khoản bị khóa (`CUST_LOCKED`) | Token/ID của `CUST_LOCKED` + `POST /api/v1/orders` | `403 Forbidden` hoặc `400 Bad Request`. | *Chưa chạy* | ⚪ To do |

---

## 3. API & LOGIC TRỪ TỒN KHO — `/api/v1/inventory` & DB (22 Test Cases)

| TC ID | Endpoint / Layer | Type | Test Scenario | Input / Request | Expected Result | Actual Result | Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **TC_INV_01** | `Order -> Inventory` | Functional | Trừ tồn kho đúng số lượng khi đặt hàng thành công | Kho `P001=50` $\rightarrow$ đặt `quantity=3` | `201 Created`, tồn kho `P001` giảm còn `47`. | *Chưa chạy* | ⚪ To do |
| **TC_INV_02** | `Order -> Inventory` | Functional | Trừ tồn kho nhiều sản phẩm trong 1 đơn | Kho `P001=50, P002=10` $\rightarrow$ đặt `P001: 2, P002: 4` | `201 Created`, tồn kho cập nhật thành `P001=48, P002=6`. | *Chưa chạy* | ⚪ To do |
| **TC_INV_03** | `Cancel -> Inventory` | Functional | Hoàn lại tồn kho khi hủy đơn `PENDING` | Kho `P001` còn `47` sau đặt đơn $\rightarrow$ hủy đơn | `200 OK`, tồn kho `P001` tăng lại thành `50`. | *Chưa chạy* | ⚪ To do |
| **TC_INV_04** | `GET /inventory/{id}` | Functional | Truy vấn tồn kho hiện tại của sản phẩm | `GET /api/v1/inventory/P001` | `200 OK`, trả về tồn kho khớp với DB. | *Chưa chạy* | ⚪ To do |
| **TC_INV_05** | `POST /inventory/adjust` | Functional | Điều chỉnh nhập/xuất kho hợp lệ (Admin) | Admin token + `{ "product_id": "P001", "delta": 20, "reason": "Restock" }` | `200 OK`, tồn kho tăng thêm `20` và ghi log. | *Chưa chạy* | ⚪ To do |
| **TC_INV_06** | `Order -> Inventory` | Boundary | Đặt hết sạch tồn kho (`quantity == stock`) | Kho `P002=10` $\rightarrow$ đặt `quantity=10` | `201 Created`, tồn kho `P002` về `0`. | *Chưa chạy* | ⚪ To do |
| **TC_INV_07** | `Order -> Inventory` | Boundary | Đặt hàng khi sản phẩm hết kho (`stock = 0`) | Sản phẩm `P_OUT` (`stock=0`) $\rightarrow$ đặt `quantity=1` | `400 Bad Request`, tồn kho giữ nguyên `0`. | *Chưa chạy* | ⚪ To do |
| **TC_INV_08** | `Order -> Inventory` | Boundary | Đơn nhiều item có 1 item vượt kho $\rightarrow$ rollback toàn bộ | Kho `P001=50, P002=10` $\rightarrow$ đặt `P001: 2, P002: 99` | `400 Bad Request`, `P001` vẫn là `50` (không trừ lẻ). | *Chưa chạy* | ⚪ To do |
| **TC_INV_09** | `POST /inventory/adjust` | Boundary | Giảm kho vượt quá số lượng tồn kho hiện tại | Kho `P002=10` $\rightarrow$ `delta = -15` | `400 Bad Request` hoặc `422`, không để kho âm. | *Chưa chạy* | ⚪ To do |
| **TC_INV_10** | `Order Concurrency` | Boundary | 2 request đặt sát nhau khi chỉ còn `1` trong kho | Kho `P001=1`, gửi đồng thời 2 request `quantity=1` | Chỉ 1 request thành công (`201`), kho cuối cùng = `0` (không âm kho). | *Chưa chạy* | ⚪ To do |
| **TC_INV_11** | `Order -> Inventory` | Negative | Tạo đơn lỗi (`400`/`404`) nhưng không trừ kho | Gửi request đặt hàng thiếu thông tin hoặc sai `customer_id` | Status lỗi `400`/`404`, số lượng tồn kho không đổi. | *Chưa chạy* | ⚪ To do |
| **TC_INV_12** | `GET /inventory/{id}` | Negative | Truy vấn tồn kho với `product_id` không tồn tại | `GET /api/v1/inventory/INVALID_ID` | `404 Not Found`. | *Chưa chạy* | ⚪ To do |
| **TC_INV_13** | `POST /inventory/adjust` | Negative | Điều chỉnh kho với `delta` sai kiểu dữ liệu | `{ "product_id": "P001", "delta": "invalid" }` | `400 Bad Request` hoặc `422 Unprocessable Entity`. | *Chưa chạy* | ⚪ To do |
| **TC_INV_14** | `DB Integrity` | Negative | Kiểm tra không có `order_items` trỏ tới `product_id` không tồn tại | Chạy SQL đối soát `order_items` vs `products` | Trả về `0` bản ghi vi phạm. | *Chưa chạy* | ⚪ To do |
| **TC_INV_15** | `DB Integrity` | Negative | Kiểm tra không có `stock_quantity < 0` trong bảng tồn kho | Chạy SQL `SELECT * FROM inventory WHERE stock_quantity < 0` | Trả về `0` bản ghi. | *Chưa chạy* | ⚪ To do |
| **TC_INV_16** | `Cancel -> Inventory` | Negative | Hủy cùng 1 đơn hàng 2 lần liên tiếp | Gọi `PATCH /orders/{id}/cancel` 2 lần | Lần 2 trả về `400`/`409`, không cộng kho 2 lần. | *Chưa chạy* | ⚪ To do |
| **TC_INV_17** | `POST /inventory/adjust` | Security | User thường gọi API điều chỉnh tồn kho | User token + `POST /api/v1/inventory/adjust` | `403 Forbidden`. | *Chưa chạy* | ⚪ To do |
| **TC_INV_18** | `GET /inventory/{id}` | Security | Truy vấn tồn kho khi thiếu Token | Không có Header `Authorization` + `GET /api/v1/inventory/P001` | `401 Unauthorized`. | *Chưa chạy* | ⚪ To do |
| **TC_INV_19** | `POST /inventory/adjust` | Security | Điều chỉnh kho với số nguyên quá lớn (overflow) | `{ "product_id": "P001", "delta": 999999999999999999 }` | `400 Bad Request` hoặc `422`, không lỗi số học/crash. | *Chưa chạy* | ⚪ To do |
| **TC_INV_20** | `Order -> Inventory` | Security | Thử Mass Assignment qua `stock_quantity` trong `POST /orders` | `{ "customer_id": "CUST_01", "items": [{"product_id": "P001", "quantity": 1}], "stock_quantity": 9999 }` | Không làm thay đổi tùy ý tồn kho trong DB. | *Chưa chạy* | ⚪ To do |
| **TC_INV_21** | `DB / API Audit` | Security | Kiểm tra log biến động tồn kho hợp lệ và không lộ secret | Sau khi tạo đơn / điều chỉnh kho, kiểm tra bảng log & response | Có bản ghi log hợp lệ, không lộ thông tin nhạy cảm. | *Chưa chạy* | ⚪ To do |
| **TC_INV_22** | `Error Response` | Security | Lỗi validation/server không rò rỉ stack trace hoặc schema DB | Gửi payload gây lỗi validation/DB | Chỉ trả về thông báo lỗi chuẩn, không lộ stack trace/tên bảng/cột. | *Chưa chạy* | ⚪ To do |
