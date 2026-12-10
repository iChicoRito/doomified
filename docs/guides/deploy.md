# Deploy

Release steps. Doomscroll Tracker is a personal-use Android APK installed by local sideloading (no Play Store release and no server deployment). Build steps below apply once Phases 1–6 are implemented.

1. Run all automated checks: `cargo test --manifest-path rust/Cargo.toml`, `flutter test`, and `flutter analyze`.
2. Build the release APK: `flutter build apk --release`.
3. Audit the merged release `AndroidManifest.xml` to confirm `android.permission.INTERNET` is absent and cloud-backup exclusions (`android:allowBackup="false"`, `data_extraction_rules.xml`, `backup_rules.xml`) are active.
4. Sideload the APK onto the physical Android device, approve **Allow restricted settings** in App info if prompted by Android, and complete the first-time Usage Access and Accessibility Service setup.
5. TODO: document release signing / keystore steps if release signing is configured in Phase 6.
