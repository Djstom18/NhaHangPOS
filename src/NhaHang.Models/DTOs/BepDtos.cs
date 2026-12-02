namespace NhaHang.Models.DTOs;

public class WhoAmIResponse
{
    public int MaNv { get; set; }
    public string HoTen { get; set; } = string.Empty;
    public string VaiTro { get; set; } = string.Empty;
    public string CurrentUser { get; set; } = string.Empty;
    public string SessionUser { get; set; } = string.Empty;
    public string? AppMaNvSetting { get; set; }
    public string? AppDbRoleSetting { get; set; }
}

public class ManHinhBepItemDto
{
    public int MaCt { get; set; }
    public int MaPhieu { get; set; }
    public string TenBan { get; set; } = string.Empty;
    public string TenMon { get; set; } = string.Empty;
    public int SoLuong { get; set; }
    public string TrangThai { get; set; } = string.Empty;
    public string? GhiChu { get; set; }
    public DateTimeOffset ThoiGianGoi { get; set; }
}

public record HuyMonNgoaiLeRequest(
    int MaNvDuyet,
    string Pin,
    string MaLyDo,
    string? GhiChu = null);

public record ThaoTacThanhCongResponse(
    string Message,
    int MaCt);
