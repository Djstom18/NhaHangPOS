using NhaHang.BUS.Base;
using NhaHang.DAO.Repositories;
using NhaHang.Models.Common;
using NhaHang.Models.DTOs;

namespace NhaHang.BUS.Services;

public class PosBus : BaseBus
{
    private readonly PosDao _posDao;

    public PosBus(PosDao posDao, AuditLogDao auditLogDao)
        : base(auditLogDao)
    {
        _posDao = posDao;
    }

    public Task<List<BanPosDto>> GetDanhSachBanAsync(
        DbUserContext userContext,
        CancellationToken cancellationToken = default)
    {
        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "ban",
            maBanGhi: null,
            hanhDong: "XEM_SO_DO_BAN",
            action: () => _posDao.GetDanhSachBanAsync(userContext, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<PhieuGoiMonChiTietDto?> GetPhieuDangMoTheoBanAsync(
        DbUserContext userContext,
        int maBan,
        CancellationToken cancellationToken = default)
    {
        if (maBan <= 0)
        {
            throw new BusinessException(400, "Mã bàn không hợp lệ.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "phieu_goi_mon",
            maBanGhi: maBan,
            hanhDong: "XEM_PHIEU_THEO_BAN",
            action: () => _posDao.GetPhieuDangMoTheoBanAsync(userContext, maBan, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<PhieuGoiMonChiTietDto?> GetPhieuByIdAsync(
        DbUserContext userContext,
        int maPhieu,
        CancellationToken cancellationToken = default)
    {
        if (maPhieu <= 0)
        {
            throw new BusinessException(400, "Mã phiếu gọi món không hợp lệ.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "phieu_goi_mon",
            maBanGhi: maPhieu,
            hanhDong: "XEM_CHI_TIET_PHIEU",
            action: () => _posDao.GetPhieuByIdAsync(userContext, maPhieu, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<int> MoBanAsync(
        DbUserContext userContext,
        MoBanRequest req,
        CancellationToken cancellationToken = default)
    {
        if (req is null || req.MaBan <= 0)
        {
            throw new BusinessException(400, "Mã bàn cần mở không hợp lệ.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "ban",
            maBanGhi: req.MaBan,
            hanhDong: "MO_BAN",
            action: () => _posDao.MoBanAsync(userContext, req.MaBan, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<int> GoiMonAsync(
        DbUserContext userContext,
        GoiMonRequest req,
        CancellationToken cancellationToken = default)
    {
        if (req is null)
        {
            throw new BusinessException(400, "Dữ liệu gọi món không được để trống.");
        }

        if (req.MaPhieu <= 0)
        {
            throw new BusinessException(400, "Mã phiếu gọi món không hợp lệ.");
        }

        if (req.MaMon <= 0)
        {
            throw new BusinessException(400, "Mã món ăn không hợp lệ.");
        }

        if (req.SoLuong <= 0)
        {
            throw new BusinessException(400, "Số lượng gọi món phải lớn hơn 0.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "chi_tiet_goi_mon",
            maBanGhi: req.MaPhieu,
            hanhDong: "GOI_MON",
            action: () => _posDao.GoiMonAsync(userContext, req, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task DieuChinhSoLuongAsync(
        DbUserContext userContext,
        int maCt,
        DieuChinhSoLuongRequest req,
        CancellationToken cancellationToken = default)
    {
        if (maCt <= 0)
        {
            throw new BusinessException(400, "Mã chi tiết gọi món không hợp lệ.");
        }

        if (req is null || req.SoLuongMoi <= 0)
        {
            throw new BusinessException(400, "Số lượng mới phải lớn hơn 0.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "chi_tiet_goi_mon",
            maBanGhi: maCt,
            hanhDong: "DIEU_CHINH_SO_LUONG",
            action: () => _posDao.DieuChinhSoLuongAsync(userContext, maCt, req.SoLuongMoi, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task HuyMonThuongAsync(
        DbUserContext userContext,
        int maCt,
        HuyMonThuongRequest req,
        CancellationToken cancellationToken = default)
    {
        if (maCt <= 0)
        {
            throw new BusinessException(400, "Mã chi tiết gọi món không hợp lệ.");
        }

        if (req is null || string.IsNullOrWhiteSpace(req.MaLyDo))
        {
            throw new BusinessException(400, "Mã lý do hủy món không được để trống.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "chi_tiet_goi_mon",
            maBanGhi: maCt,
            hanhDong: "HUY_MON_THUONG",
            action: () => _posDao.HuyMonThuongAsync(userContext, maCt, req, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task ChuyenBanAsync(
        DbUserContext userContext,
        ChuyenBanRequest req,
        CancellationToken cancellationToken = default)
    {
        if (req is null)
        {
            throw new BusinessException(400, "Dữ liệu chuyển bàn không được để trống.");
        }

        if (req.MaPhieu <= 0 || req.MaBanNguon <= 0 || req.MaBanDich <= 0)
        {
            throw new BusinessException(400, "Mã phiếu, bàn nguồn và bàn đích phải lớn hơn 0.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "phieu_goi_mon",
            maBanGhi: req.MaPhieu,
            hanhDong: "CHUYEN_BAN",
            action: () => _posDao.ChuyenBanAsync(userContext, req, cancellationToken),
            cancellationToken: cancellationToken);
    }
}