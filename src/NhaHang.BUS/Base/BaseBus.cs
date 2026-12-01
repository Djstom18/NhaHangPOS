using Microsoft.EntityFrameworkCore;
using NhaHang.DAO.Repositories;
using NhaHang.Models.Common;
using Npgsql;

namespace NhaHang.BUS.Base;

/// <summary>
/// Lớp cơ sở cho tầng BUS:
/// Bắt PostgresException và DbUpdateException (EF Core) từ tầng CSDL,
/// mở Transaction độc lập thứ 2 ghi nhật ký THAT_BAI (Nhánh D),
/// và dịch lỗi sang BusinessException với mã HTTP + thông báo tiếng Việt rõ ràng.
/// </summary>
public abstract class BaseBus
{
    private readonly AuditLogDao _auditLogDao;

    protected BaseBus(AuditLogDao auditLogDao)
    {
        _auditLogDao = auditLogDao;
    }

    protected async Task<T> ExecuteWithAuditAsync<T>(
        DbUserContext userContext,
        string bangTacDong,
        int? maBanGhi,
        string hanhDong,
        Func<Task<T>> action,
        CancellationToken cancellationToken = default)
    {
        try
        {
            return await action();
        }
        catch (PostgresException pgEx)
        {
            await TryLogFailureAsync(userContext, bangTacDong, maBanGhi, hanhDong, FormatPostgresDetail(pgEx));
            throw MapPostgresException(pgEx);
        }
        catch (DbUpdateException dbEx)
        {
            var innerPgEx = FindInnerPostgresException(dbEx);
            if (innerPgEx is not null)
            {
                await TryLogFailureAsync(userContext, bangTacDong, maBanGhi, hanhDong, FormatPostgresDetail(innerPgEx));
                throw MapPostgresException(innerPgEx);
            }

            var rootMessage = ExtractRootMessage(dbEx);
            await TryLogFailureAsync(userContext, bangTacDong, maBanGhi, hanhDong, $"[EF_CORE] {rootMessage}");
            throw MapDbUpdateException(dbEx);
        }
    }

    protected async Task ExecuteWithAuditAsync(
        DbUserContext userContext,
        string bangTacDong,
        int? maBanGhi,
        string hanhDong,
        Func<Task> action,
        CancellationToken cancellationToken = default)
    {
        await ExecuteWithAuditAsync<object?>(userContext, bangTacDong, maBanGhi, hanhDong, async () =>
        {
            await action();
            return null;
        }, cancellationToken);
    }

    protected static BusinessException MapPostgresException(PostgresException ex)
    {
        var statusCode = ex.SqlState switch
        {
            PostgresErrorCodes.InsufficientPrivilege => 403, // 42501
            PostgresErrorCodes.UniqueViolation => 409,       // 23505
            PostgresErrorCodes.SerializationFailure => 409,  // 40001
            PostgresErrorCodes.DeadlockDetected => 409,      // 40P01
            PostgresErrorCodes.LockNotAvailable => 409,      // 55P03
            PostgresErrorCodes.RaiseException => 400,        // P0001
            PostgresErrorCodes.CheckViolation => 400,        // 23514
            PostgresErrorCodes.ForeignKeyViolation => 400,   // 23503
            PostgresErrorCodes.NotNullViolation => 400,      // 23502
            PostgresErrorCodes.InvalidTextRepresentation => 400, // 22P02
            _ => 500
        };

        var message = statusCode switch
        {
            403 => $"Không đủ quyền thực thi trên PostgreSQL: {ex.MessageText}",
            409 => $"Xung đột dữ liệu hoặc khóa đồng thời: {ex.MessageText}",
            400 => ex.MessageText,
            _ => $"Lỗi cơ sở dữ liệu PostgreSQL ({ex.SqlState}): {ex.MessageText}"
        };

        return new BusinessException(statusCode, message, ex.SqlState, ex);
    }

    protected static BusinessException MapDbUpdateException(DbUpdateException ex)
    {
        var innerPgEx = FindInnerPostgresException(ex);
        if (innerPgEx is not null)
        {
            return MapPostgresException(innerPgEx);
        }

        var rootMessage = ExtractRootMessage(ex);
        return new BusinessException(400, $"Lỗi cập nhật dữ liệu CSDL: {rootMessage}", null, ex);
    }

    private async Task TryLogFailureAsync(
        DbUserContext userContext,
        string bangTacDong,
        int? maBanGhi,
        string hanhDong,
        string chiTietLoi)
    {
        // Transaction độc lập thứ 2 (Nhánh D): vẫn lưu được log dù Transaction chính đã ROLLBACK
        try
        {
            await _auditLogDao.GhiNhatKyThatBaiAsync(
                userContext,
                bangTacDong,
                maBanGhi,
                hanhDong,
                chiTietLoi,
                CancellationToken.None);
        }
        catch
        {
            // Không che khuất lỗi gốc từ CSDL nếu ghi log phụ gặp sự cố
        }
    }

    private static string FormatPostgresDetail(PostgresException pgEx)
    {
        var chiTietLoi = $"[SQLSTATE {pgEx.SqlState}] {pgEx.MessageText}";
        if (!string.IsNullOrWhiteSpace(pgEx.Detail))
        {
            chiTietLoi += $" | Detail: {pgEx.Detail}";
        }

        return chiTietLoi;
    }

    private static PostgresException? FindInnerPostgresException(Exception ex)
    {
        var current = ex.InnerException;
        while (current is not null)
        {
            if (current is PostgresException pgEx)
            {
                return pgEx;
            }

            current = current.InnerException;
        }

        return null;
    }

    private static string ExtractRootMessage(DbUpdateException ex)
    {
        return ex.InnerException?.InnerException?.Message
            ?? ex.InnerException?.Message
            ?? ex.Message;
    }
}
