# Fold Cube

A standalone, original iPhone Duo experiment: one cube projected from the viewer's position onto two screen planes. Inspired by [Dino Ignacio's Duo-Gram demo](https://www.reddit.com/r/iPhoneDuo/comments/1yfptrg/check_out_this_prototype_of_my_new_app_that_makes/). No source code or art from Duo-Gram is used.

- **Avatar** is an optional procedural 3D bust that mirrors blinks, smiles, brow raises, and jaw motion with tracking enabled. It is not a photo of your face, and it does not import custom models.
- **Drag** to move a simulated viewer. The hinge slider simulates a fold when no hardware hinge is available.
- **Enable tracking** on a supported iPhone and look toward the upper screen; then lean side to side. Recenter after repositioning the phone. Tracking is single-viewer, opt-in, and stays on device. No camera frames or face data are saved or transmitted.
- On Duo (iOS 27.1+), place the lower half flat like a mini laptop, with the hinge running left to right. Aim for roughly 115°. The screen shows HINGE when it receives the live angle, or SIM if it falls back to the slider. The device reports the seam location; the camera occlusion helps align tracking when the device exposes it. The simulator cannot validate the optical effect.

## Build

With Xcode 27 and XcodeGen installed:

```sh
swift test
xcodegen generate
open FoldCube.xcodeproj
```

Pick your signing team in Xcode to run on hardware. Change the bundle identifier if that identifier is already in use on another team. The GitHub workflow tests the geometry and produces an **unsigned simulator app**; it does not sign for hardware, upload to TestFlight, or need Apple credentials.

## How it works

The lower panel is the floor; the upper panel and the camera pivot around the horizontal crease. Cast rays from the tracked midpoint between the eyes through the cube vertices and intersect those rays with each panel plane. Draw the projections into the corresponding clipped halves of a SwiftUI Canvas. This is head-coupled perspective, not a true hologram.

Physical panel calibration and the receding floor are adapted from [Ghostlight](https://github.com/NYLLON-SOFTWARE/ghostlight/tree/2d0fac1034f6ccdf5c0c8e05f8cc87464d3ea4c6). See [Nyllon LLC’s MIT notice](ThirdParty/Ghostlight-MIT.txt). Fold Cube retains its own Canvas renderer and artwork.

## Internal TestFlight

The manual **Upload Fold Cube to TestFlight** workflow only runs on main. It requires an Apple Developer team that permits cloud signing and a Fold Cube app record with the matching bundle ID. Set up a GitHub `testflight` environment restricted to main before adding credentials. Put the Apple team ID in the `APPLE_TEAM_ID` environment variable and the App Store Connect team API key details in `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_PRIVATE_KEY` environment secrets. Never commit or paste those values into an issue. The signed archive is sent directly to Apple, not uploaded as a GitHub artifact. Once Apple processes it, add the build and your account to an internal TestFlight group.
