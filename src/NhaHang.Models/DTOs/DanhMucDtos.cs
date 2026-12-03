namespace NhaHang.Models.DTOs;

// ==================== DANH MỤC (danh_muc) ====================
public class DanhMucDto
{
    public int MaDm { get; set; }
    public string TenDm { get; set; } = string.Empty;
    public string? MoTa { get; set; }
    public bool IsActive { get; set; }
}

public record CreateDanhMucRequest(
    string TenDm,
    string? MoTa = null);

public record UpdateDanhMucRequest(
    string TenDm,
    string? MoTa,
    bool IsActive);

// ==================== MÓN ĂN (mon_an) ====================
public class MonAnDto
{
    public int MaMon { get; set; }
    public int MaDm { get; set; }
    public string TenDm { get; set; } = string.Empty;
    public string TenMon { get; set; } = string.Empty;
    public decimal DonGia { get; set; }
    public string DonViTinh { get; set; } = string.Empty;
    public bool CanCheBien { get; set; }
    public string TrangThai { get; set; } = string.Empty;
}

public record CreateMonAnRequest(
    int MaDm,
    string TenMon,
    decimal DonGia,
    string DonViTinh = "Phần",
    bool CanCheBien = true,
    string TrangThai = "DANG_BAN");

public record UpdateMonAnRequest(
    int MaDm,
    string TenMon,
    decimal DonGia,
    string DonViTinh,
    bool CanCheBien,
    string TrangThai);

// ==================== BÀN (ban) ====================
public class BanDto
{
    public int MaBan { get; set; }
    public string TenBan { get; set; } = string.Empty;
    public string KhuVuc { get; set; } = string.Empty;
    public int SucChua { get; set; }
    public string TrangThai { get; set; } = string.Empty;
    public bool IsActive { get; set; }
}

public record CreateBanRequest(
    string TenBan,
    string KhuVuc,
    int SucChua);

public record UpdateBanRequest(
    string TenBan,
    string KhuVuc,
    int SucChua,
    string TrangThai,
    bool IsActive);

// ==================== NHÂN VIÊN (nhan_vien) ====================
public class NhanVienDto
{
    public int MaNv { get; set; }
    public string HoTen { get; set; } = string.Empty;
    public string TaiKhoan { get; set; } = string.Empty;
    public string VaiTro { get; set; } = string.Empty;
    public bool CoPin { get; set; }
    public bool IsActive { get; set; }
    public DateTimeOffset NgayTao { get; set; }
}

public record CreateNhanVienRequest(
    string HoTen,
    string TaiKhoan,
    string MatKhau,
    string VaiTro,
    string? Pin = null);

public record UpdateNhanVienRequest(
    string HoTen,
    string VaiTro,
    bool IsActive,
    string? MatKhauMoi = null,
    string? PinMoi = null);