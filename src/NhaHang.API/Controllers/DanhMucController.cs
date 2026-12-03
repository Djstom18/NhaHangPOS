using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using NhaHang.API.Helpers;
using NhaHang.BUS.Services;
using NhaHang.Models.DTOs;

namespace NhaHang.API.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public class DanhMucController : ControllerBase
{
    private readonly DanhMucBus _danhMucBus;

    public DanhMucController(DanhMucBus danhMucBus)
    {
        _danhMucBus = danhMucBus;
    }

    // ==================== DANH MỤC ====================
    [HttpGet("loai")]
    public async Task<ActionResult<List<DanhMucDto>>> GetDanhMucs(
        [FromQuery] bool chiLayDangHoatDong = false,
        CancellationToken cancellationToken = default)
    {
        var userContext = User.ToDbUserContext();
        var items = await _danhMucBus.GetDanhMucsAsync(userContext, chiLayDangHoatDong, cancellationToken);
        return Ok(items);
    }

    [HttpPost("loai")]
    public async Task<ActionResult<DanhMucDto>> CreateDanhMuc(
        [FromBody] CreateDanhMucRequest req,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var created = await _danhMucBus.CreateDanhMucAsync(userContext, req, cancellationToken);
        return Ok(created);
    }

    [HttpPut("loai/{maDm:int}")]
    public async Task<ActionResult<DanhMucDto>> UpdateDanhMuc(
        int maDm,
        [FromBody] UpdateDanhMucRequest req,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var updated = await _danhMucBus.UpdateDanhMucAsync(userContext, maDm, req, cancellationToken);
        return Ok(updated);
    }

    [HttpDelete("loai/{maDm:int}")]
    public async Task<ActionResult<PosThaoTacResponse>> DeleteDanhMuc(
        int maDm,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        await _danhMucBus.SoftDeleteDanhMucAsync(userContext, maDm, cancellationToken);
        return Ok(new PosThaoTacResponse($"Đã ngừng kích hoạt danh mục #{maDm}.", maDm));
    }

    // ==================== MÓN ĂN ====================
    [HttpGet("mon-an")]
    public async Task<ActionResult<List<MonAnDto>>> GetMonAns(
        [FromQuery] int? maDm = null,
        CancellationToken cancellationToken = default)
    {
        var userContext = User.ToDbUserContext();
        var items = await _danhMucBus.GetMonAnsAsync(userContext, maDm, cancellationToken);
        return Ok(items);
    }

    [HttpPost("mon-an")]
    public async Task<ActionResult<MonAnDto>> CreateMonAn(
        [FromBody] CreateMonAnRequest req,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var created = await _danhMucBus.CreateMonAnAsync(userContext, req, cancellationToken);
        return Ok(created);
    }

    [HttpPut("mon-an/{maMon:int}")]
    public async Task<ActionResult<MonAnDto>> UpdateMonAn(
        int maMon,
        [FromBody] UpdateMonAnRequest req,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var updated = await _danhMucBus.UpdateMonAnAsync(userContext, maMon, req, cancellationToken);
        return Ok(updated);
    }

    [HttpDelete("mon-an/{maMon:int}")]
    public async Task<ActionResult<PosThaoTacResponse>> DeleteMonAn(
        int maMon,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        await _danhMucBus.SoftDeleteMonAnAsync(userContext, maMon, cancellationToken);
        return Ok(new PosThaoTacResponse($"Đã chuyển món #{maMon} sang trạng thái NGUNG_BAN.", maMon));
    }

    // ==================== BÀN ====================
    [HttpGet("ban")]
    public async Task<ActionResult<List<BanDto>>> GetBans(CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var items = await _danhMucBus.GetBansAsync(userContext, cancellationToken);
        return Ok(items);
    }

    [HttpPost("ban")]
    public async Task<ActionResult<BanDto>> CreateBan(
        [FromBody] CreateBanRequest req,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var created = await _danhMucBus.CreateBanAsync(userContext, req, cancellationToken);
        return Ok(created);
    }

    [HttpPut("ban/{maBan:int}")]
    public async Task<ActionResult<BanDto>> UpdateBan(
        int maBan,
        [FromBody] UpdateBanRequest req,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var updated = await _danhMucBus.UpdateBanAsync(userContext, maBan, req, cancellationToken);
        return Ok(updated);
    }

    [HttpDelete("ban/{maBan:int}")]
    public async Task<ActionResult<PosThaoTacResponse>> DeleteBan(
        int maBan,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        await _danhMucBus.SoftDeleteBanAsync(userContext, maBan, cancellationToken);
        return Ok(new PosThaoTacResponse($"Đã ngừng kích hoạt bàn #{maBan}.", maBan));
    }

    // ==================== NHÂN VIÊN ====================
    [HttpGet("nhan-vien")]
    public async Task<ActionResult<List<NhanVienDto>>> GetNhanViens(CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var items = await _danhMucBus.GetNhanViensAsync(userContext, cancellationToken);
        return Ok(items);
    }

    [HttpPost("nhan-vien")]
    public async Task<ActionResult<NhanVienDto>> CreateNhanVien(
        [FromBody] CreateNhanVienRequest req,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var created = await _danhMucBus.CreateNhanVienAsync(userContext, req, cancellationToken);
        return Ok(created);
    }

    [HttpPut("nhan-vien/{maNv:int}")]
    public async Task<ActionResult<NhanVienDto>> UpdateNhanVien(
        int maNv,
        [FromBody] UpdateNhanVienRequest req,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var updated = await _danhMucBus.UpdateNhanVienAsync(userContext, maNv, req, cancellationToken);
        return Ok(updated);
    }

    [HttpDelete("nhan-vien/{maNv:int}")]
    public async Task<ActionResult<PosThaoTacResponse>> DeleteNhanVien(
        int maNv,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        await _danhMucBus.SoftDeleteNhanVienAsync(userContext, maNv, cancellationToken);
        return Ok(new PosThaoTacResponse($"Đã khóa tài khoản nhân viên #{maNv}.", maNv));
    }
}