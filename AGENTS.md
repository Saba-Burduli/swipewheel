# Swipewheel

Menu bar app that turns mouse wheel notches into touchpad-like swipes inside iPhone Mirroring.

- `Sources/SwipewheelCore`: the pure engine, no events or clocks. All tuning lives in `SwipeEngine.Config`.
- `Sources/Swipewheel`: event tap (`WheelController`), real-time playback (`SwipePlayer`), event building (`Trackpad`), menu (`main`).
- Checks: `swift test`, then `./build.sh`. Feel can only be judged by hand on a real iPhone.
- Release: raise both versions in `Resources/Info.plist`, run `scripts/make-dmg.sh`, and attach `build/Swipewheel.dmg` to a GitHub release. The README links to that exact file name.

## Facts that took effort to find
- iPhone Mirroring (`com.apple.ScreenContinuity`) only follows phased scroll events whose sender (field 87) is a trackpad's registry ID. The built-in trackpad's own ID works.
- Set the line delta before the point and fixed-point deltas. Writing it recomputes them.
- Mirroring ignores Mac-side momentum. iOS glides by itself from the speed at lift.
- Feeds spring back when the lift speed is about 600–800 px/s. Working touchpad swipes lift at 2,250–3,100 px/s. The default of 1,500 was approved by hand.
- Gaps inside one wheel roll reach 200 ms, so waiting for the roll to end is too slow. Lift early and ignore the leftovers.
- Timers on the main thread bunch frames together. Keep playback on the real-time thread.
- Events go to the window under the cursor. Never send one after the cursor leaves.
- Every ad-hoc build has a new signature, so macOS refuses it while its old Accessibility entry still looks on. After installing, run `tccutil reset Accessibility io.github.saba-burduli.swipewheel`, reopen the app and turn the switch on. The app's menu shows the real status.

## Rules
- Do not copy code from Mos (CC BY-NC) or Mac Mouse Fix (custom license). Facts and ideas are fine, with credit.
- Never commit recordings of a mirrored iPhone.
- The default feel is approved. Change `Config` defaults only with a hands-on test.
