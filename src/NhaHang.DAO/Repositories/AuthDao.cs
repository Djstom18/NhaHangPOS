using NhaHang.DAO.Data;
using NhaHang.Models.Common;
using NhaHang.Models.DTOs;
using Npgsql;
using NpgsqlTypes;

namespace NhaHang.DAO.Repositories;

/// <summary>
/// Xác thực đăng nhập thông qua hàm SECURITY DEFINER fn_dang_nhap bằng tài khoản app_pool.
/// </summary>
public class AuthDao
{
    private readonly DbTransactionRunner _runner;

    public AuthDao(DbTransactionRunner runner)
    {
        _runner = runner;
    }

    public async Task<AuthenticatedUserDto?> DangNhapAsync(
        string taiKhoan,
        string matKhau,
        CancellationToken cancellationToken = default)
    {
        await using var conn = new NpgsqlConnection(_runner.ConnectionString);
        await conn.OpenAsync(cancellationToken);

        await using var cmd = new NpgsqlCommand(
            "SELECT ma_nv, ho_ten, vai_tro FROM fn_dang_nhap(@p_tai_khoan, @p_mat_khau);",
            conn);

        cmd.Parameters.Add(new NpgsqlParameter("p_tai_khoan", NpgsqlDbType.Varchar) { Value = taiKhoan });
        cmd.Parameters.Add(new NpgsqlParameter("p_mat_khau", NpgsqlDbType.Text) { Value = matKhau });

        await using var reader = await cmd.ExecuteReaderAsync(cancellationToken);
        if (!await reader.ReadAsync(cancellationToken))
        {
            return null;
        }

        var vaiTro = reader.GetString(2);
        return new AuthenticatedUserDto
        {
            MaNv = reader.GetInt32(0),
            HoTen = reader.GetString(1),
            VaiTro = vaiTro,
            DbRole = DbUserContext.MapVaiTroToDbRole(vaiTro)
        };
    }
}
