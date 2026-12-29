# Test builds

[Milestone M2.1](https://github.com/jinxgg-io/muaddib-android/milestone/1) tracks automation and device checks. Use [device feedback](https://github.com/jinxgg-io/muaddib-android/issues/new?template=device-feedback.yml) or [content corrections](https://github.com/jinxgg-io/muaddib-android/issues/new?template=content.yml) to report a problem. Issues are public.

## Testing on a phone

Open [Releases](https://github.com/jinxgg-io/muaddib-android/releases) on the phone and select a preview. Download the APK, or extract the Android ZIP and open the APK inside. Compare its SHA-256 with SHA256SUMS. On Windows, use `Get-FileHash .\\MuadDib-0.2.0.apk`. Both downloads contain the same installer.

Android previews are non-debuggable builds signed with a build-local test certificate. Each build number has a separate app ID and progress database. A new numbered preview can coexist with older previews, but cannot import their progress automatically. Keep the old app installed to retain its data. Signing keys never enter the repository. Production signing and Play distribution are separate decisions.

## USB deployment from Windows 11

1. Extract `MuadDib-USB-Deploy-<version>.zip` from [Releases](https://github.com/jinxgg-io/muaddib-android/releases). The same [Deploy-MuadDib.cmd](../tools/windows/Deploy-MuadDib.cmd) ships in the Windows setup ZIP and lives in `tools/windows` in a checkout. For v0.1.1 and earlier, use the script from the main branch.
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

The [checks workflow](../.github/workflows/check.yml) runs on pull requests, pushes to main, version tags and manual dispatch. The Android emulator exercises lesson resume, speaking controls and offline playback at both speeds. Both platforms check storage, corrupted responses and deletion with offline fixtures. The Apple job builds the SwiftUI sources and course in a generated Xcode project and runs XCUITest on a disposable iPad simulator. It does not sign an IPA or test the Swift Playground editor. Both engines consume [the same grading cases](../tests/shared/scoring.json). Windows CI parses the USB script and checks clone setup and preservation of local edits. Packaging compares the script in both ZIPs with the source and includes both archives in `SHA256SUMS`.

To cut a preview, bump the Android versionName and versionCode, Swift package displayVersion and bundleVersion, and both About labels. Add release notes in releases/vX.Y.Z.md. Never reuse a build number. Select one publication trigger.

- Push the matching vX.Y.Z tag.
- End the main branch commit message with the literal marker `[preview]`.
- Run Prototype checks on main and select the publish option.

Only the release job receives repository write permission. It downloads the current run's verified packages after all platform jobs succeed, checks their hashes and publishes a GitHub prerelease. A tag mismatch or existing release stops publication. Ordinary commits and pull requests run checks only. Inspect the failed job and its reports before retrying. Do not delete a shipped tag or replace an APK.

For local checks use JDK 17 and the repository Gradle wrapper. With a fresh Android emulator connected, run `./gradlew testDebugUnitTest lintDebug connectedDebugAndroidTest assemblePreview`. On a Mac with Xcode and XcodeGen, run `bash tools/ipad-test.sh`. On a machine with Swift, run `swiftc apple/MuadDib.swiftpm/Engine.swift tools/Parity.swift -o /tmp/parity && /tmp/parity`.
