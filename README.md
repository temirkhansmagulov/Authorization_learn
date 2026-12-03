# Authorization Learn

A minimal website for learning authentication with **two login options**:

1. **Continue with Google** (OAuth)
2. **Email one-time code** (OTP, no password)

Auth is handled by [Supabase](https://supabase.com). No passwords are stored by this site.

```
index.html      login page (Google + email code)
dashboard.html  account page: editable profile + private notes
settings.html   account settings: verified status, connect/disconnect Google
auth.js         creates the Supabase client
config.js       your Supabase URL + public key  <- edit this
style.css       styles
supabase/schema.sql  database tables + Row Level Security rules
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
Editing templates requires **custom SMTP** first (e.g. Gmail: `smtp.gmail.com`, port 587, your Gmail + an App Password from myaccount.google.com/apppasswords).

Then paste [`email-templates/sign-in-code.html`](email-templates/sign-in-code.html) into **both** templates:
- **Confirm signup** (first sign-in of a new email)
- **Magic Link** (every later sign-in)

It contains the 6-digit code (`{{ .Token }}`) and a backup **Sign in** button (`{{ .ConfirmationURL }}`).
Suggested subject: `Your sign-in code: {{ .Token }}`

Note: Supabase's built-in email sender is rate-limited (a few emails per hour). Fine for learning; for real users connect a custom SMTP (e.g. Resend) under **Authentication → Emails → SMTP Settings**.

### 4. Google login
1. Open [Google Cloud Console](https://console.cloud.google.com/) → create a project.
2. **APIs & Services → OAuth consent screen**: set app name, support email, choose *External*.
3. **APIs & Services → Credentials → Create credentials → OAuth client ID**:
   - Type: **Web application**
   - **Authorized redirect URI:** `https://YOUR-PROJECT-ID.supabase.co/auth/v1/callback`
4. Copy the **Client ID** and **Client secret**.
5. Supabase → **Authentication → Sign In / Providers → Google**: enable, paste both, save.

### 4b. Allow "Connect Google" in account settings
Supabase → **Authentication → Sign In / Providers** → turn on **Allow manual linking**.
Without it, the *Connect* button returns a "manual linking is disabled" error.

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

## Account settings: connecting Google

`settings.html` shows whether the account email is **verified** and which sign-in methods are connected.

Connecting or disconnecting a method is a sensitive action (it changes who can get into the account), so it requires **step-up verification**:

1. User clicks **Connect** (or **Disconnect**).
2. A one-time code is sent to the account's email (`signInWithOtp` with `shouldCreateUser: false`).
3. User enters the code → `verifyOtp` confirms they still control the email.
4. Only then: `linkIdentity({ provider: 'google' })` redirects to Google and attaches that Google account to the **same user ID** (or `unlinkIdentity` removes a method).

Safety rules built in:
- You can't disconnect your **last** sign-in method (you'd be locked out).
- If that Google account already belongs to another user, Supabase refuses and the page shows the error.

Note: the code check runs in the browser, so it protects against someone using an unattended logged-in laptop, but it is not enforced by the server. For server-enforced checks you'd verify in a backend/Edge Function.

## Account page: profile + private notes (authorization)

`dashboard.html` lets each user set a **display name, bio and accent colour**, and write **private notes**.

**Setup (once):** Supabase → **SQL Editor → New query** → paste [`supabase/schema.sql`](supabase/schema.sql) → **Run**.
Until then the page shows "Database not set up yet".

This is where **authorization** happens. The page is public JavaScript; anyone could call the API directly.
What protects the data is **Row Level Security** in the database:

```sql
create policy "notes: read own" on public.notes
  for select using (auth.uid() = user_id);
```

`auth.uid()` is read from the user's signed token **on the server**, so a user can't fake it.
Even a request for `select * from notes` returns only that user's rows.

**Try it:** sign in with two different accounts. Each sees only their own notes.
