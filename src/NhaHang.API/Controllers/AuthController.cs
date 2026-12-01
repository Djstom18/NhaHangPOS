using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using NhaHang.BUS.Services;
using NhaHang.Models.DTOs;

namespace NhaHang.API.Controllers;

[ApiController]
[Route("api/[controller]")]
public class AuthController : ControllerBase
{
    private readonly AuthBus _authBus;

    public AuthController(AuthBus authBus)
    {
        _authBus = authBus;
    }

    [AllowAnonymous]
    [HttpPost("login")]
    public async Task<ActionResult<LoginResponse>> Login(
        [FromBody] LoginRequest request,
        CancellationToken cancellationToken)
    {
        var response = await _authBus.LoginAsync(request, cancellationToken);
        return Ok(response);
    }
}
