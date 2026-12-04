import { ApiClient, showToast } from "../core/api-client.js?v=20261204d";
import { openModalPinQuanLy } from "../shared/modal-pin-quan-ly.js?v=20261204d";

const AUTO_REFRESH_MS = 7000;

const FILTERS = [
    { value: "", label: "Tất cả" },
    { value: "CHO_CHE_BIEN", label: "Chờ chế biến" },
    { value: "DANG_CHE_BIEN", label: "Đang chế biến" }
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

function formatClock(isoString) {
    if (!isoString) return "--:--";
    const d = new Date(isoString);
    if (Number.isNaN(d.getTime())) return "--:--";
    return d.toLocaleTimeString("vi-VN", { hour: "2-digit", minute: "2-digit", second: "2-digit" });
}

function formatWaitingInfo(isoString) {
    if (!isoString) return { text: "Không rõ", isLate: false };
    const startMs = new Date(isoString).getTime();
    if (Number.isNaN(startMs)) return { text: "Không rõ", isLate: false };

    const diffSec = Math.max(0, Math.floor((Date.now() - startMs) / 1000));
    const totalMin = Math.floor(diffSec / 60);
    const hours = Math.floor(totalMin / 60);
    const mins = totalMin % 60;

    let text;
    if (totalMin < 1) {
        text = "Vừa gọi (< 1 phút)";
    } else if (hours === 0) {
        text = `Chờ ${mins} phút`;
    } else {
        text = `Chờ ${hours}g ${mins}p`;
    }

    return { text, isLate: totalMin >= 15 };
}

function renderStatusBadge(trangThai) {
    switch (trangThai) {
        case "CHO_CHE_BIEN":
            return `<span class="badge kds-badge-waiting">Chờ chế biến</span>`;
        case "DANG_CHE_BIEN":
            return `<span class="badge kds-badge-cooking">Đang chế biến</span>`;
        case "DA_LEN_MON":
            return `<span class="badge badge-ready">Đã lên món</span>`;
        case "DA_HUY":
        case "HUY_THUONG":
            return `<span class="badge badge-cancel">Đã hủy</span>`;
        case "HUY_HAO_HUT":
            return `<span class="badge badge-cancel">Hủy hao hụt</span>`;
        default:
            return `<span class="badge">${escapeHtml(trangThai)}</span>`;
    }
}

function renderLoaiPhucVuBadge(loaiPhucVu) {
    if (loaiPhucVu === "MANG_VE") {
        return `<span class="badge badge-takeaway">Mang về</span>`;
    }
    if (loaiPhucVu === "TAI_BAN" || !loaiPhucVu) {
        return `<span class="badge kds-badge-dinein">Tại bàn</span>`;
    }
    return `<span class="badge kds-badge-dinein">${escapeHtml(loaiPhucVu)}</span>`;
}

export function renderBepPage(container, session) {
    let selectedFilter = "";
    let items = [];
    let isLoading = false;
    let hasLoadedOnce = false;
    let latestRequestId = 0;
    let isModalOpen = false;
    let isDisposed = false;
    let autoRefreshEnabled = true;
    let autoRefreshPausedReason = null;
    let refreshTimerId = null;
    let lastUpdatedAt = null;
    let activeError = null;
    const busyMaCt = new Set();

    container.innerHTML = `
        <div id="bep-kds-root" class="kds-page">
            <div class="card kds-toolbar-card">
                <div class="kds-header-row">
                    <div>
                        <h2 class="kds-title">Màn hình Bếp (KDS) — Danh sách chế biến</h2>
                        <p class="kds-subtitle">
                            Nhân viên bếp: <strong>${escapeHtml(session.hoTen)}</strong>
                            · Hiển thị các món cần chế biến theo thứ tự gọi sớm nhất trước.
                        </p>
                    </div>
                    <div class="kds-header-actions">
                        <button type="button" id="btn-bep-whoami" class="btn btn-outline btn-sm">
                            Trạng thái phiên
                        </button>
                        <button type="button" id="btn-bep-refresh" class="btn btn-primary btn-sm">
                            Làm mới ngay
                        </button>
                    </div>
                </div>

                <div class="kds-controls-row">
                    <div class="filter-bar kds-filter-bar" id="bep-filter-bar"></div>
                    <div class="kds-auto-box">
                        <label class="kds-toggle-label">
                            <input type="checkbox" id="chk-bep-auto" checked />
                            <span>Tự làm mới (7s)</span>
                        </label>
                        <span id="bep-auto-status" class="kds-meta-pill">Đang bật (7s)</span>
                        <span id="bep-last-updated" class="kds-meta-text">Chưa tải</span>
                    </div>
                </div>

                <div class="kds-stats-row" id="bep-stats-row"></div>
            </div>

            <div id="bep-whoami-panel" class="card kds-whoami-panel" style="display:none;">
                <div class="section-header" style="margin-bottom:8px;padding-bottom:8px;">
                    <h3>Thông tin phiên làm việc hiện tại</h3>
                    <button type="button" id="btn-close-whoami" class="btn btn-outline btn-sm">Ẩn</button>
                </div>
                <pre id="bep-whoami-out" class="kds-code-box"></pre>
            </div>

            <div id="bep-error-banner" class="kds-error-banner" style="display:none;" role="alert"></div>

            <div id="bep-list-container" class="kds-list-container"></div>
        </div>
    `;

    const rootEl = container.querySelector("#bep-kds-root");
    const filterBarEl = container.querySelector("#bep-filter-bar");
    const statsRowEl = container.querySelector("#bep-stats-row");
    const listContainerEl = container.querySelector("#bep-list-container");
    const errorBannerEl = container.querySelector("#bep-error-banner");
    const btnRefresh = container.querySelector("#btn-bep-refresh");
    const btnWhoAmI = container.querySelector("#btn-bep-whoami");
    const whoAmIPanel = container.querySelector("#bep-whoami-panel");
    const whoAmIOut = container.querySelector("#bep-whoami-out");
    const btnCloseWhoAmI = container.querySelector("#btn-close-whoami");
    const chkAuto = container.querySelector("#chk-bep-auto");
    const autoStatusEl = container.querySelector("#bep-auto-status");
    const lastUpdatedEl = container.querySelector("#bep-last-updated");

    function isAlive() {
        return !isDisposed && rootEl.isConnected;
    }

    function stopAutoRefreshTimer() {
        if (refreshTimerId !== null) {
            clearInterval(refreshTimerId);
            refreshTimerId = null;
        }
    }

    function updateAutoStatusUI() {
        if (!isAlive()) return;
        chkAuto.checked = autoRefreshEnabled;

        if (!autoRefreshEnabled) {
            autoStatusEl.className = "kds-meta-pill kds-meta-paused";
            autoStatusEl.textContent = autoRefreshPausedReason
                ? `Tạm dừng (${autoRefreshPausedReason})`
                : "Đã tắt tự làm mới";
        } else if (isModalOpen) {
            autoStatusEl.className = "kds-meta-pill kds-meta-paused";
            autoStatusEl.textContent = "Tạm dừng (đang mở Modal PIN)";
        } else {
            autoStatusEl.className = "kds-meta-pill kds-meta-active";
            autoStatusEl.textContent = "Đang bật (mỗi 7 giây)";
        }

        lastUpdatedEl.textContent = lastUpdatedAt
            ? `Cập nhật lúc ${lastUpdatedAt.toLocaleTimeString("vi-VN")}`
            : "Chưa có dữ liệu";
    }

    function syncAutoRefreshTimer() {
        stopAutoRefreshTimer();
        if (isAlive() && autoRefreshEnabled && !isModalOpen) {
            refreshTimerId = setInterval(() => {
                if (!isAlive()) {
                    stopAutoRefreshTimer();
                    return;
                }
                if (!isLoading && !isModalOpen) {
                    loadManHinhBep({ isAuto: true });
                }
            }, AUTO_REFRESH_MS);
        }
        updateAutoStatusUI();
    }

    function renderErrorBanner() {
        if (!isAlive()) return;
        if (!activeError) {
            errorBannerEl.style.display = "none";
            errorBannerEl.innerHTML = "";
            return;
        }

        const httpBadge = activeError.statusCode
            ? `<span class="kds-err-code">HTTP ${escapeHtml(activeError.statusCode)}</span>`
            : "";
        const sqlBadge = activeError.sqlState
            ? `<span class="kds-err-sqlstate">SQLSTATE ${escapeHtml(activeError.sqlState)}</span>`
            : "";
        const pauseNote = (activeError.statusCode === 403 || activeError.statusCode === 401)
            ? `<div class="kds-err-note">Đã tự động tạm dừng làm mới 7s để tránh lặp lỗi & trùng dòng nhật ký. Bạn vẫn có thể bấm <strong>Làm mới ngay</strong> để kiểm tra lại.</div>`
            : "";

        errorBannerEl.style.display = "flex";
        errorBannerEl.innerHTML = `
            <div class="kds-err-content">
                <div class="kds-err-badges">
                    <strong>Không thể thực hiện thao tác</strong>
                    ${httpBadge}
                    ${sqlBadge}
                </div>
                <div class="kds-err-message">${escapeHtml(activeError.message)}</div>
                ${pauseNote}
            </div>
            <button type="button" id="btn-dismiss-bep-err" class="btn btn-outline btn-sm">Đóng</button>
        `;

        errorBannerEl.querySelector("#btn-dismiss-bep-err")?.addEventListener("click", () => {
            activeError = null;
            renderErrorBanner();
        });
    }

    function renderFilters() {
        if (!isAlive()) return;
        filterBarEl.innerHTML = FILTERS.map(f => `
            <button
                type="button"
                class="btn btn-sm ${selectedFilter === f.value ? "btn-primary" : "btn-outline"}"
                data-filter="${escapeHtml(f.value)}"
            >
                ${escapeHtml(f.label)}
            </button>
        `).join("");

        filterBarEl.querySelectorAll("button[data-filter]").forEach(btn => {
            btn.addEventListener("click", () => {
                const next = btn.dataset.filter;
                if (selectedFilter === next) return;
                selectedFilter = next;
                renderFilters();
                loadManHinhBep({ isAuto: false });
            });
        });
    }

    function renderStats() {
        if (!isAlive()) return;
        const total = items.length;
        const waitingCount = items.filter(x => x.trangThai === "CHO_CHE_BIEN").length;
        const cookingCount = items.filter(x => x.trangThai === "DANG_CHE_BIEN").length;

        statsRowEl.innerHTML = `
            <div class="kds-stat-chip">
                <span class="kds-stat-label">Đang hiển thị</span>
                <strong class="kds-stat-value">${total} món</strong>
            </div>
            <div class="kds-stat-chip kds-stat-waiting">
                <span class="kds-stat-label">Chờ chế biến</span>
                <strong class="kds-stat-value">${waitingCount}</strong>
            </div>
            <div class="kds-stat-chip kds-stat-cooking">
                <span class="kds-stat-label">Đang chế biến</span>
                <strong class="kds-stat-value">${cookingCount}</strong>
            </div>
        `;
    }

    function renderList() {
        if (!isAlive()) return;
        renderStats();

        if (!hasLoadedOnce && isLoading && !activeError) {
            listContainerEl.innerHTML = `
                <div class="card kds-empty-box">
                    <p>Đang tải danh sách món chờ chế biến...</p>
                </div>
            `;
            return;
        }

        if (items.length === 0) {
            let emptyHint;
            if (activeError) {
                emptyHint = "Không thể tải danh sách món do lỗi phân quyền hoặc kết nối (xem chi tiết ở khung báo lỗi phía trên).";
            } else if (selectedFilter === "CHO_CHE_BIEN") {
                emptyHint = "Hiện chưa có món nào đang chờ chế biến.";
            } else if (selectedFilter === "DANG_CHE_BIEN") {
                emptyHint = "Hiện chưa có món nào đang chế biến.";
            } else {
                emptyHint = "Hiện chưa có món nào đang chờ hoặc đang chế biến.";
            }

            listContainerEl.innerHTML = `
                <div class="card kds-empty-box">
                    <h3>Danh sách bếp trống</h3>
                    <p>${escapeHtml(emptyHint)}</p>
                </div>
            `;
            return;
        }

        listContainerEl.innerHTML = `
            <div class="kds-grid">
                ${items.map((item, idx) => {
                    const wait = formatWaitingInfo(item.thoiGianGoi);
                    const isBusy = busyMaCt.has(item.maCt);
                    const isWaiting = item.trangThai === "CHO_CHE_BIEN";
                    const isCooking = item.trangThai === "DANG_CHE_BIEN";
                    const cardToneClass = isWaiting
                        ? "kds-card-waiting"
                        : (isCooking ? "kds-card-cooking" : "");

                    const actionsHtml = isWaiting
                        ? `
                            <button
                                type="button"
                                class="btn btn-primary kds-action-btn"
                                data-action="nhan-nau"
                                data-mact="${item.maCt}"
                                ${isBusy ? "disabled" : ""}
                            >
                                ${isBusy ? "Đang xử lý..." : "Nhận nấu"}
                            </button>
                        `
                        : (isCooking
                            ? `
                                <button
                                    type="button"
                                    class="btn kds-btn-success kds-action-btn"
                                    data-action="hoan-thanh"
                                    data-mact="${item.maCt}"
                                    ${isBusy ? "disabled" : ""}
                                >
                                    ${isBusy ? "Đang xử lý..." : "Hoàn thành"}
                                </button>
                                <button
                                    type="button"
                                    class="btn btn-danger kds-action-btn"
                                    data-action="huy-pin"
                                    data-mact="${item.maCt}"
                                    ${isBusy ? "disabled" : ""}
                                >
                                    Hủy ngoại lệ (PIN)
                                </button>
                            `
                            : "");

                    return `
                        <article class="card kds-ticket ${cardToneClass}">
                            <div class="kds-ticket-top">
                                <div class="kds-table-wrap">
                                    <span class="kds-fifo-index">#${idx + 1}</span>
                                    <strong class="kds-table-name">${escapeHtml(item.tenBan)}</strong>
                                    <span class="kds-meta-id">Phiếu #${item.maPhieu} · CT #${item.maCt}</span>
                                </div>
                                ${renderStatusBadge(item.trangThai)}
                            </div>

                            <div class="kds-dish-row">
                                <div class="kds-dish-name">${escapeHtml(item.tenMon)}</div>
                                <span class="kds-qty-badge">x${item.soLuong}</span>
                            </div>

                            <div class="kds-meta-row">
                                ${renderLoaiPhucVuBadge(item.loaiPhucVu)}
                                <span class="kds-wait-badge ${wait.isLate ? "kds-wait-late" : ""}">
                                    ${escapeHtml(wait.text)} (gọi ${escapeHtml(formatClock(item.thoiGianGoi))})
                                </span>
                            </div>

                            <div class="kds-note-box ${item.ghiChu ? "" : "kds-note-empty"}">
                                <strong>Ghi chú:</strong> ${item.ghiChu ? escapeHtml(item.ghiChu) : "Không có"}
                            </div>

                            <div class="kds-ticket-actions">
                                ${actionsHtml}
                            </div>
                        </article>
                    `;
                }).join("")}
            </div>
        `;

        listContainerEl.querySelectorAll("button[data-action]").forEach(btn => {
            btn.addEventListener("click", () => {
                const maCt = Number(btn.dataset.mact);
                const action = btn.dataset.action;
                const targetItem = items.find(x => x.maCt === maCt);
                if (!targetItem) return;

                if (action === "nhan-nau") {
                    handleNhanNau(targetItem);
                } else if (action === "hoan-thanh") {
                    handleHoanThanh(targetItem);
                } else if (action === "huy-pin") {
                    handleHuyNgoaiLe(targetItem);
                }
            });
        });
    }

    async function loadManHinhBep({ isAuto = false, preserveError = false } = {}) {
        if (!isAlive()) return;
        if (isAuto && isLoading) return;

        const reqId = ++latestRequestId;
        isLoading = true;
        btnRefresh.disabled = true;
        if (!isAuto) {
            btnRefresh.textContent = "Đang tải...";
        }
        if (!hasLoadedOnce) {
            renderList();
        }

        try {
            const query = selectedFilter
                ? `?trangThai=${encodeURIComponent(selectedFilter)}`
                : "";
            const data = await ApiClient.get(`/api/bep/man-hinh-bep${query}`);
            if (!isAlive() || reqId !== latestRequestId) return;

            items = Array.isArray(data)
                ? [...data].sort((a, b) => new Date(a.thoiGianGoi) - new Date(b.thoiGianGoi))
                : [];
            lastUpdatedAt = new Date();
            if (!preserveError) {
                activeError = null;
            }
            autoRefreshPausedReason = null;
            hasLoadedOnce = true;
            isLoading = false;

            renderErrorBanner();
            renderList();
            updateAutoStatusUI();
        } catch (err) {
            if (!isAlive() || reqId !== latestRequestId) return;
            activeError = {
                statusCode: err.statusCode || 0,
                sqlState: err.sqlState || null,
                message: err.message || "Không thể tải danh sách màn hình Bếp."
            };

            // Tự động tạm dừng auto-refresh 7s nếu bị 403/401 để tránh spam Toast và trùng log THAT_BAI
            if (err.statusCode === 403 || err.statusCode === 401) {
                items = [];
                autoRefreshEnabled = false;
                autoRefreshPausedReason = err.sqlState
                    ? `HTTP ${err.statusCode} / ${err.sqlState}`
                    : `HTTP ${err.statusCode}`;
                stopAutoRefreshTimer();
            }

            hasLoadedOnce = true;
            isLoading = false;

            renderErrorBanner();
            renderList();
            updateAutoStatusUI();
        } finally {
            if (reqId === latestRequestId) {
                isLoading = false;
                if (isAlive()) {
                    btnRefresh.disabled = false;
                    btnRefresh.textContent = "Làm mới ngay";
                }
            }
        }
    }

    async function handleNhanNau(item) {
        if (busyMaCt.has(item.maCt)) return;
        busyMaCt.add(item.maCt);
        renderList();

        try {
            const res = await ApiClient.put(`/api/bep/nhan-nau/${item.maCt}`, {});
            if (!isAlive()) return;
            activeError = null;
            renderErrorBanner();
            showToast(res?.message || `Đã nhận nấu món "${item.tenMon}".`, "success");
            await loadManHinhBep({ isAuto: false });
        } catch (err) {
            if (!isAlive()) return;
            activeError = {
                statusCode: err.statusCode || 0,
                sqlState: err.sqlState || null,
                message: err.message || "Không thể nhận nấu món."
            };
            renderErrorBanner();
            await loadManHinhBep({ isAuto: false, preserveError: true });
        } finally {
            busyMaCt.delete(item.maCt);
            if (isAlive()) renderList();
        }
    }

    async function handleHoanThanh(item) {
        if (busyMaCt.has(item.maCt)) return;
        busyMaCt.add(item.maCt);
        renderList();

        try {
            const res = await ApiClient.put(`/api/bep/hoan-thanh/${item.maCt}`, {});
            if (!isAlive()) return;
            activeError = null;
            renderErrorBanner();
            showToast(res?.message || `Đã hoàn thành món "${item.tenMon}".`, "success");
            await loadManHinhBep({ isAuto: false });
        } catch (err) {
            if (!isAlive()) return;
            activeError = {
                statusCode: err.statusCode || 0,
                sqlState: err.sqlState || null,
                message: err.message || "Không thể đánh dấu hoàn thành món."
            };
            renderErrorBanner();
            await loadManHinhBep({ isAuto: false, preserveError: true });
        } finally {
            busyMaCt.delete(item.maCt);
            if (isAlive()) renderList();
        }
    }

    async function handleHuyNgoaiLe(item) {
        if (busyMaCt.has(item.maCt) || isModalOpen) return;

        isModalOpen = true;
        syncAutoRefreshTimer();

        let modalResult = null;
        try {
            modalResult = await openModalPinQuanLy({
                title: `Hủy món ngoại lệ — ${item.tenMon} (x${item.soLuong})`,
                description: `${item.tenBan} · Phiếu #${item.maPhieu} · CT #${item.maCt}. Món đang chế biến yêu cầu Quản lý xác thực PIN để hủy.`,
                defaultMaNvDuyet: 4,
                requireLyDo: true,
                submitLabel: "Xác nhận hủy món",
                onSubmit: async (payload) => {
                    return await ApiClient.post(
                        `/api/bep/huy-ngoai-le/${item.maCt}`,
                        {
                            maNvDuyet: payload.maNvDuyet,
                            pin: payload.pin,
                            maLyDo: payload.maLyDo,
                            ghiChu: payload.ghiChu || null
                        },
                        { silentError: true }
                    );
                }
            });
        } finally {
            isModalOpen = false;
            syncAutoRefreshTimer();
        }

        if (!isAlive() || !modalResult) return;

        activeError = null;
        renderErrorBanner();
        showToast(
            modalResult.response?.message || `Đã hủy món ngoại lệ "${item.tenMon}" thành công.`,
            "success"
        );
        await loadManHinhBep({ isAuto: false });
    }

    btnRefresh.addEventListener("click", () => {
        loadManHinhBep({ isAuto: false });
    });

    chkAuto.addEventListener("change", () => {
        autoRefreshEnabled = chkAuto.checked;
        if (autoRefreshEnabled) {
            autoRefreshPausedReason = null;
        }
        syncAutoRefreshTimer();
    });

    btnWhoAmI.addEventListener("click", async () => {
        btnWhoAmI.disabled = true;
        try {
            const res = await ApiClient.get("/api/bep/whoami");
            if (!isAlive()) return;
            whoAmIPanel.style.display = "block";
            whoAmIOut.textContent = JSON.stringify(res, null, 2);
            showToast(`Đang chạy PostgreSQL role: ${res.currentUser} (pool: ${res.sessionUser})`, "success");
        } catch (err) {
            if (!isAlive()) return;
            activeError = {
                statusCode: err.statusCode || 0,
                sqlState: err.sqlState || null,
                message: err.message || "Không thể gọi /api/bep/whoami."
            };
            renderErrorBanner();
        } finally {
            if (isAlive()) btnWhoAmI.disabled = false;
        }
    });

    btnCloseWhoAmI.addEventListener("click", () => {
        whoAmIPanel.style.display = "none";
    });

    renderFilters();
    renderStats();
    renderList();
    syncAutoRefreshTimer();
    loadManHinhBep({ isAuto: false });

    return function cleanupBepPage() {
        isDisposed = true;
        latestRequestId++;
        stopAutoRefreshTimer();
    };
}
