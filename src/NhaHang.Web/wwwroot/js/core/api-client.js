import { AuthStore } from "./auth-store.js?v=20261204d";

export function showToast(message, type = "info") {
    let container = document.getElementById("toast-container");
    if (!container) {
        container = document.createElement("div");
        container.id = "toast-container";
        document.body.appendChild(container);
    }

    const toast = document.createElement("div");
    toast.className = `toast toast-${type}`;
    toast.textContent = message;
    toast.title = "Nhấn để đóng thông báo";
    toast.addEventListener("click", () => toast.remove());
    container.appendChild(toast);

    setTimeout(() => {
        if (!toast.isConnected) return;
        toast.classList.add("toast-hide");
        setTimeout(() => toast.remove(), 300);
    }, 4000);
}

export class ApiError extends Error {
    constructor(statusCode, sqlState, message) {
        super(message);
        this.statusCode = statusCode;
        this.sqlState = sqlState;
    }
}

async function request(method, path, body = null, options = {}) {
    const baseUrl = AuthStore.getApiBaseUrl();
    const url = `${baseUrl}${path.startsWith("/") ? path : `/${path}`}`;

    const headers = {
        "Accept": "application/json"
    };

    if (body !== null) {
        headers["Content-Type"] = "application/json";
    }

    const token = AuthStore.getToken();
    if (token && !options.skipAuth) {
        headers["Authorization"] = `Bearer ${token}`;
    }

    let response;
    try {
        response = await fetch(url, {
            method,
            headers,
            body: body !== null ? JSON.stringify(body) : null
        });
    } catch {
        const msg = `Không kết nối được tới API (${baseUrl}). Hãy kiểm tra server NhaHang.API đã chạy chưa.`;
        if (!options.silentError) showToast(msg, "error");
        throw new ApiError(0, null, msg);
    }

    const rawText = await response.text();
    let data = null;
    if (rawText) {
        try {
            data = JSON.parse(rawText);
        } catch {
            data = { message: rawText };
        }
    }

    if (!response.ok) {
        const statusCode = data?.statusCode || response.status;
        const sqlState = data?.sqlState || null;
        const message = data?.message || `Lỗi HTTP ${response.status}`;

        if (statusCode === 401 && !options.skipAuth) {
            AuthStore.clearSession();
            window.dispatchEvent(new CustomEvent("auth:expired"));
        }

        if (!options.silentError) {
            const prefix = sqlState ? `[${sqlState}] ` : "";
            showToast(`${prefix}${message}`, "error");
        }

        throw new ApiError(statusCode, sqlState, message);
    }

    return data;
}

export const ApiClient = {
    get: (path, options) => request("GET", path, null, options),
    post: (path, body, options) => request("POST", path, body, options),
    put: (path, body, options) => request("PUT", path, body, options),
    delete: (path, options) => request("DELETE", path, null, options)
};