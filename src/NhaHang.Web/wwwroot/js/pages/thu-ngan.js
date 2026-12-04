import { ApiClient, showToast } from "../core/api-client.js?v=20261204d";
import { openModalPinQuanLy } from "../shared/modal-pin-quan-ly.js?v=20261204d";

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
    const num = Number(amount);
    return `${new Intl.NumberFormat("vi-VN").format(Number.isFinite(num) ? num : 0)} đ`;
}

function formatTime(isoString) {
    if (!isoString) return "";
    const d = new Date(isoString);
    return d.toLocaleTimeString("vi-VN", { hour: "2-digit", minute: "2-digit" });
}

function formatDateTime(value) {
    const d = value ? new Date(value) : new Date();
    if (Number.isNaN(d.getTime())) return "";
    return d.toLocaleString("vi-VN", {
        day: "2-digit",
        month: "2-digit",
        year: "numeric",
        hour: "2-digit",
        minute: "2-digit",
        second: "2-digit"
    });
}

function formatPaymentMethod(hinhThucTt) {
    switch (hinhThucTt) {
        case "TIEN_MAT": return "Tiền mặt";
        case "CHUYEN_KHOAN": return "Chuyển khoản";
        case "THE": return "Thẻ ngân hàng";
        default: return hinhThucTt || "";
    }
}

// Gộp hiển thị các dòng trùng món & trùng đơn giá chỉ trên mẫu in/modal (CSDL vẫn giữ đủ từng dòng Split Bill)
function mergeReceiptItems(rawItems) {
    const map = new Map();
    for (const item of rawItems || []) {
        const tenMon = String(item.tenMonSnapshot ?? item.tenMon ?? "").trim();
        const donGia = Number(item.donGia ?? item.donGiaBan ?? 0);
        const soLuong = Number(item.soLuong ?? 0);
        const thanhTienDong = Number(item.thanhTienDong ?? (soLuong * donGia));
        const key = `${item.maMon ?? ""}::${tenMon.toLowerCase()}::${donGia}`;

        if (map.has(key)) {
            const existing = map.get(key);
            existing.soLuong += soLuong;
            existing.thanhTienDong += thanhTienDong;
        } else {
            map.set(key, {
                tenMon,
                donGia,
                soLuong,
                thanhTienDong
            });
        }
    }
    return [...map.values()];
}

function renderStatusBadge(item) {
    if (item.maHd) {
        return `<span class="badge badge-paid">Đã xuất HĐ #${item.maHd}</span>`;
    }
    switch (item.trangThai) {
        case "DA_LEN_MON":
            return `<span class="badge badge-ready">Đã lên món</span>`;
        case "CHO_CHE_BIEN":
            return `<span class="badge badge-cooking">Chờ bếp</span>`;
        case "DANG_CHE_BIEN":
            return `<span class="badge badge-cooking">Đang nấu</span>`;
        case "DA_HUY":
        case "HUY_THUONG":
            return `<span class="badge badge-cancel">Đã hủy</span>`;
        case "HUY_HAO_HUT":
            return `<span class="badge badge-cancel">Hủy hao hụt</span>`;
        default:
            return `<span class="badge">${escapeHtml(item.trangThai)}</span>`;
    }
}

function openInvoiceDetailModal(hoaDon) {
    document.querySelectorAll(".printable-receipt-backdrop").forEach(el => el.remove());
    const mergedRows = mergeReceiptItems(hoaDon.chiTiet);
    const backdrop = document.createElement("div");
    backdrop.className = "modal-backdrop printable-receipt-backdrop";
    backdrop.setAttribute("role", "dialog");
    backdrop.setAttribute("aria-modal", "true");

    backdrop.innerHTML = `
        <div class="modal-card receipt-modal-card printable-receipt">
            <div class="receipt-header-row">
                <div>
                    <div class="receipt-brand">NhaHangPOS</div>
                    <h3>Hóa đơn #${hoaDon.maHd} (Phiếu #${hoaDon.maPhieu})</h3>
                </div>
                <span class="badge badge-ready receipt-status-badge">ĐÃ THANH TOÁN</span>
            </div>
            <p class="receipt-header-meta">
                Bàn: <strong>${escapeHtml(hoaDon.tenBan)}</strong> ·
                Thu ngân: <strong>${escapeHtml(hoaDon.nguoiLap)}</strong> ·
                Hình thức: <strong>${escapeHtml(formatPaymentMethod(hoaDon.hinhThucTt))}</strong>
                ${hoaDon.thoiGianLap ? `<br/>Thời gian xuất: <strong>${escapeHtml(formatDateTime(hoaDon.thoiGianLap))}</strong>` : ""}
            </p>
            <table class="data-table">
                <thead>
                    <tr>
                        <th>Tên món</th>
                        <th class="text-center">SL</th>
                        <th class="text-right">Đơn giá</th>
                        <th class="text-right">Thành tiền</th>
                    </tr>
                </thead>
                <tbody>
                    ${mergedRows.map(ct => `
                        <tr>
                            <td>${escapeHtml(ct.tenMon)}</td>
                            <td class="text-center">${ct.soLuong}</td>
                            <td class="text-right">${formatVnd(ct.donGia)}</td>
                            <td class="text-right"><strong>${formatVnd(ct.thanhTienDong)}</strong></td>
                        </tr>
                    `).join("")}
                </tbody>
            </table>
            <div class="summary-box">
                <div class="summary-row"><span>Tổng tiền hàng:</span><span>${formatVnd(hoaDon.tongTienHang)}</span></div>
                <div class="summary-row"><span>Giảm giá:</span><span>- ${formatVnd(hoaDon.giamGia)}</span></div>
                <div class="summary-row"><span>Thuế VAT (${hoaDon.thueSuat}%):</span><span>+ ${formatVnd(hoaDon.thueVat)}</span></div>
                <div class="summary-row total"><span>THANH TOÁN:</span><span>${formatVnd(hoaDon.thanhTien)}</span></div>
            </div>
            ${hoaDon.ghiChu ? `<p style="font-size:13px;color:#475569;margin-bottom:6px;">Ghi chú: ${escapeHtml(hoaDon.ghiChu)}</p>` : ""}
            <p class="receipt-footer-note">Hóa đơn đã chốt thanh toán — không thể chỉnh sửa.</p>
            <div class="modal-actions no-print">
                <button type="button" id="btn-print-hd-modal" class="btn btn-outline">In hóa đơn</button>
                <button type="button" id="btn-close-hd-modal" class="btn btn-primary">Đóng</button>
            </div>
        </div>
    `;

    document.body.appendChild(backdrop);
    backdrop.querySelector("#btn-print-hd-modal").addEventListener("click", () => window.print());
    backdrop.querySelector("#btn-close-hd-modal").addEventListener("click", () => backdrop.remove());
}

function openTamTinhModal({ phieu, selectedItems, tamTinh, hinhThucTt, ghiChu, thuNganName, onConfirmPay }) {
    const mergedRows = mergeReceiptItems(selectedItems);
    const backdrop = document.createElement("div");
    backdrop.className = "modal-backdrop printable-receipt-backdrop";
    backdrop.setAttribute("role", "dialog");
    backdrop.setAttribute("aria-modal", "true");

    backdrop.innerHTML = `
        <div class="modal-card receipt-modal-card printable-receipt">
            <div class="receipt-header-row">
                <div>
                    <div class="receipt-brand">NhaHangPOS</div>
                    <h3>PHIẾU TẠM TÍNH</h3>
                </div>
                <span class="badge badge-cooking receipt-status-badge">CHƯA THANH TOÁN</span>
            </div>
            <p class="receipt-header-meta">
                Bàn: <strong>${escapeHtml(phieu.tenBan)}</strong> ·
                Phiếu: <strong>#${phieu.maPhieu}</strong> ·
                Thu ngân: <strong>${escapeHtml(thuNganName || "")}</strong><br/>
                Giờ in: <strong>${escapeHtml(formatDateTime(new Date()))}</strong> ·
                Hình thức dự kiến: <strong>${escapeHtml(formatPaymentMethod(hinhThucTt))}</strong>
            </p>
            <table class="data-table">
                <thead>
                    <tr>
                        <th>Tên món</th>
                        <th class="text-center">SL</th>
                        <th class="text-right">Đơn giá</th>
                        <th class="text-right">Thành tiền</th>
                    </tr>
                </thead>
                <tbody>
                    ${mergedRows.map(ct => `
                        <tr>
                            <td>${escapeHtml(ct.tenMon)}</td>
                            <td class="text-center">${ct.soLuong}</td>
                            <td class="text-right">${formatVnd(ct.donGia)}</td>
                            <td class="text-right"><strong>${formatVnd(ct.thanhTienDong)}</strong></td>
                        </tr>
                    `).join("")}
                </tbody>
            </table>
            <div class="summary-box">
                <div class="summary-row"><span>Tổng tiền hàng:</span><span>${formatVnd(tamTinh.tongTienHang)}</span></div>
                <div class="summary-row"><span>Giảm giá:</span><span>- ${formatVnd(tamTinh.giamGia)}</span></div>
                <div class="summary-row"><span>Thuế VAT (${tamTinh.thueSuat}%):</span><span>+ ${formatVnd(tamTinh.thueVat)}</span></div>
                <div class="summary-row total"><span>KHÁCH PHẢI TRẢ:</span><span>${formatVnd(tamTinh.thanhTien)}</span></div>
            </div>
            ${ghiChu ? `<p style="font-size:13px;color:#475569;margin-bottom:6px;">Ghi chú: ${escapeHtml(ghiChu)}</p>` : ""}
            <p class="receipt-footer-note">Phiếu tạm tính chỉ dùng để đối chiếu trước khi thanh toán — chưa xuất hóa đơn chính thức.</p>
            <div class="modal-actions no-print">
                <button type="button" id="btn-tt-back" class="btn btn-outline">Quay lại chỉnh sửa</button>
                <button type="button" id="btn-tt-print" class="btn btn-outline">In phiếu tạm tính</button>
                <button type="button" id="btn-tt-confirm-pay" class="btn btn-primary">Xác nhận thanh toán</button>
            </div>
        </div>
    `;

    document.body.appendChild(backdrop);

    const btnBack = backdrop.querySelector("#btn-tt-back");
    const btnPrint = backdrop.querySelector("#btn-tt-print");
    const btnConfirm = backdrop.querySelector("#btn-tt-confirm-pay");

    btnBack.addEventListener("click", () => backdrop.remove());
    btnPrint.addEventListener("click", () => window.print());
    btnConfirm.addEventListener("click", async () => {
        btnConfirm.disabled = true;
        btnBack.disabled = true;
        btnPrint.disabled = true;
        btnConfirm.textContent = "Đang xuất hóa đơn...";
        const ok = await onConfirmPay();
        if (ok) {
            backdrop.remove();
        } else {
            btnConfirm.disabled = false;
            btnBack.disabled = false;
            btnPrint.disabled = false;
            btnConfirm.textContent = "Xác nhận thanh toán";
        }
    });
}

export function renderThuNganPage(container, session) {
    const state = {
        phieuList: [],
        selectedMaPhieu: null,
        selectedMaCts: new Set(),
        hoaDonCuaPhieu: [],
        tamTinh: null,
        giamGia: 0,
        thueSuat: 8,
        giamGiaRaw: "0",
        thueSuatRaw: "8",
        validationError: null,
        hinhThucTt: "TIEN_MAT",
        ghiChu: "",
        loadingTamTinh: false,
        isPaying: false,
        isClosingZero: false
    };

    container.innerHTML = `
        <div class="pos-grid">
            <!-- CỘT 1: DANH SÁCH PHIẾU ĐANG MỞ -->
            <section class="card">
                <div class="section-header">
                    <h3>Phiếu đang mở</h3>
                    <button type="button" id="btn-refresh-phieu" class="btn btn-outline btn-sm">Làm mới</button>
                </div>
                <div id="bill-list-box" class="bill-list">
                    <p style="color:#64748b;font-size:13px;">Đang tải danh sách bàn...</p>
                </div>
            </section>

            <!-- CỘT 2: CHI TIẾT MÓN & CHỌN SPLIT BILL -->
            <section class="card">
                <div class="section-header">
                    <h3 id="detail-title">Chi tiết phiếu gọi món</h3>
                    <span id="detail-subtitle" style="font-size:13px;color:#64748b;"></span>
                </div>
                <div id="bill-detail-box">
                    <p style="color:#64748b;">Chọn một phiếu đang mở bên trái để xem chi tiết và tách hóa đơn.</p>
                </div>
            </section>

            <!-- CỘT 3: XEM TẠM TÍNH (H5) & THANH TOÁN -->
            <section class="card">
                <div class="section-header">
                    <h3>Tạm tính & Thanh toán</h3>
                </div>
                <div id="checkout-box">
                    <p style="color:#64748b;font-size:13px;">Chưa chọn phiếu thanh toán.</p>
                </div>
            </section>
        </div>
    `;

    const billListBox = container.querySelector("#bill-list-box");
    const detailTitle = container.querySelector("#detail-title");
    const detailSubtitle = container.querySelector("#detail-subtitle");
    const billDetailBox = container.querySelector("#bill-detail-box");
    const checkoutBox = container.querySelector("#checkout-box");

    function getCurrentPhieu() {
        return state.phieuList.find(p => p.maPhieu === state.selectedMaPhieu) || null;
    }

    async function loadPhieuDangMo(keepSelection = true) {
        try {
            const list = await ApiClient.get("/api/ThuNgan/phieu-dang-mo");
            state.phieuList = Array.isArray(list) ? list : [];

            if (!keepSelection || !state.phieuList.some(p => p.maPhieu === state.selectedMaPhieu)) {
                state.selectedMaPhieu = state.phieuList.length > 0 ? state.phieuList[0].maPhieu : null;
                await onSelectPhieu(state.selectedMaPhieu);
            } else {
                const phieu = getCurrentPhieu();
                const validIds = new Set(
                    phieu.chiTietMon.filter(ct => ct.coTheThanhToan).map(ct => ct.maCt)
                );
                state.selectedMaCts = new Set([...state.selectedMaCts].filter(id => validIds.has(id)));
                if (state.selectedMaCts.size === 0) {
                    validIds.forEach(id => state.selectedMaCts.add(id));
                }
                renderBillList();
                renderBillDetail();
                await fetchTamTinh();
            }
        } catch {
            billListBox.innerHTML = `<p style="color:#dc2626;font-size:13px;">Không tải được danh sách phiếu đang mở.</p>`;
        }
    }

    function getSelectedSubtotal(phieu) {
        if (!phieu) return 0;
        return phieu.chiTietMon
            .filter(ct => state.selectedMaCts.has(ct.maCt))
            .reduce((sum, ct) => sum + Number(ct.thanhTienDong ?? (ct.soLuong * ct.donGiaBan) ?? 0), 0);
    }

    function validateCheckoutInputs(phieu, inpGiamGia = null, inpThueSuat = null) {
        if (inpGiamGia?.validity?.badInput) {
            state.validationError = "Số tiền giảm giá phải là số nguyên hợp lệ.";
            return false;
        }
        if (inpThueSuat?.validity?.badInput) {
            state.validationError = "Thuế suất VAT phải là số hợp lệ (từ 0 đến 100%).";
            return false;
        }

        const giamStr = String(state.giamGiaRaw ?? "").trim();
        const vatStr = String(state.thueSuatRaw ?? "").trim();

        const giamNum = giamStr === "" ? 0 : Number(giamStr);
        const vatNum = vatStr === "" ? 0 : Number(vatStr);

        if (!Number.isFinite(giamNum)) {
            state.validationError = "Số tiền giảm giá không hợp lệ.";
            return false;
        }
        if (giamNum < 0) {
            state.validationError = "Số tiền giảm giá không được âm.";
            return false;
        }
        if (!Number.isInteger(giamNum)) {
            state.validationError = "Số tiền giảm giá (VND) phải là số nguyên.";
            return false;
        }

        const subtotal = getSelectedSubtotal(phieu);
        if (state.selectedMaCts.size > 0 && giamNum > subtotal) {
            state.validationError = `Giảm giá (${formatVnd(giamNum)}) không được vượt quá tổng tiền hàng (${formatVnd(subtotal)}).`;
            return false;
        }

        if (!Number.isFinite(vatNum) || vatNum < 0 || vatNum > 100) {
            state.validationError = "Thuế suất VAT phải nằm trong khoảng 0 đến 100%.";
            return false;
        }

        state.giamGia = giamNum;
        state.thueSuat = vatNum;
        state.validationError = null;
        return true;
    }

    async function onSelectPhieu(maPhieu) {
        state.selectedMaPhieu = maPhieu;
        state.selectedMaCts.clear();
        state.tamTinh = null;
        state.giamGia = 0;
        state.thueSuat = 8;
        state.giamGiaRaw = "0";
        state.thueSuatRaw = "8";
        state.validationError = null;
        state.ghiChu = "";
        state.hoaDonCuaPhieu = [];

        const phieu = getCurrentPhieu();
        if (phieu) {
            phieu.chiTietMon
                .filter(ct => ct.coTheThanhToan)
                .forEach(ct => state.selectedMaCts.add(ct.maCt));

            try {
                state.hoaDonCuaPhieu = await ApiClient.get(`/api/ThuNgan/hoa-don?maPhieu=${maPhieu}&limit=20`);
            } catch {
                state.hoaDonCuaPhieu = [];
            }
        }

        renderBillList();
        renderBillDetail();
        await fetchTamTinh();
    }

    async function fetchTamTinh() {
        const phieu = getCurrentPhieu();
        if (!phieu) {
            renderCheckoutPanel();
            return;
        }

        if (!validateCheckoutInputs(phieu)) {
            state.tamTinh = null;
            renderCheckoutPanel();
            return;
        }

        const mangMaCt = [...state.selectedMaCts];
        if (mangMaCt.length === 0) {
            state.tamTinh = {
                maPhieu: phieu.maPhieu,
                tenBan: phieu.tenBan,
                soDongMon: 0,
                tongSoLuong: 0,
                tongTienHang: 0,
                giamGia: state.giamGia,
                thueSuat: state.thueSuat,
                thueVat: 0,
                thanhTien: 0
            };
            renderCheckoutPanel();
            return;
        }

        state.loadingTamTinh = true;
        renderCheckoutPanel();

        try {
            state.tamTinh = await ApiClient.post(
                "/api/ThuNgan/tam-tinh",
                {
                    maPhieu: phieu.maPhieu,
                    mangMaCt,
                    giamGia: Number(state.giamGia || 0),
                    thueSuat: Number(state.thueSuat || 0)
                },
                { silentError: true }
            );
            state.validationError = null;
        } catch (err) {
            state.tamTinh = null;
            state.validationError = err.message || "Không tính được tạm tính.";
            showToast(state.validationError, "error");
        } finally {
            state.loadingTamTinh = false;
            renderCheckoutPanel();
        }
    }

    function renderBillList() {
        if (state.phieuList.length === 0) {
            billListBox.innerHTML = `
                <div style="padding:14px;background:#f8fafc;border-radius:8px;font-size:13px;color:#475569;">
                    Hiện không có bàn nào đang mở phiếu.
                </div>
            `;
            return;
        }

        billListBox.innerHTML = state.phieuList.map(p => {
            const readyCount = p.chiTietMon.filter(ct => ct.coTheThanhToan).length;
            const totalActive = p.chiTietMon.filter(ct => ct.trangThai !== "DA_HUY" && ct.trangThai !== "HUY_HAO_HUT").length;
            const isActive = p.maPhieu === state.selectedMaPhieu;

            return `
                <div class="bill-item ${isActive ? "active" : ""}" data-ma-phieu="${p.maPhieu}">
                    <div class="bill-item-top">
                        <span>${escapeHtml(p.tenBan)}</span>
                        <span style="color:var(--primary);font-size:13px;">Phiếu #${p.maPhieu}</span>
                    </div>
                    <div class="bill-item-meta">
                        Khu vực: ${escapeHtml(p.khuVuc)} • Mở lúc ${formatTime(p.thoiGianMo)}
                    </div>
                    <div class="bill-item-meta" style="margin-top:4px;">
                        Sẵn sàng thu tiền: <strong>${readyCount}/${totalActive}</strong> dòng
                    </div>
                </div>
            `;
        }).join("");

        billListBox.querySelectorAll(".bill-item").forEach(el => {
            el.addEventListener("click", () => onSelectPhieu(Number(el.dataset.maPhieu)));
        });
    }

    function renderBillDetail() {
        const phieu = getCurrentPhieu();
        if (!phieu) {
            detailTitle.textContent = "Chi tiết phiếu gọi món";
            detailSubtitle.textContent = "";
            billDetailBox.innerHTML = `<p style="color:#64748b;">Chưa có phiếu đang mở để hiển thị.</p>`;
            return;
        }

        detailTitle.textContent = `${phieu.tenBan} — Phiếu #${phieu.maPhieu}`;
        detailSubtitle.textContent = `Khu vực: ${phieu.khuVuc}`;

        const rowsHtml = phieu.chiTietMon.map(ct => {
            const checked = state.selectedMaCts.has(ct.maCt) ? "checked" : "";
            const disabled = ct.coTheThanhToan ? "" : "disabled";
            const rowClass = ct.coTheThanhToan ? "" : "row-disabled";
            const loaiBadge = ct.loaiPhucVu === "MANG_VE"
                ? `<span class="badge badge-takeaway">Mang về</span>`
                : `<span style="font-size:12px;color:#64748b;">Tại bàn</span>`;

            return `
                <tr class="${rowClass}">
                    <td class="text-center">
                        <input type="checkbox" class="chk-ct-mon" data-ma-ct="${ct.maCt}" ${checked} ${disabled} />
                    </td>
                    <td>
                        <strong>${escapeHtml(ct.tenMon)}</strong>
                        ${ct.ghiChu ? `<div style="font-size:12px;color:#64748b;">Ghi chú: ${escapeHtml(ct.ghiChu)}</div>` : ""}
                    </td>
                    <td>${loaiBadge}</td>
                    <td class="text-center">${ct.soLuong}</td>
                    <td class="text-right">${formatVnd(ct.donGiaBan)}</td>
                    <td class="text-right"><strong>${formatVnd(ct.thanhTienDong)}</strong></td>
                    <td>${renderStatusBadge(ct)}</td>
                </tr>
            `;
        }).join("");

        const invoicesHtml = state.hoaDonCuaPhieu.length > 0 ? `
            <div style="margin-top:20px;padding-top:14px;border-top:1px dashed #cbd5e1;">
                <h4 style="font-size:14px;margin-bottom:6px;">Hóa đơn đã tách trên phiếu này (${state.hoaDonCuaPhieu.length} HĐ):</h4>
                ${state.hoaDonCuaPhieu.map(hd => `
                    <div class="invoice-history-item">
                        <div>
                            <strong>Hóa đơn #${hd.maHd}</strong> • ${formatTime(hd.thoiGianLap)} • ${escapeHtml(formatPaymentMethod(hd.hinhThucTt))}
                            <div style="font-size:12px;color:#64748b;">${hd.chiTiet.length} dòng món • Tổng thu: <strong>${formatVnd(hd.thanhTien)}</strong></div>
                        </div>
                        <button type="button" class="btn btn-outline btn-sm btn-view-hd" data-ma-hd="${hd.maHd}">Xem HĐ</button>
                    </div>
                `).join("")}
            </div>
        ` : "";

        billDetailBox.innerHTML = `
            <div class="filter-bar">
                <button type="button" id="btn-sel-all" class="btn btn-outline btn-sm">Chọn tất cả đã lên</button>
                <button type="button" id="btn-sel-taiban" class="btn btn-outline btn-sm">Chỉ Tại bàn</button>
                <button type="button" id="btn-sel-mangve" class="btn btn-outline btn-sm">Chỉ Mang về</button>
                <button type="button" id="btn-sel-none" class="btn btn-outline btn-sm">Bỏ chọn hết</button>
            </div>

            <div style="overflow-x:auto;">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th class="text-center" style="width:40px;">Chọn</th>
                            <th>Tên món</th>
                            <th>Phục vụ</th>
                            <th class="text-center">SL</th>
                            <th class="text-right">Đơn giá</th>
                            <th class="text-right">Thành tiền</th>
                            <th>Trạng thái</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${rowsHtml || `<tr><td colspan="7" class="text-center" style="color:#64748b;">Phiếu chưa có món nào.</td></tr>`}
                    </tbody>
                </table>
            </div>
            ${invoicesHtml}
        `;

        billDetailBox.querySelectorAll(".chk-ct-mon").forEach(chk => {
            chk.addEventListener("change", async () => {
                const maCt = Number(chk.dataset.maCt);
                if (chk.checked) state.selectedMaCts.add(maCt);
                else state.selectedMaCts.delete(maCt);
                await fetchTamTinh();
            });
        });

        billDetailBox.querySelector("#btn-sel-all")?.addEventListener("click", async () => {
            state.selectedMaCts.clear();
            phieu.chiTietMon.filter(ct => ct.coTheThanhToan).forEach(ct => state.selectedMaCts.add(ct.maCt));
            renderBillDetail();
            await fetchTamTinh();
        });

        billDetailBox.querySelector("#btn-sel-taiban")?.addEventListener("click", async () => {
            state.selectedMaCts.clear();
            phieu.chiTietMon
                .filter(ct => ct.coTheThanhToan && ct.loaiPhucVu === "TAI_BAN")
                .forEach(ct => state.selectedMaCts.add(ct.maCt));
            renderBillDetail();
            await fetchTamTinh();
        });

        billDetailBox.querySelector("#btn-sel-mangve")?.addEventListener("click", async () => {
            state.selectedMaCts.clear();
            phieu.chiTietMon
                .filter(ct => ct.coTheThanhToan && ct.loaiPhucVu === "MANG_VE")
                .forEach(ct => state.selectedMaCts.add(ct.maCt));
            renderBillDetail();
            await fetchTamTinh();
        });

        billDetailBox.querySelector("#btn-sel-none")?.addEventListener("click", async () => {
            state.selectedMaCts.clear();
            renderBillDetail();
            await fetchTamTinh();
        });

        billDetailBox.querySelectorAll(".btn-view-hd").forEach(btn => {
            btn.addEventListener("click", () => {
                const maHd = Number(btn.dataset.maHd);
                const hd = state.hoaDonCuaPhieu.find(h => h.maHd === maHd);
                if (hd) openInvoiceDetailModal(hd);
            });
        });
    }

    function renderCheckoutPanel() {
        const phieu = getCurrentPhieu();
        if (!phieu) {
            checkoutBox.innerHTML = `<p style="color:#64748b;font-size:13px;">Chọn một phiếu đang mở để thao tác.</p>`;
            return;
        }

        const tt = state.tamTinh;
        const selectedCount = state.selectedMaCts.size;
        const hasValidationErr = Boolean(state.validationError);
        const disablePay = selectedCount === 0 || hasValidationErr || state.isPaying;

        checkoutBox.innerHTML = `
            <div class="form-stack">
                <div style="font-size:13px;color:#334155;">
                    Đang chọn: <strong>${selectedCount}</strong> dòng món sẵn sàng thanh toán
                    ${state.loadingTamTinh ? `<em>(đang tính...)</em>` : ""}
                </div>

                <div style="display:grid;grid-template-columns:1fr 1fr;gap:10px;">
                    <div class="form-group">
                        <label for="inp-giam-gia">Giảm giá (VND)</label>
                        <input id="inp-giam-gia" type="number" min="0" step="1000" value="${escapeHtml(state.giamGiaRaw)}" />
                    </div>
                    <div class="form-group">
                        <label for="inp-thue-suat">Thuế VAT (%)</label>
                        <input id="inp-thue-suat" type="number" min="0" max="100" step="0.5" value="${escapeHtml(state.thueSuatRaw)}" />
                    </div>
                </div>

                <div id="checkout-validation-error" class="checkout-validation-error" style="display:${hasValidationErr ? "block" : "none"};" role="alert">
                    ${escapeHtml(state.validationError || "")}
                </div>

                <button type="button" id="btn-calc-tam-tinh" class="btn btn-outline btn-sm" ${disablePay ? "disabled" : ""}>
                    Xem & In phiếu tạm tính
                </button>

                <div class="summary-box">
                    <div class="summary-row">
                        <span>Tổng tiền hàng:</span>
                        <strong>${tt ? formatVnd(tt.tongTienHang) : formatVnd(getSelectedSubtotal(phieu))}</strong>
                    </div>
                    <div class="summary-row">
                        <span>Giảm giá hóa đơn:</span>
                        <span>- ${tt ? formatVnd(tt.giamGia) : "0 đ"}</span>
                    </div>
                    <div class="summary-row">
                        <span>Thuế VAT (${tt ? tt.thueSuat : (Number.isFinite(state.thueSuat) ? state.thueSuat : 0)}%):</span>
                        <span>+ ${tt ? formatVnd(tt.thueVat) : "0 đ"}</span>
                    </div>
                    <div class="summary-row total">
                        <span>KHÁCH PHẢI TRẢ:</span>
                        <span>${tt ? formatVnd(tt.thanhTien) : "0 đ"}</span>
                    </div>
                </div>

                <div class="form-group">
                    <label for="sel-hinh-thuc">Hình thức thanh toán</label>
                    <select id="sel-hinh-thuc">
                        <option value="TIEN_MAT" ${state.hinhThucTt === "TIEN_MAT" ? "selected" : ""}>Tiền mặt</option>
                        <option value="CHUYEN_KHOAN" ${state.hinhThucTt === "CHUYEN_KHOAN" ? "selected" : ""}>Chuyển khoản</option>
                        <option value="THE" ${state.hinhThucTt === "THE" ? "selected" : ""}>Thẻ ngân hàng</option>
                    </select>
                </div>

                <div class="form-group">
                    <label for="inp-hd-ghichu">Ghi chú hóa đơn</label>
                    <input id="inp-hd-ghichu" type="text" placeholder="VD: Hóa đơn tiếp khách công ty..." value="${escapeHtml(state.ghiChu)}" />
                </div>

                <button type="button" id="btn-thanh-toan" class="btn btn-primary btn-block" ${disablePay ? "disabled" : ""}>
                    Thanh toán & Xuất hóa đơn (${selectedCount} dòng)
                </button>

                <hr style="border:none;border-top:1px dashed #cbd5e1;margin:4px 0;" />

                <button type="button" id="btn-dong-phieu-0d" class="btn btn-danger btn-block" ${state.isClosingZero ? "disabled" : ""}>
                    Đóng phiếu 0đ (Cần PIN Quản lý)
                </button>
            </div>
        `;

        const inpGiamGia = checkoutBox.querySelector("#inp-giam-gia");
        const inpThueSuat = checkoutBox.querySelector("#inp-thue-suat");
        const valErrBox = checkoutBox.querySelector("#checkout-validation-error");
        const btnTamTinh = checkoutBox.querySelector("#btn-calc-tam-tinh");
        const btnThanhToan = checkoutBox.querySelector("#btn-thanh-toan");

        const updateLiveValidationUI = () => {
            state.giamGiaRaw = inpGiamGia.value;
            state.thueSuatRaw = inpThueSuat.value;
            const ok = validateCheckoutInputs(phieu, inpGiamGia, inpThueSuat);
            valErrBox.textContent = state.validationError || "";
            valErrBox.style.display = ok ? "none" : "block";
            const blocked = !ok || state.selectedMaCts.size === 0 || state.isPaying;
            btnTamTinh.disabled = blocked;
            btnThanhToan.disabled = blocked;
            return ok;
        };

        async function executeThanhToan() {
            if (state.isPaying) return false;
            if (!updateLiveValidationUI()) {
                showToast(state.validationError || "Dữ liệu giảm giá / VAT không hợp lệ.", "error");
                return false;
            }
            const mangMaCt = [...state.selectedMaCts];
            if (mangMaCt.length === 0) {
                showToast("Vui lòng chọn ít nhất 1 dòng món đã lên bàn.", "error");
                return false;
            }

            state.isPaying = true;
            btnThanhToan.disabled = true;
            btnTamTinh.disabled = true;

            try {
                const res = await ApiClient.post("/api/ThuNgan/thanh-toan", {
                    maPhieu: phieu.maPhieu,
                    mangMaCt,
                    giamGia: Number(state.giamGia || 0),
                    thueSuat: Number(state.thueSuat || 0),
                    hinhThucTt: state.hinhThucTt,
                    ghiChu: state.ghiChu.trim() || null
                });

                showToast(res.message, "success");
                if (res.hoaDon) {
                    openInvoiceDetailModal(res.hoaDon);
                }
                await loadPhieuDangMo(true);
                return true;
            } catch {
                // Nếu dòng món đã bị phiên khác thanh toán trước (Stale UI / 23505), đóng modal tạm tính và tải lại phiếu mới nhất
                document.querySelectorAll(".printable-receipt-backdrop").forEach(el => el.remove());
                await loadPhieuDangMo(true);
                return false;
            } finally {
                state.isPaying = false;
                if (checkoutBox.isConnected) {
                    renderCheckoutPanel();
                }
            }
        }

        inpGiamGia.addEventListener("input", updateLiveValidationUI);
        inpThueSuat.addEventListener("input", updateLiveValidationUI);

        inpGiamGia.addEventListener("change", async () => {
            if (!updateLiveValidationUI()) {
                state.tamTinh = null;
                showToast(state.validationError, "error");
                return;
            }
            if (String(state.giamGiaRaw).trim() === "") {
                state.giamGiaRaw = "0";
            }
            await fetchTamTinh();
        });

        inpThueSuat.addEventListener("change", async () => {
            if (!updateLiveValidationUI()) {
                state.tamTinh = null;
                showToast(state.validationError, "error");
                return;
            }
            if (String(state.thueSuatRaw).trim() === "") {
                state.thueSuatRaw = "0";
            }
            await fetchTamTinh();
        });

        checkoutBox.querySelector("#sel-hinh-thuc").addEventListener("change", (e) => {
            state.hinhThucTt = e.target.value;
        });

        checkoutBox.querySelector("#inp-hd-ghichu").addEventListener("input", (e) => {
            state.ghiChu = e.target.value;
        });

        btnTamTinh.addEventListener("click", async () => {
            if (state.isPaying) return;
            if (!updateLiveValidationUI()) {
                showToast(state.validationError || "Dữ liệu giảm giá / VAT không hợp lệ.", "error");
                return;
            }
            const mangMaCt = [...state.selectedMaCts];
            if (mangMaCt.length === 0) {
                showToast("Vui lòng chọn ít nhất 1 dòng món để xem phiếu tạm tính.", "error");
                return;
            }
            await fetchTamTinh();
            if (state.tamTinh && !state.validationError) {
                const selectedItems = phieu.chiTietMon.filter(ct => state.selectedMaCts.has(ct.maCt));
                openTamTinhModal({
                    phieu,
                    selectedItems,
                    tamTinh: state.tamTinh,
                    hinhThucTt: state.hinhThucTt,
                    ghiChu: state.ghiChu.trim(),
                    thuNganName: session?.hoTen || "",
                    onConfirmPay: executeThanhToan
                });
            }
        });

        btnThanhToan.addEventListener("click", async () => {
            if (state.isPaying) return;
            btnThanhToan.textContent = "Đang xuất hóa đơn...";
            await executeThanhToan();
        });

        checkoutBox.querySelector("#btn-dong-phieu-0d").addEventListener("click", async () => {
            if (state.isClosingZero || state.isPaying) return;
            state.isClosingZero = true;
            try {
                const result = await openModalPinQuanLy({
                    title: `Đóng phiếu #${phieu.maPhieu} không thu tiền (0đ)`,
                    description: "Chỉ đóng được khi 100% món trên phiếu đã hủy. Nhập PIN Quản lý và BẮT BUỘC nhập lý do vào ô Ghi chú.",
                    requireLyDo: false,
                    requireGhiChu: true,
                    submitLabel: "Xác nhận đóng phiếu 0đ",
                    onSubmit: async (payload) => {
                        return await ApiClient.post(
                            "/api/ThuNgan/dong-phieu-0d",
                            {
                                maPhieu: phieu.maPhieu,
                                maNvDuyet: payload.maNvDuyet,
                                pin: payload.pin,
                                lyDo: payload.ghiChu
                            },
                            { silentError: true }
                        );
                    }
                });

                if (result?.response) {
                    showToast(result.response.message || "Đã đóng phiếu không thu tiền.", "success");
                    await loadPhieuDangMo(false);
                }
            } finally {
                state.isClosingZero = false;
                if (checkoutBox.isConnected) {
                    renderCheckoutPanel();
                }
            }
        });
    }

    container.querySelector("#btn-refresh-phieu").addEventListener("click", () => loadPhieuDangMo(true));
    loadPhieuDangMo(false);
}