# TWR Foundation (SpriteKit)

This repository contains a lightweight Swift/SpriteKit foundation for TWR (Tower Workflow & Radar), centered on command-driven aircraft control and efficiency-focused simulation.

## Implemented Tasks

1. `TaxiNode` and route drawing:
   - `Sources/TWR/Navigation/TaxiNode.swift`
   - `Sources/TWR/Navigation/TaxiwayGraph.swift`
2. `PilotVoiceManager` with queued ATC/pilot readback:
   - `Sources/TWR/Audio/PilotVoiceManager.swift`
3. `AircraftNode` that follows `CGPath` with expedite toggle:
   - `Sources/TWR/Actors/AircraftNode.swift`
4. Touch-spawned popup command menu:
   - `Sources/TWR/UI/CommandRadialMenuNode.swift`
   - Wired in `Sources/TWR/Scenes/GameScene.swift`

## Architecture Layers in `GameScene`

- `worldNode`: static airport geometry and taxiway visuals.
- `actorNode`: dynamic `AircraftNode` instances.
- `interfaceNode`: command radial menu.

## Notes

- Voice synthesis currently uses `AVSpeechSynthesizer` as a placeholder for Piper.
- Squelch effects are stubbed in `PilotVoiceManager` and can be replaced with audio assets.
- The current scene spawns one demo aircraft (`DAL122`) and a sample taxi route.

## Xcode Project

- Generated project: `TWR.xcodeproj`
- Source of truth for project structure: `project.yml`
- Regenerate project after target/source changes:
  - `xcodegen generate`

### Build Check

The generated project was verified with:

`xcodebuild -project TWR.xcodeproj -scheme TWR -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/twr-derived build`
