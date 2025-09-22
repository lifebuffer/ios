# Dynamic Island Setup Instructions

The timer Live Activity functionality has been implemented, but you need to configure a Widget Extension in Xcode to make the Dynamic Island work. Here's how:

## Steps to Configure Widget Extension in Xcode

### 1. Add Widget Extension Target

1. Open `LifeBuffer.xcodeproj` in Xcode
2. Click on the project name in the navigator
3. At the bottom of the targets list, click the "+" button to add a new target
4. Choose "Widget Extension" from the iOS section
5. Configure the new target:
   - Product Name: `LifeBufferWidget`
   - Bundle Identifier: `com.yourcompany.LifeBuffer.LifeBufferWidget` (replace with your actual bundle ID prefix)
   - Language: Swift
   - Use SwiftUI: Yes
   - Include Configuration Intent: No
   - Activate scheme: Yes

### 2. Replace Generated Files

After creating the Widget Extension target, Xcode will generate some default files. Replace them with the files I've created:

1. **Replace the generated Widget file** with `/Users/nls/ios/LifeBuffer/LifeBufferWidget/LifeBufferWidget.swift`
2. **Replace the Info.plist** with `/Users/nls/ios/LifeBuffer/LifeBufferWidget/Info.plist`
3. **Add the entitlements file** `/Users/nls/ios/LifeBuffer/LifeBufferWidget/LifeBufferWidget.entitlements`

### 3. Configure Target Settings

**For the Widget Extension:**
1. Select the `LifeBufferWidget` target in the project navigator
2. Go to the "Signing & Capabilities" tab
3. Add the entitlements file:
   - Click "+ Capability"
   - Add "Live Activities" capability
   - Set the entitlements file to `LifeBufferWidget.entitlements`

**For the Main App:**
1. Select the `LifeBuffer` target in the project navigator
2. Go to the "Signing & Capabilities" tab
3. Add the entitlements file:
   - Click "+ Capability"
   - Add "Live Activities" capability
   - Set the entitlements file to `LifeBuffer.entitlements`

### 4. Link Required Frameworks

1. Select the `LifeBufferWidget` target
2. Go to "Build Phases" → "Link Binary With Libraries"
3. Add these frameworks:
   - `ActivityKit.framework`
   - `WidgetKit.framework`
   - `SwiftUI.framework`

### 5. Share Timer Activity Attributes

The `TimerActivityAttributes` struct needs to be shared between the main app and the widget:

1. Select `TimerManager.swift` in the project navigator
2. In the File Inspector (right panel), check the box for `LifeBufferWidget` target
3. This will make the `TimerActivityAttributes` available to the widget

### 6. Build and Test

1. Clean the project (Product → Clean Build Folder)
2. Build the project (⌘+B)
3. Test on a physical iPhone 14 Pro or newer (Dynamic Island requires compatible hardware)
4. Or use iPhone 14 Pro simulator in Xcode

## How It Works

The implementation includes:

- **Compact View**: Small icon and timer in the Dynamic Island
- **Minimal View**: Just a timer icon when space is very limited
- **Expanded View**: Detailed view when user long-presses the Dynamic Island
- **Lock Screen View**: Full notification banner on the lock screen
- **Real-time Updates**: Timer updates every 2 seconds in the Dynamic Island, even when app is backgrounded
- **Automatic Refresh**: Uses staleDate to ensure iOS automatically updates the Live Activity

## Testing

1. Start a timer in the app
2. Go to the home screen or lock the device
3. The timer should appear in the Dynamic Island
4. Long-press the Dynamic Island to see the expanded view
5. The timer should update in real-time

## Troubleshooting

- **Dynamic Island not showing**: Ensure you're testing on iPhone 14 Pro or newer
- **Build errors**: Make sure all frameworks are properly linked
- **Live Activity not starting**: Check that Live Activities are enabled in Settings → Face ID & Passcode → Live Activities
- **Permission issues**: Verify the entitlements file is properly configured

## Files Created

- `/Users/nls/ios/LifeBuffer/LifeBufferWidget/LifeBufferWidget.swift` - Main widget implementation
- `/Users/nls/ios/LifeBuffer/LifeBufferWidget/Info.plist` - Widget configuration
- `/Users/nls/ios/LifeBuffer/LifeBufferWidget/LifeBufferWidget.entitlements` - Widget Live Activities permissions
- `/Users/nls/ios/LifeBuffer/LifeBuffer/LifeBuffer.entitlements` - Main app Live Activities permissions

Once you complete these setup steps in Xcode, the Dynamic Island functionality should work perfectly with your timer!