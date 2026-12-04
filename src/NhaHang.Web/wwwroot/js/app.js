import { AuthStore } from "./core/auth-store.js?v=20261204d";
import { showToast } from "./core/api-client.js?v=20261204d";
import { renderLoginPage } from "./pages/login.js?v=20261204d";
import { renderGoiMonPage } from "./pages/goi-mon.js?v=20261204d";
import { renderBepPage } from "./pages/bep.js?v=20261204d";
import { renderThuNganPage } from "./pages/thu-ngan.js?v=20261204d";
import { renderBaoCaoPage } from "./pages/bao-cao.js?v=20261204d";

function escapeHtml(value) {
    if (value === null || value === undefined) return "";
    return String(value)
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;")
        .replace(/"/g, "&quot;")
        .replace(/'/g, "&#39;");
}

const TABS = [
    { id: "goi-mon", label: "1. Bàn & Gọi món", render: renderGoiMonPage },
    { id: "bep", label: "2. Màn hình Bếp (KDS)", render: renderBepPage },
    { id: "thu-ngan", label: "3. Thu ngân & Thanh toán", render: renderThuNganPage },
    { id: "bao-cao", label: "4. Báo cáo & Nhật ký", render: renderBaoCaoPage }
];

function formatRoleLabel(vaiTro) {
    switch (vaiTro) {
        case "PHUC_VU": return "Phục vụ";
        case "BEP": return "Bếp";
        case "THU_NGAN": return "Thu ngân";
        case "QUAN_LY": return "Quản lý";
        default: return vaiTro || "";
    }
}

function getDefaultTabByRole(vaiTro) {
    switch (vaiTro) {
        case "PHUC_VU": return "goi-mon";
        case "BEP": return "bep";
        case "THU_NGAN": return "thu-ngan";
        case "QUAN_LY": return "bao-cao";
        default: return "goi-mon";
    }
}

const appRoot = document.getElementById("app");

function renderMainShell(session) {
    let activeTabId = getDefaultTabByRole(session.vaiTro);

    appRoot.innerHTML = `
        <header class="topbar">
            <div class="brand">
                <span>NhaHangPOS</span>
            </div>
            <nav class="nav-tabs" id="nav-tabs"></nav>
            <div class="user-info">
                <span><strong>${escapeHtml(session.hoTen)}</strong> (ID: ${escapeHtml(session.maNv)})</span>
                <span class="role-badge">${escapeHtml(formatRoleLabel(session.vaiTro))}</span>
                <button id="btn-logout" class="btn btn-outline btn-sm">Đăng xuất</button>
            </div>
        </header>
        <main class="main-content">
            <div id="page-container"></div>
        </main>
    `;

    const navTabs = appRoot.querySelector("#nav-tabs");
    const pageContainer = appRoot.querySelector("#page-container");
    let currentCleanup = null;

    function runCurrentCleanup() {
        document.querySelectorAll(".modal-backdrop").forEach(el => el.remove());
        if (typeof currentCleanup === "function") {
            try {
                currentCleanup();
            } finally {
                currentCleanup = null;
            }
        }
    }

    function switchTab(tabId) {
        runCurrentCleanup();
        activeTabId = tabId;
        navTabs.innerHTML = TABS.map(t => `
            <button class="nav-tab ${t.id === activeTabId ? "active" : ""}" data-tab="${t.id}">
                ${t.label}
            </button>
        `).join("");

        navTabs.querySelectorAll(".nav-tab").forEach(btn => {
            btn.addEventListener("click", () => switchTab(btn.dataset.tab));
        });

        const currentTab = TABS.find(t => t.id === activeTabId) || TABS[0];
        const maybeCleanup = currentTab.render(pageContainer, session);
        currentCleanup = typeof maybeCleanup === "function" ? maybeCleanup : null;
    }

    const onAuthExpired = () => runCurrentCleanup();
    window.addEventListener("auth:expired", onAuthExpired, { once: true });

    appRoot.querySelector("#btn-logout").addEventListener("click", () => {
        window.removeEventListener("auth:expired", onAuthExpired);
        runCurrentCleanup();
        AuthStore.clearSession();
        showToast("Đã đăng xuất khỏi hệ thống.", "info");
        bootstrap();
    });

    switchTab(activeTabId);
}

function bootstrap() {
    const session = AuthStore.getSession();
    if (!session || !session.token) {
        renderLoginPage(appRoot, (newSession) => renderMainShell(newSession));
        return;
    }
    renderMainShell(session);
}

window.addEventListener("auth:expired", () => {
    showToast("Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại.", "error");
    bootstrap();
});

bootstrap();