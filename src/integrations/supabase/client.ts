import { createClient } from "@supabase/supabase-js";
import type { Database } from "./types";
import { ANON_KEY, GATEWAY_URL } from "@/lib/config";
import { getToken } from "@/lib/session";
import { sessionAwareFetch } from "@/lib/http";

// Talks to the local gateway (PostgREST + storage). Every request carries the
// logged-in user's session token; without one the database allows nothing.
export const supabase = createClient<Database>(
  GATEWAY_URL,
  ANON_KEY || "local-anon-placeholder",
  {
    accessToken: async () => getToken(),
    global: { fetch: sessionAwareFetch },
  }
);
