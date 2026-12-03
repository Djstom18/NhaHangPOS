using System.Data;
using Microsoft.EntityFrameworkCore;
using NhaHang.DAO.Data;
using NhaHang.Models.Common;
using NhaHang.Models.DTOs;
using Npgsql;
using NpgsqlTypes;

namespace NhaHang.DAO.Repositories;

public class ThuNganDao
{
    private readonly DbTransactionRunner _runner;

    public ThuNganDao(DbTransactionRunner runner)
    {
        _runner = runner;
    }

    private static AppDbContext CreateScopedContext(NpgsqlConnection conn)
    {
        var options = new DbContextOptionsBuilder<AppDbContext>()
            .UseNpgsql(conn)
            .Options;
        return new AppDbContext(options);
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

    public async Task<List<PhieuDangMoThuNganDto>> GetPhieuDangMoAsync(
        DbUserContext userContext,
        CancellationToken cancellationToken = default)
    {
        return await _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = CreateScopedContext(conn);
            await db.Database.UseTransactionAsync(tx, cancellationToken);

            var query = db.PhieuGoiMons
                .AsNoTracking()
                .Where(p => p.TrangThai == "DANG_MO")
                .OrderBy(p => p.ThoiGianMo)
                .Select(p => new PhieuDangMoThuNganDto
                {
                    MaPhieu = p.MaPhieu,
                    MaBan = p.MaBan,
                    TenBan = p.Ban != null ? p.Ban.TenBan : string.Empty,
                    KhuVuc = p.Ban != null ? p.Ban.KhuVuc : string.Empty,
                    ThoiGianMo = p.ThoiGianMo,
                    TrangThai = p.TrangThai,
                    GhiChu = p.GhiChu,
                    ChiTietMon = p.ChiTietGoiMons
                        .OrderBy(ct => ct.MaCt)
                        .Select(ct => new ChiTietGoiMonThuNganDto
                        {
                            MaCt = ct.MaCt,
                            MaMon = ct.MaMon,
                            TenMon = ct.MonAn != null ? ct.MonAn.TenMon : string.Empty,
                            SoLuong = ct.SoLuong,
                            DonGiaBan = ct.DonGiaBan,
                            ThanhTienDong = ct.SoLuong * ct.DonGiaBan,
                            LoaiPhucVu = ct.LoaiPhucVu,
                            TrangThai = ct.TrangThai,
                            MaHd = ct.MaHd,
                            GhiChu = ct.GhiChu
                        })
                        .ToList()
                });

            return await query.ToListAsync(cancellationToken);
        }, cancellationToken);
    }

    public async Task<List<HoaDonDto>> GetDanhSachHoaDonAsync(
        DbUserContext userContext,
        int? maPhieu = null,
        int limit = 50,
        CancellationToken cancellationToken = default)
    {
        return await _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = CreateScopedContext(conn);
            await db.Database.UseTransactionAsync(tx, cancellationToken);

            var query = db.HoaDons
                .AsNoTracking()
                .AsQueryable();

            if (maPhieu.HasValue)
            {
                query = query.Where(h => h.MaPhieu == maPhieu.Value);
            }

            return await query
                .OrderByDescending(h => h.ThoiGianLap)
                .ThenByDescending(h => h.MaHd)
                .Take(limit)
                .Select(h => new HoaDonDto
                {
                    MaHd = h.MaHd,
                    MaPhieu = h.MaPhieu,
                    TenBan = h.PhieuGoiMon != null && h.PhieuGoiMon.Ban != null
                        ? h.PhieuGoiMon.Ban.TenBan
                        : string.Empty,
                    NguoiLap = h.NhanVienLap != null ? h.NhanVienLap.HoTen : string.Empty,
                    ThoiGianLap = h.ThoiGianLap,
                    TongTienHang = h.TongTienHang,
                    GiamGia = h.GiamGia,
                    ThueSuat = h.ThueSuat,
                    ThueVat = h.ThueVat,
                    ThanhTien = h.ThanhTien,
                    HinhThucTt = h.HinhThucTt,
                    GhiChu = h.GhiChu,
                    ChiTiet = h.ChiTietHoaDons
                        .OrderBy(ct => ct.MaCtHd)
                        .Select(ct => new ChiTietHoaDonDto
                        {
                            MaCtHd = ct.MaCtHd,
                            MaCtGoiMon = ct.MaCtGoiMon,
                            TenMonSnapshot = ct.TenMonSnapshot,
                            SoLuong = ct.SoLuong,
                            DonGia = ct.DonGia,
                            ThanhTienDong = ct.ThanhTienDong
                        })
                        .ToList()
                })
                .ToListAsync(cancellationToken);
        }, cancellationToken);
    }

    public async Task<TamTinhDto> XemTamTinhAsync(
        DbUserContext userContext,
        TamTinhRequest req,
        CancellationToken cancellationToken = default)
    {
        return await _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var cmd = new NpgsqlCommand(
                @"SELECT
                    ma_phieu,
                    ten_ban,
                    so_dong_mon,
                    tong_so_luong,
                    tong_tien_hang,
                    giam_gia,
                    thue_suat,
                    thue_vat,
                    thanh_tien
                  FROM fn_xem_tam_tinh(@p_ma_phieu, @p_mang_ma_ct, @p_giam_gia, @p_thue_suat);",
                conn,
                tx);

            cmd.Parameters.Add(new NpgsqlParameter("p_ma_phieu", NpgsqlDbType.Integer) { Value = req.MaPhieu });
            cmd.Parameters.Add(new NpgsqlParameter("p_mang_ma_ct", NpgsqlDbType.Array | NpgsqlDbType.Integer)
            {
                Value = req.MangMaCt is { Count: > 0 } ? req.MangMaCt.ToArray() : DBNull.Value
            });
            cmd.Parameters.Add(new NpgsqlParameter("p_giam_gia", NpgsqlDbType.Numeric) { Value = req.GiamGia });
            cmd.Parameters.Add(new NpgsqlParameter("p_thue_suat", NpgsqlDbType.Numeric) { Value = req.ThueSuat });

            await using var reader = await cmd.ExecuteReaderAsync(cancellationToken);
            await reader.ReadAsync(cancellationToken);

            return new TamTinhDto
            {
                MaPhieu = reader.GetInt32(0),
                TenBan = reader.GetString(1),
                SoDongMon = reader.GetInt32(2),
                TongSoLuong = reader.GetInt32(3),
                TongTienHang = reader.GetDecimal(4),
                GiamGia = reader.GetDecimal(5),
                ThueSuat = reader.GetDecimal(6),
                ThueVat = reader.GetDecimal(7),
                ThanhTien = reader.GetDecimal(8)
            };
        }, cancellationToken);
    }

    public async Task<ThanhToanResultDto> ThanhToanHoaDonAsync(
        DbUserContext userContext,
        ThanhToanHoaDonRequest req,
        CancellationToken cancellationToken = default)
    {
        return await _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var cmd = new NpgsqlCommand(
                "CALL sp_thanh_toan_hoa_don(@p_ma_phieu, @p_mang_ma_ct, @p_giam_gia, @p_thue_suat, @p_hinh_thuc_tt, @p_ghi_chu, @p_ma_hd);",
                conn,
                tx);

            cmd.Parameters.Add(new NpgsqlParameter("p_ma_phieu", NpgsqlDbType.Integer) { Value = req.MaPhieu });
            cmd.Parameters.Add(new NpgsqlParameter("p_mang_ma_ct", NpgsqlDbType.Array | NpgsqlDbType.Integer)
            {
                Value = req.MangMaCt.ToArray()
            });
            cmd.Parameters.Add(new NpgsqlParameter("p_giam_gia", NpgsqlDbType.Numeric) { Value = req.GiamGia });
            cmd.Parameters.Add(new NpgsqlParameter("p_thue_suat", NpgsqlDbType.Numeric) { Value = req.ThueSuat });
            cmd.Parameters.Add(new NpgsqlParameter("p_hinh_thuc_tt", NpgsqlDbType.Varchar)
            {
                Value = req.HinhThucTt.Trim().ToUpperInvariant()
            });
            cmd.Parameters.Add(new NpgsqlParameter("p_ghi_chu", NpgsqlDbType.Text)
            {
                Value = string.IsNullOrWhiteSpace(req.GhiChu) ? DBNull.Value : req.GhiChu.Trim()
            });

            var paramMaHd = new NpgsqlParameter("p_ma_hd", NpgsqlDbType.Integer)
            {
                Direction = ParameterDirection.InputOutput,
                Value = DBNull.Value
            };
            cmd.Parameters.Add(paramMaHd);

            await cmd.ExecuteNonQueryAsync(cancellationToken);
            var maHdMoi = Convert.ToInt32(paramMaHd.Value);

            // Đọc lại thông tin hóa đơn vừa xuất & trạng thái phiếu/bàn trong cùng transaction
            await using var db = CreateScopedContext(conn);
            await db.Database.UseTransactionAsync(tx, cancellationToken);

            var hoaDon = await db.HoaDons
                .AsNoTracking()
                .Where(h => h.MaHd == maHdMoi)
                .Select(h => new HoaDonDto
                {
                    MaHd = h.MaHd,
                    MaPhieu = h.MaPhieu,
                    TenBan = h.PhieuGoiMon != null && h.PhieuGoiMon.Ban != null
                        ? h.PhieuGoiMon.Ban.TenBan
                        : string.Empty,
                    NguoiLap = h.NhanVienLap != null ? h.NhanVienLap.HoTen : userContext.HoTen,
                    ThoiGianLap = h.ThoiGianLap,
                    TongTienHang = h.TongTienHang,
                    GiamGia = h.GiamGia,
                    ThueSuat = h.ThueSuat,
                    ThueVat = h.ThueVat,
                    ThanhTien = h.ThanhTien,
                    HinhThucTt = h.HinhThucTt,
                    GhiChu = h.GhiChu,
                    ChiTiet = h.ChiTietHoaDons
                        .OrderBy(ct => ct.MaCtHd)
                        .Select(ct => new ChiTietHoaDonDto
                        {
                            MaCtHd = ct.MaCtHd,
                            MaCtGoiMon = ct.MaCtGoiMon,
                            TenMonSnapshot = ct.TenMonSnapshot,
                            SoLuong = ct.SoLuong,
                            DonGia = ct.DonGia,
                            ThanhTienDong = ct.ThanhTienDong
                        })
                        .ToList()
                })
                .FirstAsync(cancellationToken);

            var phieuInfo = await db.PhieuGoiMons
                .AsNoTracking()
                .Where(p => p.MaPhieu == req.MaPhieu)
                .Select(p => new
                {
                    TrangThaiPhieu = p.TrangThai,
                    TrangThaiBan = p.Ban != null ? p.Ban.TrangThai : string.Empty,
                    SoDongConLai = p.ChiTietGoiMons.Count(ct =>
                        ct.TrangThai != "DA_HUY" &&
                        ct.TrangThai != "HUY_HAO_HUT" &&
                        ct.MaHd == null)
                })
                .FirstAsync(cancellationToken);

            return new ThanhToanResultDto
            {
                Message = phieuInfo.TrangThaiPhieu == "DA_THANH_TOAN"
                    ? $"Thanh toán hóa đơn #{maHdMoi} thành công và đã đóng phiếu #{req.MaPhieu}."
                    : $"Tách thanh toán hóa đơn #{maHdMoi} thành công; phiếu #{req.MaPhieu} còn {phieuInfo.SoDongConLai} dòng chưa thanh toán.",
                MaHd = maHdMoi,
                MaPhieu = req.MaPhieu,
                TrangThaiPhieuSauTt = phieuInfo.TrangThaiPhieu,
                TrangThaiBanSauTt = phieuInfo.TrangThaiBan,
                SoDongConLaiChuaTt = phieuInfo.SoDongConLai,
                HoaDon = hoaDon
            };
        }, cancellationToken);
    }

    public Task DongPhieuKhongThuTienAsync(
        DbUserContext userContext,
        DongPhieuKhongThuTienRequest req,
        CancellationToken cancellationToken = default)
    {
        return _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var cmd = new NpgsqlCommand(
                "CALL sp_dong_phieu_khong_thu_tien(@p_ma_phieu, @p_ma_nv_duyet, @p_pin, @p_ly_do);",
                conn,
                tx);

            cmd.Parameters.Add(new NpgsqlParameter("p_ma_phieu", NpgsqlDbType.Integer) { Value = req.MaPhieu });
            cmd.Parameters.Add(new NpgsqlParameter("p_ma_nv_duyet", NpgsqlDbType.Integer) { Value = req.MaNvDuyet });
            cmd.Parameters.Add(new NpgsqlParameter("p_pin", NpgsqlDbType.Text) { Value = req.Pin });
            cmd.Parameters.Add(new NpgsqlParameter("p_ly_do", NpgsqlDbType.Text) { Value = req.LyDo.Trim() });

            await cmd.ExecuteNonQueryAsync(cancellationToken);
        }, cancellationToken);
    }

    public async Task<List<DoanhThuNgayDto>> ThongKeDoanhThuAsync(
        DbUserContext userContext,
        DateTimeOffset tuNgay,
        DateTimeOffset denNgay,
        CancellationToken cancellationToken = default)
    {
        return await _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var cmd = new NpgsqlCommand(
                @"SELECT
                    ngay,
                    so_hoa_don,
                    tong_tien_hang,
                    tong_giam_gia,
                    tong_thue_vat,
                    tong_doanh_thu
                  FROM fn_thong_ke_doanh_thu(@p_tu, @p_den);",
                conn,
                tx);

            cmd.Parameters.Add(new NpgsqlParameter("p_tu", NpgsqlDbType.TimestampTz) { Value = tuNgay.ToUniversalTime() });
            cmd.Parameters.Add(new NpgsqlParameter("p_den", NpgsqlDbType.TimestampTz) { Value = denNgay.ToUniversalTime() });

            var items = new List<DoanhThuNgayDto>();
            await using var reader = await cmd.ExecuteReaderAsync(cancellationToken);
            while (await reader.ReadAsync(cancellationToken))
            {
                items.Add(new DoanhThuNgayDto
                {
                    Ngay = reader.GetFieldValue<DateOnly>(0),
                    SoHoaDon = reader.GetInt64(1),
                    TongTienHang = reader.GetDecimal(2),
                    TongGiamGia = reader.GetDecimal(3),
                    TongThueVat = reader.GetDecimal(4),
                    TongDoanhThu = reader.GetDecimal(5)
                });
            }

            return items;
        }, cancellationToken);
    }

    public async Task<List<TopMonBanChayDto>> GetTopMonBanChayAsync(
        DbUserContext userContext,
        int top = 10,
        CancellationToken cancellationToken = default)
    {
        return await _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var cmd = new NpgsqlCommand(
                @"SELECT
                    ma_mon,
                    ten_mon,
                    ten_dm,
                    so_lan_goi,
                    tong_so_luong_ban,
                    tong_doanh_thu
                  FROM vw_top_mon_ban_chay
                  LIMIT @p_top;",
                conn,
                tx);

            cmd.Parameters.Add(new NpgsqlParameter("p_top", NpgsqlDbType.Integer) { Value = top });

            var items = new List<TopMonBanChayDto>();
            await using var reader = await cmd.ExecuteReaderAsync(cancellationToken);
            while (await reader.ReadAsync(cancellationToken))
            {
                items.Add(new TopMonBanChayDto
                {
                    MaMon = reader.GetInt32(0),
                    TenMon = reader.GetString(1),
                    TenDm = reader.GetString(2),
                    SoLanGoi = reader.GetInt64(3),
                    TongSoLuongBan = reader.GetInt64(4),
                    TongDoanhThu = reader.GetDecimal(5)
                });
            }

            return items;
        }, cancellationToken);
    }

    public async Task<List<BaoCaoHaoHutDto>> GetBaoCaoHaoHutAsync(
        DbUserContext userContext,
        CancellationToken cancellationToken = default)
    {
        return await _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var cmd = new NpgsqlCommand(
                @"SELECT
                    nhom_ly_do,
                    ma_ly_do,
                    so_luot_huy,
                    tong_so_luong_mon,
                    tong_gia_tri_hao_hut
                  FROM vw_bao_cao_hao_hut_theo_ly_do;",
                conn,
                tx);

            var items = new List<BaoCaoHaoHutDto>();
            await using var reader = await cmd.ExecuteReaderAsync(cancellationToken);
            while (await reader.ReadAsync(cancellationToken))
            {
                items.Add(new BaoCaoHaoHutDto
                {
                    NhomLyDo = reader.GetString(0),
                    MaLyDo = reader.IsDBNull(1) ? null : reader.GetString(1),
                    SoLuotHuy = reader.GetInt64(2),
                    TongSoLuongMon = reader.GetInt64(3),
                    TongGiaTriHaoHut = reader.GetDecimal(4)
                });
            }

            return items;
        }, cancellationToken);
    }

    public async Task<List<NhatKyThaoTacDto>> GetNhatKyThaoTacAsync(
        DbUserContext userContext,
        string? bangTacDong = null,
        string? trangThaiKetQua = null,
        DateTimeOffset? tuNgay = null,
        DateTimeOffset? denNgay = null,
        int limit = 100,
        CancellationToken cancellationToken = default)
    {
        return await _runner.ExecuteInTransactionAsync(userContext, async (conn, tx) =>
        {
            await using var db = CreateScopedContext(conn);
            await db.Database.UseTransactionAsync(tx, cancellationToken);

            var query = db.NhatKyThaoTacs
                .AsNoTracking()
                .AsQueryable();

            if (!string.IsNullOrWhiteSpace(bangTacDong))
            {
                var bang = bangTacDong.Trim();
                query = query.Where(n => n.BangTacDong == bang);
            }

            if (!string.IsNullOrWhiteSpace(trangThaiKetQua))
            {
                var trangThai = trangThaiKetQua.Trim().ToUpperInvariant();
                query = query.Where(n => n.TrangThaiKetQua == trangThai);
            }

            if (tuNgay.HasValue)
            {
                var tuUtc = tuNgay.Value.ToUniversalTime();
                query = query.Where(n => n.ThoiGian >= tuUtc);
            }

            if (denNgay.HasValue)
            {
                var denUtc = denNgay.Value.ToUniversalTime();
                query = query.Where(n => n.ThoiGian <= denUtc);
            }

            return await query
                .OrderByDescending(n => n.ThoiGian)
                .ThenByDescending(n => n.MaLog)
                .Take(limit)
                .Select(n => new NhatKyThaoTacDto
                {
                    MaLog = n.MaLog,
                    BangTacDong = n.BangTacDong,
                    MaBanGhi = n.MaBanGhi,
                    HanhDong = n.HanhDong,
                    TrangThaiKetQua = n.TrangThaiKetQua,
                    GiaTriCu = n.GiaTriCu,
                    GiaTriMoi = n.GiaTriMoi,
                    MaNvThucHien = n.MaNvThucHien,
                    MaNvDuyet = n.MaNvDuyet,
                    DbUser = n.DbUser,
                    MaLyDo = n.MaLyDo,
                    ChiTiet = n.ChiTiet,
                    ThoiGian = n.ThoiGian
                })
                .ToListAsync(cancellationToken);
        }, cancellationToken);
    }
}