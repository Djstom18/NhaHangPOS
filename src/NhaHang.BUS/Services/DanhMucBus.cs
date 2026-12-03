using NhaHang.BUS.Base;
using NhaHang.DAO.Repositories;
using NhaHang.Models.Common;
using NhaHang.Models.DTOs;

namespace NhaHang.BUS.Services;

public class DanhMucBus : BaseBus
{
    private readonly DanhMucDao _danhMucDao;

    public DanhMucBus(DanhMucDao danhMucDao, AuditLogDao auditLogDao)
        : base(auditLogDao)
    {
        _danhMucDao = danhMucDao;
    }

    // ==================== DANH MỤC ====================
    public Task<List<DanhMucDto>> GetDanhMucsAsync(
        DbUserContext userContext,
        bool chiLayDangHoatDong = false,
        CancellationToken cancellationToken = default)
    {
        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "danh_muc",
            maBanGhi: null,
            hanhDong: "XEM_DANH_MUC",
            action: () => _danhMucDao.GetDanhMucsAsync(userContext, chiLayDangHoatDong, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<DanhMucDto> CreateDanhMucAsync(
        DbUserContext userContext,
        CreateDanhMucRequest req,
        CancellationToken cancellationToken = default)
    {
        if (req is null || string.IsNullOrWhiteSpace(req.TenDm))
        {
            throw new BusinessException(400, "Tên danh mục không được để trống.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "danh_muc",
            maBanGhi: null,
            hanhDong: "THEM_DANH_MUC",
            action: () => _danhMucDao.CreateDanhMucAsync(userContext, req, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<DanhMucDto> UpdateDanhMucAsync(
        DbUserContext userContext,
        int maDm,
        UpdateDanhMucRequest req,
        CancellationToken cancellationToken = default)
    {
        if (maDm <= 0)
        {
            throw new BusinessException(400, "Mã danh mục không hợp lệ.");
        }

        if (req is null || string.IsNullOrWhiteSpace(req.TenDm))
        {
            throw new BusinessException(400, "Tên danh mục không được để trống.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "danh_muc",
            maBanGhi: maDm,
            hanhDong: "SUA_DANH_MUC",
            action: () => _danhMucDao.UpdateDanhMucAsync(userContext, maDm, req, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task SoftDeleteDanhMucAsync(
        DbUserContext userContext,
        int maDm,
        CancellationToken cancellationToken = default)
    {
        if (maDm <= 0)
        {
            throw new BusinessException(400, "Mã danh mục không hợp lệ.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "danh_muc",
            maBanGhi: maDm,
            hanhDong: "XOA_MEM_DANH_MUC",
            action: () => _danhMucDao.SoftDeleteDanhMucAsync(userContext, maDm, cancellationToken),
            cancellationToken: cancellationToken);
    }

    // ==================== MÓN ĂN ====================
    public Task<List<MonAnDto>> GetMonAnsAsync(
        DbUserContext userContext,
        int? maDm = null,
        CancellationToken cancellationToken = default)
    {
        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "mon_an",
            maBanGhi: null,
            hanhDong: "XEM_THUC_DON",
            action: () => _danhMucDao.GetMonAnsAsync(userContext, maDm, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<MonAnDto> CreateMonAnAsync(
        DbUserContext userContext,
        CreateMonAnRequest req,
        CancellationToken cancellationToken = default)
    {
        if (req is null || req.MaDm <= 0 || string.IsNullOrWhiteSpace(req.TenMon))
        {
            throw new BusinessException(400, "Thông tin món ăn mới không hợp lệ.");
        }

        if (req.DonGia < 0)
        {
            throw new BusinessException(400, "Đơn giá món ăn không được âm.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "mon_an",
            maBanGhi: null,
            hanhDong: "THEM_MON_AN",
            action: () => _danhMucDao.CreateMonAnAsync(userContext, req, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<MonAnDto> UpdateMonAnAsync(
        DbUserContext userContext,
        int maMon,
        UpdateMonAnRequest req,
        CancellationToken cancellationToken = default)
    {
        if (maMon <= 0)
        {
            throw new BusinessException(400, "Mã món ăn không hợp lệ.");
        }

        if (req is null || req.MaDm <= 0 || string.IsNullOrWhiteSpace(req.TenMon))
        {
            throw new BusinessException(400, "Thông tin cập nhật món ăn không hợp lệ.");
        }

        if (req.DonGia < 0)
        {
            throw new BusinessException(400, "Đơn giá món ăn không được âm.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "mon_an",
            maBanGhi: maMon,
            hanhDong: "SUA_MON_AN",
            action: () => _danhMucDao.UpdateMonAnAsync(userContext, maMon, req, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task SoftDeleteMonAnAsync(
        DbUserContext userContext,
        int maMon,
        CancellationToken cancellationToken = default)
    {
        if (maMon <= 0)
        {
            throw new BusinessException(400, "Mã món ăn không hợp lệ.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "mon_an",
            maBanGhi: maMon,
            hanhDong: "NGUNG_BAN_MON_AN",
            action: () => _danhMucDao.SoftDeleteMonAnAsync(userContext, maMon, cancellationToken),
            cancellationToken: cancellationToken);
    }

    // ==================== BÀN ====================
    public Task<List<BanDto>> GetBansAsync(
        DbUserContext userContext,
        CancellationToken cancellationToken = default)
    {
        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "ban",
            maBanGhi: null,
            hanhDong: "XEM_DANH_SACH_BAN",
            action: () => _danhMucDao.GetBansAsync(userContext, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<BanDto> CreateBanAsync(
        DbUserContext userContext,
        CreateBanRequest req,
        CancellationToken cancellationToken = default)
    {
        if (req is null || string.IsNullOrWhiteSpace(req.TenBan) || string.IsNullOrWhiteSpace(req.KhuVuc))
        {
            throw new BusinessException(400, "Tên bàn và khu vực không được để trống.");
        }

        if (req.SucChua <= 0)
        {
            throw new BusinessException(400, "Sức chứa bàn phải lớn hơn 0.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "ban",
            maBanGhi: null,
            hanhDong: "THEM_BAN",
            action: () => _danhMucDao.CreateBanAsync(userContext, req, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<BanDto> UpdateBanAsync(
        DbUserContext userContext,
        int maBan,
        UpdateBanRequest req,
        CancellationToken cancellationToken = default)
    {
        if (maBan <= 0)
        {
            throw new BusinessException(400, "Mã bàn không hợp lệ.");
        }

        if (req is null || string.IsNullOrWhiteSpace(req.TenBan) || string.IsNullOrWhiteSpace(req.KhuVuc) || req.SucChua <= 0)
        {
            throw new BusinessException(400, "Thông tin cập nhật bàn không hợp lệ.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "ban",
            maBanGhi: maBan,
            hanhDong: "SUA_BAN",
            action: () => _danhMucDao.UpdateBanAsync(userContext, maBan, req, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task SoftDeleteBanAsync(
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
            bangTacDong: "ban",
            maBanGhi: maBan,
            hanhDong: "XOA_MEM_BAN",
            action: () => _danhMucDao.SoftDeleteBanAsync(userContext, maBan, cancellationToken),
            cancellationToken: cancellationToken);
    }

    // ==================== NHÂN VIÊN ====================
    public Task<List<NhanVienDto>> GetNhanViensAsync(
        DbUserContext userContext,
        CancellationToken cancellationToken = default)
    {
        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "nhan_vien",
            maBanGhi: null,
            hanhDong: "XEM_DANH_SACH_NHAN_VIEN",
            action: () => _danhMucDao.GetNhanViensAsync(userContext, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<NhanVienDto> CreateNhanVienAsync(
        DbUserContext userContext,
        CreateNhanVienRequest req,
        CancellationToken cancellationToken = default)
    {
        if (req is null
            || string.IsNullOrWhiteSpace(req.HoTen)
            || string.IsNullOrWhiteSpace(req.TaiKhoan)
            || string.IsNullOrWhiteSpace(req.MatKhau)
            || string.IsNullOrWhiteSpace(req.VaiTro))
        {
            throw new BusinessException(400, "Họ tên, tài khoản, mật khẩu và vai trò không được để trống.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "nhan_vien",
            maBanGhi: null,
            hanhDong: "THEM_NHAN_VIEN",
            action: () => _danhMucDao.CreateNhanVienAsync(userContext, req, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<NhanVienDto> UpdateNhanVienAsync(
        DbUserContext userContext,
        int maNv,
        UpdateNhanVienRequest req,
        CancellationToken cancellationToken = default)
    {
        if (maNv <= 0)
        {
            throw new BusinessException(400, "Mã nhân viên không hợp lệ.");
        }

        if (req is null || string.IsNullOrWhiteSpace(req.HoTen) || string.IsNullOrWhiteSpace(req.VaiTro))
        {
            throw new BusinessException(400, "Họ tên và vai trò nhân viên không được để trống.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "nhan_vien",
            maBanGhi: maNv,
            hanhDong: "SUA_NHAN_VIEN",
            action: () => _danhMucDao.UpdateNhanVienAsync(userContext, maNv, req, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task SoftDeleteNhanVienAsync(
        DbUserContext userContext,
        int maNv,
        CancellationToken cancellationToken = default)
    {
        if (maNv <= 0)
        {
            throw new BusinessException(400, "Mã nhân viên không hợp lệ.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "nhan_vien",
            maBanGhi: maNv,
            hanhDong: "KHOA_NHAN_VIEN",
            action: () => _danhMucDao.SoftDeleteNhanVienAsync(userContext, maNv, cancellationToken),
            cancellationToken: cancellationToken);
    }
}