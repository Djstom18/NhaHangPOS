export function openModalPinQuanLy({
    title = "Xác thực PIN Quản lý",
    description = "Nhập mã nhân viên Quản lý và mã PIN để phê duyệt thao tác.",
    requireLyDo = false,
    lyDoOptions = [
        { value: "SAI_MON", label: "Sai món (SAI_MON)" },
        { value: "MON_LOI", label: "Món lỗi chế biến (MON_LOI)" },
        { value: "KHACH_BO_VE", label: "Khách bỏ về (KHACH_BO_VE)" },
        { value: "QUAN_TANG", label: "Quán tặng (QUAN_TANG)" }
    ]
} = {}) {
    return new Promise((resolve) => {
        const backdrop = document.createElement("div");
        backdrop.className = "modal-backdrop";

        const lyDoHtml = requireLyDo ? `
            <div class="form-group">
                <label for="pin-ly-do">Lý do chuẩn hóa</label>
                <select id="pin-ly-do">
                    ${lyDoOptions.map(o => `<option value="${o.value}">${o.label}</option>`).join("")}
                </select>
            </div>
        ` : "";

        backdrop.innerHTML = `
            <div class="modal-card">
                <h3 style="margin-bottom:6px;">${title}</h3>
                <p style="font-size:13px;color:#64748b;margin-bottom:14px;">${description}</p>
                <form id="form-pin-ql" class="form-stack">
                    <div class="form-group">
                        <label for="pin-ma-nv">Mã NV Quản lý duyệt (ql_chi = 4)</label>
                        <input id="pin-ma-nv" type="number" min="1" value="4" required />
                    </div>
                    <div class="form-group">
                        <label for="pin-code">Mã PIN Quản lý</label>
                        <input id="pin-code" type="password" placeholder="Nhập PIN (VD: 9999)" required />
                    </div>
                    ${lyDoHtml}
                    <div class="form-group">
                        <label for="pin-ghi-chu">Ghi chú chi tiết</label>
                        <input id="pin-ghi-chu" type="text" placeholder="Nhập ghi chú..." />
                    </div>
                    <div class="modal-actions">
                        <button type="button" id="btn-pin-cancel" class="btn btn-outline">Hủy</button>
                        <button type="submit" class="btn btn-danger">Xác nhận duyệt</button>
                    </div>
                </form>
            </div>
        `;

        document.body.appendChild(backdrop);
        const inputPin = backdrop.querySelector("#pin-code");
        inputPin.focus();

        const close = (result) => {
            backdrop.remove();
            resolve(result);
        };

        backdrop.querySelector("#btn-pin-cancel").addEventListener("click", () => close(null));
        backdrop.querySelector("#form-pin-ql").addEventListener("submit", (e) => {
            e.preventDefault();
            close({
                maNvDuyet: Number(backdrop.querySelector("#pin-ma-nv").value),
                pin: inputPin.value,
                maLyDo: requireLyDo ? backdrop.querySelector("#pin-ly-do").value : null,
                ghiChu: backdrop.querySelector("#pin-ghi-chu").value.trim()
            });
        });
    });
}