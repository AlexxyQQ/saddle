# Google Drive backup setup

Saddle can link a Google account from **Vehicle settings → Google Drive backup** on Android and iOS. Google sign-in is optional and only used for Drive. Backups hold rides, GPS routes, garage records, and care records, and go to Saddle's private app-data folder in that account's Drive. Device preferences, Bluetooth pairing, account tokens, and logs stay on the device.

Nothing secret lives in this repository. The client IDs below are **public identifiers** that Google expects to find inside the app. Never commit an OAuth client secret, a keystore, or an access token. Saddle needs no client secret.

## Official builds and your own builds

Saddle's Google sign-in is tied to the app's package name and signing key, so there are two separate situations:

| | Official release (from this repo's **Releases** page) | Your own build (a clone, a fork, or your fork's CI) |
|---|---|---|
| Google Cloud project | The maintainer's. Its OAuth clients are registered for `com.aayushpandey.saddle`, the maintainer's release-key SHA-1 and the iOS bundle ID. | **Yours.** You create it by following this guide. |
| Firebase project | The maintainer's (optional, see [Firebase](#link-firebase-optional)). | None needed. Yours if you want one. |
| Does Drive backup work? | Yes, out of the box, with **any** Google account. | After you finish this guide. Until then the card says Drive is unavailable and everything else works. |
| Where the IDs live | The maintainer's git-ignored local files (`env/prod.json`, the Firebase files). They are not in the repository. | Your git-ignored `env/*.json` and Firebase files, or your own CI secrets. |

**Why a fork cannot reuse the official setup.** Google only accepts a sign-in from an app whose package name *and* signing certificate match a registered Android OAuth client (iOS: the bundle ID). Your build is signed with your key, so the official clients reject it even if you had their IDs. Create your own, which is free and takes about 20 minutes. Google may show *Error 10* / *DEVELOPER_ERROR* until the SHA-1 of **your** key is registered.

**What the maintainer's project sees.** In an official build, the Google Cloud project only identifies the app to Google (consent screen, usage counts). Backups go straight from your phone to the app-data folder of **your own** Drive; there is no Saddle server and the maintainer cannot read them.

### The app builds and runs with none of this

You do not need a Google Cloud or Firebase project to compile or use Saddle:

- Run `bash scripts/firebase_init.sh`. It copies the tracked `*.example` placeholders to the git-ignored real file names so the Android and iOS projects compile. Copy `env/dev.example.json` to `env/dev.json` and leave the Google IDs empty.
- Firebase is skipped at start-up when the config is a placeholder (a log line says so). Google sign-in is not offered: the Drive card shows that Drive is unavailable in this build. Bluetooth, rides, care records and everything else work.
- Add the setup below whenever you want Drive. Nothing else needs to change.

## Checklist for your own Google Cloud project

Do this once in [Google Cloud Console](https://console.cloud.google.com/), in one project (`<your-google-cloud-project>`):

- [ ] Project created or chosen, **Google Drive API** enabled.
- [ ] **Google Auth Platform → Branding:** app name, support email, developer contact email.
- [ ] **Audience:** user type **External**, then **Publish app** so the status is **In production**.
- [ ] **Data Access:** only the scope `https://www.googleapis.com/auth/drive.appdata` (plus the default `openid`/email/profile).
- [ ] **Clients:** one **Web application** client, one **Android** client **per signing key** (debug, release, Play app signing if used), one **iOS** client.
- [ ] `env/dev.json` and `env/prod.json` contain `GOOGLE_WEB_CLIENT_ID` and `GOOGLE_IOS_CLIENT_ID`.
- [ ] iOS local builds: `ios/Flutter/GoogleDrive.local.xcconfig` contains `GOOGLE_REVERSED_CLIENT_ID`.
- [ ] Releases: `env/prod.json` has both IDs (`scripts/release.sh` builds with it and sends it to Codemagic, see [CI_CD.md](CI_CD.md)).
- [ ] Tested with a Google account that is **not** the project owner (see [Verify](#verify-on-devices)).

If you skip **Publish app**, only accounts listed as test users can sign in, and their Drive access expires after 7 days. See [Why publish](#why-publish-to-production).

## How it behaves

- **Connection.** The account address and your choices are saved on the phone, so the card stays connected after a restart. At startup iOS restores the previous sign-in. Android asks for a token for the saved account only when it needs one, which avoids a sign-in sheet at launch. Access tokens are owned by the Google SDK and are not stored by Saddle.
- **Account choice.** **Connect Google account** always shows Google's account picker (Android: the Credential Manager sheet, which lists every account on the phone and offers **Add account**; iOS: the Google sign-in page). To switch accounts, tap **Disconnect**, then **Connect** and pick the other account. Connecting a different account clears the stored backup history of the old one. Backups stay in the old account's Drive.
- **Back up now** uploads a gzip-compressed snapshot with a resumable upload in 4 MiB chunks. Only the five newest backups are kept. A backup can be at most 64 MiB.
- **Auto backup** is off by default. When on, Saddle uploads about 30 seconds after a ride is saved, never while a ride is being recorded, and skips the upload when nothing changed. It never opens a Google prompt. A failure only shows on the card, and is retried after the next saved ride or app start. It runs while the app process is alive; it does not schedule operating system background work.
- **Restore latest backup** asks for confirmation, then replaces every record on the phone with the newest backup in one transaction. A backup that cannot be read leaves the phone unchanged. Records are not merged, and restore is refused while a ride is being recorded.
- **Disconnect** signs out in Saddle, turns auto backup off, and keeps the backups in Drive. It does **not** revoke Saddle's grant at Google; the next connect to the same account therefore skips the consent screen. To revoke it completely, open [Google Account → Security → Your connections to third-party apps and services](https://myaccount.google.com/connections) (older name: *Third-party apps with account access*), pick Saddle, and choose **Delete all connections**.
- **Expired access.** Saddle retries once with a fresh token after Google answers 401. If that still fails, the card asks to back up again or reconnect.
- **Cancelling** the Google sheet is not an error and shows only a short "cancelled" note.
- **Setup problems.** If Google reports that the app's client configuration is wrong, or Android finds no usable credential, the card says sign-in could not start and points here (see [Troubleshooting](#troubleshooting)).

## What is stored in Drive

- Files live in the **appDataFolder**, a hidden per-app folder. It does **not** appear in the Drive web or mobile UI, and other apps and the user cannot browse it. Only Saddle (through the `drive.appdata` scope) can read it.
- The files are named `saddle-backup.json.gz` (several copies, gzip, at most 64 MiB each, five newest kept).
- They **count against the user's Drive storage quota**. A full Drive makes uploads fail with "Your Google Drive storage is full." (reason `storageQuotaExceeded`). Users can see and delete app data in Drive web: **Settings (gear) → Settings → Manage apps → Saddle → Options → Delete hidden app data**.
- Deleting the app from the phone does not delete the Drive data.

Docs: [Store application-specific data](https://developers.google.com/workspace/drive/api/guides/appdata).

## Why publish to production

`drive.appdata` is classified by Google as a **non-sensitive** Drive scope ([Choose Drive API scopes](https://developers.google.com/workspace/drive/api/guides/api-specific-auth)). That has these consequences:

| Situation | Who can sign in | Drive access lifetime |
|---|---|---|
| Audience **External**, status **Testing** | Only listed **test users**, up to **100** | Refresh tokens expire after **7 days**, so users must reconnect weekly |
| Audience **External**, status **In production** | **Any Google account** | No 7-day limit |
| Audience **Internal** (Workspace only) | Only accounts in your own organization | No limit |

Per Google's help pages, an app that uses only non-sensitive scopes is **not required to go through OAuth app verification**. What "In production" without verification gives up is the app name and logo on the consent screen: that needs the lighter **brand verification** (homepage on a domain you own, privacy policy, domain verified in Search Console). Without it, the consent screen shows only your application's domain instead of the name and logo. Sensitive and restricted scopes are the ones that trigger the red "Google hasn't verified this app" warning and the 100-user cap for unverified production apps. Saddle requests none of them.

Brand verification is **optional**. Do it if you want the name "Saddle" and an icon on the consent screen. Do not add scopes later without re-reading this section: adding a sensitive scope changes all of the above.

Sources: [Manage app audience](https://support.google.com/cloud/answer/15549945), [OAuth app state overview](https://developers.google.com/identity/protocols/oauth2/production-readiness/overview), [OAuth App Verification Help Center](https://support.google.com/cloud/answer/13463073), [Submit for brand verification](https://developers.google.com/identity/protocols/oauth2/production-readiness/brand-verification).

## Google Cloud Console, step by step

Menu names below are those of the **Google Auth Platform** (the current replacement for "OAuth consent screen" and "Credentials → OAuth client"). If the console still shows the old pages, the same settings exist there.

### 1. Project and Drive API

1. Open [console.cloud.google.com](https://console.cloud.google.com/) and use the project picker (top bar) → **New project** (name it anything, e.g. `saddle`), or select an existing project you control. A Firebase project works too; its Google Cloud project is the same project.
2. Open **APIs & Services → Library** (or go to <https://console.cloud.google.com/apis/library/drive.googleapis.com>), search **Google Drive API**, and click **Enable**.

### 2. Google Auth Platform: Branding, Audience, Data Access

Open **Google Auth Platform** (navigation menu → *Google Auth Platform*, or <https://console.cloud.google.com/auth/overview>). On first use click **Get started**.

1. **Branding** (or the wizard's *App information*): app name (for example `Saddle`), user support email, then the developer contact email. A logo and domains are optional and trigger brand verification, so leave them empty unless you want that.
2. **Audience:** choose **External**. (*Internal* only works for accounts in your own Google Workspace organization and will reject everyone else with `org_internal`.)
3. **Data Access → Add or remove scopes.** In the filter box search `drive.appdata`, tick **See, create, and delete its own configuration data in your Google Drive** (`https://www.googleapis.com/auth/drive.appdata`) and click **Update**, then **Save**. If it is not in the list, paste the scope URL under *Manually add scopes*. Do not add any other scope.
4. **Audience → Publishing status → Publish app → Confirm.** The status changes to **In production**. This is what lets any account sign in. You can return it to *Testing* later with **Back to testing**.
5. Optional: **Branding → Verify** for the app name and logo (see above).

While still in Testing, add your own accounts under **Audience → Test users → Add users** (max 100).

### 3. OAuth clients

Open **Google Auth Platform → Clients → Create client** (older console: **APIs & Services → Credentials → Create credentials → OAuth client ID**). Create all three kinds in the **same project**.

**Web application client** (required, even though Saddle has no backend):

1. Application type **Web application**, name `Saddle web (server client id)`.
2. Leave *Authorized JavaScript origins* and *redirect URIs* empty and click **Create**.
3. Copy the **Client ID** (`123456789012-abc….apps.googleusercontent.com`). This is `GOOGLE_WEB_CLIENT_ID`. Ignore the client secret; Saddle never uses it.

Android sign-in goes through Credential Manager, which needs this Web client ID as `serverClientId`. Without it Android reports "serverClientId must be provided".

**Android client**, one per signing key you will ever install (Google matches the **package name + SHA-1 of the signing certificate**, so each key needs its own client):

1. Application type **Android**, name e.g. `Saddle Android debug`.
2. **Package name:** `com.aayushpandey.saddle` (the `applicationId` in `android/app/build.gradle.kts`; change it here if you rebranded the app).
3. **SHA-1 certificate fingerprint:** see [Get the SHA-1 fingerprints](#get-the-sha-1-fingerprints). Click **Create**. You do not copy anything from the Android client into the app.
4. Repeat for each key: debug, release/upload, and Google Play's app signing key if you ever publish to Play. Changes can take a few minutes up to hours to propagate.

**iOS client**:

1. Application type **iOS**, name `Saddle iOS`.
2. **Bundle ID:** `com.aayushpandey.saddle`, exactly the bundle ID of the build that will be installed (see [Sideloading](#sideloading-and-changed-identifiers)). Leave *App Store ID* and *Team ID* empty (they are optional).
3. Click **Create**. Copy the **Client ID** (`GOOGLE_IOS_CLIENT_ID`) and the **iOS URL scheme** (the reversed client ID, `com.googleusercontent.apps.123456789012-abc…`).

### Get the SHA-1 fingerprints

Run from the repository root (Git Bash on Windows):

```sh
bash scripts/signing_info.sh
```

It prints SHA-1 and SHA-256 of the **debug key** (`~/.android/debug.keystore`) and of the **release key** from `android/key.properties`, and never prints passwords. Use the **SHA-1** values for the Android OAuth clients. How the release key is created and kept is in [CODE_SIGNING.md](CODE_SIGNING.md). If you have not made a release key yet, an unsigned or debug-signed release build uses the debug key.

Without the script: `./gradlew signingReport` from `android/` (Windows: `.\gradlew.bat signingReport`) lists SHA-1 per variant.

| Key | Where the SHA-1 comes from | Needed when |
|---|---|---|
| Debug | `scripts/signing_info.sh` | `flutter run` / debug APKs |
| Release / upload | `scripts/signing_info.sh` | APKs you build and sideload yourself |
| Play app signing | Play Console → your app → **Test and release → App integrity → App signing** → *App signing key certificate* SHA-1 | Any build installed from Google Play (Play re-signs with its own key) |

SHA-256 is not used by the Android OAuth client form for this setup; give Google the SHA-1.

## Where each value goes

| Value | Where |
|---|---|
| Web client ID | `GOOGLE_WEB_CLIENT_ID` in `env/dev.json`, `env/prod.json` (and `env/staging.json` if used) |
| iOS client ID | `GOOGLE_IOS_CLIENT_ID` in the same files |
| iOS URL scheme (reversed iOS client ID) | `ios/Flutter/GoogleDrive.local.xcconfig` for local iOS builds |
| Android client | nothing in the app; registered in Google Cloud only |

Create the env files from the templates (they are git-ignored; see [env/README.md](../env/README.md)):

```sh
cp env/dev.example.json env/dev.json
cp env/prod.example.json env/prod.json
```

Edit them so they contain, for example:

```json
"GOOGLE_IOS_CLIENT_ID": "123456789012-abc.apps.googleusercontent.com",
"GOOGLE_WEB_CLIENT_ID": "123456789012-xyz.apps.googleusercontent.com"
```

Local iOS builds: create `ios/Flutter/GoogleDrive.local.xcconfig` (git-ignored) with one line, the **iOS URL scheme** from the iOS client:

```
GOOGLE_REVERSED_CLIENT_ID = com.googleusercontent.apps.123456789012-abc
```

`ios/Flutter/GoogleDrive.xcconfig` (tracked) holds a placeholder and includes the local file, `Info.plist` expands it into `CFBundleURLSchemes`. Without the real value the app still builds, but the card says Google Drive backup is unavailable. `Info.plist` needs no `GIDClientID` because Saddle passes the iOS client ID to `GoogleSignIn.initialize`. Saddle checks at runtime that the built `Info.plist` contains the scheme derived from `GOOGLE_IOS_CLIENT_ID`; a mismatch also shows "unavailable".

Run with `flutter run --dart-define-from-file=env/dev.json` (or `env/prod.json`).

**Releases.** `scripts/release.sh` builds the APK with your local `env/prod.json`, and sends the same file to Codemagic with each iOS build, so nothing is stored in Codemagic or GitHub. Codemagic derives `GOOGLE_REVERSED_CLIENT_ID` from `GOOGLE_IOS_CLIENT_ID` inside the selected `ENV_JSON_*`, so you do not store the URL scheme separately.

Setup details and exact names are in [CI_CD.md](CI_CD.md).

## Sideloading and changed identifiers

Saddle's iOS build is an **unsigned `.ipa`** that you re-sign yourself with Sideloadly, AltStore, or LiveContainer. Google ties sign-in to identifiers, so:

- **iOS bundle ID.** Some sideloading tools rewrite the bundle ID (some do so for free Apple IDs, for example by appending a team suffix). Google then no longer recognises the app and sign-in fails (usually reported as "cancelled" or a client error). **Fix:** create an **iOS OAuth client whose bundle ID is exactly the one on the installed app** (check the options of your sideloading tool and the installed app's info), then rebuild with that client ID in `GOOGLE_IOS_CLIENT_ID`, plus its URL scheme. Because the client ID is compiled into the app, the build must use the client ID of the final bundle ID. Simplest rule: **keep the original bundle ID in Sideloadly** (do not let the tool rename it, if it offers that option) and create one iOS client for it. If you must change it, the free-Apple-ID bundle ID changes make this brittle; use a paid developer account or a stable custom bundle ID you choose yourself.
- **Android signing key.** A different signing key gives a different SHA-1 and Google rejects the sign-in with `DEVELOPER_ERROR` (code 10) or a plain cancel / "No credential available". **Fix:** add the new key's SHA-1 as another Android OAuth client with the same package name ([steps](#get-the-sha-1-fingerprints)). Releases signed with a key you later change or lose need this again, so keep the release keystore safe ([CODE_SIGNING.md](CODE_SIGNING.md)).
- **LiveContainer is untested for Drive.** Saddle checks the `Info.plist` of the running app for the sign-in scheme, and Google's sign-in page returns to the app through that scheme. A host app that runs Saddle inside itself may report its own `Info.plist` or not receive the callback, so the card could say "unavailable" or sign-in could hang. If that happens, install with Sideloadly or AltStore instead.
- **Android package name.** A changed `applicationId` needs a new Android client (and a new iOS client for a changed iOS bundle ID).

The registered values never need a code change, only a console entry (plus a rebuild for a new iOS client ID).

## Verify on devices

1. Build debug with `--dart-define-from-file=env/dev.json` and release with `--dart-define-from-file=env/prod.json`. Make sure each key you test with (debug, release, Play) has an Android client.
2. Open **Vehicle settings → Google Drive backup**. Use a Google account that is **not** the account that owns the Cloud project (and, once published, not listed as a test user). Connect it and grant app-data access. Expected consent text: *See, create, and delete its own configuration data in your Google Drive.* If you see "Access blocked: … has not completed the Google verification process" or an `access_denied` page, the app is still in **Testing** or is requesting an extra scope.
3. Make sure you have at least one ride, garage, or care record, then tap **Back up now** and check the last backup time.
4. Close and reopen the app. The account and last backup time must still show, and **Back up now** must work without signing in again.
5. Turn on **Auto backup**, record a short ride, end it, and wait about a minute. The last backup time must update.
6. Tap **Disconnect**, then **Connect** and choose a different account on a phone that has two Google accounts. The card must show the new account.
7. On a second installation, connect the same account, tap **Restore latest backup**, and confirm. Check ride history, GPS routes, and the garage. Pair the scooter again as needed.
8. Optional: with airplane mode on, **Back up now** must say Google Drive cannot be reached and keep the app responsive.

Backups use the source database's schema version. The app restores backups from schema version 5 up to its own; columns and tables added since then start empty. Upgrade this app to restore a backup made by a newer one.

## Troubleshooting

| What you see | Likely cause | Fix |
|---|---|---|
| Card says "Google sign-in could not start…" / log `No credential available`, `DEVELOPER_ERROR`, `10: Developer console is not set up correctly` | Android client missing for this package + signing SHA-1, wrong package name, `GOOGLE_WEB_CLIENT_ID` is not a Web client of the same project, or no Google account on the phone | Compare `bash scripts/signing_info.sh` SHA-1 with the Android clients; check package name; check the Web client ID; add a Google account in phone Settings. Wait a few minutes after changes. SHA-256 alone is not enough. |
| Sign-in sheet closes silently (Android error `12500`, `SIGN_IN_FAILED`, or `12501`, `SIGN_IN_CANCELLED`) | `12501` is a real user cancel. `12500` is a setup problem: consent screen incomplete (missing support email) or SHA-1/package mismatch | Complete **Branding**; recheck SHA-1/package. The Credential Manager path of the current plugin may report these as "cancelled" instead of with the code. |
| Google page: **Access blocked: Saddle has not completed the Google verification process** / `Error 403: access_denied` | Audience is **External** but status is **Testing** and this account is not a test user, or a sensitive scope was added | **Audience → Publish app**, or add the account under **Test users**. Remove any extra scope under **Data Access**. |
| Google page: "Google hasn't verified this app" (warning, with *Advanced*) | An unverified app requests a sensitive/restricted scope | Saddle must request only `drive.appdata`. Remove other scopes. |
| `Error 400: org_internal` | Audience is **Internal** | Switch **Audience** to **External**. |
| `Error 400: admin_policy_enforced` or "blocked by your administrator" | The account's Google Workspace admin blocks third-party/unconfigured apps | The admin must allow the app (Admin console → Security → Access and data control → API controls → App access control, set Saddle's OAuth client to *Trusted*), or use a personal account. Nothing to fix in Saddle. |
| Backup fails with "Google Drive refused access" (HTTP 403 `accessNotConfigured` / "Google Drive API has not been used in project … or it is disabled") | Drive API not enabled in the project that owns the clients | Enable **Google Drive API** in the same project as the clients. |
| "Google access expired. Back up now or disconnect and connect again." | Token revoked (user removed access, password change) or, in Testing, the 7-day limit | Reconnect. If it recurs weekly, **Publish app**. |
| Access expires weekly | Status is **Testing** | **Audience → Publish app**. |
| "Your Google Drive storage is full." | Drive quota of that account is used up (app data counts) | Free Drive space, or use another account. |
| "Could not reach Google Drive. Check your internet connection." | Offline, captive portal, or proxy | Reconnect to the network. Auto backup retries after the next ride or app start. |
| Card says "Google Drive backup is unavailable in this build." | Empty `GOOGLE_WEB_CLIENT_ID` (Android) or `GOOGLE_IOS_CLIENT_ID` (iOS) in the build, or the iOS URL scheme in the built app does not match `GOOGLE_IOS_CLIENT_ID` | Fill the env file and rebuild; on iOS also set `GOOGLE_REVERSED_CLIENT_ID` ([where values go](#where-each-value-goes)). |
| iOS sign-in returns to the app with nothing happening, or "redirect scheme mismatch" / `Error 400: invalid_request` | The URL scheme in `Info.plist` is not the reversed iOS client ID, or the iOS client's bundle ID differs from the installed app's | Use the **iOS URL scheme** of the iOS client; rebuild. See [Sideloading](#sideloading-and-changed-identifiers). |
| Works in debug, fails in release / Play build | Release or Play signing SHA-1 has no Android client | Add it. |
| Works for you, not for others | App still in **Testing** | **Publish app**. |

Google reports many configuration errors as a plain "cancel". When a user-visible failure has no code, run the app from a terminal (`flutter run`) and read the log line starting `GoogleSignInException` or `ApiException`.

## Link Firebase (optional)

Drive sign-in does not need Firebase, and Saddle has no server, so Firebase has no user-visible effect today: push notifications (FCM) have nothing to send them, and Firebase Analytics is off unless you set `ANALYTICS_FIREBASE_ENABLED` in `env/*.json`. Only link it if you want one of those. From the repository root, use a Firebase CLI account with access to `<your-firebase-project-id>`:

```sh
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=<your-firebase-project-id> --platforms=android,ios --android-package-name=com.aayushpandey.saddle --ios-bundle-id=com.aayushpandey.saddle --out=lib/config/firebase/firebase_options.dart --overwrite-firebase-options --yes
```

Saddle's startup already initializes Firebase with `DefaultFirebaseOptions.currentPlatform`. FlutterFire writes the ignored Dart and native client configuration. The OAuth clients above can live in the same project and need no Firebase Authentication session.

If FlutterFire on Windows leaves the iOS plist as a placeholder, find the iOS app ID with `firebase apps:list --project=<your-firebase-project-id>`. Run `firebase apps:sdkconfig IOS <app-id> --project=<your-firebase-project-id> --out GoogleService-Info.plist` from the repository root, then move the downloaded file over `ios/Runner/GoogleService-Info.plist`.

## Reference

- [Choose Drive API scopes](https://developers.google.com/workspace/drive/api/guides/api-specific-auth)
- [Store application-specific data](https://developers.google.com/workspace/drive/api/guides/appdata)
- [Manage app audience](https://support.google.com/cloud/answer/15549945) · [Manage OAuth clients](https://support.google.com/cloud/answer/15549257)
- [Implement Sign in with Google (Android)](https://developer.android.com/identity/sign-in/credential-manager-siwg-implementation) · [Authorize access (Android)](https://developer.android.com/identity/authorization)
- [Google Sign-In for iOS](https://developers.google.com/identity/sign-in/ios) · [google_sign_in_android](https://pub.dev/packages/google_sign_in_android) · [google_sign_in_ios](https://pub.dev/packages/google_sign_in_ios)
- [Control third-party app access (Workspace admins)](https://support.google.com/a/answer/13152743)
