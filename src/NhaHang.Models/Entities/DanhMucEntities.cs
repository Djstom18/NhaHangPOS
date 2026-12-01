namespace NhaHang.Models.Entities;

// 1. nhan_vien
public class NhanVien
{
    public int MaNv { get; set; }
    public string HoTen { get; set; } = string.Empty;
    public string TaiKhoan { get; set; } = string.Empty;
    public string MatKhauHash { get; set; } = string.Empty;
    public string? PinHash { get; set; }
    public string VaiTro { get; set; } = string.Empty;
    public bool IsActive { get; set; } = true;
    public DateTimeOffset NgayTao { get; set; }
}

// 2. ban
public class Ban
{
    public int MaBan { get; set; }
    public string TenBan { get; set; } = string.Empty;
    public string KhuVuc { get; set; } = string.Empty;
    public int SucChua { get; set; }
    public string TrangThai { get; set; } = "TRONG";
    public bool IsActive { get; set; } = true;
}

// 3. danh_muc
public class DanhMuc
{
    public int MaDm { get; set; }
    public string TenDm { get; set; } = string.Empty;
    public string? MoTa { get; set; }
    public bool IsActive { get; set; } = true;

    public ICollection<MonAn> MonAns { get; set; } = new List<MonAn>();
}

// 4. mon_an
public class MonAn
{
    public int MaMon { get; set; }
    public int MaDm { get; set; }
    public string TenMon { get; set; } = string.Empty;
    public decimal DonGia { get; set; }
    public string DonViTinh { get; set; } = "Phần";
    public bool CanCheBien { get; set; } = true;
    public string TrangThai { get; set; } = "DANG_BAN";

    public DanhMuc? DanhMuc { get; set; }
}

// 5. phieu_goi_mon
public class PhieuGoiMon
{
    public int MaPhieu { get; set; }
    public int MaBan { get; set; }
    public int MaBanGoc { get; set; }
    public int MaNvMo { get; set; }
    public DateTimeOffset ThoiGianMo { get; set; }
    public DateTimeOffset? ThoiGianDong { get; set; }
    public string TrangThai { get; set; } = "DANG_MO";
    public string? GhiChu { get; set; }

    public Ban? Ban { get; set; }
    public Ban? BanGoc { get; set; }
    public NhanVien? NhanVienMo { get; set; }
    public ICollection<ChiTietGoiMon> ChiTietGoiMons { get; set; } = new List<ChiTietGoiMon>();
    public ICollection<HoaDon> HoaDons { get; set; } = new List<HoaDon>();
}

// 6. hoa_don
public class HoaDon
{
    public int MaHd { get; set; }
    public int MaPhieu { get; set; }
    public int MaNvLap { get; set; }
    public DateTimeOffset ThoiGianLap { get; set; }
    public decimal TongTienHang { get; set; }
    public decimal GiamGia { get; set; }
    public decimal ThueSuat { get; set; } = 8.00m;
    public decimal ThueVat { get; set; }
    public decimal ThanhTien { get; set; }
    public string HinhThucTt { get; set; } = string.Empty;
    public string? GhiChu { get; set; }

    public PhieuGoiMon? PhieuGoiMon { get; set; }
    public NhanVien? NhanVienLap { get; set; }
    public ICollection<ChiTietHoaDon> ChiTietHoaDons { get; set; } = new List<ChiTietHoaDon>();
}

// 7. chi_tiet_goi_mon
public class ChiTietGoiMon
{
    public int MaCt { get; set; }
    public int MaPhieu { get; set; }
    public int MaMon { get; set; }
    public int? MaHd { get; set; }
    public int SoLuong { get; set; }
    public decimal DonGiaBan { get; set; }
    public string LoaiPhucVu { get; set; } = "TAI_BAN";
    public string TrangThai { get; set; } = "CHO_CHE_BIEN";
    public string? GhiChu { get; set; }
    public DateTimeOffset ThoiGianGoi { get; set; }
    public DateTimeOffset? ThoiGianBatDauNau { get; set; }
    public DateTimeOffset? ThoiGianHoanThanh { get; set; }
    public int? MaNvDuyet { get; set; }
    public string? MaLyDo { get; set; }
    public string? GhiChuLyDo { get; set; }

    public PhieuGoiMon? PhieuGoiMon { get; set; }
    public MonAn? MonAn { get; set; }
    public HoaDon? HoaDon { get; set; }
    public NhanVien? NhanVienDuyet { get; set; }
}

// 8. chi_tiet_hoa_don
public class ChiTietHoaDon
{
    public int MaCtHd { get; set; }
    public int MaHd { get; set; }
    public int MaCtGoiMon { get; set; }
    public string TenMonSnapshot { get; set; } = string.Empty;
    public int SoLuong { get; set; }
    public decimal DonGia { get; set; }
    public decimal ThanhTienDong { get; set; }

    public HoaDon? HoaDon { get; set; }
    public ChiTietGoiMon? ChiTietGoiMon { get; set; }
}

// 9. nhat_ky_thao_tac
public class NhatKyThaoTac
{
    public long MaLog { get; set; }
    public string BangTacDong { get; set; } = string.Empty;
    public int? MaBanGhi { get; set; }
    public string HanhDong { get; set; } = string.Empty;
    public string TrangThaiKetQua { get; set; } = "THANH_CONG";
    public string? GiaTriCu { get; set; }
    public string? GiaTriMoi { get; set; }
    public int? MaNvThucHien { get; set; }
    public int? MaNvDuyet { get; set; }
    public string DbUser { get; set; } = string.Empty;
    public string? MaLyDo { get; set; }
    public string? ChiTiet { get; set; }
    public DateTimeOffset ThoiGian { get; set; }
}
