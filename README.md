# FlipEcho

FlipEcho is an offline memory game for iPhone built with Swift and SwiftUI. Play solo or take turns with a second player on the same phone.

## Play

- **Classic** pairs identical faces.
- **Numbers** pairs matching numbers with different symbols.
- **Quantities** pairs a number with the corresponding count of symbols.
- **Challenge** mixes all three rules across 30 stages, from 6 to 64 cards. Flip a card to see its rule. Both cards must have the same rule marker.

Choose Solo or Two Players, then select Challenge on the setup screen. Each player mode has separate stage progress. The original modes have four difficulty levels and two themes. Scores, preferences and unfinished games stay on the device.

## Build

Open `FlipEcho.xcodeproj` in Xcode and select the shared FlipEcho scheme. The deployment target is iOS 15.0. The project was developed with Xcode 26.4.1. All runtime artwork is in the asset catalog. No external packages are required.

For a physical device, select your development team and a unique bundle identifier in Signing & Capabilities. Select your iPhone and press **⌘R**. Use **⌘U** to run the tests with your signing team configured for the test target.

## Project layout

- `FlipEcho/Rules` contains deck generation, matching, progression, layout calculations and local persistence.
- `FlipEcho/Views` contains the SwiftUI screens and reusable components.
- `FlipEchoTests` contains the game logic tests, device tests and screen fixtures.
