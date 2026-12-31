# `emb_cal` — Dedicated Google Drive & Mobile Read-Only Setup Guide

All code for Desktop-to-Drive backup, Mobile auto-restore, user login/roles, and Desktop-only login/activity audit is already integrated. Once you create your new dedicated Gmail account, follow these steps to connect it:

> **Security Rule:** Never commit `client_secret_*.json`, `.plist`, or 2FA backup codes into the `emb_cal` Git repository. Keep them in a separate local folder outside the repo.

---

## 1. Create Dedicated Gmail & Google Cloud Project
1. Create a **new Gmail account** dedicated to `emb_cal` (enable **2-Step Verification** and save backup codes offline).
2. Open [Google Cloud Console](https://console.cloud.google.com) with that new Gmail → **New Project** (e.g. `EmbCal-Backup`).
3. Go to **APIs & Services → Library** → search **Google Drive API** (`drive.googleapis.com`) → **Enable**.

## 2. Configure OAuth Consent Screen
1. Go to **Google Auth Platform** (or **OAuth consent screen**):
   - User Type: **External**
   - App Name: `All Over Task (emb_cal)`
   - Scope: `https://www.googleapis.com/auth/drive.file` *(non-sensitive; accesses only files created by this app)*
2. Under **Audience**, click **Publish App** so OAuth refresh tokens do not expire every 7 days.

## 3. Create 3 OAuth 2.0 Client IDs
1. **Desktop App (Windows + macOS)**:
   - Application type: `Desktop app`
   - Download `client_secret_*.json` and save it outside the repo.
2. **Android App**:
   - Application type: `Android`
   - Package name (`applicationId`): **`com.embcal.emb_cal`**
   - Add Debug/Release SHA-1 fingerprint (`keytool -list -v -keystore ~/.android/debug.keystore ...`).
3. **iOS App**:
   - Application type: `iOS`
   - Bundle ID: **`com.embcal.embCal`**
   - Replace `YOUR_IOS_CLIENT_ID` in [ios/Runner/Info.plist](file:///Users/manavramani/Desktop/Projects/emb_cal/ios/Runner/Info.plist) (`GIDClientID` & `CFBundleURLSchemes`).

## 4. Add GitHub Actions Secrets (for 4-Platform CI Builds)
In GitHub **`Settings → Secrets and variables → Actions`**, add:
- `GOOGLE_DESKTOP_CLIENT_ID`
- `GOOGLE_DESKTOP_CLIENT_SECRET`
- `ANDROID_DEBUG_KEYSTORE_B64` *(optional base64 of `~/.android/debug.keystore` so CI Android APKs keep matching your Google Cloud SHA-1)*

[build_windows_exe.yml](file:///Users/manavramani/Desktop/Projects/emb_cal/.github/workflows/build_windows_exe.yml) (Windows) and [build_mobile_macos_releases.yml](file:///Users/manavramani/Desktop/Projects/emb_cal/.github/workflows/build_mobile_macos_releases.yml) (Android, iOS, macOS) are ready.

## 5. First-Time Activation on Desktop & Mobile
1. **On Desktop**: Open **Settings → Drive & Mobile Users** → click **Connect Google Drive** and sign in with your new dedicated Gmail → add your Mobile Users & Roles → click **Backup Now (All Tiers)**.
2. **On Mobile**:
   - Open app → tap **Connect** on the Dashboard banner → sign in with the same Drive account.
   - Mobile automatically restores the latest backup & user list and redirects to the **Login Screen**.
   - On every future app open, Mobile stays connected to Drive, auto-restores any newer Desktop backup, and requires User Login before showing the Dashboard.

