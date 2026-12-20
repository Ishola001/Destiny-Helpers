# Destiny Helper — Supabase edition

All portal data now lives in your Supabase project (table `public.docs`) instead of Firebase.
Supabase's free plan has no daily read/write cap. Attachments still use the same Supabase bucket.

## Setup (once)
1. Supabase Dashboard → **SQL Editor** → paste all of `SUPABASE-SETUP.sql` → **Run**.
2. Create the new GitHub repository, upload every file in this folder (`index.html`, `sw.js`,
   `manifest.webmanifest`, icons, `migrate.html`), turn on **Settings → Pages** (main branch, root).
3. Open `https://<your-user>.github.io/<new-repo>/migrate.html` once and press **Start copying**
   (needs Firebase to be readable: Blaze plan or after the daily quota resets). It only reads Firebase.
   All counts should show ✓.
4. Open the app, log in as admin, and test: registration, delete/restore student, assign a CBT,
   student submit + published results, chat, notifications.
5. When happy, tell students the new address (or point your old repo's Pages at this build).

## Notes
- Your old repository and Firebase project are untouched.
- Supabase pauses free projects after ~7 days with no activity; open the dashboard to resume.
- The publishable key lives in the page, so anyone with the site address can in principle read the
  `docs` table (the same exposure the app had with Firebase anonymous access). PINs are stored hashed.
- Writes need an internet connection (no offline queue); the app retries failed writes automatically.
