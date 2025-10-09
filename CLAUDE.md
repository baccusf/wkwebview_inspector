# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

WebViewInspector is a Swift/UIKit library that provides real-time WebView debugging capabilities for iOS applications. It's a native Swift port of a Flutter implementation, offering identical functionality with iOS-native performance.

**Key Features**:
- Real-time console monitoring (log, warn, error, info)
- JavaScript execution with result display
- Script history management with persistence
- Multi-WebView support with switching interface
- Draggable overlay interface with size modes
- Zero external dependencies (Pure Swift + WebKit)

## Development Commands

### Building & Testing
```bash
# Build the library
swift build

# Run all tests (17 unit tests)
swift test

# Build for specific platform
swift build --configuration release

# Clean build artifacts
swift package clean
```

### Integration Testing
```bash
# Run custom integration test script
swift integration_test.swift

# Validate CocoaPods spec
pod spec lint WebViewInspector.podspec --quick --allow-warnings
```

### Example App Development
```bash
# Navigate to Example directory
cd Example

# For SPM integration
swift package resolve

# For CocoaPods integration (requires Xcode)
pod install
open WebViewInspectorExample.xcworkspace
```

## Architecture Overview

### Core Architecture Pattern
The library follows a **Singleton + Protocol + Implementation** pattern:

```
WebViewInspector (Singleton API)
    ↓ delegates to
WebViewInspectorImpl (Core Implementation)
    ↓ conforms to
WebViewInspectorProtocol (Interface Contract)
```

### Module Structure
```
Sources/WebViewInspector/
├── Core/                              # Core functionality
│   ├── WebViewInspector.swift         # Main singleton API
│   ├── WebViewInspectorImpl.swift     # Core implementation
│   ├── WebViewInspectorProtocol.swift # Protocol definitions
│   └── WebViewInspectorConfig.swift   # Configuration & models
├── UI/ (iOS only)                     # User interface
│   ├── WebViewInspectorOverlayWindow.swift  # Floating window
│   ├── WebViewInspectorViewController.swift # Main controller
│   └── WebViewInspectorView.swift           # Complete UI with component extraction
├── Services/                          # Business logic
│   └── WebViewInspectorScriptHistory.swift # History management with UserDefaults
└── Utils/                             # Constants & utilities
    └── WebViewInspectorConstants.swift      # UI constants and colors
```

### UI Component Organization
The `WebViewInspectorView.swift` follows a component-based architecture:
- **Setup Methods**: Individual setup functions for each UI component
- **Button Configurations**: Centralized button factory methods with SF Symbols
- **Layout Helpers**: Reusable layout constraint builders
- **State Management**: Clear separation between UI state and business logic

### Key Design Patterns

**1. Conditional Compilation for Cross-Platform**
```swift
#if canImport(UIKit)
// iOS-specific UI code
#endif
```

**2. Protocol-Oriented Design**
- `WebViewInspectorProtocol` defines core interface
- `WebViewInspectorDelegate` for event callbacks
- Enables testing and modularity

**3. Configuration Presets**
- `.development`: Debug-friendly settings (500 logs, script history enabled)
- `.production`: Performance-optimized (100 logs, minimal features)
- Custom: Full control over all options

**4. Script Execution Pipeline**
```
Input Script → Unicode Normalization → Base64 Encoding (optional) →
Safety Wrapping → WKWebView Execution → Result Processing →
History Storage → Auto-logging (optional)
```

## Critical Implementation Details

### WebView Registration & Management
- Each WebView gets a unique string ID
- Only one WebView can be "active" for script execution
- Automatic console monitoring injection via `WKUserScript`
- Proper cleanup required to prevent memory leaks

### Console Message Interception
The library injects JavaScript that overrides native console methods:
```javascript
console.log = function(...args) {
    originalLog.apply(console, args);
    webkit.messageHandlers.consoleLog.postMessage({
        level: 'log', message: args.join(' '), timestamp: Date.now()
    });
};
```

### Memory Management Patterns
- Weak delegate references to prevent retain cycles
- Conditional UI compilation (`#if canImport(UIKit)`)
- Proper WebView unregistration in view controller `deinit`

### Thread Safety
- Main thread dispatch for UI updates
- Async/await support for script execution
- Background queue tolerance for console processing

## Package Manager Integration

### Swift Package Manager (Primary)
- **Package.swift**: iOS 13+, macOS 11+, Swift 5.7+
- **Dependencies**: WebKit framework only
- **Cross-Platform**: Conditional compilation for iOS/macOS

### CocoaPods (Secondary)
- **WebViewInspector.podspec**: iOS 13+, Swift 5.7+
- **Frameworks**: UIKit, WebKit
- **Local Development**: Use `:path => '../'` for local testing

## Configuration Patterns

### Quick Setup (Recommended)
```swift
// Single WebView development
WebViewInspector.quickSetupDevelopment(webView: webView, id: "main")

// Production environment
WebViewInspector.quickSetupProduction(webView: webView)
```

### Advanced Configuration
```swift
let config = WebViewInspectorConfig(
    maxConsoleLogCount: 250,           // Log retention limit
    enableScriptHistory: true,         // Persistent script storage
    enableAutoResultLogging: true,     // Log execution results
    enableBase64ScriptEncoding: false, // Script obfuscation
    debugMode: true                    // Debug output
)
WebViewInspector.initialize(config: config)
```

## Common Integration Patterns

### Single WebView Apps
```swift
override func viewDidLoad() {
    super.viewDidLoad()
    WebViewInspector.initializeDevelopment()
    WebViewInspector.registerWebView("main", webView: webView, url: url)
}

deinit {
    WebViewInspector.unregisterWebView("main")
}
```

### Multi-WebView Apps
```swift
// Register multiple WebViews
for (index, webView) in webViews.enumerated() {
    WebViewInspector.registerWebView("tab\(index)", webView: webView)
}

// Switch active WebView
@IBAction func tabChanged(_ sender: UISegmentedControl) {
    WebViewInspector.setActiveWebView("tab\(sender.selectedSegmentIndex)")
}
```

## Testing Strategy

### Unit Tests (17 tests)
- Configuration validation
- Console message formatting
- Script history management
- Singleton API coverage
- Error handling scenarios

### Integration Testing
- Full API simulation via `integration_test.swift`
- Example app integration validation
- Package manager compatibility checks

### Manual Testing Checklist
- Inspector overlay appearance/hiding
- WebView registration and switching
- Console message real-time display
- Script execution and result logging
- Multi-WebView scenario validation

## Performance Considerations

### Memory Management
- Console log count limits (configurable)
- Automatic log trimming when limits exceeded
- Weak references for delegates and WebViews

### UI Performance
- Main thread UI updates via `DispatchQueue.main.async`
- Efficient console message batching
- Minimal overlay window impact

### Script Execution
- Async/await for non-blocking execution
- Error handling with proper fallback
- Optional Base64 encoding for script security

## Development Workflow

### Making Changes
1. Modify source files in `Sources/WebViewInspector/`
2. Run `swift test` to validate changes
3. Test with Example app integration
4. Update documentation if API changes

### Adding New Features
1. Update `WebViewInspectorProtocol` if needed
2. Implement in `WebViewInspectorImpl`
3. Add corresponding static methods to `WebViewInspector`
4. Write unit tests for new functionality
5. Update configuration options if needed

### Platform-Specific Code
- Use `#if canImport(UIKit)` for iOS-specific features
- Ensure macOS compatibility for core functionality
- Test both platforms when making changes

## Recent Updates

### UI Refactoring (Latest)
- **Component Extraction**: UI components separated into individual setup methods
- **Button Factory Methods**: Centralized button creation with consistent SF Symbol usage
- **Improved Minimal Mode**: Better spacing and layout in minimal mode
- **Color Scheme Updates**: Enhanced readability with updated color palette
- **Text Field Customization**: Proper appearance settings for dark/light mode support

### Code Quality Improvements
- **Method Organization**: Logical grouping of setup, layout, and action methods
- **Constants Usage**: Consistent use of predefined constants from `WebViewInspectorConstants`
- **Memory Management**: Proper weak references and cleanup in closures
- **Error Handling**: Improved error messages and fallback behaviors

## Common Issues & Solutions

### Inspector Not Appearing
- Ensure `initializeDevelopment()` or `initialize()` called first
- Verify WebView is registered before calling `show()`
- Check iOS 13+ deployment target

### Console Logs Not Showing
- Confirm WebView content is loaded
- Verify JavaScript console interception script injection
- Check console message handler registration

### Script Execution Failures
- Ensure active WebView is set via `setActiveWebView()`
- Verify WebView has loaded content before execution
- Check JavaScript syntax and error handling

### Script History Not Persisting
- Check UserDefaults storage permissions
- Verify `enableScriptHistory` is set to `true` in configuration
- Ensure proper app sandboxing settings

### Build Issues
- Verify Swift 5.7+ and iOS 13+ requirements
- Ensure WebKit framework is linked
- Check conditional compilation guards for cross-platform builds