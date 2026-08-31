# Handoff — 2026-08-30

- **Machine:** Zenoviis-Mac-mini.local
- **Branch:** `personal` (push remote: `fork` = zenovii-ship-it/moonlight-ios; `origin` is upstream)
- **Base commit before this session:** `cd5d655` (464XLAT fix + deeper frame pacing cushion)

## Completed this session (one commit on top of cd5d655)

1. **Pointer lock recovery (double-cursor fix)** — iPadOS drops pointer lock when
   another app takes focus (Slide Over, notifications) and doesn't reliably re-grant
   it, leaving a visible local cursor diverging from the host cursor.
   - `StreamFrameViewController.m`: re-asserts `setNeedsUpdateOfPrefersPointerLocked`
     on `UIPointerLockStateDidChangeNotification` and on app-did-become-active.
   - `ControllerSupport` `+isMousePointerLocked`: while unlocked, GCMouse relative
     deltas are suppressed and `StreamView`'s `UIPointerInteraction` drives the host
     cursor from the visible cursor's absolute position (1:1 tracking, still usable).

2. **Adaptive frame pacing cushion** — `VideoDecoderRenderer.m`. Replaces the fixed
   2-frame cushion: starts at 2, decays to 1 after 30s without starved display ticks
   (refunds ~11ms at 90fps / ~8ms at 120fps), snaps back to 2 within ~2s of jitter.
   Idle-host gap detection avoids counting static-screen pauses as jitter. Only
   active in "Smoothest Video" mode. Tunables are the `PACING_*` defines at the top
   of the pacing code.

3. **Native touch passthrough** — new third Touch Mode "Passthrough"
   (Touchpad / Touchscreen / Passthrough).
   - New `Limelight/Input/NativeTouchHandler.{h,m}`: forwards each finger to the host
     via `LiSendTouchEvent` (normalized video-area coords, per-touch pointer IDs,
     force where available). Falls back to AbsoluteTouchHandler automatically if the
     host returns `LI_ERR_UNSUPPORTED`.
   - Trackpad/mouse (indirect pointer) is intercepted before the touch handler, so
     the Windows cursor works simultaneously. Apple Pencil keeps existing pen path.
   - Setting stored in NSUserDefaults key `nativeTouchMode` (no Core Data migration).
     Selecting Passthrough also saves `absoluteTouchMode=YES` so existing checks
     (OSC disable, etc.) apply. Scroll-view pinch-zoom wrapper disabled in this mode.
   - Storyboards (iPad/iPhone) got the third segment; pbxproj registers the new files
     (iOS target only).

4. **TestFlight signing config** — pbxproj iOS target now uses team `6L9X3K6M58`,
   bundle ID `com.zenovii.moonlight`, `CURRENT_PROJECT_VERSION = 3`. tvOS target
   untouched (upstream team/bundle; tvOS SDK not installed on this Mac, unbuilt).

## Distribution state

- App Store Connect app record exists for `com.zenovii.moonlight` ("Moonlight" per
  user's naming), internal TestFlight testing with the user as tester.
- **Build 1** (pointer fixes only): uploaded and verified working on the iPad.
- **Build 2** (adds adaptive pacing): archived but never uploaded — superseded.
- **Build 3** (adds touch passthrough): **uploaded to App Store Connect on
  2026-08-30 evening, processing**. Upload done headlessly via
  `xcodebuild -exportArchive` with `destination: upload` + `-allowProvisioningUpdates`
  (works with the Xcode-signed-in Apple ID; ExportOptions.plist pattern is in the
  session scratchpad — method `app-store-connect`, automatic signing).
- Archives live in `~/Library/Developer/Xcode/Archives/2026-08-30/`.

## Untested behavior (next session's first task)

All three features build clean but none of builds 2/3's code is device-verified yet:

- Pointer lock: repro is fullscreen stream → open/dismiss a Slide Over window →
  cursor should re-lock or track 1:1 (never diverge).
- Adaptive pacing: console logs `Frame pacing cushion increased/decreased ...`.
- Passthrough: Touch Mode → Passthrough; two-finger scroll and pinch-zoom should be
  native Windows touch; trackpad cursor simultaneously. Requires Sunshine with
  pen/touch enabled (default on).

## Open items / decisions

- **Host-side experiment pending:** Sunshine `minimum_fps_target` is set to 120 but
  output hovers ~90 (known quirk of Sunshine's post-v2025.628 frame-time logic —
  see Sunshine issues #4055/#4165). Next test: set it to 240; if that doesn't pin
  ~120, options are Sunshine rollback pre-v2025.628 or the Apollo fork.
- Upload warnings (benign): Apple will require min iOS 13+ soon (project targets
  12.0 — bump when convenient); OpenSSL.framework dSYM missing (symbolication only).
- Future ideas, not started: adaptive-quality/MetalFX upscaling for cellular;
  per-app tuning of `PACING_*` constants if decay feels wrong.
- Remember: each new TestFlight upload needs `CURRENT_PROJECT_VERSION` bumped.

## Resuming elsewhere

Pull `personal` from the `fork` remote, then run `/resume`.
