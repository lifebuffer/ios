# LifeBuffer

A beautiful iOS app for tracking activities and managing your daily life with intelligent time tracking and seamless synchronization.

## Features

### 🎯 Activity Tracking
- Create and organize activities with custom contexts
- Track time spent on activities with built-in timer
- Add notes and voice recordings to activities
- Visual progress tracking and statistics

### ⏱️ Smart Timer
- Background timer support - continues running when app is closed
- **Dynamic Island integration** - real-time timer display on iPhone 14 Pro+
- Automatic time calculation and logging
- Live Activities for enhanced user experience

### 🎤 Voice-to-Text
- Record voice notes and convert to text automatically
- Intelligent activity title extraction from voice recordings
- Seamless integration with activity creation workflow

### 📱 Modern iOS Experience
- Custom orange accent color (#FF893F) throughout the app
- Beautiful dark mode with custom navy blue theme
- Adaptive UI that responds to system appearance
- SwiftUI-based interface with smooth animations

### 🔄 Data Synchronization
- Real-time sync with remote server
- Offline-first architecture - works without internet
- Automatic conflict resolution
- Secure data transmission

### 🎨 Customization
- Multiple app themes (Auto, Light, Dark)
- Custom context organization with icons and colors
- Flexible activity categorization
- Personalized dashboard views

## Requirements

- iOS 16.1+ (iOS 17.0+ recommended for best experience)
- iPhone 14 Pro or newer for Dynamic Island features
- Internet connection for data synchronization (optional for basic usage)

## Installation

### Prerequisites
- Xcode 15.0 or later
- iOS 16.1+ deployment target
- Apple Developer account (for device installation)

### Setup
1. Clone the repository:
   ```bash
   git clone https://github.com/yourusername/LifeBuffer.git
   cd LifeBuffer
   ```

2. Open `LifeBuffer.xcodeproj` in Xcode

3. Configure signing:
   - Select the LifeBuffer target
   - Update the Bundle Identifier to your unique identifier
   - Select your development team

4. Build and run the project (⌘+R)

### Dynamic Island Setup (Optional)
For Dynamic Island functionality, you need to add a Widget Extension:

1. Follow the detailed setup instructions in `CRITICAL_Dynamic_Island_Setup.md`
2. Add a Widget Extension target named "LifeBufferWidget"
3. Configure Live Activities capability for both main app and widget
4. Test on iPhone 14 Pro or newer device

## Architecture

### Core Technologies
- **SwiftUI** - Modern declarative UI framework
- **SwiftData** - Local data persistence
- **ActivityKit** - Live Activities and Dynamic Island support
- **Combine** - Reactive programming and state management
- **AVFoundation** - Audio recording for voice notes

### Project Structure
```
LifeBuffer/
├── Core/
│   ├── Authentication/     # User authentication and session management
│   ├── Networking/         # API client and network layer
│   └── Sync/              # Data synchronization engine
├── Features/
│   ├── Activities/        # Activity management and tracking
│   ├── Timer/            # Timer functionality and Live Activities
│   ├── Voice/            # Voice recording and transcription
│   ├── Contexts/         # Activity categorization
│   ├── Today/           # Daily overview and quick actions
│   ├── Profile/         # User profile and settings
│   └── Settings/        # App configuration
├── Shared/
│   ├── Models/          # Data models and entities
│   └── Utilities/       # Theme management and helpers
└── Resources/           # Assets and configuration files
```

## Configuration

### Server Setup
1. Navigate to Profile → Server Settings
2. Enter your server URL and authentication credentials
3. Test connection and enable automatic sync

### Voice Recording
The app requires microphone permission for voice note functionality:
- Permission is requested automatically on first use
- Can be managed in iOS Settings → Privacy & Security → Microphone

### Live Activities
To enable Dynamic Island and Live Activities:
1. iOS Settings → Face ID & Passcode → Live Activities: ON
2. Ensure you're using iPhone 14 Pro or newer
3. Follow Widget Extension setup instructions

## Usage

### Creating Activities
1. Tap the "+" button on the Today or Activities screen
2. Enter activity title and select a context (optional)
3. Add notes or voice recordings
4. Save to start tracking

### Using the Timer
1. Tap the play button next to any activity
2. Timer runs in background and shows in Dynamic Island
3. Pause/resume or complete when finished
4. Time is automatically logged to the activity

### Managing Contexts
1. Go to Contexts tab
2. Create custom categories with icons and colors
3. Organize activities by context for better tracking
4. Reorder contexts by dragging

### Voice Notes
1. Tap microphone icon when creating/editing activities
2. Record your voice note
3. Review auto-generated title and notes
4. Edit and save to create activity

## Development

### Building
```bash
# Clean build
xcodebuild clean -project LifeBuffer.xcodeproj -scheme LifeBuffer

# Build for simulator
xcodebuild build -project LifeBuffer.xcodeproj -scheme LifeBuffer -destination 'platform=iOS Simulator,name=iPhone 15 Pro'

# Build for device
xcodebuild build -project LifeBuffer.xcodeproj -scheme LifeBuffer -destination 'platform=iOS'
```

### Testing
The app includes comprehensive testing setup:
- Unit tests for core business logic
- Integration tests for sync engine
- UI tests for critical user flows

### Debugging
- Enable debug logging in development builds
- Use Xcode console to monitor Live Activity lifecycle
- Network requests are logged for sync troubleshooting

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Make your changes and test thoroughly
4. Commit your changes (`git commit -m 'Add amazing feature'`)
5. Push to the branch (`git push origin feature/amazing-feature`)
6. Open a Pull Request

### Code Style
- Follow Swift naming conventions
- Use SwiftUI best practices
- Maintain consistent indentation and formatting
- Add comments for complex business logic

## Privacy

LifeBuffer is designed with privacy in mind:
- All data is stored locally by default
- Server sync is optional and user-controlled
- No analytics or tracking without explicit consent
- Voice recordings are processed on-device when possible

## Support

### Common Issues
- **Timer not showing in Dynamic Island**: Ensure you have iPhone 14 Pro+ and followed Widget Extension setup
- **Sync not working**: Check server settings and internet connection
- **Voice recording crashes**: Verify microphone permissions in iOS Settings

### Getting Help
- Check the troubleshooting guide in `CRITICAL_Dynamic_Island_Setup.md`
- Review console output for error messages
- Create an issue on GitHub with detailed reproduction steps

## Roadmap

### Upcoming Features
- [ ] Apple Watch companion app
- [ ] Widgets for home screen
- [ ] Advanced analytics and insights
- [ ] Collaboration features
- [ ] Export to popular productivity tools

### Long-term Goals
- [ ] Multi-platform support (macOS, iPad optimized)
- [ ] AI-powered activity suggestions
- [ ] Integration with Apple Health
- [ ] Advanced reporting and goal setting

## Acknowledgments

- Built with love using SwiftUI and modern iOS technologies
- Inspired by the need for simple, beautiful activity tracking
- Special thanks to the iOS development community for resources and inspiration

## License

This project is licensed under the Apache License 2.0 - see the [LICENSE](LICENSE) file for details.

---

**LifeBuffer** - Track your life, one activity at a time. ⏰✨