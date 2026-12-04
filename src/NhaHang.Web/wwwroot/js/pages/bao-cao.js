import { ApiClient, showToast } from "../core/api-client.js?v=20261204d";

function escapeHtml(str) {
    if (str === null || str === undefined) return "";
    return String(str)
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;")
        .replace(/"/g, "&quot;")
        .replace(/'/g, "&#39;");
}

function formatVnd(amount) {
    return `${new Intl.NumberFormat("vi-VN").format(Number(amount || 0))} đ`;
}

function formatDateInput(date) {
    const y = date.getFullYear();
    const m = String(date.getMonth() + 1).padStart(2, "0");
    const d = String(date.getDate()).padStart(2, "0");
    return `${y}-${m}-${d}`;
}

function formatDateDisplay(val) {
    if (!val) return "";
    const d = new Date(val);
    if (Number.isNaN(d.getTime())) return escapeHtml(String(val));
    return d.toLocaleDateString("vi-VN");
}

function formatDateTimeDisplay(val) {
    if (!val) return "";
    const d = new Date(val);
    if (Number.isNaN(d.getTime())) return escapeHtml(String(val));
    return d.toLocaleString("vi-VN", {
        day: "2-digit",
        month: "2-digit",
        year: "numeric",
        hour: "2-digit",
        minute: "2-digit",
        second: "2-digit"
    });
}

// Tự động khớp tên thuộc tính số từ DTO C# trả về
function pickNumber(obj, exactKeys = [], keySubstrings = []) {
    if (!obj || typeof obj !== "object") return 0;
    for (const k of exactKeys) {
        if (obj[k] !== undefined && obj[k] !== null) {
            return Number(obj[k]);
        }
    }
    const entries = Object.entries(obj);
    for (const sub of keySubstrings) {
        const lowerSub = sub.toLowerCase();
        const found = entries.find(([k, v]) => typeof v === "number" && k.toLowerCase().includes(lowerSub));
        if (found) return Number(found[1]);
    }
    return 0;
}

function renderLyDoBadge(maLyDo) {
    if (!maLyDo) return `<span style="color:#94a3b8;">—</span>`;
    switch (maLyDo) {
        case "SAI_MON":
        case "MON_LOI":
            return `<span class="badge badge-cancel">${escapeHtml(maLyDo)}</span>`;
        case "QUAN_TANG":
            return `<span class="badge badge-takeaway">${escapeHtml(maLyDo)}</span>`;
        case "KHACH_BO_VE":
            return `<span class="badge badge-cooking">${escapeHtml(maLyDo)}</span>`;
        default:
            return `<span class="badge badge-paid">${escapeHtml(maLyDo)}</span>`;
    }
}

function formatRoleLabel(vaiTro) {
    switch (vaiTro) {
        case "PHUC_VU": return "Phục vụ";
        case "BEP": return "Bếp";
        case "THU_NGAN": return "Thu ngân";
        case "QUAN_LY": return "Quản lý";
        default: return vaiTro || "";
    }
}

export function renderBaoCaoPage(container, session) {
    const today = new Date();
    const ninetyDaysAgo = new Date();
    ninetyDaysAgo.setDate(today.getDate() - 90);

    container.innerHTML = `
        <div class="form-stack">
            <!-- THANH BỘ LỌC THỜI GIAN -->
            <section class="card">
                <div style="display:flex;justify-content:space-between;align-items:end;flex-wrap:wrap;gap:12px;">
                    <div>
                        <h2 style="font-size:18px;color:#0f172a;">Dashboard Doanh thu, Hao hụt & Nhật ký kiểm toán</h2>
                        <p style="font-size:13px;color:#64748b;">
                            Đang đăng nhập: <strong>${escapeHtml(session.hoTen)}</strong> (${escapeHtml(formatRoleLabel(session.vaiTro))})
                        </p>
                    </div>
                    <div style="display:flex;align-items:end;gap:10px;flex-wrap:wrap;">
                        <div class="form-group">
                            <label for="bc-tu-ngay">Từ ngày</label>
                            <input id="bc-tu-ngay" type="date" value="${formatDateInput(ninetyDaysAgo)}" />
                        </div>
                        <div class="form-group">
                            <label for="bc-den-ngay">Đến ngày</label>
                            <input id="bc-den-ngay" type="date" value="${formatDateInput(today)}" />
                        </div>
                        <button type="button" id="btn-tai-bao-cao" class="btn btn-primary">
                            Xem báo cáo
                        </button>
                    </div>
                </div>
            </section>

            <!-- 4 THẺ KPI TỔNG HỢP -->
            <div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:14px;">
                <div class="card">
                    <div style="font-size:13px;color:#64748b;">Tổng doanh thu thực thu</div>
                    <div id="kpi-doanh-thu" style="font-size:22px;font-weight:800;color:var(--primary);margin-top:4px;">0 đ</div>
                </div>
                <div class="card">
                    <div style="font-size:13px;color:#64748b;">Tổng số hóa đơn đã xuất</div>
                    <div id="kpi-so-hd" style="font-size:22px;font-weight:800;color:#0f172a;margin-top:4px;">0</div>
                </div>
                <div class="card">
                    <div style="font-size:13px;color:#64748b;">Tổng thuế VAT đã thu</div>
                    <div id="kpi-vat" style="font-size:22px;font-weight:800;color:#16a34a;margin-top:4px;">0 đ</div>
                </div>
                <div class="card">
                    <div style="font-size:13px;color:#64748b;">Tổng giá trị hủy hao hụt</div>
                    <div id="kpi-hao-hut" style="font-size:22px;font-weight:800;color:#dc2626;margin-top:4px;">0 đ</div>
                </div>
            </div>

            <!-- HÀNG 2: DOANH THU THEO NGÀY + TOP MÓN BÁN CHẠY -->
            <div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(460px,1fr));gap:16px;">
                <section class="card">
                    <div class="section-header">
                        <h3>1. Doanh thu theo ngày</h3>
                    </div>
                    <div id="box-doanh-thu" style="max-height:340px;overflow:auto;">
                        <p style="color:#64748b;font-size:13px;">Đang tải dữ liệu...</p>
                    </div>
                </section>

                <section class="card">
                    <div class="section-header">
                        <h3>2. Top 10 món bán chạy</h3>
                    </div>
                    <div id="box-top-mon" style="max-height:340px;overflow:auto;">
                        <p style="color:#64748b;font-size:13px;">Đang tải dữ liệu...</p>
                    </div>
                </section>
            </div>

            <!-- HÀNG 3: BÁO CÁO HAO HỤT THEO MÃ LÝ DO -->
            <section class="card">
                <div class="section-header">
                    <h3>3. Báo cáo hủy hao hụt theo lý do</h3>
                </div>
                <div id="box-hao-hut" style="overflow-x:auto;">
                    <p style="color:#64748b;font-size:13px;">Đang tải dữ liệu...</p>
                </div>
            </section>

            <!-- HÀNG 4: TRA CỨU NHẬT KÝ THAO TÁC -->
            <section class="card">
                <div class="section-header" style="flex-wrap:wrap;">
                    <h3>4. Nhật ký thao tác hệ thống</h3>
                    <div style="display:flex;gap:8px;flex-wrap:wrap;">
                        <select id="nk-trang-thai" style="padding:6px 10px;border:1px solid var(--border);border-radius:8px;font-size:13px;">
                            <option value="">Tất cả trạng thái</option>
                            <option value="THANH_CONG">Thành công</option>
                            <option value="THAT_BAI">Thất bại (Bị chặn / Sai PIN)</option>
                        </select>
                        <button type="button" id="btn-tai-nhat-ky" class="btn btn-outline btn-sm">Lọc nhật ký</button>
                    </div>
                </div>
                <div id="box-nhat-ky" style="max-height:420px;overflow:auto;">
                    <p style="color:#64748b;font-size:13px;">Đang tải nhật ký thao tác...</p>
                </div>
            </section>
        </div>
    `;

    const inpTuNgay = container.querySelector("#bc-tu-ngay");
    const inpDenNgay = container.querySelector("#bc-den-ngay");
    const selNkTrangThai = container.querySelector("#nk-trang-thai");

    const kpiDoanhThu = container.querySelector("#kpi-doanh-thu");
    const kpiSoHd = container.querySelector("#kpi-so-hd");
    const kpiVat = container.querySelector("#kpi-vat");
    const kpiHaoHut = container.querySelector("#kpi-hao-hut");

    const boxDoanhThu = container.querySelector("#box-doanh-thu");
    const boxTopMon = container.querySelector("#box-top-mon");
    const boxHaoHut = container.querySelector("#box-hao-hut");
    const boxNhatKy = container.querySelector("#box-nhat-ky");

    async function loadDoanhThu(tuNgay, denNgay) {
        try {
            const tuParam = tuNgay ? `${tuNgay}T00:00:00+07:00` : "";
            const denParam = denNgay ? `${denNgay}T23:59:59+07:00` : "";
            const query = `?tuNgay=${encodeURIComponent(tuParam)}&denNgay=${encodeURIComponent(denParam)}`;
            const rows = await ApiClient.get(`/api/ThuNgan/bao-cao/doanh-thu${query}`);
            const list = Array.isArray(rows) ? rows : [];

            let sumDoanhThu = 0;
            let sumSoHd = 0;
            let sumVat = 0;

            list.forEach(r => {
                sumDoanhThu += pickNumber(r, ["doanhThuThucThu", "doanhThu", "tongDoanhThu", "thanhTien"]);
                sumSoHd += pickNumber(r, ["soHoaDon", "soLuongHoaDon"], ["hoadon", "sohd"]);
                sumVat += pickNumber(r, ["tongThueVat", "tongVat", "tienThueVat", "thueVat"], ["vat"]);
            });

            kpiDoanhThu.textContent = formatVnd(sumDoanhThu);
            kpiSoHd.textContent = new Intl.NumberFormat("vi-VN").format(sumSoHd);
            kpiVat.textContent = formatVnd(sumVat);

            if (list.length === 0) {
                boxDoanhThu.innerHTML = `<p style="color:#64748b;font-size:13px;">Không có dữ liệu doanh thu trong khoảng thời gian đã chọn.</p>`;
                return;
            }

            boxDoanhThu.innerHTML = `
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Ngày</th>
                            <th class="text-center">Số HĐ</th>
                            <th class="text-right">Tiền hàng</th>
                            <th class="text-right">Giảm giá</th>
                            <th class="text-right">VAT</th>
                            <th class="text-right">Thực thu</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${list.map(r => {
                const ngay = r.ngay ?? r.ngayLap ?? r.thoiGian;
                const soHd = pickNumber(r, ["soHoaDon", "soLuongHoaDon"], ["hoadon", "sohd"]);
                const tienHang = pickNumber(r, ["tongTienHang", "tienHang"], ["tienhang"]);
                const giamGia = pickNumber(r, ["tongGiamGia", "giamGia"], ["giamgia"]);
                const vat = pickNumber(r, ["tongThueVat", "tongVat", "tienThueVat", "thueVat"], ["vat"]);
                const thucThu = pickNumber(r, ["doanhThuThucThu", "doanhThu", "tongDoanhThu", "thanhTien"]);
                return `
                                <tr>
                                    <td><strong>${formatDateDisplay(ngay)}</strong></td>
                                    <td class="text-center">${soHd}</td>
                                    <td class="text-right">${formatVnd(tienHang)}</td>
                                    <td class="text-right">${formatVnd(giamGia)}</td>
                                    <td class="text-right">${formatVnd(vat)}</td>
                                    <td class="text-right" style="color:var(--primary);font-weight:700;">${formatVnd(thucThu)}</td>
                                </tr>
                            `;
            }).join("")}
                    </tbody>
                </table>
            `;
        } catch {
            boxDoanhThu.innerHTML = `<p style="color:#dc2626;font-size:13px;">Không tải được báo cáo doanh thu.</p>`;
        }
    }

    async function loadTopMon(tuNgay, denNgay) {
        try {
            const query = `?tuNgay=${encodeURIComponent(tuNgay)}&denNgay=${encodeURIComponent(denNgay)}&top=10`;
            const rows = await ApiClient.get(`/api/ThuNgan/bao-cao/top-mon${query}`);
            const list = Array.isArray(rows) ? rows : [];

            if (list.length === 0) {
                boxTopMon.innerHTML = `<p style="color:#64748b;font-size:13px;">Chưa có dữ liệu món bán chạy.</p>`;
                return;
            }

            boxTopMon.innerHTML = `
                <table class="data-table">
                    <thead>
                        <tr>
                            <th class="text-center" style="width:45px;">#</th>
                            <th>Tên món</th>
                            <th class="text-center">SL bán</th>
                            <th class="text-right">Doanh thu</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${list.map((r, idx) => {
                const sl = pickNumber(r, ["tongSoLuongBan", "soLuongDaBan", "tongSoLuong", "soLuongBan", "tongSl"], ["soluong", "sl"]);
                const dt = pickNumber(r, ["tongDoanhThu", "doanhThu", "thanhTien"], ["doanhthu"]);
                return `
                                <tr>
                                    <td class="text-center"><strong>${idx + 1}</strong></td>
                                    <td>
                                        <strong>${escapeHtml(r.tenMon)}</strong>
                                        ${r.tenDm ? `<div style="font-size:11.5px;color:#64748b;">${escapeHtml(r.tenDm)}</div>` : ""}
                                    </td>
                                    <td class="text-center"><span class="badge badge-ready">${sl}</span></td>
                                    <td class="text-right"><strong>${formatVnd(dt)}</strong></td>
                                </tr>
                            `;
            }).join("")}
                    </tbody>
                </table>
            `;
        } catch {
            boxTopMon.innerHTML = `<p style="color:#dc2626;font-size:13px;">Không tải được danh sách Top món.</p>`;
        }
    }

    async function loadHaoHut(tuNgay, denNgay) {
        try {
            const query = `?tuNgay=${encodeURIComponent(tuNgay)}&denNgay=${encodeURIComponent(denNgay)}`;
            const rows = await ApiClient.get(`/api/ThuNgan/bao-cao/hao-hut${query}`);
            const list = Array.isArray(rows) ? rows : [];

            let sumHaoHut = 0;
            list.forEach(r => {
                sumHaoHut += pickNumber(r, ["tongGiaTriHaoHut", "giaTriHaoHut", "tongTien"], ["haohut", "giatri"]);
            });
            kpiHaoHut.textContent = formatVnd(sumHaoHut);

            if (list.length === 0) {
                boxHaoHut.innerHTML = `<p style="color:#64748b;font-size:13px;">Chưa ghi nhận dòng hủy hao hụt nào.</p>`;
                return;
            }

            boxHaoHut.innerHTML = `
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Mã lý do</th>
                            <th class="text-center">Số lần hủy</th>
                            <th class="text-center">Tổng số lượng món</th>
                            <th class="text-right">Giá trị thất thoát theo giá bán</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${list.map(r => {
                const soLan = pickNumber(r, ["soLuotHuy", "soLanHuy", "soDongHuy", "soLan", "soDong"], ["luot", "lan", "dong"]);
                const tongSl = pickNumber(r, ["tongSoLuongMon", "tongSoLuong", "soLuong"], ["soluong"]);
                const giaTri = pickNumber(r, ["tongGiaTriHaoHut", "giaTriHaoHut", "tongTien"], ["haohut", "giatri"]);
                return `
                                <tr>
                                    <td>${renderLyDoBadge(r.maLyDo)}</td>
                                    <td class="text-center">${soLan}</td>
                                    <td class="text-center">${tongSl}</td>
                                    <td class="text-right" style="color:#dc2626;font-weight:700;">${formatVnd(giaTri)}</td>
                                </tr>
                            `;
            }).join("")}
                    </tbody>
                </table>
            `;
        } catch {
            boxHaoHut.innerHTML = `<p style="color:#dc2626;font-size:13px;">Không tải được báo cáo hao hụt.</p>`;
        }
    }

    async function loadNhatKy() {
        try {
            const trangThai = selNkTrangThai.value;
            const params = new URLSearchParams({ limit: "50" });
            if (trangThai) params.set("trangThaiKetQua", trangThai);

            const rows = await ApiClient.get(`/api/ThuNgan/nhat-ky?${params.toString()}`);
            const list = Array.isArray(rows) ? rows : [];

            if (list.length === 0) {
                boxNhatKy.innerHTML = `<p style="color:#64748b;font-size:13px;">Không có bản ghi nhật ký phù hợp.</p>`;
                return;
            }

            boxNhatKy.innerHTML = `
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Thời gian</th>
                            <th>Bảng / Bản ghi</th>
                            <th>Hành động</th>
                            <th>Kết quả</th>
                            <th>Vai trò thực thi</th>
                            <th>Lý do & Chi tiết</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${list.map(r => {
                const isFail = r.trangThaiKetQua === "THAT_BAI";
                const badgeKq = isFail
                    ? `<span class="badge badge-cancel">THAT_BAI</span>`
                    : `<span class="badge badge-ready">THANH_CONG</span>`;
                return `
                                <tr>
                                    <td style="white-space:nowrap;font-size:12.5px;">${formatDateTimeDisplay(r.thoiGian)}</td>
                                    <td><code>${escapeHtml(r.bangTacDong)}</code> ${r.maBanGhi ? `#${r.maBanGhi}` : ""}</td>
                                    <td><strong>${escapeHtml(r.hanhDong)}</strong></td>
                                    <td>${badgeKq}</td>
                                    <td><code>${escapeHtml(r.dbUser)}</code></td>
                                    <td style="font-size:12.5px;">
                                        ${r.maLyDo ? `${renderLyDoBadge(r.maLyDo)} ` : ""}
                                        ${escapeHtml(r.chiTiet || "")}
                                    </td>
                                </tr>
                            `;
            }).join("")}
                    </tbody>
                </table>
            `;
        } catch {
            boxNhatKy.innerHTML = `<p style="color:#dc2626;font-size:13px;">Không tải được nhật ký thao tác.</p>`;
        }
    }

    async function reloadAll() {
        const tuNgay = inpTuNgay.value;
        const denNgay = inpDenNgay.value;
        if (tuNgay && denNgay && tuNgay > denNgay) {
            showToast("Từ ngày không được lớn hơn Đến ngày.", "error");
            return;
        }
        await Promise.all([
            loadDoanhThu(tuNgay, denNgay),
            loadTopMon(tuNgay, denNgay),
            loadHaoHut(tuNgay, denNgay),
            loadNhatKy()
        ]);
    }

    container.querySelector("#btn-tai-bao-cao").addEventListener("click", reloadAll);
    container.querySelector("#btn-tai-nhat-ky").addEventListener("click", loadNhatKy);
    selNkTrangThai.addEventListener("change", loadNhatKy);

    reloadAll();
}