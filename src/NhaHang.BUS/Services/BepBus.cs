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
        CancellationToken cancellationToken = default)
    {
        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "vw_man_hinh_bep",
            maBanGhi: null,
            hanhDong: "XEM_MAN_HINH_BEP",
            action: () => _bepDao.GetManHinhBepAsync(userContext, cancellationToken),
            cancellationToken: cancellationToken);
    }
}
