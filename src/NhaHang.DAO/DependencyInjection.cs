using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using NhaHang.DAO.Data;
using NhaHang.DAO.Repositories;

namespace NhaHang.DAO;

public static class DependencyInjection
{
    public static IServiceCollection AddDaoLayer(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        var connectionString = configuration.GetConnectionString("DefaultConnection")
            ?? throw new InvalidOperationException("Thiếu cấu hình ConnectionStrings:DefaultConnection.");

        services.AddDbContext<AppDbContext>(options =>
            options.UseNpgsql(connectionString));

        services.AddSingleton<DbTransactionRunner>();
        services.AddScoped<AuditLogDao>();
        services.AddScoped<AuthDao>();
        services.AddScoped<BepDao>();

        services.AddScoped<ThuNganDao>();
        services.AddScoped<PosDao>();
        services.AddScoped<DanhMucDao>();
        return services;
    }
}
