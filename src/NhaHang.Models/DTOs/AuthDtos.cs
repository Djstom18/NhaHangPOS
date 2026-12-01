namespace NhaHang.Models.DTOs;

public class LoginRequest
{
    public string TaiKhoan { get; set; } = string.Empty;
    public string MatKhau { get; set; } = string.Empty;
}

public class AuthenticatedUserDto
{
    public int MaNv { get; set; }
    public string HoTen { get; set; } = string.Empty;
    public string VaiTro { get; set; } = string.Empty;
    public string DbRole { get; set; } = string.Empty;
}

public class LoginResponse
{
    public string AccessToken { get; set; } = string.Empty;
    public DateTimeOffset ExpiresAt { get; set; }
    public AuthenticatedUserDto User { get; set; } = new();
}
