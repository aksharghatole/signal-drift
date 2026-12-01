# Android test APK (Godot 4.3)

## Download from GitHub Actions

Open the [Android APK workflow](https://github.com/aksharghatole/signal-drift/actions/workflows/android.yml).
Choose a successful run and download its `signal-drift-debug` artifact.
Extract the ZIP and install the APK on an Android 8.0 (API 26) or newer ARM
phone. A version tag beginning with `v` also triggers a build, as does manual
dispatch. The workflow verifies signing, application identity, ARM64 library,
and bundled message data before uploading.

CI uses a newly generated **debug** key on each runner. This is not a Play
Store release key. APKs from separate CI runs may not update each other;
uninstall the old debug build first if Android reports a signature conflict.
Uninstalling may erase local progress. For repeated local upgrades, keep the
same private debug keystore.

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
5. Import the project, then export the Android preset with debugging enabled:
   ```sh
   mkdir -p build
   godot --headless --editor --path . --import
   godot --headless --path . --export-debug Android build/signal-drift-debug.apk
   adb install -r build/signal-drift-debug.apk
   ```

The preset uses the official prebuilt template (no Gradle build) and includes
the JSON message pack explicitly. The template determines its actual minimum
SDK; API 26+ remains our supported testing target. Never commit keystores or
release credentials. Android SDK installation is deliberately optional for
Codespaces so normal development is not blocked.

## Physical-device acceptance checklist

- [ ] APK installs and launches without a crash on an API 26+ ARM device.
- [ ] Portrait interface fits the screen and dials respond to touch.
- [ ] Tune and decode a transmission, inspect Codex, return to receiver.
- [ ] Background/kill/relaunch the app and confirm Continue restores progress.
- [ ] Change master volume, confirm silence at zero, relaunch and verify it persists.
- [ ] Verify ambient audio stops when leaving the receiver.
- [ ] Erase progress only after confirmation; Continue becomes disabled.
- [ ] Verify no unexpected permission prompts and the game runs offline.

Record device model, Android version and APK workflow run ID with results.
Issue #5 remains open until physical device validation is completed.
