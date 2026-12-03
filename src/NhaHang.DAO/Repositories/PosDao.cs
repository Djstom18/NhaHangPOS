using System.Data;
using Microsoft.EntityFrameworkCore;
using NhaHang.DAO.Data;
using NhaHang.Models.Common;
using NhaHang.Models.DTOs;
using Npgsql;
using NpgsqlTypes;

namespace NhaHang.DAO.Repositories;

public class PosDao
{
    private readonly DbTransactionRunner _runner;

    public PosDao(DbTransactionRunner runner)
    {
        _runner = runner;
    }

    private static async Task<AppDbContext> CreateScopedDbContextAsync(
        NpgsqlConnection conn,
        NpgsqlTransaction tx,
        CancellationToken cancellationToken)
    {
        var options = new DbContextOptionsBuilder<AppDbContext>()
            .UseNpgsql(conn)
            .Options;

        var db = new AppDbContext(options);
        await db.Database.UseTransactionAsync(tx, cancellationToken);
        return db;
    }

    public Task<List<BanPosDto>> GetDanhSachBanAsync(
        DbUserContext userContext,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);

            var bans = await db.Bans
                .AsNoTracking()
                .Where(b => b.IsActive)
                .OrderBy(b => b.KhuVuc)
                .ThenBy(b => b.MaBan)
                .ToListAsync(cancellationToken);

            var phieuMos = await db.PhieuGoiMons
                .AsNoTracking()
                .Where(p => p.TrangThai == "DANG_MO")
                .Select(p => new { p.MaBan, p.MaPhieu, p.ThoiGianMo })
                .ToListAsync(cancellationToken);

            var mapPhieu = phieuMos.ToDictionary(x => x.MaBan);

            return bans.Select(b =>
            {
                mapPhieu.TryGetValue(b.MaBan, out var phieu);
                return new BanPosDto
                {
                    MaBan = b.MaBan,
                    TenBan = b.TenBan,
                    KhuVuc = b.KhuVuc,
                    SucChua = b.SucChua,
                    TrangThai = b.TrangThai,
                    IsActive = b.IsActive,
                    MaPhieuDangMo = phieu?.MaPhieu,
                    ThoiGianMo = phieu?.ThoiGianMo
                };
            }).ToList();
        }, cancellationToken);
    }

    public Task<PhieuGoiMonChiTietDto?> GetPhieuDangMoTheoBanAsync(
        DbUserContext userContext,
        int maBan,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);

            var phieu = await db.PhieuGoiMons
                .AsNoTracking()
                .Include(p => p.Ban)
                .Include(p => p.BanGoc)
                .Include(p => p.ChiTietGoiMons)
                    .ThenInclude(ct => ct.MonAn)
                .FirstOrDefaultAsync(p => p.MaBan == maBan && p.TrangThai == "DANG_MO", cancellationToken);

            return phieu is null ? null : MapPhieuChiTiet(phieu);
        }, cancellationToken);
    }

    public Task<PhieuGoiMonChiTietDto?> GetPhieuByIdAsync(
        DbUserContext userContext,
        int maPhieu,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);

            var phieu = await db.PhieuGoiMons
                .AsNoTracking()
                .Include(p => p.Ban)
                .Include(p => p.BanGoc)
                .Include(p => p.ChiTietGoiMons)
                    .ThenInclude(ct => ct.MonAn)
                .FirstOrDefaultAsync(p => p.MaPhieu == maPhieu, cancellationToken);

            return phieu is null ? null : MapPhieuChiTiet(phieu);
        }, cancellationToken);
    }

    public Task<int> MoBanAsync(
        DbUserContext userContext,
        int maBan,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var cmd = new NpgsqlCommand("CALL sp_mo_ban(@p_ma_ban, @p_ma_phieu);", conn, tx);
            cmd.Parameters.Add(new NpgsqlParameter("p_ma_ban", NpgsqlDbType.Integer) { Value = maBan });

            var outMaPhieu = new NpgsqlParameter("p_ma_phieu", NpgsqlDbType.Integer)
            {
                Direction = ParameterDirection.InputOutput,
                Value = DBNull.Value
            };
            cmd.Parameters.Add(outMaPhieu);

            await cmd.ExecuteNonQueryAsync(cancellationToken);
            return Convert.ToInt32(outMaPhieu.Value);
        }, cancellationToken);
    }

    public Task<int> GoiMonAsync(
        DbUserContext userContext,
        GoiMonRequest req,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var cmd = new NpgsqlCommand(
                "CALL sp_goi_mon(@p_ma_phieu, @p_ma_mon, @p_so_luong, @p_loai_phuc_vu, @p_ghi_chu, @p_ma_ct);",
                conn,
                tx);

            cmd.Parameters.Add(new NpgsqlParameter("p_ma_phieu", NpgsqlDbType.Integer) { Value = req.MaPhieu });
            cmd.Parameters.Add(new NpgsqlParameter("p_ma_mon", NpgsqlDbType.Integer) { Value = req.MaMon });
            cmd.Parameters.Add(new NpgsqlParameter("p_so_luong", NpgsqlDbType.Integer) { Value = req.SoLuong });
            cmd.Parameters.Add(new NpgsqlParameter("p_loai_phuc_vu", NpgsqlDbType.Varchar)
            {
                Value = string.IsNullOrWhiteSpace(req.LoaiPhucVu) ? "TAI_BAN" : req.LoaiPhucVu.Trim()
            });
            cmd.Parameters.Add(new NpgsqlParameter("p_ghi_chu", NpgsqlDbType.Text)
            {
                Value = string.IsNullOrWhiteSpace(req.GhiChu) ? DBNull.Value : req.GhiChu.Trim()
            });

            var outMaCt = new NpgsqlParameter("p_ma_ct", NpgsqlDbType.Integer)
            {
                Direction = ParameterDirection.InputOutput,
                Value = DBNull.Value
            };
            cmd.Parameters.Add(outMaCt);

            await cmd.ExecuteNonQueryAsync(cancellationToken);
            return Convert.ToInt32(outMaCt.Value);
        }, cancellationToken);
    }

    public Task DieuChinhSoLuongAsync(
        DbUserContext userContext,
        int maCt,
        int soLuongMoi,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var cmd = new NpgsqlCommand(
                "CALL sp_dieu_chinh_so_luong(@p_ma_ct, @p_so_luong_moi);",
                conn,
                tx);

            cmd.Parameters.Add(new NpgsqlParameter("p_ma_ct", NpgsqlDbType.Integer) { Value = maCt });
            cmd.Parameters.Add(new NpgsqlParameter("p_so_luong_moi", NpgsqlDbType.Integer) { Value = soLuongMoi });

            await cmd.ExecuteNonQueryAsync(cancellationToken);
        }, cancellationToken);
    }

    public Task HuyMonThuongAsync(
        DbUserContext userContext,
        int maCt,
        HuyMonThuongRequest req,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var cmd = new NpgsqlCommand(
                "CALL sp_huy_mon_thuong(@p_ma_ct, @p_ma_ly_do, @p_ghi_chu);",
                conn,
                tx);

            cmd.Parameters.Add(new NpgsqlParameter("p_ma_ct", NpgsqlDbType.Integer) { Value = maCt });
            cmd.Parameters.Add(new NpgsqlParameter("p_ma_ly_do", NpgsqlDbType.Varchar) { Value = req.MaLyDo.Trim() });
            cmd.Parameters.Add(new NpgsqlParameter("p_ghi_chu", NpgsqlDbType.Text)
            {
                Value = string.IsNullOrWhiteSpace(req.GhiChu) ? DBNull.Value : req.GhiChu.Trim()
            });

            await cmd.ExecuteNonQueryAsync(cancellationToken);
        }, cancellationToken);
    }

    public Task ChuyenBanAsync(
        DbUserContext userContext,
        ChuyenBanRequest req,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var cmd = new NpgsqlCommand(
                "CALL sp_chuyen_ban(@p_ma_phieu, @p_ma_ban_nguon, @p_ma_ban_dich);",
                conn,
                tx);

            cmd.Parameters.Add(new NpgsqlParameter("p_ma_phieu", NpgsqlDbType.Integer) { Value = req.MaPhieu });
            cmd.Parameters.Add(new NpgsqlParameter("p_ma_ban_nguon", NpgsqlDbType.Integer) { Value = req.MaBanNguon });
            cmd.Parameters.Add(new NpgsqlParameter("p_ma_ban_dich", NpgsqlDbType.Integer) { Value = req.MaBanDich });

            await cmd.ExecuteNonQueryAsync(cancellationToken);
        }, cancellationToken);
    }

    private static PhieuGoiMonChiTietDto MapPhieuChiTiet(Models.Entities.PhieuGoiMon phieu)
    {
        return new PhieuGoiMonChiTietDto
        {
            MaPhieu = phieu.MaPhieu,
            MaBan = phieu.MaBan,
            TenBan = phieu.Ban?.TenBan ?? $"Bàn #{phieu.MaBan}",
            MaBanGoc = phieu.MaBanGoc,
            TenBanGoc = phieu.BanGoc?.TenBan ?? $"Bàn #{phieu.MaBanGoc}",
            MaNvMo = phieu.MaNvMo,
            ThoiGianMo = phieu.ThoiGianMo,
            TrangThai = phieu.TrangThai,
            GhiChu = phieu.GhiChu,
            ChiTietMons = phieu.ChiTietGoiMons
                .OrderBy(ct => ct.MaCt)
                .Select(ct => new ChiTietGoiMonDto
                {
                    MaCt = ct.MaCt,
                    MaPhieu = ct.MaPhieu,
                    MaMon = ct.MaMon,
                    TenMon = ct.MonAn?.TenMon ?? $"Món #{ct.MaMon}",
                    DonViTinh = ct.MonAn?.DonViTinh ?? "Phần",
                    CanCheBien = ct.MonAn?.CanCheBien ?? true,
                    MaHd = ct.MaHd,
                    SoLuong = ct.SoLuong,
                    DonGiaBan = ct.DonGiaBan,
                    ThanhTienTam = ct.TrangThai is "DA_HUY" or "HUY_HAO_HUT"
                        ? 0m
                        : ct.SoLuong * ct.DonGiaBan,
                    LoaiPhucVu = ct.LoaiPhucVu,
                    TrangThai = ct.TrangThai,
                    GhiChu = ct.GhiChu,
                    ThoiGianGoi = ct.ThoiGianGoi,
                    ThoiGianBatDauNau = ct.ThoiGianBatDauNau,
                    ThoiGianHoanThanh = ct.ThoiGianHoanThanh,
                    MaNvDuyet = ct.MaNvDuyet,
                    MaLyDo = ct.MaLyDo,
                    GhiChuLyDo = ct.GhiChuLyDo
                })
                .ToList()
        };
    }
}