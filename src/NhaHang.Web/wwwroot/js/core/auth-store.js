const SESSION_KEY = "nhahang_pos_session";
const API_URL_KEY = "nhahang_pos_api_url";
const DEFAULT_API_URL = "http://localhost:5189";

export const AuthStore = {
    getApiBaseUrl() {
        return (localStorage.getItem(API_URL_KEY) || DEFAULT_API_URL).replace(/\/+$/, "");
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