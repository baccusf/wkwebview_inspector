//
//  WebViewInspectorGestureTrigger.swift
//  WebViewInspector
//
//  Hidden multi-tap trigger (default: 5 taps within 2s) attachable to any UIView
//  without wrapping WKWebView.
//

import Foundation

/// Platform-independent rolling-window multi-tap detector for deterministic testing and UI binding.
public final class WebViewInspectorTapTriggerDetector: @unchecked Sendable {
    public let tapCount: Int
    public let window: TimeInterval
    public var enabled: Bool
    public var onTriggered: () -> Void
    private let nowProvider: () -> Date
    private var tapTimestamps: [Date] = []

    public init(
        tapCount: Int = 5,
        window: TimeInterval = 2.0,
        enabled: Bool = true,
        now: @escaping () -> Date = Date.init,
        onTriggered: @escaping () -> Void = { WebViewInspector.toggle() }
    ) {
        self.tapCount = max(1, tapCount)
        self.window = max(0.1, window)
        self.enabled = enabled
        self.nowProvider = now
        self.onTriggered = onTriggered
    }

    /// Registers a single tap and returns `true` when the trigger fires.
    @discardableResult
    public func registerTap() -> Bool {
        guard enabled else { return false }

        let current = nowProvider()
        let cutoff = current.addingTimeInterval(-window)
        tapTimestamps.removeAll { $0 < cutoff }
        tapTimestamps.append(current)

        if tapTimestamps.count >= tapCount {
            tapTimestamps.removeAll()
            onTriggered()
            return true
        }
        return false
    }

    public func reset() {
        tapTimestamps.removeAll()
    }
}

#if canImport(UIKit)
import ObjectiveC
import UIKit

/// UIKit gesture recognizer helper that triggers `WebViewInspector.toggle()` after rapid taps.
@MainActor
public final class WebViewInspectorGestureTrigger: NSObject {
    public let detector: WebViewInspectorTapTriggerDetector
    public let gestureRecognizer: UITapGestureRecognizer

    public init(
        tapCount: Int = 5,
        window: TimeInterval = 2.0,
        enabled: Bool = true,
        onTriggered: @escaping () -> Void = { WebViewInspector.toggle() }
    ) {
        self.detector = WebViewInspectorTapTriggerDetector(
            tapCount: tapCount,
            window: window,
            enabled: enabled,
            onTriggered: onTriggered
        )
        self.gestureRecognizer = UITapGestureRecognizer()
        super.init()
        gestureRecognizer.cancelsTouchesInView = false
        gestureRecognizer.addTarget(self, action: #selector(handleTap))
    }

    @objc private func handleTap() {
        detector.registerTap()
    }
}

private nonisolated(unsafe) var gestureTriggerAssociationKey: UInt8 = 0

public extension UIView {

    /// Attaches a hidden multi-tap trigger (default: 5 rapid taps within 2s) to any small UI element
    /// (app logo, version label, navigation title) without wrapping `WKWebView`.
    ///
    /// When `enabled` is `false` (e.g. release builds), does nothing and incurs zero overhead.
    @discardableResult
    func addWebViewInspectorTapTrigger(
        tapCount: Int = 5,
        window: TimeInterval = 2.0,
        enabled: Bool = true,
        onTriggered: @escaping () -> Void = { WebViewInspector.toggle() }
    ) -> WebViewInspectorGestureTrigger? {
        guard enabled else { return nil }
        isUserInteractionEnabled = true
        let trigger = WebViewInspectorGestureTrigger(
            tapCount: tapCount,
            window: window,
            enabled: enabled,
            onTriggered: onTriggered
        )
        addGestureRecognizer(trigger.gestureRecognizer)
        objc_setAssociatedObject(self, &gestureTriggerAssociationKey, trigger, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return trigger
    }
}
#endif
