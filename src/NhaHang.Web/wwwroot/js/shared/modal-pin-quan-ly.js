const DEFAULT_LY_DO_OPTIONS = [
    { value: "SAI_MON", label: "Sai món" },
    { value: "MON_LOI", label: "Món lỗi chế biến" },
    { value: "KHACH_DOI_Y", label: "Khách đổi ý" },
    { value: "KHACH_BO_VE", label: "Khách bỏ về" },
    { value: "QUAN_TANG", label: "Quán tặng" }
];

function escapeHtml(value) {
    if (value === null || value === undefined) return "";
    return String(value)
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;")
        .replace(/"/g, "&quot;")
        .replace(/'/g, "&#39;");
}

function formatErrorMessage(err) {
    if (!err) return "Xác thực PIN thất bại. Vui lòng thử lại.";
    const tags = [];
    if (err.statusCode) tags.push(`HTTP ${err.statusCode}`);
    if (err.sqlState) tags.push(`SQLSTATE ${err.sqlState}`);
    const prefix = tags.length > 0 ? `[${tags.join(" | ")}] ` : "";
    return `${prefix}${err.message || "Xác thực PIN thất bại."}`;
}

export function openModalPinQuanLy({
    title = "Xác thực PIN Quản lý",
    description = "Nhập mã nhân viên Quản lý và mã PIN để phê duyệt thao tác.",
    defaultMaNvDuyet = 4,
    requireLyDo = false,
    requireGhiChu = false,
    submitLabel = "Xác nhận duyệt",
    lyDoOptions = DEFAULT_LY_DO_OPTIONS,
    onSubmit = null
} = {}) {
    return new Promise((resolve) => {
        const backdrop = document.createElement("div");
        backdrop.className = "modal-backdrop";
        backdrop.setAttribute("role", "dialog");
        backdrop.setAttribute("aria-modal", "true");

        const lyDoHtml = requireLyDo ? `
            <div class="form-group">
                <label for="pin-ly-do">Mã lý do chuẩn hóa</label>
                <select id="pin-ly-do" required>
                    ${lyDoOptions.map(o => `<option value="${escapeHtml(o.value)}">${escapeHtml(o.label)}</option>`).join("")}
                </select>
            </div>
        ` : "";

        backdrop.innerHTML = `
            <div class="modal-card modal-pin-card">
                <div class="modal-header-row">
                    <h3>${escapeHtml(title)}</h3>
                    <button type="button" id="btn-pin-close-x" class="modal-close-btn" aria-label="Đóng">&times;</button>
                </div>
                <p class="modal-desc">${escapeHtml(description)}</p>
                <div id="pin-modal-error" class="modal-error-box" style="display:none;" role="alert"></div>
                <form id="form-pin-ql" class="form-stack" novalidate>
                    <div class="form-group">
                        <label for="pin-ma-nv">Mã NV Quản lý duyệt (gợi ý: 4 — Quản lý Chi)</label>
                        <input id="pin-ma-nv" type="number" min="1" step="1" value="${escapeHtml(defaultMaNvDuyet)}" required />
                    </div>
                    <div class="form-group">
                        <label for="pin-code">Mã PIN Quản lý</label>
                        <input id="pin-code" type="password" autocomplete="off" placeholder="Nhập mã PIN Quản lý..." required />
                    </div>
                    ${lyDoHtml}
                    <div class="form-group">
                        <label for="pin-ghi-chu">Ghi chú lý do${requireGhiChu ? " *" : ""}</label>
                        <input id="pin-ghi-chu" type="text" placeholder="Nhập ghi chú chi tiết..." ${requireGhiChu ? "required" : ""} />
                    </div>
                    <div class="modal-actions">
                        <button type="button" id="btn-pin-cancel" class="btn btn-outline">Hủy</button>
                        <button type="submit" id="btn-pin-submit" class="btn btn-danger">${escapeHtml(submitLabel)}</button>
                    </div>
                </form>
            </div>
        `;

        document.body.appendChild(backdrop);

        const form = backdrop.querySelector("#form-pin-ql");
        const inputMaNv = backdrop.querySelector("#pin-ma-nv");
        const inputPin = backdrop.querySelector("#pin-code");
        const selectLyDo = backdrop.querySelector("#pin-ly-do");
        const inputGhiChu = backdrop.querySelector("#pin-ghi-chu");
        const errorBox = backdrop.querySelector("#pin-modal-error");
        const btnCancel = backdrop.querySelector("#btn-pin-cancel");
        const btnCloseX = backdrop.querySelector("#btn-pin-close-x");
        const btnSubmit = backdrop.querySelector("#btn-pin-submit");

        let isSubmitting = false;

        const showError = (msg) => {
            errorBox.textContent = msg;
            errorBox.style.display = "block";
        };

        const clearError = () => {
            errorBox.textContent = "";
            errorBox.style.display = "none";
        };

        const setSubmitting = (submitting) => {
            isSubmitting = submitting;
            btnSubmit.disabled = submitting;
            btnCancel.disabled = submitting;
            btnCloseX.disabled = submitting;
            inputMaNv.disabled = submitting;
            inputPin.disabled = submitting;
            if (selectLyDo) selectLyDo.disabled = submitting;
            inputGhiChu.disabled = submitting;
            btnSubmit.textContent = submitting ? "Đang xác thực..." : submitLabel;
        };

        const onKeyDown = (e) => {
            if (e.key === "Escape" && !isSubmitting) {
                close(null);
            }
        };

        const close = (result) => {
            document.removeEventListener("keydown", onKeyDown);
            backdrop.remove();
            resolve(result);
        };

        document.addEventListener("keydown", onKeyDown);
        inputPin.focus();

        btnCancel.addEventListener("click", () => {
            if (!isSubmitting) close(null);
        });
        btnCloseX.addEventListener("click", () => {
            if (!isSubmitting) close(null);
        });
        backdrop.addEventListener("click", (e) => {
            if (e.target === backdrop && !isSubmitting) {
                close(null);
            }
        });

        form.addEventListener("submit", async (e) => {
            e.preventDefault();
            if (isSubmitting) return;
            clearError();

            const maNvDuyet = Number(inputMaNv.value);
            const pin = inputPin.value.trim();
            const maLyDo = requireLyDo && selectLyDo ? selectLyDo.value : null;
            const ghiChu = inputGhiChu.value.trim();

            if (!Number.isInteger(maNvDuyet) || maNvDuyet <= 0) {
                showError("Mã nhân viên Quản lý duyệt phải là số nguyên dương (ví dụ: 4).");
                inputMaNv.focus();
                return;
            }

            if (!pin) {
                showError("Vui lòng nhập mã PIN Quản lý.");
                inputPin.focus();
                return;
            }

            if (requireLyDo && !maLyDo) {
                showError("Vui lòng chọn mã lý do chuẩn hóa.");
                selectLyDo?.focus();
                return;
            }

            if (requireGhiChu && !ghiChu) {
                showError("Vui lòng nhập ghi chú lý do.");
                inputGhiChu.focus();
                return;
            }

            const payload = {
                maNvDuyet,
                pin,
                maLyDo,
                ghiChu
            };

            // Tương thích ngược 100% với caller không truyền onSubmit (VD: thu-ngan.js)
            if (typeof onSubmit !== "function") {
                close(payload);
                return;
            }

            setSubmitting(true);
            try {
                const response = await onSubmit(payload);
                close({ ...payload, response });
            } catch (err) {
                // Giữ nguyên Modal, hiển thị lỗi ngay trong Modal và xóa trống ô PIN để nhập lại
                setSubmitting(false);
                showError(formatErrorMessage(err));
                inputPin.value = "";
                inputPin.focus();
            }
        });
    });
}

export const ModalPinQuanLy = {
    open: openModalPinQuanLy,
    LY_DO_OPTIONS: DEFAULT_LY_DO_OPTIONS
};
