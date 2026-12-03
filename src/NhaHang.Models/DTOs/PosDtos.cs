namespace NhaHang.Models.DTOs;

public class BanPosDto
{
    public int MaBan { get; set; }
    public string TenBan { get; set; } = string.Empty;
    public string KhuVuc { get; set; } = string.Empty;
    public int SucChua { get; set; }
    public string TrangThai { get; set; } = string.Empty;
    public bool IsActive { get; set; }
    public int? MaPhieuDangMo { get; set; }
    public DateTimeOffset? ThoiGianMo { get; set; }
}

public class ChiTietGoiMonDto
{
    public int MaCt { get; set; }
    public int MaPhieu { get; set; }
    public int MaMon { get; set; }
    public string TenMon { get; set; } = string.Empty;
    public string DonViTinh { get; set; } = string.Empty;
    public bool CanCheBien { get; set; }
    public int? MaHd { get; set; }
    public int SoLuong { get; set; }
    public decimal DonGiaBan { get; set; }
    public decimal ThanhTienTam { get; set; }
    public string LoaiPhucVu { get; set; } = string.Empty;
    public string TrangThai { get; set; } = string.Empty;
    public string? GhiChu { get; set; }
    public DateTimeOffset ThoiGianGoi { get; set; }
    public DateTimeOffset? ThoiGianBatDauNau { get; set; }
    public DateTimeOffset? ThoiGianHoanThanh { get; set; }
    public int? MaNvDuyet { get; set; }
    public string? MaLyDo { get; set; }
    public string? GhiChuLyDo { get; set; }
}

public class PhieuGoiMonChiTietDto
{
    public int MaPhieu { get; set; }
    public int MaBan { get; set; }
    public string TenBan { get; set; } = string.Empty;
    public int MaBanGoc { get; set; }
    public string TenBanGoc { get; set; } = string.Empty;
    public int MaNvMo { get; set; }
    public DateTimeOffset ThoiGianMo { get; set; }
    public string TrangThai { get; set; } = string.Empty;
    public string? GhiChu { get; set; }
    public List<ChiTietGoiMonDto> ChiTietMons { get; set; } = new();
}

public record MoBanRequest(int MaBan);

public record MoBanResponse(
    string Message,
    int MaBan,
    int MaPhieu);

public record GoiMonRequest(
    int MaPhieu,
    int MaMon,
    int SoLuong,
    string LoaiPhucVu = "TAI_BAN",
    string? GhiChu = null);

public record GoiMonResponse(
    string Message,
    int MaPhieu,
    int MaCt);

public record DieuChinhSoLuongRequest(int SoLuongMoi);

public record HuyMonThuongRequest(
    string MaLyDo,
    string? GhiChu = null);

public record ChuyenBanRequest(
    int MaPhieu,
    int MaBanNguon,
    int MaBanDich);

public record PosThaoTacResponse(
    string Message,
    int Id);