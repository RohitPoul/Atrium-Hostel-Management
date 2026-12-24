// Where the backend services live. Defaults follow the host the page was opened from,
// so the app also works when opened from another device on the LAN (not just localhost).
const host =
  typeof window !== "undefined" && window.location.hostname
    ? window.location.hostname
    : "localhost";

export const GATEWAY_URL: string =
  (import.meta.env.VITE_GATEWAY_URL as string | undefined) ||
  `http://${host}:54321`;

// Optional biometric recognition service URL — left empty until the v2 recognition engine is connected.
export const RECOGNITION_URL: string =
  (import.meta.env.VITE_RECOGNITION_URL as string | undefined)?.trim() || "";

export const IS_RECOGNITION_CONFIGURED: boolean = RECOGNITION_URL.length > 0;

// Public, powerless key: the database grants the `anon` role no access at all.
export const ANON_KEY: string =
  (import.meta.env.VITE_SUPABASE_ANON_KEY as string | undefined) || "";
