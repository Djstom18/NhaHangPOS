# NhaHangPOS — Hệ thống Quản lý Đặt món Tại Nhà Hàng

**NhaHangPOS** là ứng dụng web quản lý quy trình phục vụ tại nhà hàng, kết nối liên thông giữa các vị trí **Phục vụ**, **Bếp (KDS)**, **Thu ngân** và **Quản lý**. Hệ thống tập trung vào việc chuẩn hóa dữ liệu trên PostgreSQL, xử lý nghiệp vụ cốt lõi tại tầng cơ sở dữ liệu và phân quyền theo vai trò thực tế.

## 1. Thông tin đồ án

| Hạng mục | Nội dung |
| :--- | :--- |
| **Tên môn học** | `<Điền tên môn học>` |
| **Giảng viên hướng dẫn** | `<Điền tên giảng viên>` |
| **Lớp / Học kỳ** | `<Điền lớp / học kỳ>` |

**Danh sách thành viên nhóm:**

| STT | Họ và tên | MSSV | Vai trò |
| :-: | :--- | :--- | :--- |
| 1 | `<Họ và tên TV1>` | `<MSSV>` | `<Vai trò / Phân hệ>` |
| 2 | `<Họ và tên TV2>` | `<MSSV>` | `<Vai trò / Phân hệ>` |
| 3 | `<Họ và tên TV3>` | `<MSSV>` | `<Vai trò / Phân hệ>` |

## 2. Bản Demo trực tuyến

- **Địa chỉ truy cập:** https://app-nhahangpos-ea.azurewebsites.net

**Tài khoản mẫu dùng thử** (mật khẩu chung: `123456`, mã PIN Quản lý: `9999`):

| Tài khoản | Mật khẩu | Vai trò | Phạm vi sử dụng |
| :--- | :---: | :--- | :--- |
| `pv_an` | `123456` | Phục vụ (`PHUC_VU`) | Sơ đồ bàn, mở bàn, gọi món, điều chỉnh/hủy món thường, chuyển bàn |
| `bep_cuong` | `123456` | Bếp (`BEP`) | Màn hình KDS, nhận chế biến, hoàn thành/lên món, hủy ngoại lệ (cần PIN) |
| `tn_binh` | `123456` | Thu ngân (`THU_NGAN`) | Xem/in tạm tính, thanh toán, tách hóa đơn (Split Bill), đóng phiếu 0đ |
| `ql_chi` | `123456` | Quản lý (`QUAN_LY`) | Toàn bộ nghiệp vụ, quản trị danh mục, báo cáo thống kê, nhật ký thao tác |

## 3. Các tính năng chính

- **Phục vụ:** Theo dõi sơ đồ bàn theo khu vực, mở bàn, gọi món kèm ghi chú, giảm số lượng hoặc hủy món khi chưa chế biến và chuyển bàn giữ nguyên lịch sử bàn gốc.
- **Bếp (KDS):** Điều phối danh sách món cần chế biến theo thứ tự thời gian gọi (FIFO), cập nhật trạng thái đang nấu / đã lên món, và hỗ trợ hủy món ngoại lệ (hao hụt) yêu cầu xác thực mã PIN Quản lý.
- **Thu ngân:** Xem và in phiếu tạm tính, thanh toán toàn bộ hoặc tách nhiều hóa đơn trên cùng một phiếu gọi món (Split Bill 1–N), in hóa đơn và đóng phiếu không thu tiền (0đ) khi tất cả món đã hủy.
- **Quản lý:** Quản lý danh mục bàn, nhóm món, thực đơn, nhân viên; xem báo cáo doanh thu theo thời gian, món bán chạy, thống kê hao hụt và tra cứu nhật ký thao tác hệ thống.

## 4. Kiến trúc & Công nghệ sử dụng

- **Backend:** ASP.NET Core (.NET 8) tổ chức theo kiến trúc 3 lớp gồm `NhaHang.API` (Presentation/API), `NhaHang.BUS` (BLL), `NhaHang.DAO` (DAL) và `NhaHang.Models` (Entities/DTOs).
- **Frontend:** HTML, CSS và Vanilla JavaScript (ES Modules) tại `NhaHang.Web`, được tích hợp phục vụ trực tiếp qua `NhaHang.API`.
- **Cơ sở dữ liệu:** PostgreSQL 16 (kết nối qua Npgsql, Entity Framework Core và tiện ích `pgcrypto`).

**Thiết kế cơ sở dữ liệu:**
- Lược đồ chuẩn hóa 3NF gồm 9 bảng: `nhan_vien`, `ban`, `danh_muc`, `mon_an`, `phieu_goi_mon`, `chi_tiet_goi_mon`, `hoa_don`, `chi_tiet_hoa_don`, `nhat_ky_thao_tac`.
- Phân quyền RBAC thực thi trực tiếp tại PostgreSQL: ứng dụng kết nối qua tài khoản `app_pool` (`NOINHERIT`) và chuyển quyền theo từng giao dịch bằng `SET LOCAL ROLE` tương ứng 4 vai trò (`role_phucvu`, `role_bep`, `role_thungan`, `role_quanly`).
- Các quy tắc nghiệp vụ cốt lõi (khóa mở bàn/chuyển bàn, máy trạng thái món ăn, xác thực PIN quản lý bằng `pgcrypto`, tính tạm tính và tách hóa đơn, khóa bất biến hóa đơn và nhật ký) được cài đặt bằng Stored Procedure, Function và Trigger trong CSDL.

**Cấu trúc thư mục chính:**

```text
NhaHangPOS/
├── NhaHangPOS.sln
├── database/                      # 8 file SQL triển khai + 1 file test tích hợp
│   ├── 01_schema_tables.sql       # Lược đồ 9 bảng chuẩn 3NF và ràng buộc
│   ├── 00_day1_roles_and_helpers.sql
│   ├── 02_common_functions.sql    # Hàm xác thực PIN quản lý
│   ├── 03a_sp_pos.sql             # Stored Procedures & Trigger phân hệ Phục vụ
│   ├── 03b_sp_bep.sql             # Stored Procedures & Trigger phân hệ Bếp
│   ├── 03c_sp_thungan.sql         # Stored Procedures & Functions phân hệ Thu ngân
│   ├── 04_views_roles.sql         # Views và phân quyền RBAC cho 4 vai trò
│   ├── 05_seed_data.sql           # Dữ liệu mẫu (bàn, thực đơn, tài khoản, lịch sử)
│   └── test_integration_chot2.sql # Kịch bản kiểm tra tích hợp CSDL (tự ROLLBACK)
└── src/
    ├── NhaHang.Models/            # Entities, DTOs, lớp dùng chung
    ├── NhaHang.DAO/               # AppDbContext, DbTransactionRunner, Repositories
    ├── NhaHang.BUS/               # BaseBus và Services nghiệp vụ
    ├── NhaHang.API/               # Controllers, Middleware, cấu hình JWT & Swagger
    └── NhaHang.Web/               # Giao diện Web (HTML/CSS/JS trong wwwroot/)
```

## 5. Hướng dẫn cài đặt & Chạy trên máy cá nhân (Local)

### Yêu cầu môi trường
- [.NET 8 SDK](https://dotnet.microsoft.com/download/dotnet/8.0) trở lên
- [PostgreSQL 16+](https://www.postgresql.org/download/) (kèm công cụ `psql`)

### Bước 1 — Tạo cơ sở dữ liệu và nạp các tệp SQL

Tạo database `nhahang_db` và chạy **đúng thứ tự 8 tệp SQL** dưới đây bằng tài khoản quản trị PostgreSQL (ví dụ `postgres`):

```bash
psql -U postgres -c "CREATE DATABASE nhahang_db;"

psql -U postgres -d nhahang_db -f database/01_schema_tables.sql
psql -U postgres -d nhahang_db -f database/00_day1_roles_and_helpers.sql
psql -U postgres -d nhahang_db -f database/02_common_functions.sql
psql -U postgres -d nhahang_db -f database/03a_sp_pos.sql
psql -U postgres -d nhahang_db -f database/03b_sp_bep.sql
psql -U postgres -d nhahang_db -f database/03c_sp_thungan.sql
psql -U postgres -d nhahang_db -f database/04_views_roles.sql
psql -U postgres -d nhahang_db -f database/05_seed_data.sql
```

*(Tùy chọn)* Sau khi nạp xong, có thể chạy kịch bản kiểm tra nhanh các luồng CSDL (được bọc trong `BEGIN ... ROLLBACK` nên không làm thay đổi dữ liệu mẫu):

```bash
psql -U postgres -d nhahang_db -f database/test_integration_chot2.sql
```

### Bước 2 — Cấu hình kết nối local

Cập nhật cấu hình cho môi trường phát triển trong `src/NhaHang.API/appsettings.Development.json` (hoặc lưu riêng qua `dotnet user-secrets`) với mật khẩu tài khoản `app_pool` và khóa ký JWT của bạn:

```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Host=localhost;Port=5432;Database=nhahang_db;Username=app_pool;Password=<YOUR_APP_POOL_PASSWORD>"
  },
  "Jwt": {
    "Key": "<YOUR_JWT_SECRET_KEY_MIN_32_CHARS>"
  }
}
```

Hoặc dùng `dotnet user-secrets`:

```bash
dotnet user-secrets init --project src/NhaHang.API
dotnet user-secrets set "ConnectionStrings:DefaultConnection" "Host=localhost;Port=5432;Database=nhahang_db;Username=app_pool;Password=<YOUR_APP_POOL_PASSWORD>" --project src/NhaHang.API
dotnet user-secrets set "Jwt:Key" "<YOUR_JWT_SECRET_KEY_MIN_32_CHARS>" --project src/NhaHang.API
```

### Bước 3 — Khởi chạy ứng dụng

```bash
dotnet build NhaHangPOS.sln
dotnet run --project src/NhaHang.API
```

Sau khi chạy thành công, mở trình duyệt tại:
- **Giao diện Web UI:** `http://localhost:5189`
- **Tài liệu API (Swagger):** `http://localhost:5189/swagger`

## 6. Ghi chú triển khai

Bản demo trực tuyến được triển khai trên **Microsoft Azure** sử dụng **Azure App Service (Linux)** kết hợp **Azure Database for PostgreSQL Flexible Server**. Toàn bộ thông số cấu hình nhạy cảm (chuỗi kết nối CSDL, khóa ký JWT, danh sách nguồn CORS) được quản lý qua biến môi trường trên máy chủ và không lưu trong kho mã nguồn.
