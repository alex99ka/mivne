# Commands

Run from the repo root unless noted. Flutter: `/c/src/flutter/bin/flutter` (not on PATH).

| Command | What it does |
|---|---|
| `flutter run -d windows` | Runs the app with hot reload (`r`, `R`, `q`). |
| `flutter analyze && flutter test` | Static checks and the unit tests. Must be clean. |
| `cd firestore-tests && npm test` | Every allow/deny of the rules, in the emulator. On Windows, kill the java process left on :8080 afterwards. |
| `flutter build apk --release --no-pub --target-platform android-arm64,android-x64` | The APK for phones and the emulator. |
| `bash tool/build_windows.sh` | Builds the Windows app and its installer into `dist/`. |
| `gh release create X.Y.Z <apk> <exe>` | Releases both files, after installing and trying them. Then update both links in README. |

## Don't

| | Why |
|---|---|
| Change `applicationId`, the signing key or the installer `AppId` after a release | Installed apps can no longer update; users reinstall and lose local data. |
| Edit `installer/app.iss` with a tool that drops the BOM | Inno Setup then garbles the Hebrew. |
| Add a field to a synced collection without its rule | `hasOnly()` rejects every write. |
