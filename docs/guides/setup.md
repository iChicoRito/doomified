# Setup

Run the project locally.

1. **Prerequisites (verified versions):**
   - Flutter `3.41.9` (`channel stable`), Dart `3.11.5`
   - Rust `1.98.1` (`cargo`, `rustup`) with Android targets installed:
     ```bash
     rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android
     ```
   - OpenJDK `21` (e.g., Android Studio JBR at `C:\Program Files\Android\Android Studio\jbr`)
   - Android SDK `36.1.0` (`minSdk 26`, Build-Tools `36.1.0`, NDK `28.2.13676358`); accept licenses with `flutter doctor --android-licenses`.
   - Copy `.cargo/config.toml.example` to `.cargo/config.toml` and fill in your local Android NDK `28.2.13676358` path for Android Rust cross-compilation.
   - Physical Android device with USB debugging enabled and TikTok (`com.zhiliaoapp.musically` or regional `com.ss.android.ugc.trill`), Instagram (`com.instagram.android`), and Facebook (`com.facebook.katana`) installed.

2. **Install dependencies & run local checks:**
   ```powershell
   flutter pub get
   flutter analyze
   flutter test
   cargo check --manifest-path rust/Cargo.toml
   cargo test --manifest-path rust/Cargo.toml
   $env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"
   Push-Location android; .\gradlew.bat testDebugUnitTest; Pop-Location
   ```
   Regenerate FFI bindings when Rust APIs or UniFFI exports change:
   ```powershell
   flutter_rust_bridge_codegen generate
   cargo build --manifest-path rust/Cargo.toml
   Push-Location rust; cargo run --bin uniffi-bindgen -- generate --library target/debug/doomscroll_core.dll --language kotlin --out-dir ../bindings/kotlin; Pop-Location
   ```

3. **Build & sideload the zero-`INTERNET` APK:**
   - Debug builds omit `android.permission.INTERNET` just like release builds, so install with `flutter build apk --debug` and `adb install -r build\app\outputs\flutter-apk\app-debug.apk` rather than `flutter run` (which relies on a local debug socket).
   - Verify the merged manifests contain no `INTERNET` permission and enforce backup exclusions:
     ```powershell
     Push-Location android; .\gradlew.bat processReleaseManifest; Pop-Location
     Select-String -Path "build\app\intermediates\merged_manifests\*\*\AndroidManifest.xml" -Pattern "android.permission.INTERNET"
     ```

4. **On-device permissions (Android 13+ / Xiaomi HyperOS notes):**
   - On Xiaomi HyperOS, enable **Developer options -> Install via USB** before `adb install`.
   - Open **Doomscroll Tracker** and grant **Usage Access**.
   - On Android 13+ / HyperOS, sideloaded APKs hit `ACCESS_RESTRICTED_SETTINGS` for Accessibility. If **Use Doomscroll Tracker** in Accessibility Settings is greyed out (or blocked on tap), open **App Info** -> top-right `⋮` menu (or bottom of App Info) -> **Allow restricted settings**, then enable **Use Doomscroll Tracker** under **Downloaded apps**.
   - Keep **Doomscroll Tracker** in Recents (do not swipe-kill it during a capture run, as HyperOS `SwipeUpClean` moves active Accessibility services into `Crashed services` until re-toggled).
   - For debug signal inspection on MediaTek HyperOS devices (`[log.tag]: [M]`), `SignalInspector` logs at `Log.w` (tag `DoomscrollSignal`) and mirrors sanitized JSONL into app-private `cache/doomscroll_signals.jsonl` (pull via `adb exec-out run-as com.doomscroll.tracker cat cache/doomscroll_signals.jsonl`). `RustEventDispatcher` also mirrors live Rust engine snapshots into `cache/rust_tracking_snapshot.json` in debug builds.

## AI agent skills

This project uses global skills. They are not copied into the repo.

The kit installer can install or update the primary skills (Superpowers, Ponytail, Caveman) for you. It asks first (default No). To skip the question: `--skills yes|no`.

- Plugins (Superpowers, Ponytail, Caveman, mattpocock-skills, unslop-ui): Claude Code offers to install them when you open the project. They are listed in `.claude/settings.json`.
- Install these skills by hand (needs Node.js). Pick Claude Code as the target when asked:
  ```bash
  npx skills add JuliusBrussee/caveman                    # caveman, caveman-commit, caveman-review and more
  npx skills add pbakaus/impeccable                       # impeccable
  npx skills add nextlevelbuilder/ui-ux-pro-max-skill     # ui-ux-pro-max
  npx skills add Leonxlnx/taste-skill                     # design-taste-frontend (pick it from the list)
  ```
- `unslop-ui` also needs the `pstack` plugin. Install it separately if you use `/unslop-ui`.

Check with `/skills` in Claude Code.


## Graphify (optional): a knowledge graph of the code

Graphify turns the codebase into a graph the AI can query. It then asks the graph instead of reading many files, which saves tokens on big projects. The rule `graphify.md` tells the AI how to use it, and does nothing until a graph exists. The kit installer offers both steps below and asks first (default No). This is the manual way.

```bash
uv tool install graphifyy        # or: pip install graphifyy   (the package name has two y)
graphify install                 # adds the graphify skill to your agent
```

- Build the graph once: `graphify update .` reads your code and needs no AI, so it costs no tokens. To add docs, papers or images, run `/graphify .` in Claude Code, or install the skill for another agent with `graphify install --platform <name>` (for example `codex`).
- Keep it current: run `graphify update .` after code changes, or `graphify hook install` to do it after every commit.
- Open `graphify-out/graph.html` in a browser for graphify's own interactive map of the code. graphify writes it on every update. The kit does not restyle it or add a second view.
- `graphify-out/` holds the graph, a report and the HTML view. Commit it to share the graph with your team, or add it to `.gitignore` to keep it local.