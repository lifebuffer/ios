# CLAUDE.md - Development Commands & Configuration

This file contains essential commands and configuration information for developing the LifeBuffer iOS app with Claude Code.

## 🏗️ Build Commands

### Standard Build
```bash
xcodebuild -project LifeBuffer.xcodeproj -scheme LifeBuffer -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.0' build
```

### Clean Build
```bash
xcodebuild clean -project LifeBuffer.xcodeproj -scheme LifeBuffer
```

### Build for Device
```bash
xcodebuild -project LifeBuffer.xcodeproj -scheme LifeBuffer -destination 'platform=iOS' build
```

## 🧪 Testing Commands

### Run Unit Tests
```bash
xcodebuild test -project LifeBuffer.xcodeproj -scheme LifeBuffer -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.0'
```

### Run Specific Test Class
```bash
xcodebuild test -project LifeBuffer.xcodeproj -scheme LifeBuffer -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.0' -only-testing:LifeBufferTests/SyncEngineTests
```

## 📱 Dynamic Island Development

### Widget Extension Build (when configured)
```bash
xcodebuild -project LifeBuffer.xcodeproj -scheme LifeBufferWidget -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.0' build
```

### Live Activity Debugging
- Check console for Live Activity messages starting with "TimerManager:"
- Monitor ActivityKit lifecycle events
- Verify entitlements are properly configured

### Required Capabilities
- Live Activities (both main app and widget extension)
- Background App Refresh
- UserNotifications

## 🎨 Theme Configuration

### Custom Colors (ThemeManager.swift)
```swift
// Primary accent color
static let customAccent = Color(hexString: "#FF893F")

// Dark mode navy theme
static let customDarkPrimary = Color(hexString: "#1A1B26")      // Darker navy
static let customDarkSecondary = Color(hexString: "#24283B")   // Lighter navy
static let customDarkTertiary = Color(hexString: "#292E42")    // Medium navy
static let customDarkQuaternary = Color(hexString: "#3B4261")  // Light navy (menu items, notes)
```

### Usage in Views
```swift
// Adaptive backgrounds
.background(Color.adaptiveBackground(colorScheme))
.listRowBackground(Color.adaptiveQuaternaryBackground(colorScheme))

// Notes fields
.background(Color.adaptiveQuaternaryBackground(colorScheme))
```

## 🔄 Development Workflow

### Code Quality Commands
```bash
# Lint (if configured)
# swiftlint

# Format (if configured)
# swiftformat .
```

### Common Development Tasks

#### Adding New Features
1. Create feature branch: `git checkout -b feature/feature-name`
2. Add new view files in appropriate `Features/` subdirectory
3. Update navigation and routing as needed
4. Add unit tests for business logic
5. Test on device with Dynamic Island (iPhone 14 Pro+)
6. Build and verify no errors: `xcodebuild build ...`

#### Updating Themes
1. Modify colors in `ThemeManager.swift`
2. Update adaptive color functions if needed
3. Test in both light and dark mode
4. Verify accessibility contrast requirements

#### Live Activities Development
1. Ensure Widget Extension target is configured
2. Share ActivityAttributes between main app and widget
3. Test on physical iPhone 14 Pro or newer
4. Monitor console for ActivityKit debug messages

## 🐛 Debugging & Troubleshooting

### Common Issues

#### Build Failures
```bash
# Clean derived data
rm -rf ~/Library/Developer/Xcode/DerivedData/LifeBuffer-*

# Clean build folder
xcodebuild clean -project LifeBuffer.xcodeproj -scheme LifeBuffer
```

#### Dynamic Island Not Showing
1. Verify iPhone 14 Pro+ hardware
2. Check Live Activities are enabled in Settings
3. Ensure Widget Extension is properly configured
4. Monitor console for ActivityKit error messages

#### Voice Recording Issues
- Check microphone permissions in iOS Settings
- Verify `NSMicrophoneUsageDescription` in Info.plist
- Test microphone access in simulator (limited) vs device

#### Sync Issues
- Check network connectivity
- Verify server settings in Profile tab
- Monitor console for sync engine debug messages
- Check API authentication credentials

### Debug Console Messages

#### Timer & Live Activities
```
TimerManager: Started timer for 'Activity Name'
TimerManager: ✅ Successfully started Live Activity with ID: [UUID]
TimerManager: Live Activity state: active
TimerManager: Updating Live Activity - Time: 1:23, Running: true
```

#### Sync Engine
```
SyncEngine: Starting sync operation
SyncEngine: Successfully synced X activities
SyncEngine: Sync completed in X.XXs
```

## 📂 Project Structure

### Key Directories
- `Core/` - Authentication, networking, sync engine
- `Features/` - Main app features (Activities, Timer, Voice, etc.)
- `Shared/Models/` - SwiftData models and entities
- `Shared/Utilities/` - Theme management, app state, helpers
- `LifeBufferWidget/` - Widget Extension for Live Activities (when configured)

### Important Files
- `TimerManager.swift` - Background timer and Live Activities
- `ThemeManager.swift` - App theming and custom colors
- `SyncEngine.swift` - Data synchronization logic
- `Activity.swift` - Core data model
- `CRITICAL_Dynamic_Island_Setup.md` - Widget Extension setup guide

## 🚀 Deployment

### Archive for Distribution
```bash
xcodebuild archive -project LifeBuffer.xcodeproj -scheme LifeBuffer -destination 'generic/platform=iOS' -archivePath LifeBuffer.xcarchive
```

### Export IPA
```bash
xcodebuild -exportArchive -archivePath LifeBuffer.xcarchive -exportPath . -exportOptionsPlist ExportOptions.plist
```

## ⚙️ Configuration

### Required Info.plist Keys
```xml
<!-- Microphone for voice recording -->
<key>NSMicrophoneUsageDescription</key>
<string>LifeBuffer uses the microphone to record voice notes for your activities.</string>

<!-- Live Activities support -->
<key>NSSupportsLiveActivities</key>
<true/>

<!-- Background modes -->
<key>UIBackgroundModes</key>
<array>
    <string>background-app-refresh</string>
</array>
```

### Minimum Deployment Targets
- iOS: 16.1+ (Live Activities require 16.1)
- Recommended: iOS 17.0+ for best experience

### Device Requirements
- Dynamic Island: iPhone 14 Pro, iPhone 14 Pro Max, iPhone 15 Pro, iPhone 15 Pro Max
- Voice Recording: Any iOS device with microphone
- Background Timer: All supported devices

## 📝 Notes for Claude Code

### Preferred Commands
- Always use the project-specific build command with iPhone 17 Pro simulator
- Test Dynamic Island features on compatible simulators or devices
- Use provided theme colors consistently throughout the app
- Follow SwiftUI best practices and existing code patterns

### Testing Approach
- Build after significant changes to verify compilation
- Test timer functionality thoroughly (background behavior is critical)
- Verify theme changes in both light and dark mode
- Test voice recording on actual device when possible

### Code Style
- Follow existing patterns for View modifiers and styling
- Use adaptive color functions for theme consistency
- Add proper error handling for network and ActivityKit operations
- Include debug logging for troubleshooting complex features

---

This file is maintained to help Claude Code work efficiently with the LifeBuffer project. Update as needed when adding new features or changing development processes.