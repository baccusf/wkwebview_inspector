//
//  WebViewInspectorImpl+Network.swift
//  WebViewInspector
//
//  Opt-in fetch/XHR network monitoring state and lifecycle for WebViewInspectorImpl.
//

import Foundation
import WebKit

extension WebViewInspectorImpl {

    public func addNetworkLog(_ log: WebViewInspectorNetworkLog) {
        var snapshot: [WebViewInspectorNetworkLog] = []
        var callback: ((WebViewInspectorNetworkLog) -> Void)?

        withStateLock {
            networkLogs.insert(log, at: 0)
            if networkLogs.count > _config.maxNetworkLogCount {
                networkLogs.removeLast(networkLogs.count - _config.maxNetworkLogCount)
            }
            snapshot = networkLogs
            callback = _config.onNetworkLog
        }

        networkLogsSubject.send(snapshot)
        delegate?.inspectorDidUpdateNetworkLogs(snapshot)
        callback?(log)
    }

    public func clearNetworkLogs() {
        let snapshot: [WebViewInspectorNetworkLog] = withStateLock {
            networkLogs.removeAll()
            return networkLogs
        }
        networkLogsSubject.send(snapshot)
        delegate?.inspectorDidUpdateNetworkLogs(snapshot)
    }

    public func getNetworkLogs() -> [WebViewInspectorNetworkLog] {
        return withStateLock { networkLogs }
    }

    public func isNetworkMonitoringEnabled(for webViewId: String) -> Bool {
        guard !webViewId.isEmpty else { return false }
        return withStateLock { networkEnabledWebViews.contains(webViewId) }
    }

    @discardableResult
    public func enableNetworkMonitoring(for webViewId: String) async -> Bool {
        let resolution: (exists: Bool, wkWebView: WKWebView?) = withStateLock {
            guard let instance = registeredWebViews[webViewId] else {
                return (false, nil)
            }
            networkPausedWebViews.remove(webViewId)
            networkEnabledWebViews.insert(webViewId)
            return (true, instance.wkWebView)
        }
        guard resolution.exists else { return false }

        guard let wkWebView = resolution.wkWebView else {
            return true
        }

        return await WebViewInspectorNetworkService.installHook(
            webViewId: webViewId,
            webView: wkWebView,
            onLog: { [weak self] log in
                self?.addNetworkLog(log)
            }
        )
    }

    @discardableResult
    public func disableNetworkMonitoring(for webViewId: String) async -> Bool {
        let result: (exists: Bool, wkWebView: WKWebView?) = withStateLock {
            networkEnabledWebViews.remove(webViewId)
            preparedNetworkWebViews.remove(webViewId)
            if !webViewId.isEmpty {
                networkPausedWebViews.insert(webViewId)
            }
            return (registeredWebViews[webViewId] != nil, registeredWebViews[webViewId]?.wkWebView)
        }

        guard let wkWebView = result.wkWebView else {
            return result.exists
        }

        return await WebViewInspectorNetworkService.uninstallHook(webView: wkWebView)
    }

    public func setNetworkAutoStart(_ enabled: Bool) {
        let changed: Bool = withStateLock {
            guard _isNetworkAutoStartEnabled != enabled else { return false }
            _isNetworkAutoStartEnabled = enabled
            if enabled {
                networkPausedWebViews.removeAll()
            }
            return true
        }
        guard changed else { return }
        networkAutoStartSubject.send(enabled)
    }
}
