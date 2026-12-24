export interface SessionUser {
  id: string;
  username: string;
  display_name: string | null;
  role: string;
}

export interface Session {
  token: string;
  /** Unix seconds */
  expiresAt: number;
  user: SessionUser;
}

const KEY = "atrium_session";
const LEGACY_KEY = "hostel_eye_session";
export const SESSION_EXPIRED_EVENT = "atrium:session-expired";

// Clean up legacy session flags so old keys can never linger or conflict.
try {
  localStorage.removeItem("isLoggedIn");
  localStorage.removeItem("username");
  const legacySession = localStorage.getItem(LEGACY_KEY);
  if (legacySession && !localStorage.getItem(KEY)) {
    localStorage.setItem(KEY, legacySession);
  }
  localStorage.removeItem(LEGACY_KEY);
} catch {
  /* storage unavailable */
}

export function clearSession(): void {
  try {
    localStorage.removeItem(KEY);
  } catch {
    /* ignore */
  }
}

export function saveSession(session: Session): void {
  localStorage.setItem(KEY, JSON.stringify(session));
}

export function getSession(): Session | null {
  try {
    const raw = localStorage.getItem(KEY);
    if (!raw) return null;
    const session = JSON.parse(raw) as Session;
    if (
      !session?.token ||
      typeof session.expiresAt !== "number" ||
      session.expiresAt * 1000 <= Date.now()
    ) {
      clearSession();
      return null;
    }
    return session;
  } catch {
    clearSession();
    return null;
  }
}

export function getToken(): string | null {
  return getSession()?.token ?? null;
}
