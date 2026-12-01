# Workspace Rules — Hệ Thống Quản Lý Đặt Món Tại Nhà Hàng (9 Bảng Chuẩn 3NF)

Tất cả trợ lý AI và thành viên phát triển trong dự án `NhaHangPOS` **BẮT BUỘC** tuân thủ tuyệt đối 4 nguyên tắc cốt lõi dưới đây:

## 1. Chỉ Dùng Đúng 9 Bảng Chuẩn `snake_case` Của Hệ Thống
- Chỉ sử dụng duy nhất 9 bảng đã chốt trong `database/01_schema_tables.sql`:
  1. `nhan_vien`
  2. `ban`
  3. `danh_muc`
  4. `mon_an`
  5. `phieu_goi_mon`
  6. `hoa_don`
  7. `chi_tiet_goi_mon`
  8. `chi_tiet_hoa_don`
  9. `nhat_ky_thao_tac`
- **TUYỆT ĐỐI CẤM** tự ý tạo thêm bảng kho nguyên liệu / BOM (`nguyen_lieu`, `dinh_muc_nguyen_lieu`, `phieu_nhap_kho`), cấm lưu hóa đơn tạm tính vào CSDL (không tạo trạng thái `CHO_THANH_TOAN` trên `hoa_don`, phải dùng function read-only `fn_xem_tam_tinh`), và cấm thêm các cột thay thế hóa đơn hậu thanh toán (`ma_hd_goc`, `chenh_lech`). Mọi hóa đơn đã xuất là bất biến tuyệt đối.
- **KHÔNG** sửa đổi hoặc ghi đè 2 file SQL chuẩn đã chốt (`database/01_schema_tables.sql`, `database/00_day1_roles_and_helpers.sql`) khi không có yêu cầu tường minh.

## 2. Kiến Trúc 3 Lớp Sạch 100% (`API -> BUS -> DAO`)
- Cấu trúc Solution gồm 4 project trong `src/`:
  - `NhaHang.Models` (Entities, DTOs, Common — không tham chiếu project khác)
  - `NhaHang.DAO` (chỉ tham chiếu `NhaHang.Models`)
  - `NhaHang.BUS` (tham chiếu `NhaHang.Models` và `NhaHang.DAO`)
  - `NhaHang.API` (chỉ tham chiếu `NhaHang.Models` và `NhaHang.BUS`)
- **TUYỆT ĐỐI CẤM** `NhaHang.API` tham chiếu (`ProjectReference` hoặc `using`) tới `NhaHang.DAO`.
- Đăng ký Dependency Injection phải đi đúng chuỗi một chiều:
  - `NhaHang.DAO` cung cấp hàm mở rộng `AddDaoLayer(this IServiceCollection services, IConfiguration configuration)`.
  - `NhaHang.BUS` cung cấp hàm mở rộng `AddBusLayer(this IServiceCollection services, IConfiguration configuration)` và tự gọi `AddDaoLayer(configuration)` ở bên trong.
  - `NhaHang.API` (`Program.cs`) **chỉ** gọi `builder.Services.AddBusLayer(builder.Configuration)`.

## 3. Phân Quyền Thật Qua Connection Pool Bằng `DbTransactionRunner` (H2)
- Lớp DAO kết nối PostgreSQL qua duy nhất tài khoản `app_pool` (`NOINHERIT`, không có quyền trực tiếp trên bảng nghiệp vụ).
- Mọi tác vụ giao dịch / truy vấn nghiệp vụ CSDL **BẮT BUỘC** đi qua `DbTransactionRunner`:
  1. Mở kết nối từ pool và bắt đầu Transaction (`BEGIN`).
  2. Chạy `SELECT set_config('app.ma_nv', @maNv, true);` và `SELECT set_config('app.db_role', @dbRole, true);` (phạm vi local theo Transaction).
  3. Chạy `SET LOCAL ROLE <whitelisted_role>;` với danh sách whitelist cố định từ JWT (`role_phucvu`, `role_bep`, `role_thungan`, `role_quanly`) để chống SQL Injection.
  4. Thực thi Stored Procedure / View / Query rồi `COMMIT` (nếu có lỗi thì `ROLLBACK` và ném nguyên `PostgresException` lên tầng BUS).
- Riêng luồng ghi nhật ký thất bại (Nhánh D): khi `BaseBus` bắt `PostgresException` (do Transaction chính đã rollback), phải mở **Transaction độc lập thứ 2** qua `AuditLogDao` (chạy bằng `app_pool`, set `app.ma_nv` và `app.db_role`) để gọi `CALL sp_ghi_nhat_ky_that_bai(...)`.

## 4. Cấm Đẩy Logic Nghiệp Vụ & Toàn Vẹn CSDL Lên Code C#
- 100% logic toàn vẹn dữ liệu và nghiệp vụ lõi phải thực thi tại tầng **PostgreSQL** (Stored Procedures, Functions, Triggers, Constraints, Partial Indexes):
  - Khóa mở bàn & chống mở trùng (`uq_ban_phieu_mo`, `FOR UPDATE`).
  - Khóa phiếu cha `phieu_goi_mon FOR UPDATE` đầu tiên chống Race Condition gọi món lúc đóng phiếu (H1).
  - Thứ tự khóa toàn cục 4 bảng chống Deadlock: `ban (ma_ban ASC)` -> `phieu_goi_mon (ma_phieu ASC)` -> `chi_tiet_goi_mon (ma_ct ASC)` -> `hoa_don (ma_hd ASC)`.
  - Kiểm soát máy trạng thái món ăn, chặn tăng số lượng dòng cũ (H7), chuyển bàn chống ABA giữ `ma_ban_goc` (H6).
  - Xác thực PIN Quản lý bằng `pgcrypto` (`fn_xac_thuc_pin_quan_ly`).
  - Tính tiền VND/VAT tập trung `NUMERIC(14,0)` qua `fn_tinh_hoa_don` (H5), Split Bill 1–N chống tính trùng (`UNIQUE(ma_ct_goi_mon)`), và khóa bất biến `hoa_don`, `chi_tiet_hoa_don`, `nhat_ky_thao_tac`.
- Code C# (`API` & `BUS`) **chỉ** chịu trách nhiệm: validate định dạng đầu vào cơ bản, xác thực JWT, chuyển đổi DTO, điều phối gọi DAO/SP, bắt `PostgresException` để ánh xạ mã lỗi HTTP (`403`/`409`/`400`/`500`) và ghi nhận log thất bại ở Transaction độc lập thứ 2.
