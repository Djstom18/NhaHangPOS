using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using NhaHang.BUS.Services;
using NhaHang.DAO;

namespace NhaHang.BUS;

public static class DependencyInjection
{
    /// <summary>
    /// Chuỗi đăng ký DI sạch 100%: API -> BUS (AddBusLayer) -> DAO (AddDaoLayer).
    /// </summary>
    public static IServiceCollection AddBusLayer(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        services.AddDaoLayer(configuration);

        services.AddScoped<AuthBus>();
        services.AddScoped<BepBus>();

        services.AddScoped<ThuNganBus>();
        services.AddScoped<PosBus>();
        services.AddScoped<DanhMucBus>();
        return services;
    }
}
