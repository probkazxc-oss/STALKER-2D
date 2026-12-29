# Android APK downloads

The Android debug APK is published as a GitHub Actions artifact.

1. Open the latest successful **Android APK build** run in the repository's Actions tab.
2. Scroll to the **Artifacts** section at the bottom of the run summary.
3. Download **STALKER-2D-Android-debug**. GitHub downloads it as a ZIP archive.
4. Extract the ZIP and install `STALKER-2D-debug.apk` on an Android device.

Artifacts expire after the retention period shown by GitHub. If an artifact is deleted or expires, create a commit whose message contains `[build-apk]` to trigger a fresh Android build. The APK build is separate from the regular validation workflow.
