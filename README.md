# 🛒 E-Commerce API & Data Testing Portfolio

[![Test Suite](https://img.shields.io/badge/Test_Cases-64_Designed-brightgreen)](#)
[![Postman](https://img.shields.io/badge/Postman-Automation_&_Newman-orange)](#)
[![Database](https://img.shields.io/badge/Database-SQL_Validation-blue)](#)

Mini-Project kiểm thử toàn diện **RESTful API** và **Cơ sở dữ liệu** cho hệ thống **Quản lý Sản phẩm, Đơn hàng & Tồn kho (E-Commerce Order & Inventory API)**. Dự án minh họa quy trình QA từ lập kế hoạch kiểm thử, thiết kế bộ test cases đa tầng (Functional, Boundary, Negative, Security), tự động hóa API bằng Postman đến đối soát tính toàn vẹn dữ liệu trực tiếp trên Database.

---

## 📁 Cấu trúc Repository

```text
ECommerce-API-Data-Testing/
├── README.md                                   # Tổng quan dự án & Hướng dẫn thực thi
├── docs/
│   ├── TestPlan.md                             # Kế hoạch kiểm thử chi tiết (Scope, Strategy, Risks, Entry/Exit)
│   └── TestCases.md                            # Bộ 64 Test Cases (Product, Order, Inventory & DB)
├── postman/
│   ├── ECommerce_API.postman_collection.json   # Postman Collection kèm Assertions & Variable Chaining
│   └── Env.postman_environment.json            # Biến môi trường (base_url, auth_token, product_id, order_id)
└── database/
    ├── schema_sample.sql                       # Cấu trúc bảng dữ liệu mẫu (Customers, Categories, Products, Orders, OrderItems, InventoryLogs)
    ├── seed-data.sql  
    └── Database_Validation_Queries.sql         # Bộ truy vấn SQL kiểm thử dữ liệu & tính toàn vẹn kho
