# `emb_cal` (All Over Task) — Complete Screen-by-Screen Setup Guide (Gmail → Cloud → GitHub → 4 Platforms)

Yeh guide **har ek screen aur har ek click** ko detail mein explain karti hai — naye Gmail account banane se lekar **Google Cloud**, **3 OAuth Clients**, **GitHub Secrets**, **Desktop Master Setup**, aur **Mobile Read-Only Login & Sync** tak.

> **Golden Security Rule:**
> Downloaded `client_secret_*.json`, `.plist`, aur `Backup-codes-*.txt` ko **kabhi bhi** `emb_cal/` Git folder ke andar mat rakhein aur **kabhi bhi** GitHub/chat mein paste mat karein. Inhe ek alag local folder mein save karein:
> **`/Users/manavramani/Desktop/emb_cal_secrets/`**

---

## Reference Sheet (`emb_cal` Exact IDs)

| Setting | Exact Value for `emb_cal` |
|---|---|
| **App Display Name** | `All Over Task` |
| **Android Package Name (`applicationId`)** | `com.embcal.emb_cal` |
| **iOS Bundle ID** | `com.embcal.embCal` |
| **OAuth Scope** | `https://www.googleapis.com/auth/drive.file` |
| **Drive Root Folder** | `EmbCal_Backups/` (`LiveSync/`, `Daily/`, `Weekly/`, `Monthly/`, `Yearly/`, `ActivityLogs/`) |
| **Windows CI Workflow** | `.github/workflows/build_windows_exe.yml` |
| **Android / macOS / iOS CI Workflow** | `.github/workflows/build_mobile_macos_releases.yml` |

---

## Part 1: Dedicated Gmail Account Banana (Screens 1–3)

### Screen 1: Create Google Account
1. Browser mein **https://accounts.google.com/signup** open karein.
2. **First name / Last name** daalein (e.g. `EmbCal` / `Backup`).
3. **Username** choose karein (e.g. `embcal.backup@gmail.com`) aur ek **strong password** set karein → **Next**.
4. **Phone number** verify karein (OTP daal kar).

### Screen 2: Recovery & Security (`myaccount.google.com/security`)
1. Login hone ke baad **https://myaccount.google.com/security** open karein.
2. **"How you sign in to Google"** section mein:
   - **Recovery phone** check/add karein.
   - **Recovery email** (apna personal email) add karke OTP se verify karein.

### Screen 3: 2-Step Verification & Backup Codes
1. Usi Security page par **2-Step Verification** par click karein → **Get Started** → Phone/Authenticator verify karke **Turn On** karein.
2. **2-Step Verification** page par neeche **Backup codes** par click karein → **Download codes** (`Backup-codes-embcal.txt`).
3. Is file ko **`/Users/manavramani/Desktop/emb_cal_secrets/`** mein save karein.

---

## Part 2: Google Cloud Project & Drive API (Screens 4–5)

### Screen 4: New Project Create Karna
1. **https://console.cloud.google.com** open karein (confirm karein top-right mein aapka **naya Gmail** hi logged in hai).
2. Top-left dropdown **Select a project** → **New Project** par click karein.
3. **Project name:** `EmbCal-Backup` → **Create** par click karein.
4. Top notification bell mein `Create Project: EmbCal-Backup` complete hone ke baad **Select Project** par click karein.

### Screen 5: Google Drive API Enable Karna
1. Left hamburger menu (`☰`) → **APIs & Services → Library** par click karein.
2. Search bar mein type karein: `Google Drive API` → Enter.
3. **Google Drive API** card open karein → blue **Enable** button par click karein.
4. Confirm karein status **`API Enabled`** dikhe.

---

## Part 3: Google Auth Platform / OAuth Consent Screen (Screens 6–9)

### Screen 6: Overview / Get Started
1. Left menu (`☰`) → **APIs & Services → OAuth consent screen** (ya **Google Auth Platform**) par click karein.
2. Agar **Get Started** dikhe to click karein.

### Screen 7: App Information (Branding)
1. **App name:** `All Over Task`
2. **User support email:** Dropdown se apna **naya Gmail** select karein.
3. **Developer contact information → Email addresses:** Apna **naya Gmail** type karein → **Save and Continue**.

### Screen 8: Audience (External + Publish App)
1. **User Type:** **External** select karein → **Create / Save**.
2. **Test users** section mein **+ Add Users** → apna **naya Gmail** add karein.
3. **7-Day Expiry Rokne Ke Liye (Bahut Zaroori):**
   - **Audience** tab par **Publish App** button par click karein → **Confirm**.
   - Status **`In production`** hona chahiye taaki Desktop/Mobile Drive login har 7 din mein disconnect na ho.

### Screen 9: Data Access (Scopes)
1. **Data Access** (ya **Scopes**) tab par jaayein → **Add or Remove Scopes**.
2. Filter box mein paste karein:
   ```text
   https://www.googleapis.com/auth/drive.file
   ```
3. Checkbox tick karein → **Update** → **Save and Continue**.

---

## Part 4: 3 OAuth 2.0 Client IDs Banana (Screens 10–13)

Left menu → **Clients** (ya **Credentials → + Create Credentials → OAuth client ID**) par jaayein:

### Screen 10: Client #1 — Desktop App (Windows + macOS)
1. **Application type:** `Desktop app`
2. **Name:** `EmbCal-Desktop`
3. **Create** par click karein.
4. Popup mein **Download JSON** par click karein → file ko `/Users/manavramani/Desktop/emb_cal_secrets/client_secret_desktop.json` ke naam se save karein.
5. Popup se **Client ID** aur **Client Secret** note/copy karne ke liye ready rakhein (Step 14 mein kaam aayega).

### Screen 11: Client #2 — Android App (`com.embcal.emb_cal`)
1. Mac Terminal mein apna **Debug SHA-1** fingerprint nikaalein:
   ```bash
   "/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool" \
     -list -v -keystore ~/.android/debug.keystore \
     -alias androiddebugkey -storepass android -keypass android
   ```
   *(Output mein `SHA1:` ke aage wali line copy karein, e.g. `78:3E:B8:...`)*
2. Google Cloud → **+ Create client**:
   - **Application type:** `Android`
   - **Name:** `EmbCal-Android`
   - **Package name:** `com.embcal.emb_cal`
   - **SHA-1 certificate fingerprint:** Copy kiya hua `SHA1` paste karein.
3. **Create** → Download JSON karke `emb_cal_secrets/` mein save karein.
   > *Note:* Jab future mein Play Store release keystore banayein, uska release SHA-1 bhi ek aur Android client mein add kar dein.

### Screen 12: Client #3 — iOS App (`com.embcal.embCal`)
1. Google Cloud → **+ Create client**:
   - **Application type:** `iOS`
   - **Name:** `EmbCal-iOS`
   - **Bundle ID:** `com.embcal.embCal`
2. **Create** → Popup se **Client ID** aur **iOS URL scheme** (`com.googleusercontent.apps.<ID>`) copy karein (aur `.plist` download karke `emb_cal_secrets/` mein save karein).

### Screen 13: `ios/Runner/Info.plist` Update Karna
[ios/Runner/Info.plist](file:///Users/manavramani/Desktop/Projects/emb_cal/ios/Runner/Info.plist) open karein aur lines **40** aur **48** par apne actual iOS values daalein:
- Line 40: `YOUR_IOS_CLIENT_ID.apps.googleusercontent.com` → aapka actual iOS Client ID
- Line 48: `com.googleusercontent.apps.YOUR_IOS_CLIENT_ID` → aapka actual iOS Reversed URL Scheme

---

## Part 5: GitHub Secrets & CI Builds Setup (Screens 14–15)

### Screen 14: GitHub Secrets Add Karna
1. GitHub par apna `emb_cal` repository open karein → **Settings** tab.
2. Left sidebar → **Secrets and variables → Actions** → **New repository secret**.
3. Yeh **3 secrets** add karein (values direct copy karein, bina quotes ya extra space ke):
   - **`GOOGLE_DESKTOP_CLIENT_ID`**: `client_secret_desktop.json` ke `"client_id"` ki exact value.
   - **`GOOGLE_DESKTOP_CLIENT_SECRET`**: `client_secret_desktop.json` ke `"client_secret"` ki exact value.
   - **`ANDROID_DEBUG_KEYSTORE_B64`** *(Android CI ke liye)*: Mac Terminal mein run karein aur clipboard se paste karein:
     ```bash
     base64 -i ~/.android/debug.keystore | pbcopy
     ```

### Screen 15: GitHub Actions Run Karna
1. GitHub → **Actions** tab:
   - **Windows `.exe` Installer**: `Build Windows Installer` workflow (`build_windows_exe.yml`).
   - **Android APK / macOS / iOS**: `Build Mobile & macOS Releases` workflow (`build_mobile_macos_releases.yml`) → **Run workflow** button par click karein.
2. Build complete hone par **Artifacts** section se `.exe`, `.apk`, `.zip` download karein.

---

## Part 6: Desktop App First-Time Setup (Screens 16–18)

### Screen 16: Desktop par Google Drive Connect Karna
1. Desktop app (`Windows` ya `macOS`) open karein.
2. Left sidebar → **Settings** → top tab **Drive & Mobile Users** par click karein.
3. **Connect Google Drive** button par click karein → Browser open hoga → apne **naye Gmail** se Sign In karke **Allow** karein.
4. Status badge green ho jayega: **`2h Smart Auto-Backup ON`**.

### Screen 17: Registered Users & Roles Banana
1. Usi **Drive & Mobile Users** screen par **Add User** button par click karein.
2. Dialog mein details bharein:
   - **Username or Phone:** e.g. `9876543210` (unique hona chahiye; duplicate blocked hai).
   - **Display Name:** e.g. `Rameshbhai`.
   - **PIN / Password:** e.g. `4321`.
   - **Role:**
     - `OWNER_ADMIN` (Desktop Full)
     - `DESKTOP_OPERATOR` (Desktop Entry)
     - `MOBILE_VIEWER` (Mobile Read-Only — All Khatas)
     - `MOBILE_KHATA_VIEWER` (Mobile Read-Only — sirf selected Khatas, e.g. `Beads`, `250`)
   - **Account Active:** ON rakhein (kisi bhi user ko block karne ke liye ise OFF kar sakte hain).
3. **Save User** par click karein.
4. **Backup Now (All Tiers)** par click karein:
   - Drive mein `EmbCal_Backups/LiveSync/` (`emb_cal_latest.enc`, `emb_cal_meta.json`, `emb_cal_users.enc`) aur `Daily/`, `Weekly/`, `Monthly/`, `Yearly/` folders create aur sync ho jayenge.
   - *Note:* Agar doosre Desktop PC ka data merge karna ho to **Merge Remote & Backup** button use karein.

### Screen 18: Desktop-Only Login & Activity Audit Dekhna
- **Drive & Mobile Users** ke neeche **Mobile Login & Active User Audit (Desktop Only)** section hai.
- **Refresh Logs** par click karne par dikhega:
  - Kaunsa user **Active** hai (green dot = last 15 min mein active),
  - Kis time **Login** hua, kaunse **Phone** se hua, aur koi **Blocked** attempt hua ya nahi.
  - Yahi sync first-time user ka `boundDeviceId` (1-phone lock) bhi Desktop par lock kar deta hai.

---

## Part 7: Mobile App Flow & Troubleshooting (Screens 19–22)

### Screen 19: First Time Open (Drive Not Connected)
1. Mobile par app open karne par direct **Mobile Dashboard** khulega with **"Connect Google Drive"** banner.
2. **Connect** par tap karke usi Drive account se Sign In karein.
3. App automatically Drive se latest Desktop backup & user list **auto-restore** karegi aur **Login Screen** par redirect karegi.

### Screen 20: Login Screen (Har App Reopen Par)
1. App close karke dubara open karne par Google Drive connected hi rahega, latest Desktop backup **auto-restore** hoga, aur **Login Screen** aayegi.
2. Registered **Username/Phone** + **PIN** daal kar **Login to Dashboard** par tap karein.

### Screen 21: Mobile Dashboard (3 Read-Only Tabs)
- **Top Filter Bar** (Filter icon se show/hide karein, bina horizontal scroll):
  - **Date Chips**: `Today` | `Yesterday` | `This Month` | `Prev Month` | `Pick Month` | `Select Date`
  - **Khata Chips**: `All Khatas` ya user ke allowed Khatas.
- **Tab 1 — Overview**: Total Amount, Total Stitch, Slot Capacity Progress Bar, **"Kitna Huva & Kitna Kam Hai"** Delta Badge, Day vs Night Bar Chart, Daily Trend Chart, Khata Progress Bars, aur Shortfall/Idle (`NO WORK` / `NO OPERATOR`) list.
- **Tab 2 — Machines**: Search + Filter (`All`, `Day`, `Night`, `Low`, `Idle`) + Sort (`M.No`, `Amt ↓`, `Stitch ↓`, `Low ↑`); kisi bhi card par tap karke full read-only details dekhein.
- **Tab 3 — Reports**: Interactive Report View (`Period Summary`, `Khata Breakdown`, `Idle & Shortfall`) + **Export PDF (With/Without Amount)** aur **Export & Share Excel (.xlsx)**.

---

## Troubleshooting Checklist

| Error / Situation | Reason | Solution |
| :--- | :--- | :--- |
| **`Error 10: Developer Error` on Android Google Sign-In** | APK ka SHA-1 Google Cloud Android Client se match nahi kar raha | `keytool` se exact SHA-1 check karein aur GitHub mein `ANDROID_DEBUG_KEYSTORE_B64` secret add karein |
| **Har 7 din mein Drive disconnect ho jata hai** | OAuth Consent Screen abhi `Testing` mode mein hai | Google Cloud → Audience → **Publish App** karein |
| **`Google Desktop OAuth Client ID is not configured`** | Build mein `--dart-define` keys pass nahi hui | GitHub Secrets (`GOOGLE_DESKTOP_CLIENT_ID` / `SECRET`) set karein ya Phase 7 script se build karein |
| **`User not registered` on Mobile** | Desktop par user add karke Drive backup nahi hua | Desktop → Settings → Drive & Mobile Users → Add User → **Backup Now** karein |
| **`Account is locked to another phone`** | User ne pehle kisi aur phone se login kiya tha | Desktop → Edit User → **Unbind Locked Phone** tick karke Save & Backup Now karein |
| **`Account is disabled by Admin`** | Desktop Admin ne user ko disable kiya hai | Desktop → Edit User → **Account Active** ON karke Save & Backup Now karein |
