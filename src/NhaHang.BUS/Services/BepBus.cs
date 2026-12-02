using NhaHang.BUS.Base;
using NhaHang.DAO.Repositories;
using NhaHang.Models.Common;
using NhaHang.Models.DTOs;

namespace NhaHang.BUS.Services;

public class BepBus : BaseBus
{
    private readonly BepDao _bepDao;

    public BepBus(BepDao bepDao, AuditLogDao auditLogDao)
        : base(auditLogDao)
    {
        _bepDao = bepDao;
    }

    public Task<WhoAmIResponse> WhoAmIAsync(
        DbUserContext userContext,
        CancellationToken cancellationToken = default)
    {
        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "session_context",
            maBanGhi: userContext.MaNv,
            hanhDong: "BEP_WHOAMI",
            action: () => _bepDao.WhoAmIAsync(userContext, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<List<ManHinhBepItemDto>> GetManHinhBepAsync(
        DbUserContext userContext,
        string? trangThai = null,
        CancellationToken cancellationToken = default)
    {
        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "vw_man_hinh_bep",
            maBanGhi: null,
            hanhDong: "XEM_MAN_HINH_BEP",
            action: () => _bepDao.GetManHinhBepAsync(userContext, trangThai, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task NhanNauAsync(
        DbUserContext userContext,
        int maCt,
        CancellationToken cancellationToken = default)
    {
        if (maCt <= 0)
        {
            throw new BusinessException(400, "Mã chi tiết gọi món không hợp lệ.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "chi_tiet_goi_mon",
            maBanGhi: maCt,
            hanhDong: "BEP_NHAN_NAU",
            action: () => _bepDao.NhanNauAsync(userContext, maCt, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task HoanThanhMonAsync(
        DbUserContext userContext,
        int maCt,
        CancellationToken cancellationToken = default)
    {
        if (maCt <= 0)
        {
            throw new BusinessException(400, "Mã chi tiết gọi món không hợp lệ.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "chi_tiet_goi_mon",
            maBanGhi: maCt,
            hanhDong: "BEP_HOAN_THANH",
            action: () => _bepDao.HoanThanhMonAsync(userContext, maCt, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task HuyMonNgoaiLeAsync(
        DbUserContext userContext,
        int maCt,
        HuyMonNgoaiLeRequest req,
        CancellationToken cancellationToken = default)
    {
        if (maCt <= 0)
        {
            throw new BusinessException(400, "Mã chi tiết gọi món không hợp lệ.");
        }

        if (req is null)
        {
            throw new BusinessException(400, "Dữ liệu yêu cầu hủy món ngoại lệ không được để trống.");
        }

        if (req.MaNvDuyet <= 0)
        {
            throw new BusinessException(400, "Mã nhân viên Quản lý duyệt không hợp lệ.");
        }

        if (string.IsNullOrWhiteSpace(req.Pin))
        {
            throw new BusinessException(400, "Mã PIN Quản lý không được để trống.");
        }

        if (string.IsNullOrWhiteSpace(req.MaLyDo))
        {
            throw new BusinessException(400, "Mã lý do hủy ngoại lệ không được để trống.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "chi_tiet_goi_mon",
            maBanGhi: maCt,
            hanhDong: "HUY_MON_NGOAI_LE",
            action: () => _bepDao.HuyMonNgoaiLeAsync(userContext, maCt, req, cancellationToken),
            cancellationToken: cancellationToken);
    }
}
