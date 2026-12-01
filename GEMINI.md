# Workspace Rules — Hệ Thống Quản Lý Đặt Món Tại Nhà Hàng (9 Bảng Chuẩn 3NF)

Tất cả trợ lý AI và thành viên phát triển trong dự án `NhaHangPOS` **BẮT BUỘC** tuân thủ tuyệt đối các nguyên tắc cốt lõi, chuẩn lập trình và quy tắc phối hợp nhóm dưới đây:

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
- **Tách tầng nghiêm ngặt:**
  - `NhaHang.API` và `GUI` **chỉ** gọi xuống tầng `BUS`.
  - **TUYỆT ĐỐI CẤM** `NhaHang.API` tham chiếu (`ProjectReference` hoặc `using`) tới `NhaHang.DAO`.
  - **TUYỆT ĐỐI CẤM** khởi tạo hoặc truy cập trực tiếp `AppDbContext` hay `NpgsqlConnection` ở tầng `API` và `BUS`.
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
- Riêng luồng ghi nhật ký thất bại (Nhánh D): khi `BaseBus` bắt `PostgresException` hoặc `DbUpdateException` (do Transaction chính đã rollback), phải mở **Transaction độc lập thứ 2** qua `AuditLogDao` (chạy bằng `app_pool`, set `app.ma_nv` và `app.db_role`) để gọi `CALL sp_ghi_nhat_ky_that_bai(...)`.

## 4. Cấm Đẩy Logic Nghiệp Vụ & Toàn Vẹn CSDL Lên Code C#
- 100% logic toàn vẹn dữ liệu và nghiệp vụ lõi phải thực thi tại tầng **PostgreSQL** (Stored Procedures, Functions, Triggers, Constraints, Partial Indexes):
  - Khóa mở bàn & chống mở trùng (`uq_ban_phieu_mo`, `FOR UPDATE`).
  - Khóa phiếu cha `phieu_goi_mon FOR UPDATE` đầu tiên chống Race Condition gọi món lúc đóng phiếu (H1).
  - Thứ tự khóa toàn cục 4 bảng chống Deadlock: `ban (ma_ban ASC)` -> `phieu_goi_mon (ma_phieu ASC)` -> `chi_tiet_goi_mon (ma_ct ASC)` -> `hoa_don (ma_hd ASC)`.
  - Kiểm soát máy trạng thái món ăn, chặn tăng số lượng dòng cũ (H7), chuyển bàn chống ABA giữ `ma_ban_goc` (H6).
  - Xác thực PIN Quản lý bằng `pgcrypto` (`fn_xac_thuc_pin_quan_ly`).
  - Tính tiền VND/VAT tập trung `NUMERIC(14,0)` qua `fn_tinh_hoa_don` (H5), Split Bill 1–N chống tính trùng (`UNIQUE(ma_ct_goi_mon)`), và khóa bất biến `hoa_don`, `chi_tiet_hoa_don`, `nhat_ky_thao_tac`.
- Code C# (`API` & `BUS`) **chỉ** chịu trách nhiệm: Defensive Validation đầu vào cơ bản, xác thực JWT, chuyển đổi DTO, điều phối gọi DAO/SP, bắt `PostgresException` / `DbUpdateException` để ánh xạ mã lỗi HTTP (`403`/`409`/`400`/`500`) kèm thông báo tiếng Việt rõ ràng và ghi nhận log thất bại ở Transaction độc lập thứ 2.

## 5. Tổ Chức Theo Chức Năng (Feature-based) & Đặt Tên Chuẩn
- Mã nguồn ở mỗi tầng (`Models`, `DAO`, `BUS`, `API`) phải được chia gọn thành **5 cụm nghiệp vụ**:
  1. `Auth`: Đăng nhập, cấp/xác thực JWT.
  2. `DanhMuc`: CRUD danh mục cơ bản (Bàn, Danh mục, Món ăn, Nhân viên) bằng EF Core.
  3. `GoiMon`: Mở bàn, Gọi món, Điều chỉnh/Hủy thường, Chuyển bàn, Tách phiếu qua Stored Procedure.
  4. `Bep`: Màn hình bếp (KDS), cập nhật trạng thái chế biến, hủy món ngoại lệ có PIN Quản lý.
  5. `ThuNgan`: Xem tạm tính, Thanh toán, Split Bill 1–N, đóng phiếu không thu tiền, báo cáo & thống kê.
- **Quy ước đặt tên bắt buộc:** Tên file, class, method và namespace chỉ dùng **tiếng Anh kỹ thuật** hoặc **tiếng Việt không dấu (ASCII)**; **TUYỆT ĐỐI CẤM** dùng ký tự tiếng Việt có dấu trong tên file, tên class hoặc namespace.

## 6. Quy Tắc Phối Hợp Nhóm & Dùng Chung Phần Lõi
- Mỗi thành viên chỉ tạo/chỉnh sửa file trong cụm nghiệp vụ được phân công.
- Khi cần đăng ký thêm DAO hoặc BUS mới trong `DependencyInjection.cs`, **chỉ thêm dòng đăng ký mới vào cuối hàm** (không sắp xếp lại hay sửa các dòng đăng ký của thành viên khác) để tránh xung đột Git khi merge.
- Mọi xử lý kết nối CSDL, thiết lập `SET LOCAL ROLE` và bắt/ghi log lỗi **bắt buộc dùng chung** `DbTransactionRunner` và `BaseBus`; **TUYỆT ĐỐI KHÔNG** tự viết lại logic mở kết nối hay `try/catch PostgresException` rải rác trong từng file chức năng.

## 7. Chuẩn Truy Cập Dữ Liệu Tầng `DAO` (Transaction & `AsQueryable()`)
- **Bắt buộc bọc Transaction cho mọi thao tác Ghi:** Ngoài các Stored Procedure chạy qua `DbTransactionRunner`, mọi hàm Thêm / Sửa / Xóa mềm sử dụng EF Core CRUD trong tầng `DAO` đều **bắt buộc** bọc trong Transaction tường minh:
  ```csharp
  await using var tx = await _db.Database.BeginTransactionAsync(cancellationToken);
  try
  {
      // Thao tác ghi EF Core + SaveChangesAsync
      await tx.CommitAsync(cancellationToken);
  }
  catch
  {
      await tx.RollbackAsync(CancellationToken.None);
      throw;
  }
  ```
- **Lọc dữ liệu động tại CSDL bằng `AsQueryable()`:** Mọi hàm tìm kiếm, lọc, sắp xếp danh sách bằng EF Core **bắt buộc** khởi tạo từ `AsQueryable()` (ưu tiên kết hợp `AsNoTracking()` khi chỉ đọc), nối các điều kiện `.Where(...)` động theo bộ lọc đầu vào rồi mới gọi `.ToListAsync()` ở bước cuối cùng. **TUYỆT ĐỐI CẤM** tải toàn bộ bảng lên RAM (`ToListAsync()`) rồi mới dùng LINQ-to-Objects lọc bằng C#.

## 8. Defensive Validation & Giải Nén Lỗi Tại Tầng `BUS`
- **Defensive Validation tại tầng `BUS`:** Mọi phương thức ở tầng `BUS` bắt buộc kiểm tra lại các điều kiện đầu vào cơ bản (ví dụ: chuỗi rỗng/khoảng trắng, `soLuong <= 0`, `tuNgay > denNgay`, `giamGia < 0`, danh sách mã rỗng...) và ném `BusinessException` kèm thông báo tiếng Việt rõ ràng trước khi gọi xuống `DAO`.
- **Giải nén lỗi EF Core (`DbUpdateException`) sang tiếng Việt:** Toàn bộ nghiệp vụ ở `BUS` phải kế thừa `BaseBus` và thực thi qua `ExecuteWithAuditAsync(...)`. `BaseBus` xử lý đồng nhất cả `PostgresException` lẫn `DbUpdateException`: ưu tiên giải nén `PostgresException` nằm trong `InnerException` để ánh xạ đúng SQLSTATE (`403`/`409`/`400`), hoặc trích xuất `ex.InnerException?.InnerException?.Message ?? ex.InnerException?.Message ?? ex.Message` nhằm luôn trả về Client thông báo lỗi tiếng Việt cụ thể, dễ hiểu.
