<div align="center">

<img src="Resources/icon.png" width="128" height="128" alt="Swipewheel app icon">

# Swipewheel

**Makes a normal mouse wheel feel like a touchpad in iPhone Mirroring.**

[![CI](https://github.com/Saba-Burduli/swipewheel/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Saba-Burduli/swipewheel/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-2A2FC9)](LICENSE)
[![macOS 15+](https://img.shields.io/badge/macOS-15%2B-000000?logo=apple&logoColor=white)](#install)
[![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)](Package.swift)
[![PRs welcome](https://img.shields.io/badge/PRs-welcome-1FB6E8)](#contributing)

[Install](#install) · [Use](#use) · [How it works](#how-it-works) · [Known limits](#known-limits) · [Contributing](#contributing)

</div>

On a Mac, iPhone Mirroring scrolls beautifully with a touchpad and badly with a mouse wheel. Feeds like TikTok and Reels lag behind your hand, stop halfway, or spring back to the video you just left. Swipewheel is a small menu bar app that fixes this. It turns wheel notches into the same kind of swipe your fingers make.

- Roll the wheel once, move one video.
- Works only inside the iPhone Mirroring window. Every other app keeps its normal scrolling.
- Installs nothing on the iPhone.
- Has no network code and collects nothing.
- Open source under the MIT license.

## What it changes

Measured by recording the iPhone Mirroring window next to every scroll event, with a regular wheel mouse:

| | Touchpad | Swipewheel | Mos 4.4.1* |
|---|---|---|---|
| Finger lifts after the last wheel notch | – | about 100 ms | 653 ms |
| Page settles after the finger lifts (TikTok) | 165–182 ms | 156–172 ms** | – |

These come from short recordings on one Mac, one mouse and one iPhone, so treat them as an indication and not a benchmark.

<sub>* Median of 13 scrolls, with a long custom scroll duration set in Mos. Other settings will give other numbers. ** One of the swipes took 627 ms.</sub>

## Install

You need:

- macOS 15 or later, with iPhone Mirroring set up
- A Mac with a built-in trackpad, or a connected Magic Trackpad ([why?](#how-it-works))

### Download

1. Download [**Swipewheel.dmg**](https://github.com/Saba-Burduli/swipewheel/releases/latest/download/Swipewheel.dmg), open it and drag Swipewheel onto Applications.
2. Open Swipewheel. macOS says it could not check the app, because it is [not notarized by Apple](#known-limits). Click **Done**.
3. Go to System Settings → Privacy & Security, scroll down and click **Open Anyway**. You only do this once per version.
4. macOS asks for **Accessibility** access, which Swipewheel needs to replace wheel events. Turn it on in System Settings → Privacy & Security → Accessibility.

The mouse icon in the menu bar fills in when iPhone Mirroring is running.

If you would rather not open an app Apple has not checked, build it yourself. The code is short enough to read first.

### Build from source

This needs Xcode or its command line tools (`xcode-select --install`).

```bash
git clone https://github.com/Saba-Burduli/swipewheel.git
cd swipewheel
./build.sh --install
open /Applications/Swipewheel.app
```

Then turn on Accessibility access as in step 4.

> **After an update:** macOS treats each version as a new app. If scrolling stops working, remove Swipewheel from the Accessibility list and add it again. If you build it yourself, you can avoid this by signing with your own certificate: `SIGN_IDENTITY="Apple Development: …" ./build.sh --install`.

## Use

Just scroll. The menu bar icon has a few options:

| Option | What it does |
|---|---|
| **Smooth Scrolling** | Turns Swipewheel on or off |
| **Reverse Direction** | Flips the direction inside iPhone Mirroring only |
| **Swipe Strength** | Lower it if lists glide too far, raise it if a feed springs back |
| **Open at Login** | Starts Swipewheel with your Mac |

Scrolling with <kbd>Shift</kbd>, <kbd>⌘</kbd>, <kbd>⌃</kbd> or <kbd>⌥</kbd> held is left alone, so Shift-scroll still moves sideways.

**Using Mos, LinearMouse or Mac Mouse Fix?** You can keep it. Swipewheel handles the wheel first inside iPhone Mirroring, and the other app handles the rest. It has been tested alongside Mos.

## How it works

A touchpad swipe has a beginning, a movement and an end. When your fingers lift, iOS looks at how fast they were moving and decides whether to glide or snap to the next page. A wheel notch has none of that. It is a single step with no finger to lift.

Smoothing the wheel does not solve it. A smoothed scroll fades out slowly, so the "finger" lifts late and with no speed left. That is why feeds hesitate and spring back.

Swipewheel plays a proper swipe instead:

```mermaid
flowchart LR
    A[Wheel notch] --> B{Over iPhone<br>Mirroring?}
    B -- no --> C[Passed on untouched]
    B -- yes --> D[Swipe engine]
    D --> E[Speeds up over 60 ms]
    E --> F[Lifts at full speed,<br>100–130 ms after<br>the last notch]
    F --> G[iOS glides<br>or snaps]
```

A few details make it work:

- **It uses your trackpad's identity.** iPhone Mirroring only follows this kind of event when it comes from a trackpad, so Swipewheel sends events in the name of the one your Mac already has. No driver, virtual device or special Apple entitlement is needed.
- **One roll is one swipe.** Notches within a single roll can be 200 ms apart. Leftover notches are ignored while the page settles, so a short roll does not skip a video.
- **Steady frames.** Events are sent from a real-time thread every 16.7 ms, the rate measured from a built-in trackpad. A late frame is skipped and never turned into a jump.
- **Idle when not needed.** Nothing is intercepted while iPhone Mirroring is closed.

The interesting part is [`SwipeEngine.swift`](Sources/SwipewheelCore/SwipeEngine.swift). It has no dependencies and is covered by tests, including rolls recorded from a real mouse.

## Known limits

- iPhone Mirroring adds its own delay of about 100–130 ms before the page moves. A touchpad has it too, and Swipewheel cannot remove it.
- A roll longer than about 600 ms can count as two swipes.
- In long lists a single notch may glide further than you expect. Lower **Swipe Strength** if so. Lists have had less testing than video feeds.
- The trackpad identity relies on an undocumented event field, so a macOS update could break it. If that happens, please open an issue.
- Developed on macOS 26.5 with Apple silicon. The download also contains an Intel version, but neither Intel Macs nor other macOS versions have been tested yet.
- The download is not notarized, which takes a paid Apple Developer account. That is why macOS warns you the first time.

## Contributing

Reports from other mice, Macs and iOS versions are the most useful thing right now. [Open a report](https://github.com/Saba-Burduli/swipewheel/issues/new?template=scrolling.yml) and the form asks for what is needed. Pull requests are welcome too.

To work on the code:

```bash
swift test    # engine tests
./build.sh    # builds build/Swipewheel.app
```

Quit the installed copy before you run your own build. Every pull request is built and tested automatically on macOS 15 and 26. Those checks cannot feel a scroll, so please say how you tried your change on a real iPhone.

## Credits

- [Mos](https://github.com/Caldis/Mos) by Caldis, whose [published research](https://github.com/Caldis/Mos/pull/1045) worked out which scroll events iPhone Mirroring accepts. If you want smooth scrolling across your whole Mac, use Mos.
- [Mac Mouse Fix](https://github.com/noah-nuebling/mac-mouse-fix) by Noah Nuebling, for the idea of averaging the time between notches.

Swipewheel is an independent implementation and contains no code from either project.

## License

[MIT](LICENSE) © 2026 Saba Burduli

Swipewheel is not affiliated with Apple. iPhone and Mac are trademarks of Apple Inc.
