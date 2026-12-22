# WebView Inspector Example App

An iOS 15.0+ example application demonstrating the `WebViewInspector` v1.0.0 DevTools suite.

## 📱 Included Demos

1. **Single WebView Demo (`SingleWebViewDemoViewController`)**
   - Pre-creation 0ms capture via `WebViewInspector.prepare(configuration, webViewId:enableNetworkMonitoring: true)`
   - Zero-wrapper `webView.registerInspector(id:url:observeURL: true, enableNetworkMonitoring: true)`
   - Hidden 5-tap gesture trigger on the navigation bar title (`addWebViewInspectorTapTrigger`)
   - Resizable iOS 15+ bottom sheet panel (`WebViewInspectorPanelViewController.presentSheet(from:)`)
   - Draggable floating debug button toggle (`showFloatingButton()` / `hideFloatingButton()`)
   - 4-tab DevTools (`Console`, `Network`, `Storage`, `Info`) with `.system` theme & `.current` localization

2. **Multiple WebViews Demo (`MultipleWebViewsDemoViewController`)**
   - Multi-tab interface with 4 `WKWebView` instances
   - Dynamic active WebView switching via native `UIMenu` selector
   - Per-WebView console log attribution

3. **Console Logging Demo (`ConsoleLoggingDemoViewController`)**
   - `log`, `info`, `warn`, `error`, `debug` console capture
   - Bulk logging and stress testing with reusable `UITableView` cells & JSON Tree viewer

4. **Script Execution Demo (`ScriptExecutionDemoViewController`)**
   - Interactive JavaScript execution with UTF-8, DOM, multi-statement, and circular-object safe serialization

## 🚀 Running the Example App

1. Open `Example/WebViewInspectorExample.xcodeproj` in Xcode (Xcode 14.0+, iOS 15.0+ Simulator).
2. Select the `WebViewInspectorExample` scheme and an iOS 15.0+ Simulator.
3. Build and run (`⌘R`), or verify from CLI:

```bash
xcodebuild -project Example/WebViewInspectorExample.xcodeproj \
  -scheme WebViewInspectorExample \
  -destination 'generic/platform=iOS Simulator' \
  build
```

## 🧪 Running Library Unit Tests

```bash
swift test
```

## 📄 License

MIT License — see [LICENSE](../../LICENSE).
