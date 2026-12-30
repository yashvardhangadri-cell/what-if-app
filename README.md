# 🌍 WHAT IF?

**Think Global. Solve Everything.**

Flutter Android app built with interactive category chips, validation, copy/clear actions, and optional **Gemini AI (`gemini-helium`)** integration.

## Download Android APK (~49.8 MB)

**[Download `WHAT_IF_app.apk`](https://github.com/yashvardhangadri-cell/what-if-app/raw/main/WHAT_IF_app.apk)**

### How to use
1. Open the download link above in Chrome on your Android phone.
2. Install `WHAT_IF_app.apk` (allow installing from Chrome if Android asks).
3. To get real AI answers, tap the **Key (🔑)** icon in the top-right corner of the app and paste your Gemini API key from [Google AI Studio](https://aistudio.google.com/). *(Without a key, the app still runs in demo mode.)*

## Features
- Original `#101d35` AppBar & `#f3f6fc` Material 3 UI
- 7 interactive category chips (`General`, `Agriculture`, `Education`, `Technology`, `Business`, `Home`, `Health`) synced with the dropdown
- Gemini AI integration via `--dart-define=GEMINI_API_KEY=...` or in-app Key dialog
- Inline validation, keyboard dismiss, loading indicator, clear and copy buttons

## Run locally
```bash
flutter pub get
flutter run --dart-define=GEMINI_API_KEY=YOUR_API_KEY
```

*(For public Play Store releases, use **Firebase AI Logic (`firebase_ai`)** or a backend proxy instead of shipping an API key in the client app.)*
