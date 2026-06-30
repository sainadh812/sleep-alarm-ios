# SleepAlarm — iOS App

An iOS app that reads your Apple Watch sleep data via HealthKit and fires an alarm
exactly when your sleep reaches your target duration (default: 8 hours).

## How It Works

1. Set your sleep goal (e.g. 8.0 hrs)
2. Tap **Start Monitoring** — the app registers a HealthKit background observer
3. While you sleep, Apple Watch writes sleep samples to HealthKit
4. The app wakes in the background, reads the first sleep sample start time
5. Schedules a local notification alarm for: `sleep_start + target_hours`
6. At that exact time — alarm fires and wakes you up

## Features

- Reads Apple Watch sleep stages (Core, Deep, REM) from HealthKit
- Background delivery via `HKObserverQuery` — works even when app is not open
- Time-Sensitive notifications — breaks through Focus modes (iOS 15+)
- Adjustable sleep goal (1.0 – 12.0 hours in 0.5h steps)
- Dark alien-tech UI with purple/violet neon aesthetics
- Handles multi-day lookback — won't miss sleep start

## Requirements

- iPhone with iOS 16+
- Apple Watch (any model with sleep tracking)
- Xcode 15+ on macOS
- Apple Developer account (free or paid)

## Setup in Xcode

1. Open `SleepAlarm.xcodeproj` (or create a new SwiftUI project and add these files)
2. **Signing & Capabilities** → add **HealthKit** capability
3. **Signing & Capabilities** → add **Background Modes** → check **Background fetch**
4. Ensure `SleepAlarm.entitlements` has both HealthKit keys (already included)
5. Ensure `Info.plist` has `NSHealthShareUsageDescription` (already included)
6. Select your iPhone as the target device
7. Run — grant HealthKit + notification permissions when prompted

## Testing in Simulator

1. Run the app in the iOS Simulator
2. Open **Health app** in the Simulator → Browse → Sleep → Add Data
3. Add a sleep sample starting ~30 min ago
4. Tap **Start Monitoring** in the app
5. The app detects the sleep start and schedules an alarm

## File Structure

```
SleepAlarm/
├── SleepAlarm/
│   ├── SleepAlarmApp.swift      # App entry point
│   ├── ContentView.swift        # Main UI (dark space theme)
│   ├── SleepMonitor.swift       # HealthKit + alarm logic
│   ├── Info.plist               # HealthKit usage descriptions + background modes
│   └── SleepAlarm.entitlements  # HealthKit entitlements
└── README.md
```

## Important Notes

- **Keep the ringer switch ON** when sleeping — standard notifications respect the ringer
- The notification uses `interruptionLevel = .timeSensitive` which breaks through Focus modes
- Apple Watch writes sleep data in batches — there can be a 15-30 min delay before
  the first sample appears. The alarm will be accurate to the actual detected sleep start.
- If you want the alarm to bypass silent mode entirely, you'd need Apple's Critical Alerts
  entitlement (requires Apple approval — medical/safety apps only)

## License

MIT
