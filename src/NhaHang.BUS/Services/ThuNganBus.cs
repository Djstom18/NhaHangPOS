using NhaHang.BUS.Base;
using NhaHang.DAO.Repositories;
using NhaHang.Models.Common;
using NhaHang.Models.DTOs;

namespace NhaHang.BUS.Services;

public class ThuNganBus : BaseBus
{
    private readonly ThuNganDao _thuNganDao;

    public ThuNganBus(ThuNganDao thuNganDao, AuditLogDao auditLogDao)
        : base(auditLogDao)
    {
        _thuNganDao = thuNganDao;
    }

    public Task<WhoAmIResponse> WhoAmIAsync(
        DbUserContext userContext,
        CancellationToken cancellationToken = default)
    {
        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "session_context",
            maBanGhi: userContext.MaNv,
            hanhDong: "THUNGAN_WHOAMI",
            action: () => _thuNganDao.WhoAmIAsync(userContext, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<List<PhieuDangMoThuNganDto>> GetPhieuDangMoAsync(
        DbUserContext userContext,
        CancellationToken cancellationToken = default)
    {
        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "phieu_goi_mon",
            maBanGhi: null,
            hanhDong: "XEM_PHIEU_DANG_MO_THU_NGAN",
            action: () => _thuNganDao.GetPhieuDangMoAsync(userContext, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<List<HoaDonDto>> GetDanhSachHoaDonAsync(
        DbUserContext userContext,
        int? maPhieu = null,
        int limit = 50,
        CancellationToken cancellationToken = default)
    {
        if (maPhieu is <= 0)
        {
            throw new BusinessException(400, "Mã phiếu gọi món không hợp lệ.");
        }

        if (limit <= 0 || limit > 500)
        {
            throw new BusinessException(400, "Số lượng bản ghi tối đa phải nằm trong khoảng 1 đến 500.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "hoa_don",
            maBanGhi: maPhieu,
            hanhDong: "XEM_DANH_SACH_HOA_DON",
            action: () => _thuNganDao.GetDanhSachHoaDonAsync(userContext, maPhieu, limit, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<TamTinhDto> XemTamTinhAsync(
        DbUserContext userContext,
        TamTinhRequest req,
        CancellationToken cancellationToken = default)
    {
        if (req is null)
        {
            throw new BusinessException(400, "Dữ liệu yêu cầu xem tạm tính không được để trống.");
        }

        if (req.MaPhieu <= 0)
        {
            throw new BusinessException(400, "Mã phiếu gọi món không hợp lệ.");
        }

        if (req.GiamGia < 0)
        {
            throw new BusinessException(400, "Số tiền giảm giá không được âm.");
        }

        if (req.ThueSuat < 0 || req.ThueSuat > 100)
        {
            throw new BusinessException(400, "Thuế suất VAT phải nằm trong khoảng 0 đến 100%.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "phieu_goi_mon",
            maBanGhi: req.MaPhieu,
            hanhDong: "XEM_TAM_TINH",
            action: () => _thuNganDao.XemTamTinhAsync(userContext, req, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<ThanhToanResultDto> ThanhToanHoaDonAsync(
        DbUserContext userContext,
        ThanhToanHoaDonRequest req,
        CancellationToken cancellationToken = default)
    {
        if (req is null)
        {
            throw new BusinessException(400, "Dữ liệu yêu cầu thanh toán không được để trống.");
        }

        if (req.MaPhieu <= 0)
        {
            throw new BusinessException(400, "Mã phiếu gọi món không hợp lệ.");
        }

        if (req.MangMaCt is null || req.MangMaCt.Count == 0)
        {
            throw new BusinessException(400, "Phải chọn ít nhất 1 dòng món để thanh toán.");
        }

        if (req.MangMaCt.Any(id => id <= 0))
        {
            throw new BusinessException(400, "Danh sách mã chi tiết gọi món chứa giá trị không hợp lệ.");
        }

        if (req.GiamGia < 0)
        {
            throw new BusinessException(400, "Số tiền giảm giá không được âm.");
        }

        if (req.ThueSuat < 0 || req.ThueSuat > 100)
        {
            throw new BusinessException(400, "Thuế suất VAT phải nằm trong khoảng 0 đến 100%.");
        }

        if (string.IsNullOrWhiteSpace(req.HinhThucTt))
        {
            throw new BusinessException(400, "Hình thức thanh toán không được để trống.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "hoa_don",
            maBanGhi: req.MaPhieu,
            hanhDong: "THANH_TOAN_HOA_DON",
            action: () => _thuNganDao.ThanhToanHoaDonAsync(userContext, req, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task DongPhieuKhongThuTienAsync(
        DbUserContext userContext,
        DongPhieuKhongThuTienRequest req,
        CancellationToken cancellationToken = default)
    {
        if (req is null)
        {
            throw new BusinessException(400, "Dữ liệu yêu cầu đóng phiếu không thu tiền không được để trống.");
        }

        if (req.MaPhieu <= 0)
        {
            throw new BusinessException(400, "Mã phiếu gọi món không hợp lệ.");
        }

        if (req.MaNvDuyet <= 0)
        {
            throw new BusinessException(400, "Mã nhân viên Quản lý duyệt không hợp lệ.");
        }

        if (string.IsNullOrWhiteSpace(req.Pin))
        {
            throw new BusinessException(400, "Mã PIN Quản lý không được để trống.");
        }

        if (string.IsNullOrWhiteSpace(req.LyDo))
        {
            throw new BusinessException(400, "Lý do đóng phiếu không thu tiền không được để trống.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "phieu_goi_mon",
            maBanGhi: req.MaPhieu,
            hanhDong: "DONG_PHIEU_KHONG_THU_TIEN",
            action: () => _thuNganDao.DongPhieuKhongThuTienAsync(userContext, req, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<List<DoanhThuNgayDto>> ThongKeDoanhThuAsync(
        DbUserContext userContext,
        DateTimeOffset? tuNgay = null,
        DateTimeOffset? denNgay = null,
        CancellationToken cancellationToken = default)
    {
        var den = denNgay ?? DateTimeOffset.UtcNow;
        var tu = tuNgay ?? den.AddDays(-7);

        if (tu > den)
        {
            throw new BusinessException(400, "Thời gian bắt đầu không được lớn hơn thời gian kết thúc.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "hoa_don",
            maBanGhi: null,
            hanhDong: "THONG_KE_DOANH_THU",
            action: () => _thuNganDao.ThongKeDoanhThuAsync(userContext, tu, den, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<List<TopMonBanChayDto>> GetTopMonBanChayAsync(
        DbUserContext userContext,
        int top = 10,
        CancellationToken cancellationToken = default)
    {
        if (top <= 0 || top > 100)
        {
            throw new BusinessException(400, "Tham số top món bán chạy phải nằm trong khoảng 1 đến 100.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "vw_top_mon_ban_chay",
            maBanGhi: null,
            hanhDong: "XEM_TOP_MON_BAN_CHAY",
            action: () => _thuNganDao.GetTopMonBanChayAsync(userContext, top, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<List<BaoCaoHaoHutDto>> GetBaoCaoHaoHutAsync(
        DbUserContext userContext,
        CancellationToken cancellationToken = default)
    {
        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "vw_bao_cao_hao_hut_theo_ly_do",
            maBanGhi: null,
            hanhDong: "XEM_BAO_CAO_HAO_HUT",
            action: () => _thuNganDao.GetBaoCaoHaoHutAsync(userContext, cancellationToken),
            cancellationToken: cancellationToken);
    }

    public Task<List<NhatKyThaoTacDto>> GetNhatKyThaoTacAsync(
        DbUserContext userContext,
        string? bangTacDong = null,
        string? trangThaiKetQua = null,
        DateTimeOffset? tuNgay = null,
        DateTimeOffset? denNgay = null,
        int limit = 100,
        CancellationToken cancellationToken = default)
    {
        if (tuNgay.HasValue && denNgay.HasValue && tuNgay.Value > denNgay.Value)
        {
            throw new BusinessException(400, "Thời gian bắt đầu không được lớn hơn thời gian kết thúc.");
        }

        if (limit <= 0 || limit > 500)
        {
            throw new BusinessException(400, "Số lượng bản ghi nhật ký tối đa phải nằm trong khoảng 1 đến 500.");
        }

        return ExecuteWithAuditAsync(
            userContext,
            bangTacDong: "nhat_ky_thao_tac",
            maBanGhi: null,
            hanhDong: "TRA_CUU_NHAT_KY",
            action: () => _thuNganDao.GetNhatKyThaoTacAsync(
                userContext, bangTacDong, trangThaiKetQua, tuNgay, denNgay, limit, cancellationToken),
            cancellationToken: cancellationToken);
    }
}