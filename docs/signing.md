# Release Signing — HabitFlow

## Files

| File | Purpose | Committed? |
| --- | --- | --- |
| `android/keystore/habitflow.jks` | Upload keystore | **No** (git-ignored via `**/*.jks`) |
| `android/key.properties` | Keystore coordinates | **No** (git-ignored) |
| `android/app/build.gradle.kts` | Reads `key.properties`, configures release signing | Yes |
| `android/app/src/main/kotlin/com/habitflow/tracker/MainActivity.kt` | Launcher activity (`com.habitflow.tracker`) | Yes |

## Keystore details

| Field | Value |
| --- | --- |
| File | `android/keystore/habitflow.jks` |
| Alias | `habitflow` |
| Store password | set in `key.properties` (never commit it) |
| Key password | set in `key.properties` (never commit it) |
| Algorithm | RSA 2048, SHA256withRSA |
| Validity | 10,000 days (until 2054) |
| DN | `CN=HabitFlow, OU=Mobile, O=HabitFlow, L=Bengaluru, ST=Karnataka, C=IN` |

## key.properties format

```properties
storePassword=<secret>
keyPassword=<secret>
keyAlias=habitflow
storeFile=../keystore/habitflow.jks
```

- `storeFile` is resolved relative to `android/app/`, so `../keystore/habitflow.jks`
  resolves to `android/keystore/habitflow.jks`.
- Never commit the keystore or `key.properties`, and never print or paste the passwords.
- Back up the `.jks` and both passwords in a secure password manager / encrypted vault.
  Losing the upload key may require an upload-key reset with Google Play support.

## Certificate fingerprint (release/upload key)

```
SHA-256: 10:2E:A9:2C:37:54:8D:85:BB:E3:88:89:74:78:B3:91:EA:FD:C8:66:03:A4:BA:43:6A:AD:D9:42:D8:70:E9:83
SHA-1:   F8:F7:8E:66:C9:01:09:C4:91:CC:4C:88:7F:85:F9:D6:EC:28:3C:D5
MD5:     10:AF:33:DF:CF:A1:6C:72:6E:3D:96:6C:5A:70:9F:B0
```

## Verifying signing

From the `android/` directory:

```bash
./gradlew signingReport
```

The `release` variant must show:

```
Store:  .../android/keystore/habitflow.jks
Alias:  habitflow
```

To confirm the built artifact itself matches the keystore:

```bash
SDK=${ANDROID_HOME:-$HOME/Library/Android/sdk}
APKSIGNER=$SDK/build-tools/$(ls $SDK/build-tools | sort -V | tail -1)/apksigner
"$APKSIGNER" verify --print-certs build/app/outputs/flutter-apk/app-release.apk
```

Compare the printed SHA-256 with the fingerprint above.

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

Recommended: enroll in Google Play App Signing and upload the `.aab`. This local keystore is
then the **upload key**; Google holds the app signing key. If the upload key is lost or
compromised, request an upload-key reset in Play Console.

## First-upload notes

- The applicationId is `com.habitflow.tracker` (unused on Play as of December 2026).
- Bump `version` in `pubspec.yaml` (`1.0.0+1` → build number maps to `versionCode`).
- Debug and release APKs are signed with different keys; uninstall any debug build before
  installing a release APK on the same device.
