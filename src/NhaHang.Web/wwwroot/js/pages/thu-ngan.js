export function renderThuNganPage(container, session) {
    container.innerHTML = `
        <div class="placeholder-box">
            <h2>Quầy Thu ngân & Tách hóa đơn Split Bill 1–N (TV3)</h2>
            <p>Đang đăng nhập: <strong>${session.hoTen}</strong> (${session.vaiTro}). Khu vực dành riêng cho TV3 ráp UI Xem tạm tính, Split Bill 1–N & Đóng phiếu 0đ.</p>
        </div>
    `;
}