//
//  WebViewInspectorScriptHistory.swift
//  WebViewInspector
//
//  Script history management and persistence
//

import Foundation

// MARK: - Script History Model

/// Script history entry model
public struct WebViewInspectorScriptHistory {
    public let script: String
    public var usageCount: Int
    public let timestamp: Date

    public init(script: String, usageCount: Int = 1, timestamp: Date = Date()) {
        self.script = script
        self.usageCount = usageCount
        self.timestamp = timestamp
    }

    /// Truncated script for display (max 50 characters)
    public func truncatedScript() -> String {
        if script.count <= 50 {
            return script
        }
        return String(script.prefix(50)) + "..."
    }

    /// Time ago string for display
    public var timeAgoString: String {
        let interval = Date().timeIntervalSince(timestamp)
        let minutes = Int(interval / 60)
        let hours = Int(interval / 3600)
        let days = Int(interval / 86400)

        if days > 0 {
            return "\(days)d ago"
        } else if hours > 0 {
            return "\(hours)h ago"
        } else if minutes > 0 {
            return "\(minutes)m ago"
        } else {
            return "Just now"
        }
    }
}

// MARK: - Script History Manager

/// Manager for script history persistence and operations
public class WebViewInspectorScriptHistoryManager {
    private let userDefaults = UserDefaults.standard
    private let historyKey = "WebViewInspectorScriptHistory"

    public init() {}

    /// Get all script history sorted by usage count (descending)
    public func getHistory() -> [WebViewInspectorScriptHistory] {
        guard let data = userDefaults.data(forKey: historyKey),
              let histories = try? JSONDecoder().decode([ScriptHistoryData].self, from: data) else {
            return []
        }

        return histories.map { data in
            WebViewInspectorScriptHistory(
                script: data.script,
                usageCount: data.usageCount,
                timestamp: data.timestamp
            )
        }.sorted { $0.usageCount > $1.usageCount }
    }

    /// Add or update script in history
    public func addScript(_ script: String) {
        var histories = getHistory()

        // Check if script already exists
        if let index = histories.firstIndex(where: { $0.script == script }) {
            // Update usage count
            histories[index] = WebViewInspectorScriptHistory(
                script: script,
                usageCount: histories[index].usageCount + 1,
                timestamp: Date()
            )
        } else {
            // Add new script
            histories.append(WebViewInspectorScriptHistory(script: script))
        }

        // Limit history size
        if histories.count > WebViewInspectorConstants.maxHistoryCount {
            histories = Array(histories.sorted { $0.usageCount > $1.usageCount }.prefix(WebViewInspectorConstants.maxHistoryCount))
        }

        saveHistory(histories)
    }

    /// Remove script from history
    public func removeScript(_ script: String) {
        let histories = getHistory().filter { $0.script != script }
        saveHistory(histories)
    }

    /// Clear all script history
    public func clearHistory() {
        userDefaults.removeObject(forKey: historyKey)
    }

    /// Search scripts containing the query
    public func searchScripts(_ query: String) -> [WebViewInspectorScriptHistory] {
        return getHistory().filter { $0.script.localizedCaseInsensitiveContains(query) }
    }

    // MARK: - Private Methods

    private func saveHistory(_ histories: [WebViewInspectorScriptHistory]) {
        let data = histories.map { history in
            ScriptHistoryData(
                script: history.script,
                usageCount: history.usageCount,
                timestamp: history.timestamp
            )
        }

        if let encoded = try? JSONEncoder().encode(data) {
            userDefaults.set(encoded, forKey: historyKey)
        }
    }
}

// MARK: - Script History Controller

/// Controller for script history UI operations
public class WebViewInspectorScriptHistoryController {
    private let manager = WebViewInspectorScriptHistoryManager()

    public init() {}

    /// Get formatted history for display
    public func getFormattedHistory() -> [(title: String, metadata: String, script: String)] {
        return manager.getHistory().map { history in
            let title = history.truncatedScript()
            let metadata = "(\(history.usageCount)x, \(history.timeAgoString))"
            return (title: title, metadata: metadata, script: history.script)
        }
    }

    /// Add script to history
    public func addScript(_ script: String) {
        manager.addScript(script)
    }

    /// Remove script from history
    public func removeScript(_ script: String) {
        manager.removeScript(script)
    }

    /// Clear all history
    public func clearHistory() {
        manager.clearHistory()
    }

    /// Search scripts
    public func searchScripts(_ query: String) -> [(display: String, script: String)] {
        return manager.searchScripts(query).map { history in
            let display = "\(history.truncatedScript()) (\(history.usageCount)x, \(history.timeAgoString))"
            return (display: display, script: history.script)
        }
    }
}

// MARK: - Internal Data Model

private struct ScriptHistoryData: Codable {
    let script: String
    let usageCount: Int
    let timestamp: Date
}
