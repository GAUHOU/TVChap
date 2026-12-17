const API_URL = process.env.NEXT_PUBLIC_API_URL ?? "http://127.0.0.1:8000/api/v1";
let redirectingForAuthentication = false;

export type AdminUser = { id: string; email: string; display_name: string | null; role: string };
export type UserAccount = AdminUser & { phone_number: string | null; is_active: boolean; created_at: string };
export type Channel = {
  id: string; name: string; slug: string; description: string | null; logo_url: string | null;
  is_free: boolean; is_active: boolean; stream_url?: string | null; stream_protocol?: "hls" | "dash" | null;
  country: { id: string; name: string; code: string }; categories: { id: string; name: string }[];
};
export type Country = {
  id: string; name: string; slug: string; code: string; flag_url: string | null;
  currency: string; timezone: string; languages: string[]; sort_order: number; is_active: boolean;
  active_free_channels?: number;
};
export type Category = {
  id: string; name: string; slug: string; description: string | null; icon_url: string | null;
  sort_order: number; is_active: boolean;
};
export type AdminNotification = {
  id: string; recipient_email: string; kind: string; title: string; body: string; created_at: string; sent_at: string | null;
};
export type AdminRole = { name: string; permissions: { key: string; description: string }[] };
export type PlaybackSettings = { trial_duration_seconds: number };

export function getTokens() {
  if (typeof window === "undefined") return null;
  const accessToken = sessionStorage.getItem("tvchap_access_token");
  const refreshToken = sessionStorage.getItem("tvchap_refresh_token");
  return accessToken && refreshToken ? { accessToken, refreshToken } : null;
}

export function saveSession(accessToken: string, refreshToken: string) {
  sessionStorage.setItem("tvchap_access_token", accessToken);
  sessionStorage.setItem("tvchap_refresh_token", refreshToken);
}

export function clearSession() {
  sessionStorage.removeItem("tvchap_access_token");
  sessionStorage.removeItem("tvchap_refresh_token");
  sessionStorage.removeItem("tvchap_admin_user");
}

function endAdminSession() {
  if (typeof window === "undefined" || redirectingForAuthentication) return;
  redirectingForAuthentication = true;
  const refreshToken = sessionStorage.getItem("tvchap_refresh_token");
  clearSession();
  if (refreshToken) {
    void fetch(`${API_URL}/auth/logout`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ refresh_token: refreshToken }),
      keepalive: true,
    }).catch(() => undefined);
  }
  if (window.location.pathname !== "/") window.location.replace("/");
}

export function getSavedUser(): AdminUser | null {
  const raw = sessionStorage.getItem("tvchap_admin_user");
  return raw ? JSON.parse(raw) as AdminUser : null;
}

export async function api<T>(path: string, init: RequestInit = {}): Promise<T> {
  const tokens = getTokens();
  const bodyIsFormData = typeof FormData !== "undefined" && init.body instanceof FormData;
  const response = await fetch(`${API_URL}${path}`, {
    ...init,
    headers: {
      ...(init.body && !bodyIsFormData ? { "Content-Type": "application/json" } : {}),
      ...(tokens ? { Authorization: `Bearer ${tokens.accessToken}` } : {}),
      ...init.headers,
    },
    cache: "no-store",
  });
  if (!response.ok) {
    if (response.status === 401) {
      endAdminSession();
      throw new Error("Session expirée. Veuillez vous reconnecter.");
    }
    const payload = await response.json().catch(() => null);
    const message = typeof payload?.detail === "string" ? payload.detail : `Erreur API (${response.status})`;
    throw new Error(message);
  }
  if (response.status === 204) return undefined as T;
  return response.json() as Promise<T>;
}
