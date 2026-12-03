import { createClient } from "https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm";
import { SUPABASE_URL, SUPABASE_KEY } from "./config.js";

export const supabase = createClient(SUPABASE_URL, SUPABASE_KEY);

// URL of a page in this site, works both locally and on GitHub Pages
export function pageUrl(name) {
  return new URL(name, window.location.href).href;
}
