# API conventions

Not used in this project.

Doomscroll Tracker is a local-only Android application with no HTTP API, no backend server, and no `android.permission.INTERNET` permission. Internal cross-layer calls use `flutter_rust_bridge` (Dart ↔ Rust), UniFFI (Kotlin ↔ Rust), and an Android `MethodChannel` (Flutter ↔ Kotlin).
