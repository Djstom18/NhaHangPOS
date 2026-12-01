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
    public async Task<ActionResult<List<ManHinhBepItemDto>>> GetManHinhBep(CancellationToken cancellationToken)
    {
        var userContext = User.ToDbUserContext();
        var items = await _bepBus.GetManHinhBepAsync(userContext, cancellationToken);
        return Ok(items);
    }
}
