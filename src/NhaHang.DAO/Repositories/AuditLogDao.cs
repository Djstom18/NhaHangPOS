using NhaHang.DAO.Data;
using NhaHang.Models.Common;
using Npgsql;
using NpgsqlTypes;

namespace NhaHang.DAO.Repositories;

/// <summary>
/// Ghi nhật ký thao tác thất bại ở Transaction độc lập thứ 2 (Nhánh D)
/// bằng tài khoản app_pool gọi thủ tục SECURITY DEFINER sp_ghi_nhat_ky_that_bai.
/// </summary>
public class AuditLogDao
{
    private readonly DbTransactionRunner _runner;

    public AuditLogDao(DbTransactionRunner runner)
    {
        _runner = runner;
    }

    public async Task GhiNhatKyThatBaiAsync(
        DbUserContext? userContext,
        string bangTacDong,
        int? maBanGhi,
        string hanhDong,
        string chiTiet,
        CancellationToken cancellationToken = default)
    {
        await using var conn = new NpgsqlConnection(_runner.ConnectionString);
        await conn.OpenAsync(cancellationToken);

        await using var tx = await conn.BeginTransactionAsync(cancellationToken);
        try
        {
            if (userContext is not null)
            {
                // Set app.ma_nv & app.db_role cục bộ cho Transaction độc lập,
                // giữ kết nối ở app_pool vì sp_ghi_nhat_ky_that_bai được GRANT EXECUTE cho app_pool (SECURITY DEFINER).
                await DbTransactionRunner.ApplySessionContextAsync(
                    conn,
                    tx,
                    userContext.MaNv,
                    userContext.DbRole,
                    setLocalRole: false,
                    cancellationToken);
            }

            await using var cmd = new NpgsqlCommand(
                "CALL sp_ghi_nhat_ky_that_bai(@p_bang, @p_ma_bg, @p_hanh_dong, @p_chi_tiet);",
                conn,
                tx);

            cmd.Parameters.Add(new NpgsqlParameter("p_bang", NpgsqlDbType.Varchar) { Value = bangTacDong });
            cmd.Parameters.Add(new NpgsqlParameter("p_ma_bg", NpgsqlDbType.Integer) { Value = (object?)maBanGhi ?? DBNull.Value });
            cmd.Parameters.Add(new NpgsqlParameter("p_hanh_dong", NpgsqlDbType.Varchar) { Value = hanhDong });
            cmd.Parameters.Add(new NpgsqlParameter("p_chi_tiet", NpgsqlDbType.Text) { Value = chiTiet });

            await cmd.ExecuteNonQueryAsync(cancellationToken);
            await tx.CommitAsync(cancellationToken);
        }
        catch
        {
            try
            {
                await tx.RollbackAsync(CancellationToken.None);
            }
            catch
            {
                // Bỏ qua lỗi rollback phụ
            }

            throw;
        }
    }
}
