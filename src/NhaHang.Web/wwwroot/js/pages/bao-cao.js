export function renderBaoCaoPage(container, session) {
    container.innerHTML = `
        <div class="placeholder-box">
            <h2>Dashboard Doanh thu, Top món, Hao hụt & Nhật ký (TV3)</h2>
            <p>Đang đăng nhập: <strong>${session.hoTen}</strong> (${session.vaiTro}). Khu vực dành riêng cho TV3 ráp UI Báo cáo Quản lý & Tra cứu Audit Log.</p>
        </div>
    `;
}