import { supabase } from "@/integrations/supabase/client";

/**
 * Re-checks the logged-in user's password on the server (bcrypt in the database).
 * Used to confirm destructive actions. Returns false for a wrong password.
 */
export async function verifyAdminPassword(password: string): Promise<boolean> {
  const { data, error } = await supabase.rpc("verify_password", { password });
  if (error) throw error;
  return data === true;
}
