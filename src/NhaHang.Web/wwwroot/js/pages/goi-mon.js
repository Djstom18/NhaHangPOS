export function renderGoiMonPage(container, session) {
    container.innerHTML = `
        <div class="placeholder-box">
            <h2>Phân hệ Bàn & Gọi món (TV1)</h2>
            <p>Đang đăng nhập: <strong>${session.hoTen}</strong> (${session.vaiTro}). Khu vực dành riêng cho TV1 ráp UI Sơ đồ bàn, Gọi món, Điều chỉnh/Hủy thường & Chuyển bàn.</p>
        </div>
    `;
}