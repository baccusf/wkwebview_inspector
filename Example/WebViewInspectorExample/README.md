# WebView Inspector Example App

A comprehensive iOS example application demonstrating all features of the WebViewInspector Swift library.

## 🎯 Overview

This Example app showcases the complete functionality of the WebViewInspector library with multiple interactive demos, covering all aspects from basic WebView monitoring to advanced multi-WebView scenarios.

## 📱 Features

### ✅ Implemented Demos

1. **Single WebView Demo**
   - Basic inspector setup with one WebView
   - Real-time console monitoring
   - JavaScript injection and execution
   - URL navigation and inspector integration

2. **Multiple WebViews Demo**
   - Multi-tab interface with 4 WebViews
   - Dynamic WebView switching
   - Inspector active WebView management
   - Individual WebView console isolation

3. **Console Logging Demo**
   - All console message types (log, info, warn, error)
   - Bulk logging and stress testing
   - Real-time message display
   - Console clearing functionality

4. **Interactive Controls**
   - Inspector show/hide/toggle
   - Console log management
   - WebView navigation controls
   - Custom URL loading

### 🚧 Placeholder Demos (Ready for Enhancement)

- **Script Execution Demo**: Advanced JavaScript execution showcase
- **Script History Demo**: Persistent script management features
- **Configuration Demo**: Different WebViewInspector configurations
- **Error Handling Demo**: Error scenarios and recovery
- **Performance Testing Demo**: Inspector performance metrics

## 🏗️ Project Structure

```
Example/
├── Package.swift                           # SPM configuration for Example app
├── Podfile                                 # CocoaPods configuration
├── WebViewInspectorExample/
│   ├── Sources/
│   │   ├── AppDelegate.swift               # iOS 12+ compatibility
│   │   ├── SceneDelegate.swift             # iOS 13+ scene support
│   │   ├── MainViewController.swift        # Main demo menu
│   │   └── Demos/
│   │       ├── SingleWebViewDemoViewController.swift
│   │       ├── MultipleWebViewsDemoViewController.swift
│   │       ├── ConsoleLoggingDemoViewController.swift
│   │       └── ScriptExecutionDemoViewController.swift
│   └── Supporting Files/
│       └── Info.plist                      # App configuration
└── README.md                               # This file
```

## 🚀 Quick Start

### Option 1: Using Xcode (Recommended)

1. **Open in Xcode**:
   ```bash
   # Create Xcode project (manual step required)
   # Open WebViewInspectorExample folder in Xcode
   # Configure iOS target and dependencies
   ```

2. **Configure Target**:
   - Platform: iOS 13.0+
   - Bundle Identifier: `com.example.WebViewInspectorExample`
   - Team: Your development team

3. **Run**:
   - Select iOS Simulator
   - Build and run (⌘R)

### Option 2: Using SPM (iOS Simulator Required)

1. **Install Dependencies**:
   ```bash
   cd Example
   swift package resolve
   ```

2. **Build** (requires iOS SDK):
   ```bash
   # Note: SPM builds for macOS by default
   # iOS building requires Xcode project
   ```

### Option 3: Using CocoaPods

1. **Install CocoaPods** (if not installed):
   ```bash
   sudo gem install cocoapods
   ```

2. **Install Dependencies**:
   ```bash
   cd Example
   pod install
   ```

3. **Open Workspace**:
   ```bash
   open WebViewInspectorExample.xcworkspace
   ```

## 📖 Usage Guide

### Basic Integration Example

```swift
import UIKit
import WebKit
import WebViewInspector

class ViewController: UIViewController {
    @IBOutlet weak var webView: WKWebView!

    override func viewDidLoad() {
        super.viewDidLoad()

        // Initialize WebViewInspector
        WebViewInspector.initializeDevelopment(
            maxConsoleLogCount: 500,
            enableScriptHistory: true,
            debugMode: true
        )

        // Register WebView
        WebViewInspector.registerWebView("main", webView: webView, url: "https://example.com")

        // Load content
        webView.load(URLRequest(url: URL(string: "https://example.com")!))
    }

    @IBAction func toggleInspector(_ sender: UIButton) {
        WebViewInspector.toggle()
    }

    deinit {
        WebViewInspector.unregisterWebView("main")
    }
}
```

### Demo Scenarios

#### 1. Single WebView Monitoring

The Single WebView demo shows:
- Basic inspector initialization
- WebView registration and URL tracking
- Console log monitoring
- Inspector overlay controls

#### 2. Multi-WebView Management

The Multiple WebViews demo demonstrates:
- Registering multiple WebViews with unique IDs
- Dynamic active WebView switching
- Isolated console monitoring per WebView
- Tab-based navigation interface

#### 3. Console Logging Features

The Console Logging demo includes:
- Different message types (log, info, warn, error)
- Bulk message generation
- Stress testing with rapid logging
- Real-time message display and clearing

## 🔧 Configuration Options

### Development Configuration
```swift
WebViewInspector.initializeDevelopment(
    maxConsoleLogCount: 500,        // Keep more logs
    enableScriptHistory: true,      // Enable history
    debugMode: true                 // Debug output
)
```

### Production Configuration
```swift
WebViewInspector.initializeProduction(
    maxConsoleLogCount: 100,        // Fewer logs
    enableAutoResultLogging: false  // No auto-logging
)
```

### Custom Configuration
```swift
let config = WebViewInspectorConfig(
    maxConsoleLogCount: 250,
    enableScriptHistory: true,
    enableAutoResultLogging: true,
    enableBase64ScriptEncoding: true,
    debugMode: false
)
WebViewInspector.initialize(config: config)
```

## 🎨 UI Features

### Inspector Overlay
- **Minimal Mode**: 60x40px compact view
- **Medium Mode**: 350x400px full functionality
- **Maximized Mode**: Full-screen debugging

### Interactive Controls
- **WebView Selector**: Dropdown to switch between registered WebViews
- **Console Display**: Real-time console messages with color coding
- **Script Input**: Multi-line JavaScript editor with history
- **Size Controls**: Minimize, medium, maximize, and close buttons

### Draggable Interface
- Pan gesture support with screen bounds constraints
- Automatic edge snapping for optimal positioning
- Smooth animations for size changes and visibility

## 🧪 Testing

### Manual Testing Checklist

- [ ] Inspector overlay appears and hides correctly
- [ ] WebView registration and switching works
- [ ] Console messages appear in real-time
- [ ] Script execution returns correct results
- [ ] Script history saves and loads properly
- [ ] Multi-WebView switching updates active inspector
- [ ] Dragging and resizing works smoothly
- [ ] All demo scenarios function correctly

### Automated Testing

```bash
# Run integration test
swift integration_test.swift

# Build library tests
swift test --package-path ../
```

## 🐛 Troubleshooting

### Common Issues

1. **Inspector not appearing**:
   - Ensure WebViewInspector is initialized before calling `show()`
   - Check that WebView is registered with a valid ID

2. **Console logs not showing**:
   - Verify JavaScript console interception is working
   - Check WebView navigation delegate implementation

3. **Script execution fails**:
   - Ensure WebView has loaded content before executing scripts
   - Check JavaScript syntax and error handling

4. **Build issues**:
   - Verify iOS 13+ deployment target
   - Check WebViewInspector dependency configuration

### Debug Information

Enable debug mode for detailed logging:
```swift
WebViewInspector.initializeDevelopment(debugMode: true)
```

This will output:
- WebView registration events
- Console message processing
- Script execution results
- Inspector state changes

## 📚 API Reference

### Core Methods

| Method | Description |
|--------|-------------|
| `initializeDevelopment()` | Initialize with development settings |
| `initializeProduction()` | Initialize with production settings |
| `registerWebView()` | Register WebView for monitoring |
| `unregisterWebView()` | Remove WebView from monitoring |
| `show()` | Display inspector overlay |
| `hide()` | Hide inspector overlay |
| `toggle()` | Toggle inspector visibility |
| `executeScript()` | Execute JavaScript in active WebView |

### Configuration Properties

| Property | Type | Description |
|----------|------|-------------|
| `maxConsoleLogCount` | Int | Maximum console messages to keep |
| `enableScriptHistory` | Bool | Enable script history tracking |
| `enableAutoResultLogging` | Bool | Auto-log script execution results |
| `debugMode` | Bool | Enable debug output |

## 🔄 Integration with Main Library

This Example app integrates with the WebViewInspector library through:

### SPM Integration
```swift
// Package.swift
dependencies: [
    .package(name: "wkwebview_inspector", path: "../")
],
targets: [
    .executableTarget(
        name: "WebViewInspectorExample",
        dependencies: [
            .product(name: "WebViewInspector", package: "wkwebview_inspector")
        ]
    )
]
```

### CocoaPods Integration
```ruby
# Podfile
pod 'WebViewInspector', :path => '../'
```

## 🎉 Next Steps

1. **Create Xcode Project**: Generate proper `.xcodeproj` file for iOS development
2. **Enhance Demos**: Complete placeholder demo implementations
3. **Add Screenshots**: Capture demo screenshots and recordings
4. **Performance Testing**: Add performance metrics and benchmarks
5. **Accessibility**: Implement VoiceOver and accessibility features

## 📄 License

This Example app is part of the WebViewInspector project and follows the same MIT license terms.

---

**Ready to explore WebView debugging with native Swift performance!** 🚀