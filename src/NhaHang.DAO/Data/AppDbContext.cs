using Microsoft.EntityFrameworkCore;
using NhaHang.Models.Entities;

namespace NhaHang.DAO.Data;

public class AppDbContext : DbContext
{
    public AppDbContext(DbContextOptions<AppDbContext> options) : base(options)
    {
    }

    // 9 bảng chính của hệ thống quản lý đặt món tại nhà hàng
    public DbSet<NhanVien> NhanViens => Set<NhanVien>();
    public DbSet<Ban> Bans => Set<Ban>();
    public DbSet<DanhMuc> DanhMucs => Set<DanhMuc>();
    public DbSet<MonAn> MonAns => Set<MonAn>();
    public DbSet<PhieuGoiMon> PhieuGoiMons => Set<PhieuGoiMon>();
    public DbSet<HoaDon> HoaDons => Set<HoaDon>();
    public DbSet<ChiTietGoiMon> ChiTietGoiMons => Set<ChiTietGoiMon>();
    public DbSet<ChiTietHoaDon> ChiTietHoaDons => Set<ChiTietHoaDon>();
    public DbSet<NhatKyThaoTac> NhatKyThaoTacs => Set<NhatKyThaoTac>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        // 1. nhan_vien
        modelBuilder.Entity<NhanVien>(e =>
        {
            e.ToTable("nhan_vien");
            e.HasKey(x => x.MaNv);
            e.Property(x => x.MaNv).HasColumnName("ma_nv");
            e.Property(x => x.HoTen).HasColumnName("ho_ten").HasMaxLength(100).IsRequired();
            e.Property(x => x.TaiKhoan).HasColumnName("tai_khoan").HasMaxLength(50).IsRequired();
            e.Property(x => x.MatKhauHash).HasColumnName("mat_khau_hash").IsRequired();
            e.Property(x => x.PinHash).HasColumnName("pin_hash");
            e.Property(x => x.VaiTro).HasColumnName("vai_tro").HasMaxLength(20).IsRequired();
            e.Property(x => x.IsActive).HasColumnName("is_active").HasDefaultValue(true);
            e.Property(x => x.NgayTao).HasColumnName("ngay_tao");
            e.HasIndex(x => x.TaiKhoan).IsUnique();
        });

        // 2. ban
        modelBuilder.Entity<Ban>(e =>
        {
            e.ToTable("ban");
            e.HasKey(x => x.MaBan);
            e.Property(x => x.MaBan).HasColumnName("ma_ban");
            e.Property(x => x.TenBan).HasColumnName("ten_ban").HasMaxLength(50).IsRequired();
            e.Property(x => x.KhuVuc).HasColumnName("khu_vuc").HasMaxLength(50).IsRequired();
            e.Property(x => x.SucChua).HasColumnName("suc_chua");
            e.Property(x => x.TrangThai).HasColumnName("trang_thai").HasMaxLength(20).HasDefaultValue("TRONG");
            e.Property(x => x.IsActive).HasColumnName("is_active").HasDefaultValue(true);
            e.HasIndex(x => x.TenBan).IsUnique();
        });

        // 3. danh_muc
        modelBuilder.Entity<DanhMuc>(e =>
        {
            e.ToTable("danh_muc");
            e.HasKey(x => x.MaDm);
            e.Property(x => x.MaDm).HasColumnName("ma_dm");
            e.Property(x => x.TenDm).HasColumnName("ten_dm").HasMaxLength(100).IsRequired();
            e.Property(x => x.MoTa).HasColumnName("mo_ta");
            e.Property(x => x.IsActive).HasColumnName("is_active").HasDefaultValue(true);
            e.HasIndex(x => x.TenDm).IsUnique();
        });

        // 4. mon_an
        modelBuilder.Entity<MonAn>(e =>
        {
            e.ToTable("mon_an");
            e.HasKey(x => x.MaMon);
            e.Property(x => x.MaMon).HasColumnName("ma_mon");
            e.Property(x => x.MaDm).HasColumnName("ma_dm");
            e.Property(x => x.TenMon).HasColumnName("ten_mon").HasMaxLength(150).IsRequired();
            e.Property(x => x.DonGia).HasColumnName("don_gia").HasColumnType("numeric(14,0)");
            e.Property(x => x.DonViTinh).HasColumnName("don_vi_tinh").HasMaxLength(30).HasDefaultValue("Phần");
            e.Property(x => x.CanCheBien).HasColumnName("can_che_bien").HasDefaultValue(true);
            e.Property(x => x.TrangThai).HasColumnName("trang_thai").HasMaxLength(20).HasDefaultValue("DANG_BAN");
            e.HasIndex(x => x.TenMon).IsUnique();
            e.HasOne(x => x.DanhMuc).WithMany(d => d.MonAns).HasForeignKey(x => x.MaDm).OnDelete(DeleteBehavior.Restrict);
        });

        // 5. phieu_goi_mon
        modelBuilder.Entity<PhieuGoiMon>(e =>
        {
            e.ToTable("phieu_goi_mon");
            e.HasKey(x => x.MaPhieu);
            e.Property(x => x.MaPhieu).HasColumnName("ma_phieu");
            e.Property(x => x.MaBan).HasColumnName("ma_ban");
            e.Property(x => x.MaBanGoc).HasColumnName("ma_ban_goc");
            e.Property(x => x.MaNvMo).HasColumnName("ma_nv_mo");
            e.Property(x => x.ThoiGianMo).HasColumnName("thoi_gian_mo");
            e.Property(x => x.ThoiGianDong).HasColumnName("thoi_gian_dong");
            e.Property(x => x.TrangThai).HasColumnName("trang_thai").HasMaxLength(20).HasDefaultValue("DANG_MO");
            e.Property(x => x.GhiChu).HasColumnName("ghi_chu");
            e.HasOne(x => x.Ban).WithMany().HasForeignKey(x => x.MaBan).OnDelete(DeleteBehavior.Restrict);
            e.HasOne(x => x.BanGoc).WithMany().HasForeignKey(x => x.MaBanGoc).OnDelete(DeleteBehavior.Restrict);
            e.HasOne(x => x.NhanVienMo).WithMany().HasForeignKey(x => x.MaNvMo).OnDelete(DeleteBehavior.Restrict);
        });

        // 6. hoa_don
        modelBuilder.Entity<HoaDon>(e =>
        {
            e.ToTable("hoa_don");
            e.HasKey(x => x.MaHd);
            e.Property(x => x.MaHd).HasColumnName("ma_hd");
            e.Property(x => x.MaPhieu).HasColumnName("ma_phieu");
            e.Property(x => x.MaNvLap).HasColumnName("ma_nv_lap");
            e.Property(x => x.ThoiGianLap).HasColumnName("thoi_gian_lap");
            e.Property(x => x.TongTienHang).HasColumnName("tong_tien_hang").HasColumnType("numeric(14,0)");
            e.Property(x => x.GiamGia).HasColumnName("giam_gia").HasColumnType("numeric(14,0)");
            e.Property(x => x.ThueSuat).HasColumnName("thue_suat").HasColumnType("numeric(5,2)");
            e.Property(x => x.ThueVat).HasColumnName("thue_vat").HasColumnType("numeric(14,0)");
            e.Property(x => x.ThanhTien).HasColumnName("thanh_tien").HasColumnType("numeric(14,0)");
            e.Property(x => x.HinhThucTt).HasColumnName("hinh_thuc_tt").HasMaxLength(20).IsRequired();
            e.Property(x => x.GhiChu).HasColumnName("ghi_chu");
            e.HasOne(x => x.PhieuGoiMon).WithMany(p => p.HoaDons).HasForeignKey(x => x.MaPhieu).OnDelete(DeleteBehavior.Restrict);
            e.HasOne(x => x.NhanVienLap).WithMany().HasForeignKey(x => x.MaNvLap).OnDelete(DeleteBehavior.Restrict);
        });

        // 7. chi_tiet_goi_mon
        modelBuilder.Entity<ChiTietGoiMon>(e =>
        {
            e.ToTable("chi_tiet_goi_mon");
            e.HasKey(x => x.MaCt);
            e.Property(x => x.MaCt).HasColumnName("ma_ct");
            e.Property(x => x.MaPhieu).HasColumnName("ma_phieu");
            e.Property(x => x.MaMon).HasColumnName("ma_mon");
            e.Property(x => x.MaHd).HasColumnName("ma_hd");
            e.Property(x => x.SoLuong).HasColumnName("so_luong");
            e.Property(x => x.DonGiaBan).HasColumnName("don_gia_ban").HasColumnType("numeric(14,0)");
            e.Property(x => x.LoaiPhucVu).HasColumnName("loai_phuc_vu").HasMaxLength(20).HasDefaultValue("TAI_BAN");
            e.Property(x => x.TrangThai).HasColumnName("trang_thai").HasMaxLength(20).HasDefaultValue("CHO_CHE_BIEN");
            e.Property(x => x.GhiChu).HasColumnName("ghi_chu");
            e.Property(x => x.ThoiGianGoi).HasColumnName("thoi_gian_goi");
            e.Property(x => x.ThoiGianBatDauNau).HasColumnName("thoi_gian_bat_dau_nau");
            e.Property(x => x.ThoiGianHoanThanh).HasColumnName("thoi_gian_hoan_thanh");
            e.Property(x => x.MaNvDuyet).HasColumnName("ma_nv_duyet");
            e.Property(x => x.MaLyDo).HasColumnName("ma_ly_do").HasMaxLength(30);
            e.Property(x => x.GhiChuLyDo).HasColumnName("ghi_chu_ly_do");
            e.HasOne(x => x.PhieuGoiMon).WithMany(p => p.ChiTietGoiMons).HasForeignKey(x => x.MaPhieu).OnDelete(DeleteBehavior.Restrict);
            e.HasOne(x => x.MonAn).WithMany().HasForeignKey(x => x.MaMon).OnDelete(DeleteBehavior.Restrict);
            e.HasOne(x => x.HoaDon).WithMany().HasForeignKey(x => x.MaHd).OnDelete(DeleteBehavior.Restrict);
            e.HasOne(x => x.NhanVienDuyet).WithMany().HasForeignKey(x => x.MaNvDuyet).OnDelete(DeleteBehavior.Restrict);
        });

        // 8. chi_tiet_hoa_don
        modelBuilder.Entity<ChiTietHoaDon>(e =>
        {
            e.ToTable("chi_tiet_hoa_don");
            e.HasKey(x => x.MaCtHd);
            e.Property(x => x.MaCtHd).HasColumnName("ma_ct_hd");
            e.Property(x => x.MaHd).HasColumnName("ma_hd");
            e.Property(x => x.MaCtGoiMon).HasColumnName("ma_ct_goi_mon");
            e.Property(x => x.TenMonSnapshot).HasColumnName("ten_mon_snapshot").HasMaxLength(150).IsRequired();
            e.Property(x => x.SoLuong).HasColumnName("so_luong");
            e.Property(x => x.DonGia).HasColumnName("don_gia").HasColumnType("numeric(14,0)");
            e.Property(x => x.ThanhTienDong).HasColumnName("thanh_tien_dong").HasColumnType("numeric(14,0)");
            e.HasIndex(x => x.MaCtGoiMon).IsUnique();
            e.HasOne(x => x.HoaDon).WithMany(h => h.ChiTietHoaDons).HasForeignKey(x => x.MaHd).OnDelete(DeleteBehavior.Restrict);
            e.HasOne(x => x.ChiTietGoiMon).WithMany().HasForeignKey(x => x.MaCtGoiMon).OnDelete(DeleteBehavior.Restrict);
        });

        // 9. nhat_ky_thao_tac
        modelBuilder.Entity<NhatKyThaoTac>(e =>
        {
            e.ToTable("nhat_ky_thao_tac");
            e.HasKey(x => x.MaLog);
            e.Property(x => x.MaLog).HasColumnName("ma_log");
            e.Property(x => x.BangTacDong).HasColumnName("bang_tac_dong").HasMaxLength(50).IsRequired();
            e.Property(x => x.MaBanGhi).HasColumnName("ma_ban_ghi");
            e.Property(x => x.HanhDong).HasColumnName("hanh_dong").HasMaxLength(50).IsRequired();
            e.Property(x => x.TrangThaiKetQua).HasColumnName("trang_thai_ket_qua").HasMaxLength(20).HasDefaultValue("THANH_CONG");
            e.Property(x => x.GiaTriCu).HasColumnName("gia_tri_cu").HasColumnType("jsonb");
            e.Property(x => x.GiaTriMoi).HasColumnName("gia_tri_moi").HasColumnType("jsonb");
            e.Property(x => x.MaNvThucHien).HasColumnName("ma_nv_thuc_hien");
            e.Property(x => x.MaNvDuyet).HasColumnName("ma_nv_duyet");
            e.Property(x => x.DbUser).HasColumnName("db_user").HasMaxLength(100).IsRequired();
            e.Property(x => x.MaLyDo).HasColumnName("ma_ly_do").HasMaxLength(30);
            e.Property(x => x.ChiTiet).HasColumnName("chi_tiet");
            e.Property(x => x.ThoiGian).HasColumnName("thoi_gian");
        });
    }
}
