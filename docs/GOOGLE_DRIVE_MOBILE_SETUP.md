# `emb_cal` (All Over Task) — Complete Step-by-Step Google Drive, Mobile & 4-Platform Setup Guide

Yeh guide **Step-by-Step** batati hai ki **naya dedicated Gmail account** banane se lekar **Google Cloud Project**, **4 platforms (Windows, macOS, Android, iOS)** ke OAuth setup, **GitHub Actions Secrets**, **2-hour Smart Auto-Backup**, aur **Mobile Read-Only Login + Auto-Restore** tak sab kuch kaise configure aur use karna hai.

> **Security Rule (Bahut Important):**
> `Client Secret`, downloaded `client_secret_*.json`, `.plist`, aur 2FA backup codes ko **kabhi bhi** GitHub repo (`emb_cal/`), public chat, ya is doc mein paste/commit mat karna. Inhe repo ke **bahar** ek safe folder (jaise `/Users/manavramani/Desktop/emb_cal_secrets/`) mein rakhein.

---

## Overview — `emb_cal` Mein Kya Setup Hai?

| Item | Value |
|---|---|
| **App Name** | All Over Task (`emb_cal`) |
| **Supported Platforms** | Windows, macOS (Desktop Master) • Android, iOS (Mobile Read-Only Viewer) |
| **Android `applicationId`** | `com.embcal.emb_cal` |
| **iOS `Bundle ID`** | `com.embcal.embCal` |
| **Dedicated Gmail** | *(Aapka naya Gmail — e.g. `embcal.backup@gmail.com`)* |
| **Enabled API** | Google Drive API (`drive.googleapis.com`) |
| **OAuth Scope** | `https://www.googleapis.com/auth/drive.file` *(non-sensitive — sirf app ki banayi backup files access hoti hain)* |
| **Drive Folder Structure** | `EmbCal_Backups/` → `LiveSync/`, `Daily/YYYY/MM/`, `Weekly/YYYY/`, `Monthly/YYYY/`, `Yearly/`, `ActivityLogs/` |

---

## Phase 1: Naya Dedicated Gmail Account Banana

1. **https://accounts.google.com/signup** open karke `emb_cal` ke liye ek **naya alag Gmail account** banayein (e.g. `embcal.backup@gmail.com`).
2. **Account Security Settings** mein jaakar:
   - **Recovery Email** add aur verify karein.
   - **Recovery Phone** add karein.
   - **2-Step Verification (2FA)** ON karein aur **Backup Recovery Codes** download karke repo ke bahar safe folder mein save karein.
3. *Kyun alag Gmail?* Taaki aapka personal/P&L email mix na ho aur sirf `emb_cal` ka encrypted production data is Drive mein rahe.

---

## Phase 2: Google Cloud Project Banana

1. **https://console.cloud.google.com** open karke apne **naye Gmail** se login karein.
2. Top bar mein **Select a project → New Project** par click karein.
3. Details bharein:
   - **Project name:** `EmbCal-Backup`
   - **Create** par click karke project select karein.

---

## Phase 3: Google Drive API Enable Karna

1. Left menu → **APIs & Services → Library** open karein.
2. Search karein: **`Google Drive API`** (`drive.googleapis.com`).
3. **Enable** button par click karein.

---

## Phase 4: Google Auth Platform (OAuth Consent Screen)

1. Left menu → **Google Auth Platform** (ya **APIs & Services → OAuth consent screen**) open karein.
2. **Branding / App Information:**
   - **App name:** `All Over Task`
   - **User support email:** *(aapka naya Gmail)*
   - **Developer contact email:** *(aapka naya Gmail)*
3. **Audience:**
   - User Type: **External**
   - **Test Users:** Apna naya Gmail add karein.
4. **Data Access (Scopes):**
   - Sirf ek safe non-sensitive scope add karein:
     ```text
     https://www.googleapis.com/auth/drive.file
     ```
5. **7-Day Token Expiry Fix (Important):**
   - **Audience → Publish App** par click karein taaki refresh token 7 din mein expire na ho aur Desktop/Mobile permanently connected rahe.

---

## Phase 5: 3 OAuth 2.0 Client IDs Banana (All 4 Platforms)

**Google Auth Platform → Clients → + Create client** se 3 clients banayein:

### 1. Desktop App (Windows + macOS dono ke liye)
- **Application type:** `Desktop app`
- **Name:** `EmbCal-Desktop`
- **Create** → **Download JSON** karke repo ke bahar save karein (e.g. `/Users/manavramani/Desktop/emb_cal_secrets/client_secret_desktop.json`).

### 2. Android App
- **Application type:** `Android`
- **Name:** `EmbCal-Android`
- **Package name:** `com.embcal.emb_cal`
- **SHA-1 certificate fingerprint (Debug):**
  Mac par command run karke SHA-1 nikaalein:
  ```bash
  "/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool" \
    -list -v -keystore ~/.android/debug.keystore \
    -alias androiddebugkey -storepass android -keypass android
  ```
- *(Play Store / release keystore banate waqt uska release SHA-1 bhi add karein.)*

### 3. iOS App
- **Application type:** `iOS`
- **Name:** `EmbCal-iOS`
- **Bundle ID:** `com.embcal.embCal`
- **Create** ke baad jo **Client ID** aur **Reversed URL Scheme** mile, use [ios/Runner/Info.plist](file:///Users/manavramani/Desktop/Projects/emb_cal/ios/Runner/Info.plist) mein replace karein:
  - `YOUR_IOS_CLIENT_ID.apps.googleusercontent.com` → aapka actual iOS Client ID
  - `com.googleusercontent.apps.YOUR_IOS_CLIENT_ID` → aapka actual Reversed Client ID

---

## Phase 6: GitHub Actions Secrets Setup (CI/CD Builds Ke Liye)

Apne GitHub repo **`Settings → Secrets and variables → Actions → New repository secret`** mein yeh secrets add karein:

1. **`GOOGLE_DESKTOP_CLIENT_ID`** — Downloaded Desktop JSON se `"client_id"` paste karein.
2. **`GOOGLE_DESKTOP_CLIENT_SECRET`** — Downloaded Desktop JSON se `"client_secret"` paste karein.
3. **`ANDROID_DEBUG_KEYSTORE_B64`** *(Optional, Android CI ke liye)* — Taaki CI se bana APK bhi Google Cloud ke SHA-1 se match kare:
   ```bash
   base64 -i ~/.android/debug.keystore | pbcopy
   ```
   *(Phir GitHub Secret mein paste karein.)*

Workflows already configured hain:
- Windows: [build_windows_exe.yml](file:///Users/manavramani/Desktop/Projects/emb_cal/.github/workflows/build_windows_exe.yml)
- Android, macOS, iOS: [build_mobile_macos_releases.yml](file:///Users/manavramani/Desktop/Projects/emb_cal/.github/workflows/build_mobile_macos_releases.yml)

---

## Phase 7: Local macOS Build Command (Secrets Print Kiye Bina)

Local Mac par Desktop release build karte waqt keys JSON file se inject karein:

```bash
python3 - <<'EOF'
import json, subprocess

path = "/Users/manavramani/Desktop/emb_cal_secrets/client_secret_desktop.json"
data = json.load(open(path))["installed"]
cmd = [
    "flutter", "build", "macos", "--release",
    f"--dart-define=GOOGLE_DESKTOP_CLIENT_ID={data['client_id']}",
    f"--dart-define=GOOGLE_DESKTOP_CLIENT_SECRET={data['client_secret']}",
]
subprocess.run(cmd, check=True)
EOF
```

---

## Phase 8: First-Time Activation (Desktop Master → Mobile Read-Only)

### Step A — Desktop Par Setup
1. App open karein → **Settings → Drive & Mobile Users** tab open karein.
2. **Connect Google Drive** par click karke apne **naye Gmail** se sign in karein.
3. **Add User** par click karke apne Mobile Users register karein:
   - Username / Phone, Display Name, PIN/Password, aur Role (`MOBILE_VIEWER` ya `MOBILE_KHATA_VIEWER` with allowed Khatas) set karein.
4. **Backup Now (All Tiers)** par click karein:
   - Encrypted data Drive par upload hoga: `LiveSync/`, `Daily/YYYY/MM/`, `Weekly/YYYY/`, `Monthly/YYYY/`, `Yearly/`.
   - **2-hour Smart Auto-Backup** automatically chalta rahega (agar data change nahi hua to duplicate upload skip hoga).

### Step B — Mobile Par Setup & Daily Flow
1. Mobile par app open karein (agar Drive connected nahi hai to Dashboard par **Connect Google Drive** banner dikhega).
2. **Connect** par tap karke usi Drive account se connect karein → App automatically latest Desktop backup & user list restore karegi aur **Login Screen** par redirect karegi.
3. Registered Username/Phone + PIN daal kar login karein:
   - Dashboard strictly **Read-Only** rahega (sirf **Overview**, **Machines**, aur **Reports** PDF/Excel export).
   - Har baar jab user Mobile app close karke dubara open karega, Drive connected rahega, latest backup **auto-restore** hoga, aur **Login** karne ke baad hi Dashboard open hoga.
4. **Desktop-Only Audit**: Desktop par **Settings → Drive & Mobile Users → Refresh Logs** se aap dekh sakte hain ki kaunsa user kab login hua, kaunse phone se, aur kab active tha.
