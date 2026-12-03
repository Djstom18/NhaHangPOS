import { ApiClient, showToast } from "../core/api-client.js";
import { openModalPinQuanLy } from "../shared/modal-pin-quan-ly.js";

function escapeHtml(str) {
    if (str === null || str === undefined) return "";
    return String(str)
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;")
        .replace(/"/g, "&quot;");
}

function formatVnd(amount) {
    return `${new Intl.NumberFormat("vi-VN").format(Number(amount || 0))} đ`;
}

function formatTime(isoString) {
    if (!isoString) return "";
    const d = new Date(isoString);
    return d.toLocaleTimeString("vi-VN", { hour: "2-digit", minute: "2-digit" });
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
            return `<span class="badge badge-cancel">Đã hủy</span>`;
        case "HUY_HAO_HUT":
            return `<span class="badge badge-cancel">Hủy hao hụt</span>`;
        default:
            return `<span class="badge">${escapeHtml(item.trangThai)}</span>`;
    }
}

function openInvoiceDetailModal(hoaDon) {
    const backdrop = document.createElement("div");
    backdrop.className = "modal-backdrop";

    backdrop.innerHTML = `
        <div class="modal-card" style="max-width:540px;">
            <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px;">
                <h3>Hóa đơn #${hoaDon.maHd} (Phiếu #${hoaDon.maPhieu})</h3>
                <span class="badge badge-paid">BẤT BIẾN</span>
            </div>
            <p style="font-size:13px;color:#475569;margin-bottom:12px;">
                Bàn: <strong>${escapeHtml(hoaDon.tenBan)}</strong> |
                Thu ngân: <strong>${escapeHtml(hoaDon.nguoiLap)}</strong> |
                Hình thức: <strong>${escapeHtml(hoaDon.hinhThucTt)}</strong>
            </p>
            <table class="data-table">
                <thead>
                    <tr>
                        <th>Món ăn (Snapshot)</th>
                        <th class="text-center">SL</th>
                        <th class="text-right">Đơn giá</th>
                        <th class="text-right">Thành tiền</th>
                    </tr>
                </thead>
                <tbody>
                    ${(hoaDon.chiTiet || []).map(ct => `
                        <tr>
                            <td>${escapeHtml(ct.tenMonSnapshot)}</td>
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
            ${hoaDon.ghiChu ? `<p style="font-size:13px;color:#64748b;">Ghi chú: ${escapeHtml(hoaDon.ghiChu)}</p>` : ""}
            <div class="modal-actions">
                <button type="button" id="btn-close-hd-modal" class="btn btn-primary">Đóng</button>
            </div>
        </div>
    `;

    document.body.appendChild(backdrop);
    backdrop.querySelector("#btn-close-hd-modal").addEventListener("click", () => backdrop.remove());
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
        hinhThucTt: "TIEN_MAT",
        ghiChu: "",
        loadingTamTinh: false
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

    async function onSelectPhieu(maPhieu) {
        state.selectedMaPhieu = maPhieu;
        state.selectedMaCts.clear();
        state.tamTinh = null;
        state.giamGia = 0;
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
        } catch (err) {
            state.tamTinh = null;
            showToast(err.message || "Không tính được tạm tính.", "error");
        } finally {
            state.loadingTamTinh = false;
            renderCheckoutPanel();
        }
    }

    function renderBillList() {
        if (state.phieuList.length === 0) {
            billListBox.innerHTML = `
                <div style="padding:14px;background:#f8fafc;border-radius:8px;font-size:13px;color:#475569;">
                    Hiện không có bàn nào đang mở phiếu (<code>DANG_MO</code>).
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
                            <strong>Hóa đơn #${hd.maHd}</strong> • ${formatTime(hd.thoiGianLap)} • ${escapeHtml(hd.hinhThucTt)}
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

        checkoutBox.innerHTML = `
            <div class="form-stack">
                <div style="font-size:13px;color:#334155;">
                    Đang chọn: <strong>${selectedCount}</strong> dòng món sẵn sàng thanh toán
                    ${state.loadingTamTinh ? `<em>(đang tính...)</em>` : ""}
                </div>

                <div style="display:grid;grid-template-columns:1fr 1fr;gap:10px;">
                    <div class="form-group">
                        <label for="inp-giam-gia">Giảm giá (VND)</label>
                        <input id="inp-giam-gia" type="number" min="0" step="1000" value="${state.giamGia}" />
                    </div>
                    <div class="form-group">
                        <label for="inp-thue-suat">Thuế VAT (%)</label>
                        <input id="inp-thue-suat" type="number" min="0" max="100" step="0.5" value="${state.thueSuat}" />
                    </div>
                </div>

                <button type="button" id="btn-calc-tam-tinh" class="btn btn-outline btn-sm">
                    Xem tạm tính từ PostgreSQL (H5)
                </button>

                <div class="summary-box">
                    <div class="summary-row">
                        <span>Tổng tiền hàng:</span>
                        <strong>${tt ? formatVnd(tt.tongTienHang) : "0 đ"}</strong>
                    </div>
                    <div class="summary-row">
                        <span>Giảm giá hóa đơn:</span>
                        <span>- ${tt ? formatVnd(tt.giamGia) : "0 đ"}</span>
                    </div>
                    <div class="summary-row">
                        <span>Thuế VAT (${tt ? tt.thueSuat : state.thueSuat}%):</span>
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
                        <option value="TIEN_MAT" ${state.hinhThucTt === "TIEN_MAT" ? "selected" : ""}>Tiền mặt (TIEN_MAT)</option>
                        <option value="CHUYEN_KHOAN" ${state.hinhThucTt === "CHUYEN_KHOAN" ? "selected" : ""}>Chuyển khoản (CHUYEN_KHOAN)</option>
                        <option value="THE" ${state.hinhThucTt === "THE" ? "selected" : ""}>Thẻ ngân hàng (THE)</option>
                    </select>
                </div>

                <div class="form-group">
                    <label for="inp-hd-ghichu">Ghi chú hóa đơn</label>
                    <input id="inp-hd-ghichu" type="text" placeholder="VD: Hóa đơn tiếp khách công ty..." value="${escapeHtml(state.ghiChu)}" />
                </div>

                <button type="button" id="btn-thanh-toan" class="btn btn-primary btn-block" ${selectedCount === 0 ? "disabled" : ""}>
                    Thanh toán & Xuất hóa đơn (${selectedCount} dòng)
                </button>

                <hr style="border:none;border-top:1px dashed #cbd5e1;margin:4px 0;" />

                <button type="button" id="btn-dong-phieu-0d" class="btn btn-danger btn-block">
                    Đóng phiếu 0đ (Cần PIN Quản lý)
                </button>
            </div>
        `;

        checkoutBox.querySelector("#inp-giam-gia").addEventListener("change", async (e) => {
            state.giamGia = Math.max(0, Number(e.target.value || 0));
            await fetchTamTinh();
        });

        checkoutBox.querySelector("#inp-thue-suat").addEventListener("change", async (e) => {
            state.thueSuat = Math.min(100, Math.max(0, Number(e.target.value || 0)));
            await fetchTamTinh();
        });

        checkoutBox.querySelector("#sel-hinh-thuc").addEventListener("change", (e) => {
            state.hinhThucTt = e.target.value;
        });

        checkoutBox.querySelector("#inp-hd-ghichu").addEventListener("input", (e) => {
            state.ghiChu = e.target.value;
        });

        checkoutBox.querySelector("#btn-calc-tam-tinh").addEventListener("click", async () => {
            await fetchTamTinh();
            if (state.tamTinh) {
                showToast("Đã cập nhật số liệu tạm tính từ fn_xem_tam_tinh.", "info");
            }
        });

        checkoutBox.querySelector("#btn-thanh-toan").addEventListener("click", async (e) => {
            const mangMaCt = [...state.selectedMaCts];
            if (mangMaCt.length === 0) {
                showToast("Vui lòng chọn ít nhất 1 dòng món đã lên bàn.", "error");
                return;
            }

            const btn = e.currentTarget;
            btn.disabled = true;
            btn.textContent = "Đang xuất hóa đơn...";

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
            } catch {
                // Lỗi từ PostgreSQL / BUS đã được ApiClient hiển thị qua Toast
            } finally {
                btn.disabled = false;
                renderCheckoutPanel();
            }
        });

        checkoutBox.querySelector("#btn-dong-phieu-0d").addEventListener("click", async () => {
            const pinResult = await openModalPinQuanLy({
                title: `Đóng phiếu #${phieu.maPhieu} không thu tiền (0đ)`,
                description: "Chỉ đóng được khi 100% món trên phiếu đã hủy. Nhập PIN Quản lý và BẮT BUỘC nhập lý do vào ô Ghi chú.",
                requireLyDo: false
            });

            if (!pinResult) return;
            if (!pinResult.ghiChu) {
                showToast("Vui lòng nhập lý do đóng phiếu 0đ vào ô Ghi chú.", "error");
                return;
            }

            try {
                const res = await ApiClient.post("/api/ThuNgan/dong-phieu-0d", {
                    maPhieu: phieu.maPhieu,
                    maNvDuyet: pinResult.maNvDuyet,
                    pin: pinResult.pin,
                    lyDo: pinResult.ghiChu
                });

                showToast(res.message || "Đã đóng phiếu không thu tiền.", "success");
                await loadPhieuDangMo(false);
            } catch {
                // Lỗi sai PIN hoặc phiếu còn món chưa hủy sẽ hiện Toast từ Backend
            }
        });
    }

    container.querySelector("#btn-refresh-phieu").addEventListener("click", () => loadPhieuDangMo(true));
    loadPhieuDangMo(false);
}