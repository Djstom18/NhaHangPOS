import { ApiClient, showToast } from "../core/api-client.js?v=20261204d";
import { AuthStore } from "../core/auth-store.js?v=20261204d";

function escapeHtml(value) {
    if (value === null || value === undefined) return "";
    return String(value)
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;")
        .replace(/"/g, "&quot;")
        .replace(/'/g, "&#39;");
}

const SAMPLE_ACCOUNTS = [
    { taiKhoan: "pv_an", hoTen: "Nguyễn Văn An", vaiTro: "PHUC_VU", label: "Phục vụ (pv_an)" },
    { taiKhoan: "bep_cuong", hoTen: "Lê Mạnh Cường", vaiTro: "BEP", label: "Bếp (bep_cuong)" },
    { taiKhoan: "tn_binh", hoTen: "Trần Thị Bình", vaiTro: "THU_NGAN", label: "Thu ngân (tn_binh)" },
    { taiKhoan: "ql_chi", hoTen: "Phạm Minh Chi", vaiTro: "QUAN_LY", label: "Quản lý (ql_chi)" }
];

export function renderLoginPage(container, onLoginSuccess) {
    container.innerHTML = `
        <div class="login-wrapper">
            <div class="login-card">
                <div class="login-header">
                    <h1>NhaHangPOS</h1>
                    <p>Hệ thống quản lý đặt món tại nhà hàng</p>
                </div>

                <form id="login-form" class="form-stack">
                    <div class="form-group">
                        <label for="api-url">Địa chỉ Backend API</label>
                        <input id="api-url" type="text" value="${escapeHtml(AuthStore.getApiBaseUrl())}" required />
                    </div>

                    <div class="form-group">
                        <label for="tai-khoan">Tài khoản</label>
                        <input id="tai-khoan" type="text" placeholder="Nhập tài khoản (VD: bep_cuong)" required />
                    </div>

                    <div class="form-group">
                        <label for="mat-khau">Mật khẩu</label>
                        <input id="mat-khau" type="password" value="123456" required />
                    </div>

                    <button type="submit" id="btn-login" class="btn btn-primary btn-block">
                        Đăng nhập hệ thống
                    </button>
                </form>

                <div class="quick-accounts">
                    <div class="quick-title">Điền nhanh 4 tài khoản mẫu (Mật khẩu: <strong>123456</strong>):</div>
                    <div class="quick-grid">
                        ${SAMPLE_ACCOUNTS.map(acc => `
                            <button type="button" class="btn btn-outline btn-sm btn-quick" data-tk="${acc.taiKhoan}">
                                ${acc.label}
                            </button>
                        `).join("")}
                    </div>
                </div>
            </div>
        </div>
    `;

    const form = container.querySelector("#login-form");
    const inputApiUrl = container.querySelector("#api-url");
    const inputTaiKhoan = container.querySelector("#tai-khoan");
    const inputMatKhau = container.querySelector("#mat-khau");
    const btnLogin = container.querySelector("#btn-login");

    container.querySelectorAll(".btn-quick").forEach(btn => {
        btn.addEventListener("click", () => {
            inputTaiKhoan.value = btn.dataset.tk;
            inputMatKhau.value = "123456";
            inputTaiKhoan.focus();
        });
    });

    form.addEventListener("submit", async (e) => {
        e.preventDefault();
        AuthStore.setApiBaseUrl(inputApiUrl.value);

        btnLogin.disabled = true;
        btnLogin.textContent = "Đang xác thực...";

        try {
            const res = await ApiClient.post(
                "/api/Auth/login",
                {
                    taiKhoan: inputTaiKhoan.value.trim(),
                    matKhau: inputMatKhau.value
                },
                { skipAuth: true }
            );

            const session = AuthStore.setSession(res);
            showToast(`Xin chào ${session.hoTen} (${session.vaiTro})!`, "success");
            onLoginSuccess(session);
        } catch {
            // Lỗi đã được ApiClient hiển thị qua Toast
        } finally {
            btnLogin.disabled = false;
            btnLogin.textContent = "Đăng nhập hệ thống";
        }
    });
}