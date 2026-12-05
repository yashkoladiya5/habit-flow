# Release Signing — HabitFlow

## Files

| File | Purpose | Committed? |
| --- | --- | --- |
| `android/keystore/habitflow-upload.jks` | Upload keystore | **No** (git-ignored via `**/*.jks`) |
| `android/key.properties` | Keystore coordinates | **No** (git-ignored) |
| `android/app/build.gradle.kts` | Reads `key.properties`, configures release signing | Yes |

## key.properties format

```properties
storeFile=../keystore/habitflow-upload.jks
storePassword=<secret>
keyAlias=habitflow
keyPassword=<secret>
```

- `storeFile` is resolved relative to `android/app/`.
- Never commit the keystore or `key.properties`, and never print passwords in logs or chat.
- Back up the `.jks` and passwords in a secure password manager / encrypted vault. Losing
  the upload key may require a reset request with Google Play support.

## Certificate fingerprint (upload key)

```
SHA-256: 0F:D8:7D:FB:77:05:A3:29:8B:8E:EE:D1:EF:8D:59:62:45:F6:A1:7B:57:52:B5:28:EC:09:C7:58:74:72:E5:C4
```

Verify any artifact with:

```bash
SDK=${ANDROID_HOME:-$HOME/Library/Android/sdk}
APKSIGNER=$SDK/build-tools/$(ls $SDK/build-tools | sort -V | tail -1)/apksigner
"$APKSIGNER" verify --print-certs build/app/outputs/flutter-apk/app-release.apk
```

## Build commands

```bash
flutter build appbundle --release      # upload to Play Console
flutter build apk --release            # universal APK (QA / sideload)
flutter build apk --release --split-per-abi
```

Artifacts:

- `build/app/outputs/bundle/release/app-release.aab`
- `build/app/outputs/flutter-apk/app-release.apk`
- `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`
- `build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk`
- `build/app/outputs/flutter-apk/app-x86_64-release.apk`

## Play App Signing

Recommended: enroll in Google Play App Signing and upload the `.aab`. The local keystore is
then the **upload key**; Google holds the app signing key. If the upload key is lost or
compromised, request an upload-key reset in Play Console.

## First-upload notes

- Bump `version` in `pubspec.yaml` (`1.0.0+1` → build number maps to `versionCode`).
- Debug and release APKs are signed with different keys; uninstall any debug build before
  installing a release APK on the same device.
