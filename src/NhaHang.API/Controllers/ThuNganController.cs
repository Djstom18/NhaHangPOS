using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using NhaHang.API.Helpers;
using NhaHang.BUS.Services;
using NhaHang.Models.DTOs;

namespace NhaHang.API.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public class ThuNganController : ControllerBase
{
    private readonly ThuNganBus _thuNganBus;

    public ThuNganController(ThuNganBus thuNganBus)
    {
        _thuNganBus = thuNganBus;
    }

    [HttpGet("whoami")]
    public async Task<ActionResult<WhoAmIResponse>> WhoAmI(CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var result = await _thuNganBus.WhoAmIAsync(userContext, cancellationToken);
        return Ok(result);
    }

    [HttpGet("phieu-dang-mo")]
    public async Task<ActionResult<List<PhieuDangMoThuNganDto>>> GetPhieuDangMo(
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var result = await _thuNganBus.GetPhieuDangMoAsync(userContext, cancellationToken);
        return Ok(result);
    }

    [HttpGet("hoa-don")]
    public async Task<ActionResult<List<HoaDonDto>>> GetDanhSachHoaDon(
        [FromQuery] int? maPhieu = null,
        [FromQuery] int limit = 50,
        CancellationToken cancellationToken = default)
    {
        var userContext = User.ToDbUserContext();
        var result = await _thuNganBus.GetDanhSachHoaDonAsync(userContext, maPhieu, limit, cancellationToken);
        return Ok(result);
    }

    [HttpPost("tam-tinh")]
    public async Task<ActionResult<TamTinhDto>> XemTamTinh(
        [FromBody] TamTinhRequest req,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var result = await _thuNganBus.XemTamTinhAsync(userContext, req, cancellationToken);
        return Ok(result);
    }

    [HttpPost("thanh-toan")]
    public async Task<ActionResult<ThanhToanResultDto>> ThanhToanHoaDon(
        [FromBody] ThanhToanHoaDonRequest req,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var result = await _thuNganBus.ThanhToanHoaDonAsync(userContext, req, cancellationToken);
        return Ok(result);
    }

    [HttpPost("dong-phieu-0d")]
    public async Task<ActionResult<ThaoTacThanhCongResponse>> DongPhieuKhongThuTien(
        [FromBody] DongPhieuKhongThuTienRequest req,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        await _thuNganBus.DongPhieuKhongThuTienAsync(userContext, req, cancellationToken);
        return Ok(new ThaoTacThanhCongResponse("Đã đóng phiếu không thu tiền thành công.", req.MaPhieu));
    }

    [HttpGet("bao-cao/doanh-thu")]
    public async Task<ActionResult<List<DoanhThuNgayDto>>> ThongKeDoanhThu(
        [FromQuery] DateTimeOffset? tuNgay = null,
        [FromQuery] DateTimeOffset? denNgay = null,
        CancellationToken cancellationToken = default)
    {
        var userContext = User.ToDbUserContext();
        var result = await _thuNganBus.ThongKeDoanhThuAsync(userContext, tuNgay, denNgay, cancellationToken);
        return Ok(result);
    }

    [HttpGet("bao-cao/top-mon")]
    public async Task<ActionResult<List<TopMonBanChayDto>>> GetTopMonBanChay(
        [FromQuery] int top = 10,
        CancellationToken cancellationToken = default)
    {
        var userContext = User.ToDbUserContext();
        var result = await _thuNganBus.GetTopMonBanChayAsync(userContext, top, cancellationToken);
        return Ok(result);
    }

    [HttpGet("bao-cao/hao-hut")]
    public async Task<ActionResult<List<BaoCaoHaoHutDto>>> GetBaoCaoHaoHut(
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var result = await _thuNganBus.GetBaoCaoHaoHutAsync(userContext, cancellationToken);
        return Ok(result);
    }

    [HttpGet("nhat-ky")]
    public async Task<ActionResult<List<NhatKyThaoTacDto>>> GetNhatKyThaoTac(
        [FromQuery] string? bangTacDong = null,
        [FromQuery] string? trangThaiKetQua = null,
        [FromQuery] DateTimeOffset? tuNgay = null,
        [FromQuery] DateTimeOffset? denNgay = null,
        [FromQuery] int limit = 100,
        CancellationToken cancellationToken = default)
    {
        var userContext = User.ToDbUserContext();
        var result = await _thuNganBus.GetNhatKyThaoTacAsync(
            userContext, bangTacDong, trangThaiKetQua, tuNgay, denNgay, limit, cancellationToken);
        return Ok(result);
    }
}