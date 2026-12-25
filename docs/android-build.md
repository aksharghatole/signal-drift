# Android builds and updates (Godot 4.3)

## One stable APK

After the one-time signing setup, download the latest APK at:
https://github.com/aksharghatole/signal-drift/releases/download/android-latest/signal-drift.apk

Every successful main-branch Android workflow replaces that asset. The package
ID remains `io.github.aksharghatole.signaldrift`, version codes increase with
workflow run numbers, and all production APKs use the same private certificate.
The workflow checks the previous public APK's identity, certificate, and
version before publishing; a mismatched certificate or stale version fails
closed. Pull requests use an isolated `.ci` package and temporary test key,
and never publish. The rolling release tag marks the first publication; its
release notes identify the actual source commit of the currently published APK.

Download and open the APK to install or update. Android will ask for normal
installation approval; this is not an automatic in-app updater. The old
randomly signed debug builds cannot be updated using the new certificate.
If one is installed, back up anything needed before uninstalling it once.
Subsequent stable installs should preserve local data.

## One-time private signing setup (repository owner only)

The release pipeline deliberately refuses to generate or rotate a production
key. Create and securely back up your own key outside this repository. Use
the same alias `signal-drift` and same key/store password. Do not commit
the keystore, password, or base64 encoding.

First open repository Settings > Environments and create `android-production`.
Under Deployment branches and tags, select Selected branches and tags and
allow only the branch `main` (no tags). Do not store signing secrets in the
`android-ci` environment or at repository scope.

On Windows, with JDK 17 and GitHub CLI installed, open PowerShell:

```powershell
gh auth login
$key = Join-Path $HOME "signal-drift-release.jks"
if (Test-Path $key) { throw "Existing key found. Do not overwrite it." }
keytool -genkeypair -storetype JKS -keystore $key -alias signal-drift -keyalg RSA -keysize 3072 -validity 10000
if ($LASTEXITCODE -ne 0) { throw "Key generation failed." }
[Convert]::ToBase64String([IO.File]::ReadAllBytes($key)) | gh secret set ANDROID_KEYSTORE_BASE64 --repo aksharghatole/signal-drift --env android-production
gh secret set ANDROID_KEYSTORE_PASSWORD --repo aksharghatole/signal-drift --env android-production
```

Use a strong unique password; keytool prompts for it, and the last command
prompts for the same password without putting it in the command history.
When keytool asks for the key password, press Enter to reuse the store
password. Retain an encrypted offline backup of the keystore and store
the password in your password manager. Never regenerate or overwrite these
secrets after the first stable release without a planned key migration.

The two secrets are managed under repository Settings > Environments >
android-production > Environment secrets. After setup, run the Android APK workflow on main using Run workflow,
or merge a new change. The protected production environment and workflow's private signing step are restricted to
main; the separate publishing job receives a write token but no signing key.
Until configured, production publishing is blocked; PR builds still work.

## Local setup

1. Install Godot 4.3 and the matching export templates via Editor > Manage Export Templates.
2. Install JDK 17 and Android SDK platform-tools, platform 34, build-tools 34.0.0.
   See [Godot 4.3 Android export documentation](https://docs.godotengine.org/en/4.3/tutorials/export/exporting_for_android.html).
3. In Editor Settings > Export > Android, configure the Java SDK and Android SDK paths.
4. If no debug key exists, create one locally:
   ```sh
   mkdir -p ~/.android
   keytool -genkeypair -keystore ~/.android/debug.keystore -storepass android -keypass android -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
   ```
   Configure the debug keystore in the editor or set the three
   GODOT_ANDROID_KEYSTORE_DEBUG_* environment variables.
5. For local testing, change the export preset package ID to end in `.ci` before exporting a debug APK (do not commit this local change):
   ```sh
   mkdir -p build
   godot --headless --editor --path . --import
   godot --headless --path . --export-debug Android build/local-debug.apk
   adb install -r build/local-debug.apk
   ```

The preset uses the official prebuilt template (no Gradle build) and includes
the JSON message pack explicitly. The template determines its actual minimum
SDK; API 26+ remains our supported testing target. Never commit keystores or
release credentials. Android SDK installation is deliberately optional for
Codespaces so normal development is not blocked.

## Physical-device acceptance checklist

- [ ] Stable APK installs and launches without a crash on an API 26+ ARM device.
- [ ] Install a newer stable APK over the previous version and verify local progress and settings remain.
- [ ] Portrait interface fits the screen and dials respond to touch.
- [ ] Tune and decode a transmission, inspect Codex, return to receiver.
- [ ] Background/kill/relaunch the app and confirm Continue restores progress.
- [ ] Change master volume, confirm silence at zero, relaunch and verify it persists.
- [ ] Verify ambient audio stops when leaving the receiver.
- [ ] Erase progress only after confirmation; Continue becomes disabled.
- [ ] Verify no unexpected permission prompts and the game runs offline.

Record device model, Android version and APK workflow run ID with results.
Issue #5 remains open until physical device validation is completed.
