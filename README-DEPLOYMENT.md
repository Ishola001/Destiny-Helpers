# Destiny Helper — GitHub Pages deployment

This is the static website package for Destiny Helper. It is intended for GitHub Pages and does not require Firebase Cloud Functions, a paid Firebase plan, or background push-notification infrastructure.

## Files

Keep these files together in the published root of your GitHub Pages repository:
- `index.html`
- `sw.js`
- `manifest.webmanifest`
- `icon-192.png`
- `icon-512.png`
- `SUPABASE-SETUP.sql` (only needed if setting up the app's Supabase attachment storage)

The missing `questions-2015.js` file is deliberately not referenced or precached. The app must not depend on that unavailable file.

## Publish

1. Upload the files to the root of your GitHub repository.
2. Open **Settings → Pages**.
3. Choose **Deploy from a branch**, select your `main` branch and `/ (root)`, then save.
4. Wait for GitHub Pages to publish the HTTPS site, then open the published site URL.
5. Open the site online once. On Android Chrome, use **Install app / Add to Home screen** if offered.

## Existing Firebase and Supabase projects

The frontend retains its existing Firebase and Supabase integration/configuration. Keep your existing project configuration and database records. Do not delete or recreate collections, tables, buckets, or student records as part of deploying this static package.

A cached student account can now be used when Firebase is temporarily unreachable. The existing PIN check is still applied. A server-reported deleted account remains blocked.

This package does not deploy background Web Push. In-app notifications and the existing app features remain in the frontend, but background push delivery requires separate server infrastructure and is intentionally not included.

## Important testing note

Static source checks do not prove that your live Firebase, Firestore, Supabase, or browser environment is configured correctly. After publishing, test one existing student account, registration, CBT saving/sync, chat, attachments, and admin workflows using your existing project. Keep a backup of your current data before making database or rules changes.


## Important: do not launch the HTML by opening the file directly

Open the published HTTPS GitHub Pages address (or a local web server) rather than tapping `index.html` inside a file manager. Firebase Authentication and Firestore modules require a supported web origin; `file://` can leave cloud features disconnected and can make the app appear partially loaded.

## This repair build

- Coalesces Firestore-driven page refreshes to reduce repeated full-dashboard redraws.
- Prevents the admin dashboard from repeatedly submitting the same expired assigned CBT attempt during multiple renders.
- Preserves the full student archive in the Firestore deleted-student record, and requires a working cloud connection before delete, restore, or permanent-delete actions so local and cloud records do not diverge.
- Deletes classroom CBT submission documents in bounded Firestore batches.
- Uses a new service-worker cache version so browsers fetch the repaired app after deployment.

These changes have passed static JavaScript syntax and package checks. They have not been exercised against the live Firebase/Supabase projects or real student accounts in a browser.


## Stability and CBT follow-up repair

- Study-time tracking now writes the full local app state in 15-second intervals instead of serializing the large app state every second.
- Firestore-driven redraws are coalesced and deferred while the user is actively tapping, typing, or scrolling. The renderer no longer forces a scroll-to-position after every update, reducing page jumps.
- Student login gives Firebase a short verification window and can use the locally cached account without waiting through the previous six-second timeout. A background server check still detects a server-side deleted account. The existing PIN check remains in place.
- Assigned classroom CBT writes are serialized per student/exam to prevent rapid answers from overwriting newer progress. A failed final submission remains visibly retryable and is not falsely treated as synced.
- Zero-score standard CBT attempts are now recorded and reported rather than silently discarded.
- Student private-message notification writes to the Admin recipient are awaited so the bell alert is not merely queued and forgotten.

These are source-level repairs. A real end-to-end confirmation still requires publishing this build and testing it with the existing Firebase project and actual student/admin accounts. No claim is made that live cloud behavior has been verified from this package build.
