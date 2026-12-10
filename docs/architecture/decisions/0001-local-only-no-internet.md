# 0001. Local-only tracking with no internet permission

- Status: accepted
- Date: 2026-12-10

## Context

Doomscroll Tracker observes user activity inside TikTok, Instagram, and Facebook via Android Accessibility and Usage Stats APIs. Collecting behavioral data across social apps creates serious privacy risk if telemetry, raw accessibility payloads, or databases ever leave the device.

## Decision

Keep all collection, processing, analytics, and persistence strictly on-device in local SQLite (via Rusqlite). Do not add user accounts, backend servers, cloud sync, analytics SDKs, or remote crash reporting. Omit `android.permission.INTERNET` from `AndroidManifest.xml`, strip text/media payloads before storage, and exclude database files from Android cloud backups (`android:allowBackup="false"`, `data_extraction_rules.xml`, and `backup_rules.xml`).

## Consequences

- Easier: Privacy guarantees are verifiable by inspecting the merged release manifest and local SQLite schema; the app works fully offline.
- Harder: Users cannot sync history automatically across devices and must use explicit local backup export/import instead.
