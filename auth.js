import { createClient } from "https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm";
import { SUPABASE_URL, SUPABASE_KEY } from "./config.js";

// Friendly warning instead of a cryptic "NetworkError" when config.js isn't filled in
if (SUPABASE_URL.includes("YOUR-PROJECT-ID") || SUPABASE_KEY.startsWith("YOUR-")) {
  const note = document.createElement("p");
  note.className = "msg error";
  note.style.cssText = "position:fixed;top:0;left:0;right:0;margin:0;padding:12px;text-align:center;background:#fde8e8;color:#b42318";
  note.textContent = "Setup needed: put your Supabase Project URL and publishable key into config.js.";
  document.body.prepend(note);
}

export const supabase = createClient(SUPABASE_URL, SUPABASE_KEY);

// URL of a page in this site, works both locally and on GitHub Pages
export function pageUrl(name) {
  return new URL(name, window.location.href).href;
}
