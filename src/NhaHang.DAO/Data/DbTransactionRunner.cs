using Microsoft.Extensions.Configuration;
using NhaHang.Models.Common;
using Npgsql;

namespace NhaHang.DAO.Data;

/// <summary>
/// Thực thi mọi tác vụ giao dịch CSDL qua tài khoản app_pool (NOINHERIT):
/// BEGIN -> set_config('app.ma_nv') & set_config('app.db_role') -> SET LOCAL ROLE -> Action -> COMMIT.
/// </summary>
public class DbTransactionRunner
{
    private readonly string _connectionString;

    public DbTransactionRunner(IConfiguration configuration)
    {
        _connectionString = configuration.GetConnectionString("DefaultConnection")
            ?? throw new InvalidOperationException("Thiếu cấu hình ConnectionStrings:DefaultConnection.");
    }

    public string ConnectionString => _connectionString;

    public async Task<T> ExecuteInTransactionAsync<T>(
        DbUserContext userContext,
        Func<NpgsqlConnection, NpgsqlTransaction, Task<T>> action,
        CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(userContext);
        ArgumentNullException.ThrowIfNull(action);

        var safeDbRole = DbUserContext.ValidateDbRole(userContext.DbRole);

        await using var conn = new NpgsqlConnection(_connectionString);
        await conn.OpenAsync(cancellationToken);

        await using var tx = await conn.BeginTransactionAsync(cancellationToken);
        try
        {
            await ApplySessionContextAsync(conn, tx, userContext.MaNv, safeDbRole, setLocalRole: true, cancellationToken);

            var result = await action(conn, tx);

            await tx.CommitAsync(cancellationToken);
            return result;
        }
        catch
        {
            try
            {
                await tx.RollbackAsync(CancellationToken.None);
            }
            catch
            {
                // Bỏ qua lỗi rollback nếu transaction đã ở trạng thái aborted bởi PostgreSQL
            }

            throw;
        }
    }

    public async Task ExecuteInTransactionAsync(
        DbUserContext userContext,
        Func<NpgsqlConnection, NpgsqlTransaction, Task> action,
        CancellationToken cancellationToken = default)
    {
        await ExecuteInTransactionAsync<object?>(userContext, async (conn, tx) =>
        {
            await action(conn, tx);
            return null;
        }, cancellationToken);
    }

    internal static async Task ApplySessionContextAsync(
        NpgsqlConnection conn,
        NpgsqlTransaction tx,
        int? maNv,
        string? dbRole,
        bool setLocalRole,
        CancellationToken cancellationToken)
    {
        if (maNv.HasValue)
        {
            await using var cmdMaNv = new NpgsqlCommand("SELECT set_config('app.ma_nv', @maNv, true);", conn, tx);
            cmdMaNv.Parameters.AddWithValue("maNv", maNv.Value.ToString());
            await cmdMaNv.ExecuteNonQueryAsync(cancellationToken);
        }

        if (!string.IsNullOrWhiteSpace(dbRole))
        {
            var safeRole = DbUserContext.ValidateDbRole(dbRole);

            await using var cmdRoleSetting = new NpgsqlCommand("SELECT set_config('app.db_role', @dbRole, true);", conn, tx);
            cmdRoleSetting.Parameters.AddWithValue("dbRole", safeRole);
            await cmdRoleSetting.ExecuteNonQueryAsync(cancellationToken);

            if (setLocalRole)
            {
                // safeRole đã được xác thực chặt chẽ theo whitelist cố định (chống SQL Injection)
                await using var cmdSetRole = new NpgsqlCommand($"SET LOCAL ROLE {safeRole};", conn, tx);
                await cmdSetRole.ExecuteNonQueryAsync(cancellationToken);
            }
        }
    }
}
