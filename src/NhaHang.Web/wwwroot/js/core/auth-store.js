const SESSION_KEY = "nhahang_pos_session";
const API_URL_KEY = "nhahang_pos_api_url";
const LOCAL_DEFAULT_API_URL = "http://localhost:5189";

function isLocalHostname(hostname) {
    return hostname === "localhost" || hostname === "127.0.0.1";
}

function getDefaultApiBaseUrl() {
    const { protocol, hostname, origin, port } = window.location;
    if (protocol === "http:" || protocol === "https:") {
        if (!isLocalHostname(hostname) || port === "5189") {
            return origin;
        }
    }
    return LOCAL_DEFAULT_API_URL;
}

export const AuthStore = {
    getApiBaseUrl() {
        const fallback = getDefaultApiBaseUrl().replace(/\/+$/, "");
        const saved = localStorage.getItem(API_URL_KEY);
        if (!saved || !saved.trim()) {
            return fallback;
        }

        const normalized = saved.trim().replace(/\/+$/, "");
        const onLocalHost = isLocalHostname(window.location.hostname);
        const pointsToLocal = /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/i.test(normalized);
        const isMixedContent = window.location.protocol === "https:" && normalized.startsWith("http://");

        if ((!onLocalHost && pointsToLocal) || isMixedContent) {
            return fallback;
        }

        return normalized;
    },

    setApiBaseUrl(url) {
        if (url && url.trim()) {
            localStorage.setItem(API_URL_KEY, url.trim().replace(/\/+$/, ""));
        }
    },

    getSession() {
        const raw = localStorage.getItem(SESSION_KEY);
        if (!raw) return null;
        try {
            return JSON.parse(raw);
        } catch {
            this.clearSession();
            return null;
        }
    },

    setSession(loginResponse) {
        const session = {
            token: loginResponse.accessToken,
            expiresAt: loginResponse.expiresAt,
            maNv: loginResponse.user.maNv,
            hoTen: loginResponse.user.hoTen,
            vaiTro: loginResponse.user.vaiTro,
            dbRole: loginResponse.user.dbRole
        };
        localStorage.setItem(SESSION_KEY, JSON.stringify(session));
        return session;
    },

    clearSession() {
        localStorage.removeItem(SESSION_KEY);
    },

    getToken() {
        return this.getSession()?.token || null;
    }
};