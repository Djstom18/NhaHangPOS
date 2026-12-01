using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using Microsoft.Extensions.Configuration;
using Microsoft.IdentityModel.Tokens;
using NhaHang.DAO.Repositories;
using NhaHang.Models.Common;
using NhaHang.Models.DTOs;

namespace NhaHang.BUS.Services;

public class AuthBus
{
    private readonly AuthDao _authDao;
    private readonly IConfiguration _configuration;

    public AuthBus(AuthDao authDao, IConfiguration configuration)
    {
        _authDao = authDao;
        _configuration = configuration;
    }

    public async Task<LoginResponse> LoginAsync(
        LoginRequest request,
        CancellationToken cancellationToken = default)
    {
        if (request is null
            || string.IsNullOrWhiteSpace(request.TaiKhoan)
            || string.IsNullOrWhiteSpace(request.MatKhau))
        {
            throw new BusinessException(400, "Tài khoản và mật khẩu không được để trống.");
        }

        var user = await _authDao.DangNhapAsync(
            request.TaiKhoan.Trim(),
            request.MatKhau,
            cancellationToken);

        if (user is null)
        {
            throw new BusinessException(401, "Sai tài khoản, mật khẩu hoặc tài khoản đã bị khóa.");
        }

        var jwtKey = _configuration["Jwt:Key"]
            ?? throw new InvalidOperationException("Thiếu cấu hình Jwt:Key.");
        var jwtIssuer = _configuration["Jwt:Issuer"] ?? "NhaHangPOS.API";
        var jwtAudience = _configuration["Jwt:Audience"] ?? "NhaHangPOS.Client";
        var expireMinutes = int.TryParse(_configuration["Jwt:ExpireMinutes"], out var mins) ? mins : 480;

        var expiresAt = DateTimeOffset.UtcNow.AddMinutes(expireMinutes);

        var claims = new List<Claim>
        {
            new("ma_nv", user.MaNv.ToString()),
            new("ho_ten", user.HoTen),
            new("vai_tro", user.VaiTro),
            new("db_role", user.DbRole),
            new(ClaimTypes.NameIdentifier, user.MaNv.ToString()),
            new(ClaimTypes.Name, user.HoTen),
            new(ClaimTypes.Role, user.VaiTro)
        };

        var securityKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtKey));
        var credentials = new SigningCredentials(securityKey, SecurityAlgorithms.HmacSha256);

        var token = new JwtSecurityToken(
            issuer: jwtIssuer,
            audience: jwtAudience,
            claims: claims,
            notBefore: DateTime.UtcNow,
            expires: expiresAt.UtcDateTime,
            signingCredentials: credentials);

        var accessToken = new JwtSecurityTokenHandler().WriteToken(token);

        return new LoginResponse
        {
            AccessToken = accessToken,
            ExpiresAt = expiresAt,
            User = user
        };
    }
}
