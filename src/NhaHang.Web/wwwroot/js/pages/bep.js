import { ApiClient, showToast } from "../core/api-client.js";

export function renderBepPage(container, session) {
    container.innerHTML = `
        <div class="placeholder-box">
            <h2>Màn hình Bếp KDS & Hủy ngoại lệ PIN (Leader TV2)</h2>
            <p>Đang đăng nhập: <strong>${session.hoTen}</strong> (${session.vaiTro}). Khu vực dành riêng cho TV2 ráp UI Bếp (vw_man_hinh_bep) & Modal PIN hủy ngoại lệ.</p>
            <button id="btn-test-bep-whoami" class="btn btn-primary">Kiểm tra kết nối API Bếp (/api/Bep/whoami)</button>
            <pre id="bep-whoami-out" style="margin-top:16px;text-align:left;background:#0f172a;color:#38bdf8;padding:12px;border-radius:8px;display:none;"></pre>
        </div>
    `;

    container.querySelector("#btn-test-bep-whoami").addEventListener("click", async () => {
        const res = await ApiClient.get("/api/Bep/whoami");
        const pre = container.querySelector("#bep-whoami-out");
        pre.style.display = "block";
        pre.textContent = JSON.stringify(res, null, 2);
        showToast("Kết nối API Bếp & PostgreSQL SET LOCAL ROLE thành công!", "success");
    });
}