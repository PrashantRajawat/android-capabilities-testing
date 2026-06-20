# ScrollTax OS capability check

Last checked: 2026-06-08

## Project kickoff

This repo is already initialized as a Flutter project with Android and iOS targets. The Android prototype added here is intentionally throwaway-quality capability code, not production policy-safe app architecture.

## Android capability test

Implemented:

- `ScrollTaxAccessibilityService` listens for `TYPE_WINDOW_STATE_CHANGED`.
- Events are sent to Flutter through `EventChannel("scrolltax/foreground_events")`.
- Flutter displays the current foreground package and accumulates visible time for target apps while the Flutter process is alive.
- Target packages:
  - TikTok: `com.zhiliaoapp.musically`
  - TikTok regional variant: `com.ss.android.ugc.trill`
  - Instagram: `com.instagram.android`
  - X: `com.twitter.android`

Manual test flow:

1. Run the app on a real Android device.
2. Tap `Accessibility`, enable `ScrollTax foreground detector`.
3. Return to ScrollTax.
4. Open TikTok, Instagram, or X.
5. Reopen ScrollTax and verify the event/time changed.

Known limits:

- Accessibility must be manually enabled by the user in Settings.
- This prototype does not persist usage sessions across process death.
- Package names can vary by region, store, or app variant.

## Android overlay validation

Implemented:

- Flutter calls `MethodChannel("scrolltax/accessibility")`.
- Native Android checks `Settings.canDrawOverlays`.
- Native Android opens `ACTION_MANAGE_OVERLAY_PERMISSION`.
- `BlockingOverlayService` uses `WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY` on Android O and newer.
- When auto-block is enabled, the accessibility service starts the overlay when a target app enters the foreground.

Manual test flow:

1. Tap `Overlay Permission` and allow ScrollTax to draw over other apps.
2. Tap `Test Blocker` inside ScrollTax to verify a full-screen overlay appears.
3. Open a target app to verify the overlay appears from the accessibility event.

Android OS notes:

- `SYSTEM_ALERT_WINDOW` allows windows using `TYPE_APPLICATION_OVERLAY` to appear on top of other apps.
- Android requires a user-controlled settings grant for drawing over other apps.
- Android 11 and newer may route overlay permission requests to a top-level settings screen instead of a direct app-specific toggle.

Sources:

- Android `SYSTEM_ALERT_WINDOW` reference: https://developer.android.google.cn/reference/android/Manifest.permission
- Android overlay permission settings behavior: https://developer.android.com/about/versions/11/privacy/permissions

## iOS capability test

Flutter can host native Swift code and communicate via platform channels, so Flutter itself is not the blocker. The blocker is iOS capability and entitlement design:

- Apple's Screen Time APIs are native frameworks: `FamilyControls`, `DeviceActivity`, and `ManagedSettings`.
- They are designed for privacy-preserving app selection, reporting, monitoring intervals, and shielding.
- They do not provide an Android-style global real-time foreground-app switch event stream to a normal third-party app.
- Real app blocking on iOS should be modeled around Screen Time selection and shielding, not arbitrary overlays or accessibility-style app observation.
- Distribution requires the Family Controls entitlement and App Review scrutiny.

Sources:

- Apple Screen Time frameworks overview: https://developer.apple.com/documentation/ScreenTimeAPIDocumentation
- Apple App Review Guidelines: https://developer.apple.com/app-store/review/guidelines/

## Store risk check

### Google Play

Risk: high if ScrollTax uses AccessibilityService primarily for social-app monitoring or blocking.

Google Play permits AccessibilityService use broadly, but only apps primarily designed to help people with disabilities qualify as accessibility tools. Google specifically lists monitoring apps among examples that are not accessibility tools. Non-accessibility-tool apps require prominent in-app disclosure, affirmative consent, Play Console declaration, and review approval. Deceptive or undeclared use can lead to suspension.

Practical recommendation:

- For Play Store distribution, prefer `UsageStatsManager` for usage analytics if near-real-time blocking is not mandatory.
- Treat AccessibilityService blocking as a high-risk distribution path unless ScrollTax's primary purpose is genuinely an accessibility use case.

Source:

- Google Play AccessibilityService API policy: https://support.google.com/googleplay/android-developer/answer/10964491

### App Store

Risk: medium to high depending on product claims and entitlement approval.

Apple provides Screen Time APIs for this category, but the implementation must stay inside Apple's privacy and entitlement model. A Flutter app with native iOS Screen Time extensions is possible, but arbitrary real-time app-switch tracking and system-wide overlays are not normal App Store capabilities.

Practical recommendation:

- For iOS, design around `FamilyControls` app selection, `DeviceActivity` schedules/reports, and `ManagedSettings` shields.
- Do not plan for Android-style foreground event monitoring or persistent overlays over other apps.
