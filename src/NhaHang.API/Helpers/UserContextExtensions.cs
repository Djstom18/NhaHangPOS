using System.Security.Claims;
using NhaHang.Models.Common;

namespace NhaHang.API.Helpers;

public static class UserContextExtensions
{
    public static DbUserContext ToDbUserContext(this ClaimsPrincipal user)
    {
        var maNvRaw = user.FindFirstValue("ma_nv") ?? user.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!int.TryParse(maNvRaw, out var maNv))
        {
            throw new BusinessException(401, "Token không chứa thông tin mã nhân viên hợp lệ.");
        }

        var hoTen = user.FindFirstValue("ho_ten") ?? user.FindFirstValue(ClaimTypes.Name) ?? string.Empty;
        var vaiTro = user.FindFirstValue("vai_tro") ?? user.FindFirstValue(ClaimTypes.Role) ?? string.Empty;
        var dbRole = user.FindFirstValue("db_role") ?? DbUserContext.MapVaiTroToDbRole(vaiTro);

        return new DbUserContext
        {
            MaNv = maNv,
            HoTen = hoTen,
            VaiTro = vaiTro,
            DbRole = DbUserContext.ValidateDbRole(dbRole)
        };
    }
}
