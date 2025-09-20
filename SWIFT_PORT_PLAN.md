# WebViewInspector Swift/UIKit Migration Plan

## Goals
- Deliver feature/UI parity with the existing Flutter implementation.
- Adopt idiomatic Swift architecture while applying the `WebViewInspector` prefix to all public symbols.
- Support multiple WKWebView instances, console logging, script execution, script history, localization, and draggable overlay UI identical to Flutter behavior.

## Packaging & Foundations
- Decide distribution method (Swift Package Manager vs. XCFramework) and minimum iOS version.
- Establish singleton façade `WebViewInspector` providing APIs analogous to the Flutter static methods (`initialize`, `registerWebView`, `show`, `toggle`, etc.).
- Define `WebViewInspectorConfig` struct mirroring configuration options from `InAppWebViewInspectorConfig` (log limits, script history, callbacks, localization, encoding flags).

## Core Inspector Layer
- Create `WebViewInspectorInterface` protocol and `WebViewInspectorManager` concrete class replicating logic from `InAppWebViewInspectorImpl` (webview registry, active selection, log buffering, visibility/enabled state).
- Port state streams to Combine publishers or delegate callbacks for UI updates (console logs, visibility, active webview, registry changes).
- Implement `WebViewInspectorInstance` model storing `WKWebView`, URL, visibility, timestamps.

## Utilities & Services
- Translate script utilities into `WebViewInspectorScriptUtils` (unicode normalization, Base64 wrapping, DOM object serialization, enhanced error messages) ensuring identical output strings and error guidance.
- Recreate script history manager as `WebViewInspectorScriptHistoryManager` with default snippet seed, usage-based sorting, search/filter helpers, max-count enforcement.
- Provide `WebViewInspectorLocalizations` enum/struct with hardcoded translations (EN, KO, JA, ES, FR, DE, ZH-CN, PT) and lookup helpers.

## WebView Integration
- Supply registration API (`registerWebView(id:webView:url:)`, `unregisterWebView`, etc.) plus console logging hook `addConsoleLog` mirroring Dart signatures.
- Inject a JavaScript user script into each registered `WKWebView` to forward console messages through `WKScriptMessageHandler` to the manager.
- Handle script execution via `evaluateJavaScript` with optional Base64 wrapping, capturing results and logging them with the `>>` prefix exactly as Flutter does.
- Offer visibility toggles and URL update APIs; ensure automatic enabling/activating behavior matches Flutter.

## UI & Overlay
- Build `WebViewInspectorOverlayController` (or similar) managing an overlay `UIWindow`/`UIViewController` inserted above app content.
- Implement draggable/resizable overlay view mirroring `InAppWebViewInspectorWidget` layout: header with size controls, webview selector dropdown, console log list, script input, history popup, execute buttons.
- Reproduce size modes (minimal/medium/maximized) and floating toggle button (`WebViewInspectorFloatingButton`) with snapping and safe-area adjustments as defined in constants.
- Port styling constants from `InAppWebViewInspectorConstants` to Swift constants for consistent dimensions, colors, spacing.

## State Binding & Lifecycle
- Ensure overlay listens to Combine publishers/delegates to stay in sync with manager state (console logs, active webview, visibility, enablement).
- Provide overlay auto-initialization similar to `InAppWebViewInspectorOverlayManager`, including navigator/context discovery, retry loop, and developer guidance when context unavailable.
- Handle lifecycle cleanup (dispose, reset) to remove overlays and release observers.

## Testing & Demo
- Write unit tests for history manager, localization lookup, and script utility transformations.
- Create integration tests or sample harness verifying console message capture, script execution, and overlay presentation with multiple `WKWebView`s.
- Ship an example iOS app demonstrating recommended integration pattern, including documentation of `WebViewInspector.navigatorKey` equivalent if needed.

## Documentation & Migration
- Document Swift API parallels to Flutter version, highlighting naming changes and usage steps.
- Provide migration guide for Flutter users adopting native Swift version, covering initialization, webview registration, and overlay controls.
- Outline future extensibility considerations (SwiftUI wrappers, persistence of history, etc.).
