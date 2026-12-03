using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using NhaHang.API.Helpers;
using NhaHang.BUS.Services;
using NhaHang.Models.DTOs;

namespace NhaHang.API.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public class PosController : ControllerBase
{
    private readonly PosBus _posBus;

    public PosController(PosBus posBus)
    {
        _posBus = posBus;
    }

    [HttpGet("ban")]
    public async Task<ActionResult<List<BanPosDto>>> GetDanhSachBan(CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var items = await _posBus.GetDanhSachBanAsync(userContext, cancellationToken);
        return Ok(items);
    }

    [HttpGet("ban/{maBan:int}/phieu-dang-mo")]
    public async Task<ActionResult<PhieuGoiMonChiTietDto>> GetPhieuDangMoTheoBan(
        int maBan,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var phieu = await _posBus.GetPhieuDangMoTheoBanAsync(userContext, maBan, cancellationToken);
        if (phieu is null)
        {
            return NotFound(new { message = $"Bàn {maBan} hiện chưa có phiếu gọi món đang mở." });
        }

        return Ok(phieu);
    }

    [HttpGet("phieu/{maPhieu:int}")]
    public async Task<ActionResult<PhieuGoiMonChiTietDto>> GetPhieuById(
        int maPhieu,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var phieu = await _posBus.GetPhieuByIdAsync(userContext, maPhieu, cancellationToken);
        if (phieu is null)
        {
            return NotFound(new { message = $"Không tìm thấy phiếu gọi món {maPhieu}." });
        }

        return Ok(phieu);
    }

    [HttpPost("mo-ban")]
    public async Task<ActionResult<MoBanResponse>> MoBan(
        [FromBody] MoBanRequest req,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var maPhieu = await _posBus.MoBanAsync(userContext, req, cancellationToken);
        return Ok(new MoBanResponse($"Mở bàn {req.MaBan} thành công (Phiếu #{maPhieu}).", req.MaBan, maPhieu));
    }

    [HttpPost("goi-mon")]
    public async Task<ActionResult<GoiMonResponse>> GoiMon(
        [FromBody] GoiMonRequest req,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var maCt = await _posBus.GoiMonAsync(userContext, req, cancellationToken);
        return Ok(new GoiMonResponse($"Gọi món thành công (Dòng #{maCt}).", req.MaPhieu, maCt));
    }

    [HttpPut("chi-tiet/{maCt:int}/so-luong")]
    public async Task<ActionResult<PosThaoTacResponse>> DieuChinhSoLuong(
        int maCt,
        [FromBody] DieuChinhSoLuongRequest req,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        await _posBus.DieuChinhSoLuongAsync(userContext, maCt, req, cancellationToken);
        return Ok(new PosThaoTacResponse($"Đã điều chỉnh số lượng dòng #{maCt} thành công.", maCt));
    }

    [HttpPut("chi-tiet/{maCt:int}/huy-thuong")]
    public async Task<ActionResult<PosThaoTacResponse>> HuyMonThuong(
        int maCt,
        [FromBody] HuyMonThuongRequest req,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        await _posBus.HuyMonThuongAsync(userContext, maCt, req, cancellationToken);
        return Ok(new PosThaoTacResponse($"Đã hủy dòng món #{maCt} thành công.", maCt));
    }

    [HttpPost("chuyen-ban")]
    public async Task<ActionResult<PosThaoTacResponse>> ChuyenBan(
        [FromBody] ChuyenBanRequest req,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        await _posBus.ChuyenBanAsync(userContext, req, cancellationToken);
        return Ok(new PosThaoTacResponse(
            $"Đã chuyển phiếu #{req.MaPhieu} từ bàn {req.MaBanNguon} sang bàn {req.MaBanDich}.",
            req.MaPhieu));
    }
}