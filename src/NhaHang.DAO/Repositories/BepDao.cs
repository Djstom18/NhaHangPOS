using NhaHang.DAO.Data;
using NhaHang.Models.Common;
using NhaHang.Models.DTOs;
using Npgsql;

namespace NhaHang.DAO.Repositories;

public class BepDao
{
    private readonly DbTransactionRunner _runner;

    public BepDao(DbTransactionRunner runner)
    {
        _runner = runner;
    }

    public async Task<WhoAmIResponse> WhoAmIAsync(
        DbUserContext userContext,
        CancellationToken cancellationToken = default)
    {
        return await _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var cmd = new NpgsqlCommand(
                @"SELECT
                    current_user::text,
                    session_user::text,
                    current_setting('app.ma_nv', true),
                    current_setting('app.db_role', true);",
                conn,
                tx);

            await using var reader = await cmd.ExecuteReaderAsync(cancellationToken);
            await reader.ReadAsync(cancellationToken);

            return new WhoAmIResponse
            {
                MaNv = userContext.MaNv,
                HoTen = userContext.HoTen,
                VaiTro = userContext.VaiTro,
                CurrentUser = reader.GetString(0),
                SessionUser = reader.GetString(1),
                AppMaNvSetting = reader.IsDBNull(2) ? null : reader.GetString(2),
                AppDbRoleSetting = reader.IsDBNull(3) ? null : reader.GetString(3)
            };
        }, cancellationToken);
    }

    public async Task<List<ManHinhBepItemDto>> GetManHinhBepAsync(
        DbUserContext userContext,
        CancellationToken cancellationToken = default)
    {
        return await _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var cmd = new NpgsqlCommand(
                @"SELECT
                    ma_ct,
                    ma_phieu,
                    ten_ban,
                    ten_mon,
                    so_luong,
                    trang_thai,
                    ghi_chu,
                    thoi_gian_goi
                  FROM vw_man_hinh_bep;",
                conn,
                tx);

            var items = new List<ManHinhBepItemDto>();
            await using var reader = await cmd.ExecuteReaderAsync(cancellationToken);
            while (await reader.ReadAsync(cancellationToken))
            {
                items.Add(new ManHinhBepItemDto
                {
                    MaCt = reader.GetInt32(0),
                    MaPhieu = reader.GetInt32(1),
                    TenBan = reader.GetString(2),
                    TenMon = reader.GetString(3),
                    SoLuong = reader.GetInt32(4),
                    TrangThai = reader.GetString(5),
                    GhiChu = reader.IsDBNull(6) ? null : reader.GetString(6),
                    ThoiGianGoi = reader.GetFieldValue<DateTimeOffset>(7)
                });
            }

            return items;
        }, cancellationToken);
    }
}
