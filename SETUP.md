# Remindly — Setup Guide

This is the Flutter source code for **Remindly**, a reminders/tasks app for
Android with a free plan and a premium plan.

You need to do a few one-time setup steps before you can run it. Read this
carefully — every step matters.

---

## 1. Install the tools (one time, ~1 hour)

### a. Install Flutter SDK
1. Download Flutter for Windows: https://docs.flutter.dev/get-started/install/windows
2. Extract the zip to `C:\src\flutter` (recommended path with no spaces).
3. Add `C:\src\flutter\bin` to your **PATH** environment variable.
4. Open a new PowerShell window and run:
   ```powershell
   flutter --version
   flutter doctor
   ```
   `flutter doctor` will tell you what is still missing.

### b. Install Android Studio
1. Download from https://developer.android.com/studio
2. During install, accept all default options.
3. Open Android Studio → **More Actions** → **SDK Manager** and install:
   - Android SDK Platform 34 (or latest)
   - Android SDK Command-line Tools
   - Android SDK Build-Tools
   - Android Emulator

### c. Accept Android licenses
```powershell
flutter doctor --android-licenses
```
Press `y` to accept everything.

### d. Create an Android emulator (or plug in a phone)
- In Android Studio: **More Actions → Virtual Device Manager → Create**
- Pick a phone (Pixel 7) and a system image (API 34)
- Or just plug in your real Android phone with USB debugging enabled.

---

## 2. Set up Firebase (one time, ~20 min)

The app uses Firebase for user login and to sync reminders across devices.

### a. Create a Firebase project
1. Go to https://console.firebase.google.com
2. Click **Add project** and follow the prompts. Skip Google Analytics for now.

### b. Enable Authentication
1. In your Firebase project, click **Authentication → Get started**.
2. Click **Sign-in method** → enable **Email/Password**.

### c. Enable Firestore
1. Click **Firestore Database → Create database**.
2. Choose **Production mode**.
3. Pick a location close to you (e.g. `europe-west`).

### d. Add Firestore security rules
- Open the **Rules** tab in Firestore.
- Replace the contents with the rules from `firestore.rules` in this project.
- Click **Publish**.

### e. Connect Firebase to this Flutter app
```powershell
# Install the FlutterFire CLI (one time)
dart pub global activate flutterfire_cli

# Log in to Firebase
npm install -g firebase-tools   # if you don't have Node.js, install it first
firebase login

# From the project folder, generate firebase_options.dart for real:
flutterfire configure
```
- When asked, select the Firebase project you just created.
- Select **Android** when asked for platforms.
- This will overwrite `lib/firebase_options.dart` with your real config.
  That is exactly what we want.

---

## 3. Run the app for the first time

```powershell
# In the project folder:
flutter create . --platforms=android       # creates android/ folder
flutter pub get
flutter run
```

The first build can take 5–10 minutes. After that it's seconds.

When the app opens:
1. Tap **Sign up** and create a test account.
2. Try creating a reminder.
3. Open Firebase Console → Firestore. You should see the reminder appear under
   `users/{your-uid}/reminders`.

---

## 4. Set up AdMob (only needed before publishing)

The free plan shows ads. Right now the app uses **Google's test ad IDs** —
those are safe but never make money.

1. Sign up at https://admob.google.com
2. Add your app, then create two ad units:
   - **Banner ad** (shown on home screen)
   - **Interstitial ad** (shown occasionally)
3. Copy the real Ad Unit IDs into `lib/services/ads_service.dart`:
   ```dart
   static const String _prodBannerAndroid = 'ca-app-pub-XXXX/YYYY';
   static const String _prodInterstitialAndroid = 'ca-app-pub-XXXX/YYYY';
   ```
4. Add your AdMob App ID to `android/app/src/main/AndroidManifest.xml`
   (Flutter will create this file when you run `flutter create .`):
   ```xml
   <meta-data
       android:name="com.google.android.gms.ads.APPLICATION_ID"
       android:value="ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY"/>
   ```

⚠️ **Never click your own ads in production builds.** Google will ban your
AdMob account.

---

## 5. Set up the Premium subscription (only needed before publishing)

1. Pay the one-time **$25 Google Play Developer fee**:
   https://play.google.com/console/signup
2. Create your app entry in Play Console.
3. Go to **Monetize → Products → Subscriptions → Create**.
4. Use product ID: `aria_premium_monthly` (must match the code).
5. Set the price (e.g. $2.99/month).
6. Upload at least one signed AAB (release build) to internal testing track.
7. Add yourself as a **license tester** so you can test purchases without
   spending money.

To build a release AAB:
```powershell
flutter build appbundle --release
```
The output goes to `build/app/outputs/bundle/release/app-release.aab`.

You'll also need to sign it. See:
https://docs.flutter.dev/deployment/android#signing-the-app

---

## What's in the code

```
lib/
├── main.dart                   App entry, Firebase + services init
├── app.dart                    Root widget + auth-based routing
├── theme.dart                  Material 3 theme + Inter font
├── firebase_options.dart       Generated by flutterfire configure
├── models/
│   └── reminder.dart           Reminder data model
├── services/
│   ├── auth_service.dart       Firebase Auth wrapper
│   ├── firestore_service.dart  Reminder CRUD in Firestore
│   ├── notification_service.dart  Local notification scheduling
│   ├── subscription_service.dart  Tracks free vs premium
│   ├── ads_service.dart        AdMob banners + interstitials
│   └── purchase_service.dart   Google Play Billing
├── screens/
│   ├── login_screen.dart       Sign in
│   ├── signup_screen.dart      Create account
│   ├── home_screen.dart        Tabs: Today / All / Favorites
│   ├── add_edit_reminder_screen.dart   Create + edit
│   ├── premium_screen.dart     Upgrade flow
│   └── settings_screen.dart    Account, sign out, etc.
└── widgets/
    ├── reminder_tile.dart      Single reminder row
    └── empty_state.dart        Empty list placeholder
```

## Free plan vs Premium plan

| Feature                 | Free        | Premium    |
|-------------------------|-------------|------------|
| Reminders               | 10 max      | Unlimited  |
| Ads                     | Yes         | No         |
| Cloud sync              | Yes         | Yes        |
| Priority support        | No          | Yes        |

The free limit (10) is set in
`lib/services/subscription_service.dart` → `freeReminderLimit`.

---

## Common issues

**"Gradle build failed"** — Make sure Java JDK is installed and Android Studio
finished installing the Android SDK. Run `flutter doctor` to verify.

**"Firebase: No Firebase App"** — You forgot to run `flutterfire configure`.

**Notifications don't fire** — On Android 13+ you must allow notification
permission. The app asks on first launch.

**Ads don't show in debug mode** — That's expected. Test ads only show on
real builds after AdMob initializes. Wait 30 seconds after app start.

---

## Next steps after this works

1. Get the app running on an emulator first
2. Test sign-up, creating reminders, notifications
3. Set up AdMob and verify test ads show
4. Set up Play Console + subscription product
5. Build signed release AAB
6. Upload to internal testing track
7. Test with real Google account on real device
8. Submit for Play Store review (Google review takes 1–7 days)

This is a marathon, not a sprint — but you have the whole app code ready now.
