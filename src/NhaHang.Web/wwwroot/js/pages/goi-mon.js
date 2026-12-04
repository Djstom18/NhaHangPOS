import { ApiClient, showToast } from "../core/api-client.js";

function escapeHtml(value) {
    if (value === null || value === undefined) return "";
    return String(value)
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;")
        .replace(/"/g, "&quot;")
        .replace(/'/g, "&#39;");
}

function formatMoney(amount) {
    return Number(amount || 0).toLocaleString("vi-VN") + " đ";
}

function formatTime(isoString) {
    if (!isoString) return "";
    const d = new Date(isoString);
    if (Number.isNaN(d.getTime())) return "";
    return d.toLocaleTimeString("vi-VN", { hour: "2-digit", minute: "2-digit" });
}

function getStatusBadge(trangThai) {
    switch (trangThai) {
        case "CHO_CHE_BIEN":
            return `<span class="badge badge-cooking">Chờ chế biến</span>`;
        case "DANG_CHE_BIEN":
            return `<span class="badge tv1-badge-blue">Đang nấu</span>`;
        case "DA_LEN_MON":
            return `<span class="badge badge-ready">Đã lên món</span>`;
        case "DA_HUY":
            return `<span class="badge badge-cancel">Đã hủy</span>`;
        case "HUY_HAO_HUT":
            return `<span class="badge badge-cancel">Hủy hao hụt</span>`;
        default:
            return `<span class="badge">${escapeHtml(trangThai)}</span>`;
    }
}

export function renderGoiMonPage(container, session) {
    const state = {
        subView: "pos", // "pos" | "admin"
        bans: [],
        danhMucs: [],
        monAns: [],
        selectedBanId: null,
        currentPhieu: null,
        filterKhuVuc: "ALL",
        filterMaDm: "ALL",
        searchMon: "",
        errorBanner: null,
        loading: false,
        // Admin CRUD state
        adminEntity: "mon-an", // "mon-an" | "danh-muc" | "ban" | "nhan-vien"
        adminDanhMucs: [],
        adminMonAns: [],
        adminBans: [],
        adminNhanViens: []
    };

    function clearError() {
        state.errorBanner = null;
    }

    function captureError(err) {
        state.errorBanner = {
            statusCode: err?.statusCode || 0,
            sqlState: err?.sqlState || null,
            message: err?.message || "Đã xảy ra lỗi không xác định."
        };
    }

    async function loadPosBaseData(keepSelectedBan = true) {
        state.loading = true;
        render();
        try {
            const [bans, danhMucs, monAns] = await Promise.all([
                ApiClient.get("/api/Pos/ban"),
                ApiClient.get("/api/DanhMuc/loai?chiLayDangHoatDong=true"),
                ApiClient.get("/api/DanhMuc/mon-an")
            ]);
            state.bans = bans || [];
            state.danhMucs = danhMucs || [];
            state.monAns = monAns || [];

            if (!keepSelectedBan || !state.bans.some(b => b.maBan === state.selectedBanId)) {
                state.selectedBanId = state.bans.length > 0 ? state.bans[0].maBan : null;
            }

            await loadSelectedBanPhieu();
        } catch (err) {
            captureError(err);
        } finally {
            state.loading = false;
            render();
        }
    }

    async function loadSelectedBanPhieu() {
        const ban = state.bans.find(b => b.maBan === state.selectedBanId);
        if (!ban || !ban.maPhieuDangMo) {
            state.currentPhieu = null;
            return;
        }
        try {
            state.currentPhieu = await ApiClient.get(`/api/Pos/phieu/${ban.maPhieuDangMo}`);
        } catch (err) {
            state.currentPhieu = null;
            captureError(err);
        }
    }

    async function loadAdminData() {
        state.loading = true;
        render();
        try {
            if (state.adminEntity === "danh-muc") {
                state.adminDanhMucs = await ApiClient.get("/api/DanhMuc/loai");
            } else if (state.adminEntity === "mon-an") {
                const [dms, mons] = await Promise.all([
                    ApiClient.get("/api/DanhMuc/loai"),
                    ApiClient.get("/api/DanhMuc/mon-an")
                ]);
                state.adminDanhMucs = dms;
                state.adminMonAns = mons;
            } else if (state.adminEntity === "ban") {
                state.adminBans = await ApiClient.get("/api/DanhMuc/ban");
            } else if (state.adminEntity === "nhan-vien") {
                state.adminNhanViens = await ApiClient.get("/api/DanhMuc/nhan-vien");
            }
        } catch (err) {
            captureError(err);
        } finally {
            state.loading = false;
            render();
        }
    }

    // ==================== POS ACTIONS ====================
    async function handleSelectBan(maBan) {
        clearError();
        state.selectedBanId = maBan;
        state.loading = true;
        render();
        await loadSelectedBanPhieu();
        state.loading = false;
        render();
    }

    async function handleMoBan(maBan) {
        clearError();
        try {
            const res = await ApiClient.post("/api/Pos/mo-ban", { maBan });
            showToast(res.message || `Đã mở bàn #${maBan}`, "success");
            await loadPosBaseData(true);
        } catch (err) {
            captureError(err);
            render();
        }
    }

    async function handleGoiMon(maMon, soLuong, loaiPhucVu, ghiChu) {
        clearError();
        if (!state.currentPhieu) {
            showToast("Vui lòng chọn bàn đang có phiếu mở trước khi gọi món.", "error");
            return;
        }
        try {
            const res = await ApiClient.post("/api/Pos/goi-mon", {
                maPhieu: state.currentPhieu.maPhieu,
                maMon: Number(maMon),
                soLuong: Number(soLuong),
                loaiPhucVu,
                ghiChu: ghiChu?.trim() || null
            });
            showToast(res.message || "Gọi món thành công.", "success");
            await loadSelectedBanPhieu();
            render();
        } catch (err) {
            captureError(err);
            render();
        }
    }

    async function handleGiamSoLuong(maCt, soLuongHienTai) {
        clearError();
        const soLuongMoi = soLuongHienTai - 1;
        if (soLuongMoi <= 0) {
            showToast("Số lượng còn 1, hãy dùng nút Hủy món nếu muốn hủy hẳn.", "info");
            return;
        }
        try {
            const res = await ApiClient.put(`/api/Pos/chi-tiet/${maCt}/so-luong`, { soLuongMoi });
            showToast(res.message || "Đã giảm số lượng.", "success");
            await loadSelectedBanPhieu();
            render();
        } catch (err) {
            captureError(err);
            render();
        }
    }

    function openHuyMonModal(item) {
        const modalRoot = container.querySelector("#tv1-modal-root");
        modalRoot.innerHTML = `
            <div class="modal-backdrop">
                <div class="modal-card">
                    <h3 style="margin-bottom:8px;">Hủy món thường — ${escapeHtml(item.tenMon)}</h3>
                    <p style="font-size:13px;color:var(--muted);margin-bottom:14px;">
                        Dòng #${item.maCt} · Số lượng: <strong>${item.soLuong}</strong>.
                        Nếu món đã nấu hoặc đã lên món, CSDL sẽ từ chối và yêu cầu PIN Quản lý.
                    </p>
                    <form id="form-huy-thuong" class="form-stack">
                        <div class="form-group">
                            <label>Lý do hủy *</label>
                            <select name="maLyDo" required>
                                <option value="KHACH_DOI_Y">KHACH_DOI_Y — Khách đổi ý</option>
                                <option value="SAI_MON">SAI_MON — Phục vụ bấm nhầm món</option>
                                <option value="MON_LOI">MON_LOI — Món bị lỗi</option>
                                <option value="KHACH_BO_VE">KHACH_BO_VE — Khách bỏ về</option>
                                <option value="QUAN_TANG">QUAN_TANG — Quán tặng</option>
                            </select>
                        </div>
                        <div class="form-group">
                            <label>Ghi chú thêm</label>
                            <input type="text" name="ghiChu" placeholder="Nhập lý do chi tiết (nếu có)..." />
                        </div>
                        <div class="modal-actions">
                            <button type="button" class="btn btn-outline" id="btn-close-modal">Đóng</button>
                            <button type="submit" class="btn btn-danger">Xác nhận hủy món</button>
                        </div>
                    </form>
                </div>
            </div>
        `;

        modalRoot.querySelector("#btn-close-modal").addEventListener("click", () => {
            modalRoot.innerHTML = "";
        });

        modalRoot.querySelector("#form-huy-thuong").addEventListener("submit", async (e) => {
            e.preventDefault();
            const fd = new FormData(e.target);
            clearError();
            try {
                const res = await ApiClient.put(`/api/Pos/chi-tiet/${item.maCt}/huy-thuong`, {
                    maLyDo: fd.get("maLyDo"),
                    ghiChu: fd.get("ghiChu") || null
                });
                modalRoot.innerHTML = "";
                showToast(res.message || "Đã hủy món thành công.", "success");
                await loadSelectedBanPhieu();
                render();
            } catch (err) {
                modalRoot.innerHTML = "";
                captureError(err);
                render();
            }
        });
    }

    function openChuyenBanModal(phieu) {
        const modalRoot = container.querySelector("#tv1-modal-root");
        const otherTables = state.bans.filter(b => b.maBan !== phieu.maBan);

        modalRoot.innerHTML = `
            <div class="modal-backdrop">
                <div class="modal-card">
                    <h3 style="margin-bottom:8px;">Chuyển bàn — Phiếu #${phieu.maPhieu}</h3>
                    <p style="font-size:13px;color:var(--muted);margin-bottom:14px;">
                        Bàn hiện tại: <strong>${escapeHtml(phieu.tenBan)}</strong>
                        (Bàn gốc mở phiếu: <strong>${escapeHtml(phieu.tenBanGoc)}</strong>).
                    </p>
                    <form id="form-chuyen-ban" class="form-stack">
                        <div class="form-group">
                            <label>Chọn bàn đích *</label>
                            <select name="maBanDich" required>
                                ${otherTables.map(b => `
                                    <option value="${b.maBan}">
                                        ${escapeHtml(b.tenBan)} (${escapeHtml(b.khuVuc)}) — ${b.trangThai === "TRONG" ? "TRỐNG" : "ĐANG CÓ KHÁCH"}
                                    </option>
                                `).join("")}
                            </select>
                        </div>
                        <div class="modal-actions">
                            <button type="button" class="btn btn-outline" id="btn-close-modal">Hủy</button>
                            <button type="submit" class="btn btn-primary">Xác nhận chuyển bàn</button>
                        </div>
                    </form>
                </div>
            </div>
        `;

        modalRoot.querySelector("#btn-close-modal").addEventListener("click", () => {
            modalRoot.innerHTML = "";
        });

        modalRoot.querySelector("#form-chuyen-ban").addEventListener("submit", async (e) => {
            e.preventDefault();
            const maBanDich = Number(new FormData(e.target).get("maBanDich"));
            clearError();
            try {
                const res = await ApiClient.post("/api/Pos/chuyen-ban", {
                    maPhieu: phieu.maPhieu,
                    maBanNguon: phieu.maBan,
                    maBanDich
                });
                modalRoot.innerHTML = "";
                showToast(res.message || "Chuyển bàn thành công.", "success");
                state.selectedBanId = maBanDich;
                await loadPosBaseData(true);
            } catch (err) {
                modalRoot.innerHTML = "";
                captureError(err);
                render();
            }
        });
    }

    // ==================== RENDER HELPERS ====================
    function renderErrorBanner() {
        if (!state.errorBanner) return "";
        const { statusCode, sqlState, message } = state.errorBanner;
        return `
            <div class="tv1-error-banner">
                <div>
                    <strong>Lỗi thực thi (${statusCode || "NETWORK"}${sqlState ? ` · SQLSTATE ${escapeHtml(sqlState)}` : ""}):</strong>
                    <span>${escapeHtml(message)}</span>
                </div>
                <button type="button" class="btn btn-outline btn-sm" id="btn-dismiss-err">Ẩn</button>
            </div>
        `;
    }

    function renderPosView() {
        const khuVucs = ["ALL", ...new Set(state.bans.map(b => b.khuVuc))];
        const filteredBans = state.filterKhuVuc === "ALL"
            ? state.bans
            : state.bans.filter(b => b.khuVuc === state.filterKhuVuc);

        const selectedBan = state.bans.find(b => b.maBan === state.selectedBanId) || null;

        const keyword = state.searchMon.trim().toLowerCase();
        const filteredMons = state.monAns.filter(m => {
            const matchDm = state.filterMaDm === "ALL" || m.maDm === Number(state.filterMaDm);
            const matchText = !keyword || m.tenMon.toLowerCase().includes(keyword);
            return matchDm && matchText;
        });

        const phieu = state.currentPhieu;
        const tongTamTinh = phieu
            ? phieu.chiTietMons.reduce((sum, item) => sum + Number(item.thanhTienTam || 0), 0)
            : 0;

        return `
            <div class="tv1-pos-layout">
                <!-- CỘT 1: SƠ ĐỒ BÀN -->
                <section class="card">
                    <div class="section-header">
                        <h3>Sơ đồ bàn (${state.bans.length})</h3>
                        <button class="btn btn-outline btn-sm" id="btn-refresh-pos">Làm mới</button>
                    </div>
                    <div class="filter-bar">
                        ${khuVucs.map(kv => `
                            <button class="btn btn-sm ${state.filterKhuVuc === kv ? "btn-primary" : "btn-outline"}"
                                    data-kv="${escapeHtml(kv)}">
                                ${kv === "ALL" ? "Tất cả" : escapeHtml(kv)}
                            </button>
                        `).join("")}
                    </div>
                    <div class="tv1-table-grid">
                        ${filteredBans.length === 0
                ? `<p style="color:var(--muted);font-size:13.5px;">Không có bàn nào trong khu vực đã chọn.</p>`
                : filteredBans.map(b => {
            const isMaintenance = b.trangThai === "BAO_TRI";
            const isOccupied = b.trangThai === "CO_KHACH";
            const isSelected = b.maBan === state.selectedBanId;
            const statusClass = isMaintenance ? "badge-cancel" : (isOccupied ? "badge-cooking" : "badge-ready");
            const statusText = isMaintenance ? "Bảo trì" : (isOccupied ? "Có khách" : "Trống");
            return `
                                <div class="tv1-table-card ${isOccupied || isMaintenance ? "occupied" : "empty"} ${isSelected ? "selected" : ""}"
                                     data-maban="${b.maBan}">
                                    <div class="tv1-table-top">
                                        <strong>${escapeHtml(b.tenBan)}</strong>
                                        <span class="badge ${statusClass}">
                                            ${statusText}
                                        </span>
                                    </div>
                                    <div class="tv1-table-meta">
                                        ${escapeHtml(b.khuVuc)} · ${b.sucChua} ghế
                                    </div>
                                    <div class="tv1-table-meta">
                                        ${b.maPhieuDangMo
                    ? `Phiếu <strong>#${b.maPhieuDangMo}</strong> (${formatTime(b.thoiGianMo)})`
                    : (isMaintenance ? "Đang bảo trì" : "Sẵn sàng đón khách")}
                                    </div>
                                </div>
                            `;
        }).join("")}
                    </div>
                </section>

                <!-- CỘT 2: THỰC ĐƠN GỌI MÓN -->
                <section class="card">
                    <div class="section-header">
                        <h3>Thực đơn gọi món</h3>
                        <span style="font-size:12.5px;color:var(--muted);">
                            ${phieu ? `Đang chọn: Phiếu #${phieu.maPhieu} (${escapeHtml(phieu.tenBan)})` : "Chưa mở phiếu"}
                        </span>
                    </div>

                    <div class="filter-bar">
                        <button class="btn btn-sm ${state.filterMaDm === "ALL" ? "btn-primary" : "btn-outline"}" data-dm="ALL">
                            Tất cả
                        </button>
                        ${state.danhMucs.map(dm => `
                            <button class="btn btn-sm ${String(state.filterMaDm) === String(dm.maDm) ? "btn-primary" : "btn-outline"}"
                                    data-dm="${dm.maDm}">
                                ${escapeHtml(dm.tenDm)}
                            </button>
                        `).join("")}
                    </div>

                    <div class="form-group" style="margin-bottom:12px;">
                        <input type="text" id="input-search-mon" value="${escapeHtml(state.searchMon)}"
                               placeholder="Tìm nhanh tên món ăn, đồ uống..." />
                    </div>

                    <div class="tv1-menu-list">
                        ${filteredMons.length === 0
                ? `<p style="color:var(--muted);font-size:13.5px;">Không tìm thấy món phù hợp.</p>`
                : filteredMons.map(m => `
                                <form class="tv1-menu-item" data-mamon="${m.maMon}">
                                    <div class="tv1-menu-info">
                                        <div class="tv1-menu-title">
                                            <strong>${escapeHtml(m.tenMon)}</strong>
                                            ${m.canCheBien
                        ? `<span class="badge tv1-badge-blue">Bếp nấu</span>`
                        : `<span class="badge badge-ready">Lên ngay</span>`}
                                            ${m.trangThai !== "DANG_BAN"
                        ? `<span class="badge badge-cancel">${escapeHtml(m.trangThai)}</span>`
                        : ""}
                                        </div>
                                        <div class="tv1-menu-sub">
                                            ${escapeHtml(m.tenDm)} · <strong>${formatMoney(m.donGia)}</strong> / ${escapeHtml(m.donViTinh)}
                                        </div>
                                        <div class="tv1-menu-controls">
                                            <input type="number" name="soLuong" value="1" min="1" max="99" class="tv1-qty-input" />
                                            <select name="loaiPhucVu" class="tv1-select-sm">
                                                <option value="TAI_BAN">Tại bàn</option>
                                                <option value="MANG_VE">Mang về</option>
                                            </select>
                                            <input type="text" name="ghiChu" placeholder="Ghi chú..." class="tv1-note-input" />
                                            <button type="submit" class="btn btn-primary btn-sm" ${!phieu ? "disabled" : ""}>
                                                + Gọi
                                            </button>
                                        </div>
                                    </div>
                                </form>
                            `).join("")}
                    </div>
                </section>

                <!-- CỘT 3: CHI TIẾT PHIẾU GỌI MÓN -->
                <section class="card">
                    <div class="section-header">
                        <h3>${selectedBan ? escapeHtml(selectedBan.tenBan) : "Chi tiết bàn"}</h3>
                        ${phieu
                ? `<button class="btn btn-outline btn-sm" id="btn-open-chuyen-ban">Chuyển bàn</button>`
                : ""}
                    </div>

                    ${!selectedBan ? `<p style="color:var(--muted);">Chọn một bàn bên trái để thao tác.</p>` : ""}

                    ${selectedBan && !phieu ? `
                        <div class="placeholder-box" style="padding:20px;">
                            <p style="margin-bottom:12px;">
                                <strong>${escapeHtml(selectedBan.tenBan)}</strong> (${escapeHtml(selectedBan.khuVuc)}) ${selectedBan.trangThai === "BAO_TRI" ? "đang bảo trì." : "đang trống."}
                            </p>
                            <button class="btn btn-primary btn-block" id="btn-mo-ban" data-maban="${selectedBan.maBan}">
                                Mở bàn & Tạo phiếu gọi món
                            </button>
                        </div>
                    ` : ""}

                    ${phieu ? `
                        <div class="tv1-phieu-meta">
                            <div>Phiếu <strong>#${phieu.maPhieu}</strong> · Mở lúc ${formatTime(phieu.thoiGianMo)}</div>
                            <div>Bàn hiện tại: <strong>${escapeHtml(phieu.tenBan)}</strong> · Bàn gốc: <strong>${escapeHtml(phieu.tenBanGoc)}</strong></div>
                        </div>

                        <div class="tv1-order-list">
                            ${phieu.chiTietMons.length === 0
                    ? `<p style="color:var(--muted);font-size:13.5px;padding:12px 0;">Chưa gọi món nào. Hãy chọn món ở cột giữa.</p>`
                    : phieu.chiTietMons.map(ct => {
                        const isCancelled = ct.trangThai === "DA_HUY" || ct.trangThai === "HUY_HAO_HUT";
                        const isPaid = ct.maHd !== null && ct.maHd !== undefined;
                        return `
                                        <div class="tv1-order-item ${isCancelled ? "cancelled" : ""}">
                                            <div class="tv1-order-top">
                                                <strong>${escapeHtml(ct.tenMon)}</strong>
                                                <span>${formatMoney(ct.thanhTienTam)}</span>
                                            </div>
                                            <div class="tv1-order-mid">
                                                <span>SL: <strong>${ct.soLuong}</strong> × ${formatMoney(ct.donGiaBan)}</span>
                                                <span class="badge ${ct.loaiPhucVu === "MANG_VE" ? "badge-takeaway" : ""}">
                                                    ${ct.loaiPhucVu === "MANG_VE" ? "Mang về" : "Tại bàn"}
                                                </span>
                                            </div>
                                            <div class="tv1-order-mid" style="margin-top:4px;">
                                                ${getStatusBadge(ct.trangThai)}
                                                ${isPaid ? `<span class="badge badge-paid">Đã xuất HĐ #${ct.maHd}</span>` : ""}
                                            </div>
                                            ${ct.ghiChu ? `<div class="tv1-order-note">Ghi chú: ${escapeHtml(ct.ghiChu)}</div>` : ""}
                                            ${ct.maLyDo ? `<div class="tv1-order-note">Lý do: ${escapeHtml(ct.maLyDo)} ${ct.ghiChuLyDo ? `(${escapeHtml(ct.ghiChuLyDo)})` : ""}</div>` : ""}

                                            ${!isCancelled && !isPaid ? `
                                                <div class="tv1-order-actions">
                                                    <button type="button" class="btn btn-outline btn-sm btn-giam-sl"
                                                            data-mact="${ct.maCt}" data-sl="${ct.soLuong}">
                                                        Giảm SL (-1)
                                                    </button>
                                                    <button type="button" class="btn btn-danger btn-sm btn-huy-mon"
                                                            data-mact="${ct.maCt}">
                                                        Hủy món
                                                    </button>
                                                </div>
                                            ` : ""}
                                        </div>
                                    `;
                    }).join("")}
                        </div>

                        <div class="summary-box">
                            <div class="summary-row total" style="margin-top:0;padding-top:0;border-top:none;">
                                <span>Tạm tính chưa VAT</span>
                                <span>${formatMoney(tongTamTinh)}</span>
                            </div>
                        </div>
                    ` : ""}
                </section>
            </div>
        `;
    }

    function renderAdminView() {
        return `
            <div class="card">
                <div class="section-header">
                    <h3>Quản lý Danh mục Hệ thống (EF Core CRUD — Phân quyền RLS/GRANT)</h3>
                    <div class="filter-bar" style="margin-bottom:0;">
                        <button class="btn btn-sm ${state.adminEntity === "mon-an" ? "btn-primary" : "btn-outline"}" data-admin-tab="mon-an">Món ăn</button>
                        <button class="btn btn-sm ${state.adminEntity === "danh-muc" ? "btn-primary" : "btn-outline"}" data-admin-tab="danh-muc">Danh mục</button>
                        <button class="btn btn-sm ${state.adminEntity === "ban" ? "btn-primary" : "btn-outline"}" data-admin-tab="ban">Bàn</button>
                        <button class="btn btn-sm ${state.adminEntity === "nhan-vien" ? "btn-primary" : "btn-outline"}" data-admin-tab="nhan-vien">Nhân viên</button>
                    </div>
                </div>
                <p style="font-size:13px;color:var(--muted);margin-bottom:14px;">
                    Lưu ý: CSDL chỉ cấp quyền INSERT/UPDATE/DELETE các bảng danh mục cho <strong>role_quanly</strong>.
                    Nếu đăng nhập bằng Phục vụ/Bếp/Thu ngân và bấm Thêm/Sửa/Khóa, PostgreSQL sẽ chặn lỗi <code>42501</code>.
                </p>

                ${renderAdminEntityContent()}
            </div>
        `;
    }

    function renderAdminEntityContent() {
        if (state.adminEntity === "danh-muc") {
            return `
                <form id="form-add-dm" class="tv1-inline-form">
                    <input type="text" name="tenDm" placeholder="Tên danh mục mới *" required />
                    <input type="text" name="moTa" placeholder="Mô tả..." />
                    <button type="submit" class="btn btn-primary btn-sm">+ Thêm danh mục</button>
                </form>
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Mã</th><th>Tên danh mục</th><th>Mô tả</th><th>Trạng thái</th><th class="text-right">Thao tác</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${state.adminDanhMucs.map(dm => `
                            <tr>
                                <td>#${dm.maDm}</td>
                                <td><strong>${escapeHtml(dm.tenDm)}</strong></td>
                                <td>${escapeHtml(dm.moTa || "-")}</td>
                                <td>${dm.isActive ? `<span class="badge badge-ready">Hoạt động</span>` : `<span class="badge badge-cancel">Ngừng</span>`}</td>
                                <td class="text-right">
                                    <button class="btn btn-danger btn-sm btn-del-dm" data-id="${dm.maDm}">Ngừng kích hoạt</button>
                                </td>
                            </tr>
                        `).join("")}
                    </tbody>
                </table>
            `;
        }

        if (state.adminEntity === "mon-an") {
            return `
                <form id="form-add-mon" class="tv1-inline-form">
                    <select name="maDm" required>
                        ${state.adminDanhMucs.map(dm => `<option value="${dm.maDm}">${escapeHtml(dm.tenDm)}</option>`).join("")}
                    </select>
                    <input type="text" name="tenMon" placeholder="Tên món ăn *" required />
                    <input type="number" name="donGia" placeholder="Đơn giá (VNĐ) *" min="0" step="1000" required />
                    <input type="text" name="donViTinh" value="Phần" placeholder="ĐVT" required />
                    <select name="canCheBien">
                        <option value="true">Bếp chế biến (BR04)</option>
                        <option value="false">Không chế biến (Lên ngay)</option>
                    </select>
                    <button type="submit" class="btn btn-primary btn-sm">+ Thêm món</button>
                </form>
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Mã</th><th>Danh mục</th><th>Tên món</th><th class="text-right">Đơn giá</th><th>Chế biến</th><th>Trạng thái</th><th class="text-right">Thao tác</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${state.adminMonAns.map(m => `
                            <tr>
                                <td>#${m.maMon}</td>
                                <td>${escapeHtml(m.tenDm)}</td>
                                <td><strong>${escapeHtml(m.tenMon)}</strong></td>
                                <td class="text-right">${formatMoney(m.donGia)} / ${escapeHtml(m.donViTinh)}</td>
                                <td>${m.canCheBien ? "Có" : "Không"}</td>
                                <td>${m.trangThai === "DANG_BAN" ? `<span class="badge badge-ready">Đang bán</span>` : `<span class="badge badge-cancel">${escapeHtml(m.trangThai)}</span>`}</td>
                                <td class="text-right">
                                    <button class="btn btn-danger btn-sm btn-del-mon" data-id="${m.maMon}">Ngừng bán</button>
                                </td>
                            </tr>
                        `).join("")}
                    </tbody>
                </table>
            `;
        }

        if (state.adminEntity === "ban") {
            return `
                <form id="form-add-ban" class="tv1-inline-form">
                    <input type="text" name="tenBan" placeholder="Tên bàn (VD: Bàn 11) *" required />
                    <input type="text" name="khuVuc" placeholder="Khu vực (VD: Tầng 1) *" required />
                    <input type="number" name="sucChua" value="4" min="1" max="50" required />
                    <button type="submit" class="btn btn-primary btn-sm">+ Thêm bàn</button>
                </form>
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Mã</th><th>Tên bàn</th><th>Khu vực</th><th>Sức chứa</th><th>Trạng thái bàn</th><th>Kích hoạt</th><th class="text-right">Thao tác</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${state.adminBans.map(b => `
                            <tr>
                                <td>#${b.maBan}</td>
                                <td><strong>${escapeHtml(b.tenBan)}</strong></td>
                                <td>${escapeHtml(b.khuVuc)}</td>
                                <td>${b.sucChua} ghế</td>
                                <td>${escapeHtml(b.trangThai)}</td>
                                <td>${b.isActive ? `<span class="badge badge-ready">Hoạt động</span>` : `<span class="badge badge-cancel">Khóa</span>`}</td>
                                <td class="text-right">
                                    <button class="btn btn-danger btn-sm btn-del-ban" data-id="${b.maBan}">Khóa bàn</button>
                                </td>
                            </tr>
                        `).join("")}
                    </tbody>
                </table>
            `;
        }

        return `
            <form id="form-add-nv" class="tv1-inline-form">
                <input type="text" name="hoTen" placeholder="Họ tên *" required />
                <input type="text" name="taiKhoan" placeholder="Tài khoản *" required />
                <input type="password" name="matKhau" placeholder="Mật khẩu *" required />
                <select name="vaiTro">
                    <option value="PHUC_VU">PHUC_VU</option>
                    <option value="BEP">BEP</option>
                    <option value="THU_NGAN">THU_NGAN</option>
                    <option value="QUAN_LY">QUAN_LY</option>
                </select>
                <input type="password" name="pin" placeholder="PIN (nếu Quản lý)" maxlength="6" />
                <button type="submit" class="btn btn-primary btn-sm">+ Thêm nhân viên</button>
            </form>
            <table class="data-table">
                <thead>
                    <tr>
                        <th>ID</th><th>Họ tên</th><th>Tài khoản</th><th>Vai trò</th><th>PIN duyệt</th><th>Trạng thái</th><th class="text-right">Thao tác</th>
                    </tr>
                </thead>
                <tbody>
                    ${state.adminNhanViens.map(nv => `
                        <tr>
                            <td>#${nv.maNv}</td>
                            <td><strong>${escapeHtml(nv.hoTen)}</strong></td>
                            <td>${escapeHtml(nv.taiKhoan)}</td>
                            <td><span class="role-badge">${escapeHtml(nv.vaiTro)}</span></td>
                            <td>${nv.coPin ? "Đã cài" : "-"}</td>
                            <td>${nv.isActive ? `<span class="badge badge-ready">Hoạt động</span>` : `<span class="badge badge-cancel">Đã khóa</span>`}</td>
                            <td class="text-right">
                                <button class="btn btn-danger btn-sm btn-del-nv" data-id="${nv.maNv}">Khóa TK</button>
                            </td>
                        </tr>
                    `).join("")}
                </tbody>
            </table>
        `;
    }

    // ==================== MAIN RENDER & EVENTS ====================
    function render() {
        container.innerHTML = `
            <div class="tv1-subnav">
                <div>
                    <strong>Phân hệ Bàn, Gọi món & Danh mục (TV1)</strong>
                    <span style="font-size:13px;color:var(--muted);margin-left:8px;">
                        Nhân viên: ${escapeHtml(session.hoTen)} (${escapeHtml(session.vaiTro)})
                    </span>
                </div>
                <div style="display:flex;gap:8px;">
                    <button class="btn btn-sm ${state.subView === "pos" ? "btn-primary" : "btn-outline"}" id="btn-view-pos">
                        1. Sơ đồ bàn & Gọi món
                    </button>
                    <button class="btn btn-sm ${state.subView === "admin" ? "btn-primary" : "btn-outline"}" id="btn-view-admin">
                        2. Quản lý Danh mục (CRUD)
                    </button>
                </div>
            </div>

            ${renderErrorBanner()}

            ${state.subView === "pos" ? renderPosView() : renderAdminView()}

            <div id="tv1-modal-root"></div>
        `;

        bindEvents();
    }

    function bindEvents() {
        container.querySelector("#btn-dismiss-err")?.addEventListener("click", () => {
            clearError();
            render();
        });

        container.querySelector("#btn-view-pos")?.addEventListener("click", () => {
            clearError();
            state.subView = "pos";
            loadPosBaseData(true);
        });

        container.querySelector("#btn-view-admin")?.addEventListener("click", () => {
            clearError();
            state.subView = "admin";
            loadAdminData();
        });

        if (state.subView === "pos") {
            container.querySelector("#btn-refresh-pos")?.addEventListener("click", () => {
                clearError();
                loadPosBaseData(true);
            });

            container.querySelectorAll("[data-kv]").forEach(btn => {
                btn.addEventListener("click", () => {
                    state.filterKhuVuc = btn.dataset.kv;
                    render();
                });
            });

            container.querySelectorAll(".tv1-table-card").forEach(card => {
                card.addEventListener("click", () => handleSelectBan(Number(card.dataset.maban)));
            });

            container.querySelectorAll("[data-dm]").forEach(btn => {
                btn.addEventListener("click", () => {
                    state.filterMaDm = btn.dataset.dm;
                    render();
                });
            });

            const searchInput = container.querySelector("#input-search-mon");
            if (searchInput) {
                searchInput.addEventListener("input", (e) => {
                    state.searchMon = e.target.value;
                    render();
                    const nextInput = container.querySelector("#input-search-mon");
                    if (nextInput) {
                        nextInput.focus();
                        nextInput.setSelectionRange(nextInput.value.length, nextInput.value.length);
                    }
                });
            }

            container.querySelectorAll(".tv1-menu-item").forEach(form => {
                form.addEventListener("submit", (e) => {
                    e.preventDefault();
                    const fd = new FormData(form);
                    handleGoiMon(
                        form.dataset.mamon,
                        fd.get("soLuong"),
                        fd.get("loaiPhucVu"),
                        fd.get("ghiChu")
                    );
                });
            });

            container.querySelector("#btn-mo-ban")?.addEventListener("click", (e) => {
                handleMoBan(Number(e.currentTarget.dataset.maban));
            });

            container.querySelector("#btn-open-chuyen-ban")?.addEventListener("click", () => {
                if (state.currentPhieu) openChuyenBanModal(state.currentPhieu);
            });

            container.querySelectorAll(".btn-giam-sl").forEach(btn => {
                btn.addEventListener("click", () => {
                    handleGiamSoLuong(Number(btn.dataset.mact), Number(btn.dataset.sl));
                });
            });

            container.querySelectorAll(".btn-huy-mon").forEach(btn => {
                btn.addEventListener("click", () => {
                    const maCt = Number(btn.dataset.mact);
                    const item = state.currentPhieu?.chiTietMons.find(x => x.maCt === maCt);
                    if (item) openHuyMonModal(item);
                });
            });
        } else {
            container.querySelectorAll("[data-admin-tab]").forEach(btn => {
                btn.addEventListener("click", () => {
                    clearError();
                    state.adminEntity = btn.dataset.adminTab;
                    loadAdminData();
                });
            });

            container.querySelector("#form-add-dm")?.addEventListener("submit", async (e) => {
                e.preventDefault();
                clearError();
                const fd = new FormData(e.target);
                try {
                    await ApiClient.post("/api/DanhMuc/loai", {
                        tenDm: fd.get("tenDm"),
                        moTa: fd.get("moTa") || null
                    });
                    showToast("Thêm danh mục thành công.", "success");
                    await loadAdminData();
                } catch (err) {
                    captureError(err);
                    render();
                }
            });

            container.querySelectorAll(".btn-del-dm").forEach(btn => {
                btn.addEventListener("click", async () => {
                    clearError();
                    try {
                        const res = await ApiClient.delete(`/api/DanhMuc/loai/${btn.dataset.id}`);
                        showToast(res.message || "Đã ngừng kích hoạt danh mục.", "success");
                        await loadAdminData();
                    } catch (err) {
                        captureError(err);
                        render();
                    }
                });
            });

            container.querySelector("#form-add-mon")?.addEventListener("submit", async (e) => {
                e.preventDefault();
                clearError();
                const fd = new FormData(e.target);
                try {
                    await ApiClient.post("/api/DanhMuc/mon-an", {
                        maDm: Number(fd.get("maDm")),
                        tenMon: fd.get("tenMon"),
                        donGia: Number(fd.get("donGia")),
                        donViTinh: fd.get("donViTinh") || "Phần",
                        canCheBien: fd.get("canCheBien") === "true",
                        trangThai: "DANG_BAN"
                    });
                    showToast("Thêm món ăn thành công.", "success");
                    await loadAdminData();
                } catch (err) {
                    captureError(err);
                    render();
                }
            });

            container.querySelectorAll(".btn-del-mon").forEach(btn => {
                btn.addEventListener("click", async () => {
                    clearError();
                    try {
                        const res = await ApiClient.delete(`/api/DanhMuc/mon-an/${btn.dataset.id}`);
                        showToast(res.message || "Đã ngừng bán món.", "success");
                        await loadAdminData();
                    } catch (err) {
                        captureError(err);
                        render();
                    }
                });
            });

            container.querySelector("#form-add-ban")?.addEventListener("submit", async (e) => {
                e.preventDefault();
                clearError();
                const fd = new FormData(e.target);
                try {
                    await ApiClient.post("/api/DanhMuc/ban", {
                        tenBan: fd.get("tenBan"),
                        khuVuc: fd.get("khuVuc"),
                        sucChua: Number(fd.get("sucChua"))
                    });
                    showToast("Thêm bàn thành công.", "success");
                    await loadAdminData();
                } catch (err) {
                    captureError(err);
                    render();
                }
            });

            container.querySelectorAll(".btn-del-ban").forEach(btn => {
                btn.addEventListener("click", async () => {
                    clearError();
                    try {
                        const res = await ApiClient.delete(`/api/DanhMuc/ban/${btn.dataset.id}`);
                        showToast(res.message || "Đã khóa bàn.", "success");
                        await loadAdminData();
                    } catch (err) {
                        captureError(err);
                        render();
                    }
                });
            });

            container.querySelector("#form-add-nv")?.addEventListener("submit", async (e) => {
                e.preventDefault();
                clearError();
                const fd = new FormData(e.target);
                try {
                    await ApiClient.post("/api/DanhMuc/nhan-vien", {
                        hoTen: fd.get("hoTen"),
                        taiKhoan: fd.get("taiKhoan"),
                        matKhau: fd.get("matKhau"),
                        vaiTro: fd.get("vaiTro"),
                        pin: fd.get("pin") || null
                    });
                    showToast("Thêm nhân viên thành công.", "success");
                    await loadAdminData();
                } catch (err) {
                    captureError(err);
                    render();
                }
            });

            container.querySelectorAll(".btn-del-nv").forEach(btn => {
                btn.addEventListener("click", async () => {
                    clearError();
                    try {
                        const res = await ApiClient.delete(`/api/DanhMuc/nhan-vien/${btn.dataset.id}`);
                        showToast(res.message || "Đã khóa tài khoản nhân viên.", "success");
                        await loadAdminData();
                    } catch (err) {
                        captureError(err);
                        render();
                    }
                });
            });
        }
    }

    loadPosBaseData(false);
}