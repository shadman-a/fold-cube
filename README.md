# Fold Cube

A standalone, original iPhone Duo experiment: one cube projected from the viewer's position onto two screen planes. Inspired by [Dino Ignacio's Duo-Gram demo](https://www.reddit.com/r/iPhoneDuo/comments/1yfptrg/check_out_this_prototype_of_my_new_app_that_makes/). No source code or art from Duo-Gram is used.

- **Drag** to move a simulated viewer. The hinge slider simulates a fold when no hardware hinge is available.
- **Enable tracking** on a supported iPhone and look at the center; then lean side to side. Recenter after repositioning the phone. Tracking is single-viewer, opt-in, and stays on device. No camera frames or face data are saved or transmitted.
- On Duo, the public iOS 27.1+ hinge API feeds the projection. The model assumes a vertical, centered fold and approximates panel measurements and camera alignment. The convincing depth effect needs real Duo testing; the simulator only validates the UI and build.

## Build

With Xcode 27 and XcodeGen installed:

```sh
swift test
xcodegen generate
open FoldCube.xcodeproj
```

Pick your signing team in Xcode to run on hardware. Change the bundle identifier if that identifier is already in use on another team. The GitHub workflow tests the geometry and produces an **unsigned simulator app**; it does not sign for hardware, upload to TestFlight, or need Apple credentials.

## How it works

The crease is the vertical axis. Each panel is rotated by half the angle from flat. For every cube and grid vertex, cast a ray from the midpoint between the viewer's eyes to that vertex and intersect it with both physical panel planes. Draw the projections into the corresponding clipped halves of a SwiftUI Canvas. This is head-coupled perspective, not a true hologram.

## Internal TestFlight

The manual **Upload Fold Cube to TestFlight** workflow only runs on main. It requires an Apple Developer team that permits cloud signing and a Fold Cube app record with the matching bundle ID. Set up a GitHub `testflight` environment restricted to main before adding credentials. Put the Apple team ID in the `APPLE_TEAM_ID` environment variable and the App Store Connect team API key details in `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_PRIVATE_KEY` environment secrets. Never commit or paste those values into an issue. The signed archive is sent directly to Apple, not uploaded as a GitHub artifact. Once Apple processes it, add the build and your account to an internal TestFlight group.
