# RentBook — Native SwiftUI iOS App Setup & Install Guide

Native **Swift + SwiftUI + SwiftData + Official Google Sign-In iOS SDK (`GoogleSignIn-iOS`)** iPhone app.

---

## 1. Install Directly on Your iPhone (Free Apple Account / Personal Team)

1. Open **`RentBook.xcodeproj`** in **Xcode** on your Mac.
2. Wait ~15–30 seconds the first time while Xcode finishes fetching Swift Package `GoogleSignIn-iOS` (`10.x`).
3. Select **RentBook** (blue project icon at top left) → **Targets: RentBook** → **Signing & Capabilities**.
4. Change **Bundle Identifier** from `com.rentbook.landlordapp` to something unique to you (for example `com.ajayarya.rentbook`).
5. Under **Team**, select your personal Apple Account (**Personal Team**). *(Add your Apple ID under `Xcode → Settings → Accounts` if it isn't listed yet.)*
6. Plug your iPhone into your Mac via USB cable (or pair via Wi-Fi in `Window → Devices and Simulators`), select your iPhone in the top toolbar, and press **Cmd + R** (Run).
7. On your iPhone, if prompted *"Untrusted Developer"*: go to **Settings → General → VPN & Device Management** → tap your Apple ID → **Trust**.

> **Important 7-Day Expiry Rule (Free Personal Team):**
> Apps installed from Xcode using a free **Personal Team** Apple Account remain valid on your iPhone for **7 days** (Apple stops opening the app after 7 days until you reconnect to Xcode and press **Cmd + R** again—your SwiftData records stay safe on the phone and synced in Google Drive).

---

## 2. Ad Hoc Distribution (If You Join the Apple Developer Program — ₹8,500 / \$99 yr)

If you enroll in the paid **Apple Developer Program** (removes the 7-day limit, lasts 1 full year per provisioning profile):
1. Register the **UDIDs** of up to 100 iPhones (for your 3 users' iPhones) under **developer.apple.com → Certificates, Identifiers & Profiles → Devices** (or let Xcode register each connected iPhone automatically).
2. In Xcode, select your paid **Apple Developer Team** under **Signing & Capabilities**.
3. Choose destination **Any iOS Device (arm64)** → menu **Product → Archive**.
4. In the **Organizer** window, click **Distribute App → Custom → Ad Hoc** (or **Release Testing**) → export the signed `.ipa`.
5. Install that signed `.ipa` on all 3 registered iPhones (via Finder, Apple Configurator, or Diawi / Xcode Devices window) — works for **1 full year** without needing Mac re-runs every 7 days.

---

## 3. Enable Personal Gmail Google Drive & Google Sheets Backup (₹0 — No Secret Keys)

RentBook stores everything offline inside **SwiftData** on your iPhone, and backs up / restores automatically inside **your own Google Drive & Google Sheets**:
- **Folder:** `RentBook Data`
- **Google Sheet:** `RentBook Database`
- **Backup file:** `rentbook-backup.json`
- **Never stores anything inside Gmail emails** (Gmail is only your sign-in identity).
- **Zero client secrets, private keys, or passwords** are ever embedded in the app (native iOS OAuth uses PKCE + public iOS Client ID only).

### One-Time 2-Minute iOS Client ID Setup
1. Open `console.cloud.google.com` signed in with your regular personal `@gmail.com` → **Create Project**.
2. Go to **APIs & Services → Library** and enable:
   - **Google Drive API**
   - **Google Sheets API**
3. Under **OAuth consent screen / Audience**, pick **External** and add up to **3 personal `@gmail.com` addresses** under **Test users**.
4. Under **Clients / Credentials → Create Credentials → OAuth Client ID → Application type: iOS**:
   - Enter the exact **Bundle ID** you set in Xcode (e.g. `com.ajayarya.rentbook`).
5. Copy the generated **Client ID** (e.g. `123456-abc.apps.googleusercontent.com`) and **iOS URL scheme** (`com.googleusercontent.apps.123456-abc`), and paste both into **`Config.xcconfig`**:
   ```text
   GOOGLE_CLIENT_ID = 123456-abc.apps.googleusercontent.com
   GOOGLE_REVERSED_CLIENT_ID = com.googleusercontent.apps.123456-abc
   ```
6. Rebuild in Xcode (`Cmd + R`) and tap **Backup → Sign in with Personal Gmail**.
7. If you ever lose your phone, install RentBook on your new iPhone, sign in with the **same personal Gmail**, and all buildings, rooms, tenants, photos, bills & receipts restore automatically from **`RentBook Database`** / **`rentbook-backup.json`**.
