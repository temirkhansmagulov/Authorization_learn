# Authorization Learn

A minimal website for learning authentication with **two login options**:

1. **Continue with Google** (OAuth)
2. **Email one-time code** (OTP, no password)

Auth is handled by [Supabase](https://supabase.com). No passwords are stored by this site.

```
index.html      login page (Google + email code)
dashboard.html  protected page, only for signed-in users
auth.js         creates the Supabase client
config.js       your Supabase URL + public key  <- edit this
style.css       styles
```

Live URL after deploy: `https://temirkhansmagulov.github.io/authorization_learn/`

---

## Setup (about 20 minutes)

### 1. Create a Supabase project
1. Sign up at supabase.com → **New project** (free tier is fine).
2. Go to **Project Settings → API** and copy:
   - **Project URL**
   - **Publishable key** (or the legacy **anon** key)
3. Paste both into `config.js`.

> The publishable/anon key is public by design. Never commit the **secret / service_role** key.

### 2. Allow your site's URLs
Supabase → **Authentication → URL Configuration**:
- **Site URL:** `https://temirkhansmagulov.github.io/authorization_learn/`
- **Redirect URLs:** add
  - `https://temirkhansmagulov.github.io/authorization_learn/**`
  - `http://localhost:8000/**` (for local testing)

### 3. Email code login
Supabase → **Authentication → Emails → Templates → Magic Link**.
Make sure the template contains `{{ .Token }}` so the email includes the 6-digit code, e.g.:

```html
<h2>Your sign-in code</h2>
<p>Enter this code: <strong>{{ .Token }}</strong></p>
<p>Or click: <a href="{{ .ConfirmationURL }}">Sign in</a></p>
```

Note: Supabase's built-in email sender is rate-limited (a few emails per hour). Fine for learning; for real users connect a custom SMTP (e.g. Resend) under **Authentication → Emails → SMTP Settings**.

### 4. Google login
1. Open [Google Cloud Console](https://console.cloud.google.com/) → create a project.
2. **APIs & Services → OAuth consent screen**: set app name, support email, choose *External*.
3. **APIs & Services → Credentials → Create credentials → OAuth client ID**:
   - Type: **Web application**
   - **Authorized redirect URI:** `https://YOUR-PROJECT-ID.supabase.co/auth/v1/callback`
4. Copy the **Client ID** and **Client secret**.
5. Supabase → **Authentication → Sign In / Providers → Google**: enable, paste both, save.

### 5. Run locally
ES modules need a web server (opening the file directly won't work):

```bash
python -m http.server 8000
```

Open http://localhost:8000

### 6. Deploy on GitHub Pages
GitHub repo → **Settings → Pages** → Source: **Deploy from a branch** → Branch `main`, folder `/ (root)` → Save.
After a minute the site is live at the URL above.

---

## How it works

| Step | Google | Email code |
|---|---|---|
| Start | `signInWithOAuth({ provider: 'google' })` redirects to Google | `signInWithOtp({ email })` sends a code |
| Prove identity | User approves in Google, Google sends them back via Supabase | User types the code, `verifyOtp(...)` checks it |
| Result | Supabase creates a **session** (JWT access token + refresh token) stored in the browser | same |

- `dashboard.html` calls `supabase.auth.getUser()`, which checks the token **with the Supabase server**. No valid session → redirect to login.
- If the same verified email is used with both methods, Supabase links them to **one user** (one `user.id`).
- Always store your app's data against `user.id`, not the email.

## Important: this is authentication, not authorization yet
Hiding a page in JavaScript is only a UX convenience; anyone can read static files.
Real protection of **data** happens in the database with **Row Level Security (RLS)**, e.g.:

```sql
create table notes (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users(id),
  text text not null
);
alter table notes enable row level security;

create policy "own notes only" on notes
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
```

A good next exercise: add a notes list to `dashboard.html` that reads/writes this table.
