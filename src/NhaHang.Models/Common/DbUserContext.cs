namespace NhaHang.Models.Common;

public sealed class DbUserContext
{
    private static readonly Dictionary<string, string> RoleWhitelist = new(StringComparer.OrdinalIgnoreCase)
    {
        ["PHUC_VU"] = "role_phucvu",
        ["BEP"] = "role_bep",
        ["THU_NGAN"] = "role_thungan",
        ["QUAN_LY"] = "role_quanly"
    };

    private static readonly HashSet<string> AllowedDbRoles = new(StringComparer.Ordinal)
    {
        "role_phucvu",
        "role_bep",
        "role_thungan",
        "role_quanly"
    };

    public int MaNv { get; init; }
    public string HoTen { get; init; } = string.Empty;
    public string VaiTro { get; init; } = string.Empty;
    public string DbRole { get; init; } = string.Empty;

    public static string MapVaiTroToDbRole(string vaiTro)
    {
        if (string.IsNullOrWhiteSpace(vaiTro) || !RoleWhitelist.TryGetValue(vaiTro.Trim(), out var dbRole))
        {
            throw new BusinessException(403, "Vai trò nhân viên không hợp lệ.", "42501");
        }

        return dbRole;
    }

    public static string ValidateDbRole(string dbRole)
    {
        if (string.IsNullOrWhiteSpace(dbRole) || !AllowedDbRoles.Contains(dbRole))
        {
            throw new BusinessException(403, $"Database role '{dbRole}' không nằm trong whitelist cho phép.", "42501");
        }

        return dbRole;
    }
}
