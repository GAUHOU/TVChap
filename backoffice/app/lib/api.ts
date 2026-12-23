const API_URL = process.env.NEXT_PUBLIC_API_URL ?? "http://127.0.0.1:8000/api/v1";
let redirectingForAuthentication = false;
let refreshInFlight: Promise<"refreshed" | "expired" | "unavailable"> | null = null;

export type AdminUser = { id: string; email: string; display_name: string | null; role: string };
export type UserAccount = AdminUser & { phone_number: string | null; is_active: boolean; created_at: string };
export type Channel = {
  id: string; name: string; slug: string; description: string | null; logo_url: string | null;
  banner_urls: string[];
  banner_descriptions: string[];
  is_free: boolean; is_active: boolean; stream_url?: string | null; stream_protocol?: "hls" | "dash" | null;
  country: { id: string; name: string; code: string }; categories: { id: string; name: string }[];
};
export type Program = {
  id: string;
  channel_id: string;
  channel: { id: string; name: string; slug: string };
  title: string;
  description: string;
  presentation_image_url: string;
  banner_image_url: string;
  schedules: string[];
  is_active: boolean;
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

function readStoredValue(key: string) {
  if (typeof window === "undefined") return null;
  try {
    const saved = localStorage.getItem(key);
    if (saved) return saved;
  } catch { /* Fall back to the previous tab-scoped storage. */ }
  try {
    const legacy = sessionStorage.getItem(key);
    if (legacy) {
      try { localStorage.setItem(key, legacy); } catch { /* Keep the session usable. */ }
      sessionStorage.removeItem(key);
    }
    return legacy;
  } catch {
    return null;
  }
}

export function saveSession(accessToken: string, refreshToken: string) {
  if (typeof window === "undefined") return;
  try {
    localStorage.setItem("tvchap_access_token", accessToken);
    localStorage.setItem("tvchap_refresh_token", refreshToken);
  } catch {
    sessionStorage.setItem("tvchap_access_token", accessToken);
    sessionStorage.setItem("tvchap_refresh_token", refreshToken);
  }
  sessionStorage.removeItem("tvchap_access_token");
  sessionStorage.removeItem("tvchap_refresh_token");
}

export function saveAdminUser(user: AdminUser) {
  if (typeof window === "undefined") return;
  const value = JSON.stringify(user);
  try { localStorage.setItem("tvchap_admin_user", value); }
  catch { sessionStorage.setItem("tvchap_admin_user", value); }
  sessionStorage.removeItem("tvchap_admin_user");
}

export function getTokens() {
  const accessToken = readStoredValue("tvchap_access_token");
  const refreshToken = readStoredValue("tvchap_refresh_token");
  return accessToken && refreshToken ? { accessToken, refreshToken } : null;
}

export function clearSession() {
  if (typeof window === "undefined") return;
  for (const key of ["tvchap_access_token", "tvchap_refresh_token", "tvchap_admin_user"]) {
    try { localStorage.removeItem(key); } catch { /* Ignore storage cleanup errors. */ }
    try { sessionStorage.removeItem(key); } catch { /* Ignore storage cleanup errors. */ }
  }
}

function endAdminSession() {
  if (typeof window === "undefined" || redirectingForAuthentication) return;
  redirectingForAuthentication = true;
  const refreshToken = getTokens()?.refreshToken ?? null;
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
  const raw = readStoredValue("tvchap_admin_user");
  if (!raw) return null;
  try { return JSON.parse(raw) as AdminUser; }
  catch { clearSession(); return null; }
}

function refreshAdminSession(): Promise<"refreshed" | "expired" | "unavailable"> {
  if (refreshInFlight) return refreshInFlight;
  const tokens = getTokens();
  if (!tokens) return Promise.resolve("expired");
  refreshInFlight = (async () => {
    let response: Response;
    try {
      response = await fetch(`${API_URL}/auth/refresh`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ refresh_token: tokens.refreshToken }),
        cache: "no-store",
      });
    } catch {
      return "unavailable";
    }
    if (response.status === 401) {
      endAdminSession();
      return "expired";
    }
    if (!response.ok) return "unavailable";
    const payload = await response.json().catch(() => null);
    if (typeof payload?.access_token !== "string" || typeof payload?.refresh_token !== "string") {
      return "unavailable";
    }
    saveSession(payload.access_token, payload.refresh_token);
    if (payload.user && typeof payload.user === "object") saveAdminUser(payload.user as AdminUser);
    return "refreshed";
  })().finally(() => { refreshInFlight = null; });
  return refreshInFlight;
}

export async function api<T>(path: string, init: RequestInit = {}): Promise<T> {
  const bodyIsFormData = typeof FormData !== "undefined" && init.body instanceof FormData;
  const send = (accessToken?: string) => fetch(`${API_URL}${path}`, {
    ...init,
    headers: {
      ...(init.body && !bodyIsFormData ? { "Content-Type": "application/json" } : {}),
      ...(accessToken ? { Authorization: `Bearer ${accessToken}` } : {}),
      ...init.headers,
    },
    cache: "no-store",
  });
  let response = await send(getTokens()?.accessToken);
  if (response.status === 401 && !path.startsWith("/auth/")) {
    const refreshResult = await refreshAdminSession();
    if (refreshResult === "refreshed") {
      response = await send(getTokens()?.accessToken);
    } else if (refreshResult === "unavailable") {
      throw new Error("Le serveur d’authentification est temporairement indisponible. Votre session est conservée, réessayez.");
    } else {
      throw new Error("Session expirée. Veuillez vous reconnecter.");
    }
  }
  if (!response.ok) {
    if (response.status === 401) {
      endAdminSession();
      throw new Error("Session expirée. Veuillez vous reconnecter.");
    }
    const payload = await response.json().catch(() => null);
    const detail = payload?.detail;
    const message = typeof detail === "string"
      ? detail
      : Array.isArray(detail)
        ? detail.map((issue) => {
          if (typeof issue === "string") return issue;
          if (!issue || typeof issue !== "object") return "";
          const field = Array.isArray(issue.loc)
            ? issue.loc.filter((part: unknown) => part !== "body").join(" → ")
            : "";
          const description = typeof issue.msg === "string" ? issue.msg : "Valeur invalide";
          return field ? `${field} : ${description}` : description;
        }).filter(Boolean).join("\n") || `Erreur API (${response.status})`
        : `Erreur API (${response.status})`;
    throw new Error(message);
  }
  if (response.status === 204) return undefined as T;
  return response.json() as Promise<T>;
}
