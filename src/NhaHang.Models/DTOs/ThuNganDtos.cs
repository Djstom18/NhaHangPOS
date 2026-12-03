namespace NhaHang.Models.DTOs;

// ==================== REQUEST DTOs ====================

public class TamTinhRequest
{
    public int MaPhieu { get; set; }
    public List<int>? MangMaCt { get; set; }
    public decimal GiamGia { get; set; } = 0;
    public decimal ThueSuat { get; set; } = 8.00m;
}

public class ThanhToanHoaDonRequest
{
    public int MaPhieu { get; set; }
    public List<int> MangMaCt { get; set; } = new();
    public decimal GiamGia { get; set; } = 0;
    public decimal ThueSuat { get; set; } = 8.00m;
    public string HinhThucTt { get; set; } = "TIEN_MAT";
    public string? GhiChu { get; set; }
}

public class DongPhieuKhongThuTienRequest
{
    public int MaPhieu { get; set; }
    public int MaNvDuyet { get; set; }
    public string Pin { get; set; } = string.Empty;
    public string LyDo { get; set; } = string.Empty;
}

// ==================== RESPONSE DTOs ====================

public class ChiTietGoiMonThuNganDto
{
    public int MaCt { get; set; }
    public int MaMon { get; set; }
    public string TenMon { get; set; } = string.Empty;
    public int SoLuong { get; set; }
    public decimal DonGiaBan { get; set; }
    public decimal ThanhTienDong { get; set; }
    public string LoaiPhucVu { get; set; } = string.Empty;
    public string TrangThai { get; set; } = string.Empty;
    public int? MaHd { get; set; }
    public string? GhiChu { get; set; }
    public bool CoTheThanhToan => TrangThai == "DA_LEN_MON" && MaHd is null;
}

public class PhieuDangMoThuNganDto
{
    public int MaPhieu { get; set; }
    public int MaBan { get; set; }
    public string TenBan { get; set; } = string.Empty;
    public string KhuVuc { get; set; } = string.Empty;
    public DateTimeOffset ThoiGianMo { get; set; }
    public string TrangThai { get; set; } = string.Empty;
    public string? GhiChu { get; set; }
    public List<ChiTietGoiMonThuNganDto> ChiTietMon { get; set; } = new();
}

public class TamTinhDto
{
    public int MaPhieu { get; set; }
    public string TenBan { get; set; } = string.Empty;
    public int SoDongMon { get; set; }
    public int TongSoLuong { get; set; }
    public decimal TongTienHang { get; set; }
    public decimal GiamGia { get; set; }
    public decimal ThueSuat { get; set; }
    public decimal ThueVat { get; set; }
    public decimal ThanhTien { get; set; }
}

public class ChiTietHoaDonDto
{
    public int MaCtHd { get; set; }
    public int MaCtGoiMon { get; set; }
    public string TenMonSnapshot { get; set; } = string.Empty;
    public int SoLuong { get; set; }
    public decimal DonGia { get; set; }
    public decimal ThanhTienDong { get; set; }
}

public class HoaDonDto
{
    public int MaHd { get; set; }
    public int MaPhieu { get; set; }
    public string TenBan { get; set; } = string.Empty;
    public string NguoiLap { get; set; } = string.Empty;
    public DateTimeOffset ThoiGianLap { get; set; }
    public decimal TongTienHang { get; set; }
    public decimal GiamGia { get; set; }
    public decimal ThueSuat { get; set; }
    public decimal ThueVat { get; set; }
    public decimal ThanhTien { get; set; }
    public string HinhThucTt { get; set; } = string.Empty;
    public string? GhiChu { get; set; }
    public List<ChiTietHoaDonDto> ChiTiet { get; set; } = new();
}

public class ThanhToanResultDto
{
    public string Message { get; set; } = string.Empty;
    public int MaHd { get; set; }
    public int MaPhieu { get; set; }
    public string TrangThaiPhieuSauTt { get; set; } = string.Empty;
    public string TrangThaiBanSauTt { get; set; } = string.Empty;
    public int SoDongConLaiChuaTt { get; set; }
    public HoaDonDto HoaDon { get; set; } = new();
}

public class DoanhThuNgayDto
{
    public DateOnly Ngay { get; set; }
    public long SoHoaDon { get; set; }
    public decimal TongTienHang { get; set; }
    public decimal TongGiamGia { get; set; }
    public decimal TongThueVat { get; set; }
    public decimal TongDoanhThu { get; set; }
}

public class TopMonBanChayDto
{
    public int MaMon { get; set; }
    public string TenMon { get; set; } = string.Empty;
    public string TenDm { get; set; } = string.Empty;
    public long SoLanGoi { get; set; }
    public long TongSoLuongBan { get; set; }
    public decimal TongDoanhThu { get; set; }
}

public class BaoCaoHaoHutDto
{
    public string NhomLyDo { get; set; } = string.Empty;
    public string? MaLyDo { get; set; }
    public long SoLuotHuy { get; set; }
    public long TongSoLuongMon { get; set; }
    public decimal TongGiaTriHaoHut { get; set; }
}

public class NhatKyThaoTacDto
{
    public long MaLog { get; set; }
    public string BangTacDong { get; set; } = string.Empty;
    public int? MaBanGhi { get; set; }
    public string HanhDong { get; set; } = string.Empty;
    public string TrangThaiKetQua { get; set; } = string.Empty;
    public string? GiaTriCu { get; set; }
    public string? GiaTriMoi { get; set; }
    public int? MaNvThucHien { get; set; }
    public int? MaNvDuyet { get; set; }
    public string DbUser { get; set; } = string.Empty;
    public string? MaLyDo { get; set; }
    public string? ChiTiet { get; set; }
    public DateTimeOffset ThoiGian { get; set; }
}