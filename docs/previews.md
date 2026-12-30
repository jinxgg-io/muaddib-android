# Test builds

[Milestone M2.1](https://github.com/jinxgg-io/muaddib-android/milestone/1) tracks automation and device checks. Use [device feedback](https://github.com/jinxgg-io/muaddib-android/issues/new?template=device-feedback.yml) or [content corrections](https://github.com/jinxgg-io/muaddib-android/issues/new?template=content.yml) to report a problem. Issues are public.

## Testing on a phone

Open [Releases](https://github.com/jinxgg-io/muaddib-android/releases) on the phone and select a preview. Download the APK, or extract the Android ZIP and open the APK inside. Compare its SHA-256 with SHA256SUMS. On Windows, use `Get-FileHash .\\MuadDib-0.2.1.apk`. Both downloads contain the same installer.

## Keeping progress during updates

From v0.2.1 the app ID is always `io.jinxgg.muaddib`. Android requires a compatible signing identity for updates. Every published build here uses the same certificate and a strictly increasing versionCode. Install over the installed app using the APK or the new USB script. Uninstalling or clearing app data removes local progress and downloads. This is continuity on one device, not a backup for loss or a new phone. See [Android update rules](https://developer.android.com/google/play/app-updates).

Leave versions up to v0.2.0 installed while switching. They used separate signing keys, have no export feature and block backups. The new app cannot read their private files. Under **Learn → Moving from an older preview?**, manually mark completed lessons and bookmarks, optionally select audio, and tap **Apply**. Existing progress takes precedence. Unseen skills in selected lessons start review tomorrow without a score. Use **Speak** to check download status.

## One-time signing setup for jinxgg-io

Run [Enable-Updates.cmd](../tools/windows/Enable-Updates.cmd) on your own Windows 11 PC. It uses GitHub CLI and offers installation via WinGet if missing. Sign in as `jinxgg-io`. Choose a unique backup passphrase of at least 16 characters. Keep the passphrase in your password manager and copy the encrypted `%LOCALAPPDATA%\MuadDib\Signing\MuadDib.p12` to a secure backup location outside the repository. Never send either through chat or an issue.

The script creates a signing key on your PC. It sends a separately password-protected copy with its randomly generated unlock value through standard input to the repository Actions secret `MUADDIB_ANDROID_SIGNING`. The backup passphrase stays on your PC. The public certificate SHA-256 goes into the Actions variable `MUADDIB_ANDROID_CERT_SHA256`. Treat access to the secret as access to the signing key. Limit write access and review workflow and signing script changes.

The setup dispatches the first release from main when no compatible release exists. Watch [Actions](https://github.com/jinxgg-io/muaddib-android/actions/workflows/check.yml) and download the USB ZIP from the new release. Normal testers only need the APK or USB launcher. They never need the signing setup.

**Recovery.** If the secret is lost, restore the original encrypted backup to the same path and rerun the script. It checks the public pin and refuses to replace an existing secret. If the variable is missing, verify the original fingerprint against a previously published APK with `apksigner verify --print-certs` before restoring it. Do not generate a replacement key for the same app.

## USB deployment from Windows 11

1. Extract `MuadDib-USB-Deploy-<version>.zip` from [Releases](https://github.com/jinxgg-io/muaddib-android/releases). The same [Deploy-MuadDib.cmd](../tools/windows/Deploy-MuadDib.cmd) ships in the Windows setup ZIP and lives in `tools/windows` in a checkout. Use the launcher from v0.2.1 or later. Older launchers do not recognise the permanent package.
2. Enable **USB debugging** in Developer options. Connect one unlocked Android phone with a USB data cable. Approve USB debugging only on a trusted computer.
3. Double-click `Deploy-MuadDib.cmd`. If SDK tools are missing, the script offers verified downloads from Google. Approve any installation prompt on the phone.
4. Look for **Verified installed** and then **Android confirmed the launch**. If it stops, the console shows the failed step. For connection problems, check the cable, debugging prompt and [Windows USB driver](https://developer.android.com/studio/run/oem-usb).

Run the same script again for the newest published APK, including prereleases. The ZIP version identifies the script release. To test a particular older APK, use the manual installer above. The script checks the download's SHA-256, package ID and version, targets one USB connection, and never uninstalls an app or clears progress.

## Android Studio on Windows 11

1. Download the Windows ZIP from the release. Extract it and open `Setup-MuadDib.cmd`. You can [inspect the launcher](../tools/windows/Setup-MuadDib.cmd) before running it.
2. Confirm installation in the console. WinGet starts the stable Android Studio installer and offers Git if missing. Finish the setup dialogs. If WinGet is unavailable, install from [Google](https://developer.android.com/studio) and install [Git for Windows](https://git-scm.com/download/win). Use **Help → Check for Updates** to check for newer stable patches.
3. The launcher clones the public repository to `%USERPROFILE%\\Projects\\muaddib-android` and opens Studio. It preserves an existing matching clone, including local edits. To refresh it later, use Git pull with a clean working tree. Set MUADDIB_PROJECT to a different directory if needed. MUADDIB_STUDIO can point to an existing studio64.exe.
4. Finish the Standard setup wizard. In SDK Manager select Android SDK Platform 35, Platform-Tools and Build-Tools 34.0.0. Use **Show Package Details** to see individual versions. In Gradle settings select JDK 17. Sync, select the app configuration, choose a connected development phone or emulator and press Run.

## Maintainers

The [checks workflow](../.github/workflows/check.yml) runs on pull requests, pushes to main, version tags and manual dispatch. The Android emulator exercises lesson resume, speaking controls and offline playback at both speeds. The upgrade rehearsal runs on an empty emulator. It installs an earlier build-number fixture signed with a disposable key, seeds Room and private audio storage, replaces the APK with a test-signed release candidate, then reopens both stores. The fixture uses current sources. It does not simulate access to the separate v0.2.0 sandbox. Both platforms check storage, corrupted responses and deletion with offline fixtures. The Apple job builds the SwiftUI sources and course in a generated Xcode project and runs XCUITest on a disposable iPad simulator. It does not sign an IPA or test the Swift Playground editor. Both engines consume [the same grading cases](../tests/shared/scoring.json). Windows CI parses the USB script and checks clone setup and preservation of local edits. Packaging compares the script in both ZIPs with the source and includes both archives in `SHA256SUMS`.

To cut a preview, bump the Android versionName and versionCode, Swift package displayVersion and bundleVersion, and both About labels. Add release notes in releases/vX.Y.Z.md. Never reuse a build number. Select one publication trigger.

- Push the matching vX.Y.Z tag.
- End the main branch commit message with the literal marker `[preview]`.
- Run Prototype checks on main and select the publish option.

Only the release job receives repository write permission. Gradle builds an unsigned candidate. Only the signing step receives the private key. The release job compares the signer and application ID with the public pin and earlier Android-update.json files. It refuses to release on a missing secret, changed certificate, package mismatch or non-increasing versionCode. Never reset study.db, add destructive migrations, reorder existing lessons, or change the reference storage path in an update. Migrate schema changes explicitly, retain stable entry IDs and increment revisions for corrections.

The job signs the current run’s checked APK and packages it with the platform downloads. It verifies the hashes before publishing. A tag mismatch or existing release stops publication. Ordinary commits and pull requests run checks only. Inspect the failed job and its reports before retrying. The iPad test starts on Apple Silicon. If the runner cannot be allocated, rerun the Apple job to use the Intel pool with the same tests. Do not delete a shipped tag or replace an APK.

For local checks use JDK 17 and the repository Gradle wrapper. With a fresh Android emulator connected, run `./gradlew testDebugUnitTest lintDebug connectedDebugAndroidTest assembleRelease`. On a Mac with Xcode and XcodeGen, run `bash tools/ipad-test.sh`. On a machine with Swift, run `swiftc apple/MuadDib.swiftpm/Engine.swift tools/Parity.swift -o /tmp/parity && /tmp/parity`.
