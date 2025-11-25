# WhatsApp Status Saver (Flutter)

This folder contains a complete Flutter implementation of a WhatsApp Status Saver app targeting Android.

## How to use this code

1. Create a new Flutter project (or open an existing one):

   ```bash
   flutter create whatsapp_status_saver
   ```

2. Replace the generated `lib/` folder and `pubspec.yaml` in that project with the ones from this `whatsapp_status_saver_flutter/` directory.

3. Copy the `android/app/src/main/AndroidManifest.xml` from this folder into your Flutter project's `android/app/src/main/` directory, merging it with your existing manifest if needed (especially if you already have custom permissions or metadata).

4. Run `flutter pub get` and then run the app:

   ```bash
   flutter pub get
   flutter run
   ```

## Status folders

On most devices, WhatsApp and WhatsApp Business status folders live in one of:

- `/storage/emulated/0/WhatsApp/Media/.Statuses`
- `/storage/emulated/0/WhatsApp Business/Media/.Statuses`
- `/storage/emulated/0/Android/media/com.whatsapp/WhatsApp/Media/.Statuses`
- `/storage/emulated/0/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses`

If WhatsApp changes their folder structure in the future, update the `_candidateStatusDirectories()` method in:

- `lib/services/status_service.dart`

That is the single place where status source folders are defined.

## Android config

In `android/app/build.gradle`, set at least:

```gradle
android {
    defaultConfig {
        minSdkVersion 26
        // ...
    }
}
```

This matches Android 8.0 (API 26), which is appropriate for accessing the WhatsApp status folders used here.

## Building a release APK

From the root of your Flutter project (not necessarily this folder, but the actual Flutter project root):

1. Ensure you have a release keystore configured as described in the Flutter docs:
   https://docs.flutter.dev/deployment/android

2. Then run:

   ```bash
   flutter build apk --release
   ```

   The release APK will be generated under:

   ```text
   build/app/outputs/flutter-apk/app-release.apk
   ```

3. You can also build an app bundle:

   ```bash
   flutter build appbundle --release
   ```

   This generates:

   ```text
   build/app/outputs/bundle/release/app-release.aab
   ```

   which is recommended for Play Store uploads.

## Notes

- The app is Android-only and uses storage/media permissions in `AndroidManifest.xml`.  
- Saved statuses are stored under the app-specific external storage directory, in subfolders:

  - `StatusSaver/Images`
  - `StatusSaver/Videos`

  This is handled in `lib/services/status_service.dart` and works with modern scoped storage.