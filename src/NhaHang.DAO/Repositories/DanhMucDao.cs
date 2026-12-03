using Microsoft.EntityFrameworkCore;
using NhaHang.DAO.Data;
using NhaHang.Models.Common;
using NhaHang.Models.DTOs;
using NhaHang.Models.Entities;
using Npgsql;
using NpgsqlTypes;

namespace NhaHang.DAO.Repositories;

public class DanhMucDao
{
    private readonly DbTransactionRunner _runner;

    public DanhMucDao(DbTransactionRunner runner)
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

    private static async Task<string> HashPgCryptoAsync(
        NpgsqlConnection conn,
        NpgsqlTransaction tx,
        string plainText,
        CancellationToken cancellationToken)
    {
        await using var cmd = new NpgsqlCommand("SELECT crypt(@val, gen_salt('bf'));", conn, tx);
        cmd.Parameters.Add(new NpgsqlParameter("val", NpgsqlDbType.Text) { Value = plainText });
        var result = await cmd.ExecuteScalarAsync(cancellationToken);
        return Convert.ToString(result)
            ?? throw new InvalidOperationException("Không thể mã hóa chuỗi bằng pgcrypto.");
    }

    // ==================== DANH MỤC ====================
    public Task<List<DanhMucDto>> GetDanhMucsAsync(
        DbUserContext userContext,
        bool chiLayDangHoatDong = false,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);
            var query = db.DanhMucs.AsNoTracking();
            if (chiLayDangHoatDong)
            {
                query = query.Where(x => x.IsActive);
            }

            return await query
                .OrderBy(x => x.MaDm)
                .Select(x => new DanhMucDto
                {
                    MaDm = x.MaDm,
                    TenDm = x.TenDm,
                    MoTa = x.MoTa,
                    IsActive = x.IsActive
                })
                .ToListAsync(cancellationToken);
        }, cancellationToken);
    }

    public Task<DanhMucDto> CreateDanhMucAsync(
        DbUserContext userContext,
        CreateDanhMucRequest req,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);
            var entity = new DanhMuc
            {
                TenDm = req.TenDm.Trim(),
                MoTa = string.IsNullOrWhiteSpace(req.MoTa) ? null : req.MoTa.Trim(),
                IsActive = true
            };

            db.DanhMucs.Add(entity);
            await db.SaveChangesAsync(cancellationToken);

            return new DanhMucDto
            {
                MaDm = entity.MaDm,
                TenDm = entity.TenDm,
                MoTa = entity.MoTa,
                IsActive = entity.IsActive
            };
        }, cancellationToken);
    }

    public Task<DanhMucDto> UpdateDanhMucAsync(
        DbUserContext userContext,
        int maDm,
        UpdateDanhMucRequest req,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);
            var entity = await db.DanhMucs.FirstOrDefaultAsync(x => x.MaDm == maDm, cancellationToken)
                ?? throw new BusinessException(404, $"Không tìm thấy danh mục (ma_dm={maDm}).");

            entity.TenDm = req.TenDm.Trim();
            entity.MoTa = string.IsNullOrWhiteSpace(req.MoTa) ? null : req.MoTa.Trim();
            entity.IsActive = req.IsActive;
            db.Entry(entity).Property(x => x.TenDm).IsModified = true;
            db.Entry(entity).Property(x => x.IsActive).IsModified = true;

            await db.SaveChangesAsync(cancellationToken);

            return new DanhMucDto
            {
                MaDm = entity.MaDm,
                TenDm = entity.TenDm,
                MoTa = entity.MoTa,
                IsActive = entity.IsActive
            };
        }, cancellationToken);
    }

    public Task SoftDeleteDanhMucAsync(
        DbUserContext userContext,
        int maDm,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);
            var entity = await db.DanhMucs.FirstOrDefaultAsync(x => x.MaDm == maDm, cancellationToken)
                ?? throw new BusinessException(404, $"Không tìm thấy danh mục (ma_dm={maDm}).");

            entity.IsActive = false;
            db.Entry(entity).Property(x => x.IsActive).IsModified = true;
            await db.SaveChangesAsync(cancellationToken);
        }, cancellationToken);
    }

    // ==================== MÓN ĂN ====================
    public Task<List<MonAnDto>> GetMonAnsAsync(
        DbUserContext userContext,
        int? maDm = null,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);
            var query = db.MonAns
                .AsNoTracking()
                .Include(m => m.DanhMuc)
                .AsQueryable();

            if (maDm.HasValue && maDm.Value > 0)
            {
                query = query.Where(m => m.MaDm == maDm.Value);
            }

            return await query
                .OrderBy(m => m.MaDm)
                .ThenBy(m => m.MaMon)
                .Select(m => new MonAnDto
                {
                    MaMon = m.MaMon,
                    MaDm = m.MaDm,
                    TenDm = m.DanhMuc != null ? m.DanhMuc.TenDm : string.Empty,
                    TenMon = m.TenMon,
                    DonGia = m.DonGia,
                    DonViTinh = m.DonViTinh,
                    CanCheBien = m.CanCheBien,
                    TrangThai = m.TrangThai
                })
                .ToListAsync(cancellationToken);
        }, cancellationToken);
    }

    public Task<MonAnDto> CreateMonAnAsync(
        DbUserContext userContext,
        CreateMonAnRequest req,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);
            var entity = new MonAn
            {
                MaDm = req.MaDm,
                TenMon = req.TenMon.Trim(),
                DonGia = decimal.Round(req.DonGia, 0, MidpointRounding.AwayFromZero),
                DonViTinh = string.IsNullOrWhiteSpace(req.DonViTinh) ? "Phần" : req.DonViTinh.Trim(),
                CanCheBien = req.CanCheBien,
                TrangThai = string.IsNullOrWhiteSpace(req.TrangThai) ? "DANG_BAN" : req.TrangThai.Trim()
            };

            db.MonAns.Add(entity);
            await db.SaveChangesAsync(cancellationToken);

            var tenDm = await db.DanhMucs
                .Where(d => d.MaDm == entity.MaDm)
                .Select(d => d.TenDm)
                .FirstOrDefaultAsync(cancellationToken) ?? string.Empty;

            return new MonAnDto
            {
                MaMon = entity.MaMon,
                MaDm = entity.MaDm,
                TenDm = tenDm,
                TenMon = entity.TenMon,
                DonGia = entity.DonGia,
                DonViTinh = entity.DonViTinh,
                CanCheBien = entity.CanCheBien,
                TrangThai = entity.TrangThai
            };
        }, cancellationToken);
    }

    public Task<MonAnDto> UpdateMonAnAsync(
        DbUserContext userContext,
        int maMon,
        UpdateMonAnRequest req,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);
            var entity = await db.MonAns.FirstOrDefaultAsync(x => x.MaMon == maMon, cancellationToken)
                ?? throw new BusinessException(404, $"Không tìm thấy món ăn (ma_mon={maMon}).");

            entity.MaDm = req.MaDm;
            entity.TenMon = req.TenMon.Trim();
            entity.DonGia = decimal.Round(req.DonGia, 0, MidpointRounding.AwayFromZero);
            entity.DonViTinh = string.IsNullOrWhiteSpace(req.DonViTinh) ? "Phần" : req.DonViTinh.Trim();
            entity.CanCheBien = req.CanCheBien;
            entity.TrangThai = req.TrangThai.Trim();
            db.Entry(entity).Property(x => x.TenMon).IsModified = true;
            db.Entry(entity).Property(x => x.TrangThai).IsModified = true;

            await db.SaveChangesAsync(cancellationToken);

            var tenDm = await db.DanhMucs
                .Where(d => d.MaDm == entity.MaDm)
                .Select(d => d.TenDm)
                .FirstOrDefaultAsync(cancellationToken) ?? string.Empty;

            return new MonAnDto
            {
                MaMon = entity.MaMon,
                MaDm = entity.MaDm,
                TenDm = tenDm,
                TenMon = entity.TenMon,
                DonGia = entity.DonGia,
                DonViTinh = entity.DonViTinh,
                CanCheBien = entity.CanCheBien,
                TrangThai = entity.TrangThai
            };
        }, cancellationToken);
    }

    public Task SoftDeleteMonAnAsync(
        DbUserContext userContext,
        int maMon,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);
            var entity = await db.MonAns.FirstOrDefaultAsync(x => x.MaMon == maMon, cancellationToken)
                ?? throw new BusinessException(404, $"Không tìm thấy món ăn (ma_mon={maMon}).");

            entity.TrangThai = "NGUNG_BAN";
            db.Entry(entity).Property(x => x.TrangThai).IsModified = true;
            await db.SaveChangesAsync(cancellationToken);
        }, cancellationToken);
    }

    // ==================== BÀN ====================
    public Task<List<BanDto>> GetBansAsync(
        DbUserContext userContext,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);
            return await db.Bans
                .AsNoTracking()
                .OrderBy(b => b.KhuVuc)
                .ThenBy(b => b.MaBan)
                .Select(b => new BanDto
                {
                    MaBan = b.MaBan,
                    TenBan = b.TenBan,
                    KhuVuc = b.KhuVuc,
                    SucChua = b.SucChua,
                    TrangThai = b.TrangThai,
                    IsActive = b.IsActive
                })
                .ToListAsync(cancellationToken);
        }, cancellationToken);
    }

    public Task<BanDto> CreateBanAsync(
        DbUserContext userContext,
        CreateBanRequest req,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);
            var entity = new Ban
            {
                TenBan = req.TenBan.Trim(),
                KhuVuc = req.KhuVuc.Trim(),
                SucChua = req.SucChua,
                TrangThai = "TRONG",
                IsActive = true
            };

            db.Bans.Add(entity);
            await db.SaveChangesAsync(cancellationToken);

            return new BanDto
            {
                MaBan = entity.MaBan,
                TenBan = entity.TenBan,
                KhuVuc = entity.KhuVuc,
                SucChua = entity.SucChua,
                TrangThai = entity.TrangThai,
                IsActive = entity.IsActive
            };
        }, cancellationToken);
    }

    public Task<BanDto> UpdateBanAsync(
        DbUserContext userContext,
        int maBan,
        UpdateBanRequest req,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);
            var entity = await db.Bans.FirstOrDefaultAsync(x => x.MaBan == maBan, cancellationToken)
                ?? throw new BusinessException(404, $"Không tìm thấy bàn (ma_ban={maBan}).");

            entity.TenBan = req.TenBan.Trim();
            entity.KhuVuc = req.KhuVuc.Trim();
            entity.SucChua = req.SucChua;
            entity.TrangThai = req.TrangThai.Trim();
            entity.IsActive = req.IsActive;
            db.Entry(entity).Property(x => x.TenBan).IsModified = true;
            db.Entry(entity).Property(x => x.IsActive).IsModified = true;

            await db.SaveChangesAsync(cancellationToken);

            return new BanDto
            {
                MaBan = entity.MaBan,
                TenBan = entity.TenBan,
                KhuVuc = entity.KhuVuc,
                SucChua = entity.SucChua,
                TrangThai = entity.TrangThai,
                IsActive = entity.IsActive
            };
        }, cancellationToken);
    }

    public Task SoftDeleteBanAsync(
        DbUserContext userContext,
        int maBan,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);
            var entity = await db.Bans.FirstOrDefaultAsync(x => x.MaBan == maBan, cancellationToken)
                ?? throw new BusinessException(404, $"Không tìm thấy bàn (ma_ban={maBan}).");

            entity.IsActive = false;
            db.Entry(entity).Property(x => x.IsActive).IsModified = true;
            await db.SaveChangesAsync(cancellationToken);
        }, cancellationToken);
    }

    // ==================== NHÂN VIÊN ====================
    public Task<List<NhanVienDto>> GetNhanViensAsync(
        DbUserContext userContext,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);
            return await db.NhanViens
                .AsNoTracking()
                .OrderBy(n => n.MaNv)
                .Select(n => new NhanVienDto
                {
                    MaNv = n.MaNv,
                    HoTen = n.HoTen,
                    TaiKhoan = n.TaiKhoan,
                    VaiTro = n.VaiTro,
                    CoPin = n.PinHash != null,
                    IsActive = n.IsActive,
                    NgayTao = n.NgayTao
                })
                .ToListAsync(cancellationToken);
        }, cancellationToken);
    }

    public Task<NhanVienDto> CreateNhanVienAsync(
        DbUserContext userContext,
        CreateNhanVienRequest req,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);
            var mkHash = await HashPgCryptoAsync(conn, tx, req.MatKhau, cancellationToken);
            string? pinHash = string.IsNullOrWhiteSpace(req.Pin)
                ? null
                : await HashPgCryptoAsync(conn, tx, req.Pin.Trim(), cancellationToken);

            var entity = new NhanVien
            {
                HoTen = req.HoTen.Trim(),
                TaiKhoan = req.TaiKhoan.Trim(),
                MatKhauHash = mkHash,
                PinHash = pinHash,
                VaiTro = req.VaiTro.Trim(),
                IsActive = true,
                NgayTao = DateTimeOffset.UtcNow
            };

            db.NhanViens.Add(entity);
            await db.SaveChangesAsync(cancellationToken);

            return new NhanVienDto
            {
                MaNv = entity.MaNv,
                HoTen = entity.HoTen,
                TaiKhoan = entity.TaiKhoan,
                VaiTro = entity.VaiTro,
                CoPin = entity.PinHash != null,
                IsActive = entity.IsActive,
                NgayTao = entity.NgayTao
            };
        }, cancellationToken);
    }

    public Task<NhanVienDto> UpdateNhanVienAsync(
        DbUserContext userContext,
        int maNv,
        UpdateNhanVienRequest req,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);
            var entity = await db.NhanViens.FirstOrDefaultAsync(x => x.MaNv == maNv, cancellationToken)
                ?? throw new BusinessException(404, $"Không tìm thấy nhân viên (ma_nv={maNv}).");

            entity.HoTen = req.HoTen.Trim();
            entity.VaiTro = req.VaiTro.Trim();
            entity.IsActive = req.IsActive;
            db.Entry(entity).Property(x => x.HoTen).IsModified = true;
            db.Entry(entity).Property(x => x.IsActive).IsModified = true;

            if (!string.IsNullOrWhiteSpace(req.MatKhauMoi))
            {
                entity.MatKhauHash = await HashPgCryptoAsync(conn, tx, req.MatKhauMoi, cancellationToken);
            }

            if (!string.IsNullOrWhiteSpace(req.PinMoi))
            {
                entity.PinHash = await HashPgCryptoAsync(conn, tx, req.PinMoi.Trim(), cancellationToken);
            }

            await db.SaveChangesAsync(cancellationToken);

            return new NhanVienDto
            {
                MaNv = entity.MaNv,
                HoTen = entity.HoTen,
                TaiKhoan = entity.TaiKhoan,
                VaiTro = entity.VaiTro,
                CoPin = entity.PinHash != null,
                IsActive = entity.IsActive,
                NgayTao = entity.NgayTao
            };
        }, cancellationToken);
    }

    public Task SoftDeleteNhanVienAsync(
        DbUserContext userContext,
        int maNv,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = await CreateScopedDbContextAsync(conn, tx, cancellationToken);
            var entity = await db.NhanViens.FirstOrDefaultAsync(x => x.MaNv == maNv, cancellationToken)
                ?? throw new BusinessException(404, $"Không tìm thấy nhân viên (ma_nv={maNv}).");

            entity.IsActive = false;
            db.Entry(entity).Property(x => x.IsActive).IsModified = true;
            await db.SaveChangesAsync(cancellationToken);
        }, cancellationToken);
    }
}