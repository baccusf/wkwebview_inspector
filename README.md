# WebView Inspector

[![Swift](https://img.shields.io/badge/Swift-5.7+-orange.svg)](https://swift.org)
[![Platform](https://img.shields.io/badge/Platform-iOS%2013%2B%20%7C%20macOS%2011%2B-blue.svg)](https://developer.apple.com)
[![SPM Compatible](https://img.shields.io/badge/SPM-Compatible-brightgreen.svg)](https://swift.org/package-manager)
[![CocoaPods Compatible](https://img.shields.io/badge/CocoaPods-Compatible-green.svg)](https://cocoapods.org)
[![Version](https://img.shields.io/badge/Version-0.0.9-red.svg)](https://github.com/baccusf/wkwebview_inspector/releases)
[![License](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Built with Claude](https://img.shields.io/badge/Built%20with-Claude-5A67D8.svg)](https://claude.ai)
[![Built with Codex](https://img.shields.io/badge/Built%20with-Codex-10a37f.svg)](https://openai.com/codex)

**Read this in other languages**: [한국어](README_ko.md) | [日本語](README_ja.md)

---

### 🎯 Zero-setup WebView debugging for iOS

WebView Inspector is a powerful debugging tool that provides real-time console monitoring and JavaScript execution for WKWebView in iOS applications. With automatic UI injection and zero external dependencies, it seamlessly integrates into your development workflow.

### ✨ Key Features

- 🚀 **Zero-setup auto UI injection** - No manual configuration required
- 📊 **Real-time console monitoring** - View logs, warnings, and errors instantly
- 💻 **Enhanced JavaScript execution** - Execute scripts with intelligent result processing
- 📝 **Smart script history** - Persistent storage with search and management
- 🔄 **Multi-WebView support** - Seamlessly switch between multiple WebViews
- 🎨 **Draggable overlay interface** - Minimal, normal, and full-screen modes
- 🏗️ **Pure Swift implementation** - No external dependencies

### 📦 Installation

#### Swift Package Manager

Add to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/baccusf/wkwebview_inspector.git", from: "0.0.9")
]
```

Or in Xcode:
1. File → Add Package Dependencies
2. Enter: `https://github.com/baccusf/wkwebview_inspector.git`
3. Version: `0.0.9`
4. Click Add Package

#### CocoaPods

Add to your `Podfile`:

```ruby
pod 'WebViewInspector', '~> 0.0.9'
```

Then run:
```bash
pod install
```

### 🚀 Quick Start

```swift
import WebViewInspector
import WebKit

class ViewController: UIViewController {
    @IBOutlet weak var webView: WKWebView!

    override func viewDidLoad() {
        super.viewDidLoad()

        // Initialize in development mode
        #if DEBUG
        WebViewInspector.quickSetupDevelopment(
            webView: webView,
            id: "main"
        )
        #endif

        // Load your web content
        webView.load(URLRequest(url: URL(string: "https://example.com")!))
    }

    deinit {
        #if DEBUG
        WebViewInspector.unregisterWebView("main")
        #endif
    }
}
```

### 🎮 Usage

#### Show/Hide Inspector

```swift
// Show inspector overlay
WebViewInspector.show()

// Hide inspector overlay
WebViewInspector.hide()

// Toggle visibility
WebViewInspector.toggle()
```

#### Execute JavaScript

```swift
// Synchronous execution
if let result = WebViewInspector.executeScript("document.title") {
    print("Page title: \(result)")
}

// Asynchronous execution
Task {
    if let result = await WebViewInspector.executeScriptAsync("fetch('/api/data')") {
        print("API result: \(result)")
    }
}
```

#### Multi-WebView Management

```swift
// Register multiple WebViews
WebViewInspector.registerWebView("tab1", webView: webView1)
WebViewInspector.registerWebView("tab2", webView: webView2)

// Switch active WebView
WebViewInspector.setActiveWebView("tab2")

// Get all registered WebViews
let webViewIds = WebViewInspector.getRegisteredWebViewIds()
```

### ⚙️ Advanced Configuration

```swift
let config = WebViewInspectorConfig(
    maxConsoleLogCount: 500,           // Maximum console logs to retain
    enableScriptHistory: true,         // Enable persistent script history
    enableAutoResultLogging: true,     // Auto-log execution results
    enableBase64ScriptEncoding: false, // Base64 encode scripts
    debugMode: true                    // Enable debug logging
)

WebViewInspector.initialize(config: config)
```

### 🎨 UI Customization

The inspector overlay provides three display modes:
- **Minimal Mode**: Compact view with essential information
- **Normal Mode**: Balanced view with console and controls
- **Full Mode**: Expanded view with maximum visibility

Users can drag the overlay to reposition it anywhere on the screen.

### 📱 Requirements

- iOS 13.0+ / macOS 11.0+
- Swift 5.7+
- Xcode 14.0+

### 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

### 📄 License

MIT License - see [LICENSE](LICENSE) file for details.

### 🔗 Links

- [Documentation](https://github.com/baccusf/wkwebview_inspector/wiki)
- [Report Issues](https://github.com/baccusf/wkwebview_inspector/issues)
- [Example Project](https://github.com/baccusf/wkwebview_inspector/tree/main/Example)
