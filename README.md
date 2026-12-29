# Muad’Dib · Learn Chakobsa

[Download a test build](https://github.com/jinxgg-io/muaddib-android/releases) · [Windows setup and release guide](docs/previews.md) · [M2.1 issues](https://github.com/jinxgg-io/muaddib-android/milestone/1)

An independent fan project for studying film Chakobsa. Android and iPad share one course. Lessons and review work offline. Optional pronunciation plays from the creators’ website when you tap Listen or Slow. Reference links open in your browser.

## Try it

1. **Meet a traveller** teaches a greeting and farewell. The learner chooses a meaning, identifies stress and recalls the words from memory.
2. **Thank your hosts** introduces polite requests and responses, including the distinction between thanking one person and a group.
3. **Answer a question** covers yes, no, maybe and admitting uncertainty. Play a recording, repeat aloud and compare the stressed syllables.
4. Come back the following day for a review. Use the dictionary to bookmark expressions and the Review tab to practise with flashcards.
5. **Explore** pairs a production dialogue recording with a translation, links to the listening library and separates reading notes from scored vocabulary.

Progress stays on the device. The app uses no account, cloud sync, microphone or analytics. Tapping playback contacts dedalvs.com for the selected MP3. The server receives a normal network request, including your IP address. No speech recordings or film soundtrack are bundled. The app does not score speech.

## Android 8 and later

**Install from Windows 11 over USB.** Extract the USB deployment ZIP from [Releases](https://github.com/jinxgg-io/muaddib-android/releases) or use [Deploy-MuadDib.cmd](tools/windows/Deploy-MuadDib.cmd) from a checkout. Connect one unlocked phone with USB debugging enabled and run the script. It downloads, verifies and opens the newest published APK, including previews. See the [USB guide](docs/previews.md#usb-deployment-from-windows-11) for first-time setup.

### Build from source

Open the repository root in Android Studio or install JDK 17, Android SDK platform 35 and build tools 34.0.0. Set ANDROID_HOME or configure local.properties. Use gradlew.bat on Windows.

```sh
./gradlew validatePack testDebugUnitTest lintDebug assembleDebug
adb install -r app/build/outputs/apk/debug/app-debug.apk
```

The first build needs internet access to resolve dependencies. The debug APK is signed with the build machine’s local debug key. A different signing key cannot update an existing installation. Uninstalling clears local progress. Do not commit keys.

## iPad and iPhone

The SwiftUI app targets iPadOS and iOS 16 or later. Use an OS version supported by your installed Swift Playground or Xcode.

- On iPad, install Apple’s [Swift Playground](https://apps.apple.com/app/swift-playground/id908519492). Unzip the project in Files and open **apple/MuadDib.swiftpm** as a single app playground. Tap Run. Do not open Package.swift on its own.
- On a Mac, open that same package in Xcode and choose an iPad or iPhone simulator. For a personal device, choose your own signing team and a unique bundle ID if needed.
- Playground execution runs the project within the development environment. A standalone installation via TestFlight or the App Store requires separate signing and distribution.
- To run the Swift engine tests from the repository root with a Swift toolchain, use the commands below.

```sh
swiftc apple/MuadDib.swiftpm/Engine.swift tools/EngineTests.swift -o /tmp/study-tests
/tmp/study-tests
```

## Source map

| Location | Responsibility |
| --- | --- |
| app/src/main/java/io/jinxgg/study | Compose UI, Kotlin engine, Room journal and view model |
| apple/MuadDib.swiftpm | SwiftUI application, Swift engine and local snapshot |
| apple/MuadDib.swiftpm/Resources/course.json | Shared pack bundled by both platforms |
| apple/MuadDib.swiftpm/Resources/SandsDisplay.ttf | Original geometric capitals for the wordmark and section headings on both platforms |
| tools/validate.gradle | Build-time course checks and a negative test for unreviewed content |
| tools/EngineTests.swift and app/src/test | Recall, retry, persistence and scheduling tests |

The two engines use the same exercise definitions. Keep intervals and scoring tests in sync. A correct independent response advances through 1, 3, 7, 14 and 30 local calendar days. A miss or hint schedules tomorrow and one in-session retry. Early practice and retries never overwrite a scheduled result. Case and spacing are ignored for typed recall. Stress exercises are case-sensitive. The journal includes the draft answer, question order, queue, bookmarks and first-attempt outcomes. Increase an entry’s revision if its meaning changes.

## Pilot checklist

- Complete the first lesson offline in under three minutes. Try a hint, a wrong stress choice and a doubled-consonant error.
- Leave mid-question and reopen after process termination. Check the draft, retry order and bookmarks.
- Check the next-day review before viewing any answers. Verify a corrected retry does not increase first-try recall.
- Try large text, screen-reader navigation, rotation, iPad split view and the software keyboard.
- While online, compare normal and slow playback. Switch screens during playback, then retry offline. Text exercises should still work.
- Ask five beginners to try both sessions. Target four completing the first lesson unaided and recalling at least one expression the next day. This is a target, not a measured result.

## Sources and scope

The ten brief study examples are cross-checked against [Common Chakobsa Expressions](https://dedalvs.com/work/dune-part-two/misc/common_chakobsa_expressions.pdf), David J. Peterson and Jessie Sams, p. 1, entries CCE_1, CCE_3 and CCE_7–CCE_14. See the [source notes](docs/language-sources.md) for recording IDs, dialogue references and how the books relate to the course. The review flag records a source comparison by Codex. It does not imply creator endorsement, human linguistic review or a redistribution licence.

Explore links to [Classic FM reporting](https://www.classicfm.com/composers/zimmer/dune-3-chant-lyrics-explained-lsd/) and [community discussion](https://www.reddit.com/r/Chakobsa/comments/1yl2jti/official_chant_promotional_material/). No speculative translations enter the course.

Muad’Dib is a working title. The project is unaffiliated with the creators or rights holders. No project-wide licence has been selected. Third-party materials retain their own terms. The Gradle wrapper is distributed under the Apache License 2.0, see gradle/LICENSE and gradle/NOTICE.
