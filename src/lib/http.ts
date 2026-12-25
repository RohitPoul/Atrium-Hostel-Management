import { clearSession, getToken, SESSION_EXPIRED_EVENT } from "@/lib/session";

/** Tell the app the server rejected our token (expired / revoked) so it can log out. */
function notifyIfRejected(response: Response): Response {
  if (response.status === 401 && getToken()) {
    clearSession();
    window.dispatchEvent(new Event(SESSION_EXPIRED_EVENT));
  }
  return response;
}

/** fetch() that adds the session token and handles an expired session. */
export async function authFetch(
  input: RequestInfo | URL,
  init: RequestInit = {}
): Promise<Response> {
  const headers = new Headers(init.headers);
  const token = getToken();
  if (token && !headers.has("Authorization")) {
    headers.set("Authorization", `Bearer ${token}`);
  }
  return notifyIfRejected(await fetch(input, { ...init, headers }));
}

/** Used as the Supabase client's fetch: headers are already set by the client. */
export async function sessionAwareFetch(
  input: RequestInfo | URL,
  init?: RequestInit
): Promise<Response> {
  return notifyIfRejected(await fetch(input, init));
}
