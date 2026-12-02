using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using NhaHang.API.Helpers;
using NhaHang.BUS.Services;
using NhaHang.Models.DTOs;

namespace NhaHang.API.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public class BepController : ControllerBase
{
    private readonly BepBus _bepBus;

    public BepController(BepBus bepBus)
    {
        _bepBus = bepBus;
    }

    [HttpGet("whoami")]
    public async Task<ActionResult<WhoAmIResponse>> WhoAmI(CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var result = await _bepBus.WhoAmIAsync(userContext, cancellationToken);
        return Ok(result);
    }

    [HttpGet("man-hinh-bep")]
    public async Task<ActionResult<List<ManHinhBepItemDto>>> GetManHinhBep(
        [FromQuery] string? trangThai = null,
        CancellationToken cancellationToken = default)
    {
        var userContext = User.ToDbUserContext();
        var items = await _bepBus.GetManHinhBepAsync(userContext, trangThai, cancellationToken);
        return Ok(items);
    }

    [HttpPut("nhan-nau/{maCt:int}")]
    public async Task<ActionResult<ThaoTacThanhCongResponse>> NhanNau(
        int maCt,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        await _bepBus.NhanNauAsync(userContext, maCt, cancellationToken);
        return Ok(new ThaoTacThanhCongResponse("Bếp đã nhận nấu món thành công.", maCt));
    }

    [HttpPut("hoan-thanh/{maCt:int}")]
    public async Task<ActionResult<ThaoTacThanhCongResponse>> HoanThanh(
        int maCt,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        await _bepBus.HoanThanhMonAsync(userContext, maCt, cancellationToken);
        return Ok(new ThaoTacThanhCongResponse("Bếp đã hoàn thành món thành công.", maCt));
    }

    [HttpPost("huy-ngoai-le/{maCt:int}")]
    public async Task<ActionResult<ThaoTacThanhCongResponse>> HuyNgoaiLe(
        int maCt,
        [FromBody] HuyMonNgoaiLeRequest req,
        CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        await _bepBus.HuyMonNgoaiLeAsync(userContext, maCt, req, cancellationToken);
        return Ok(new ThaoTacThanhCongResponse("Đã hủy món ngoại lệ thành công.", maCt));
    }
}
