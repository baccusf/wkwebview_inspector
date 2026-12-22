//
//  WebViewInspectorScriptHistory.swift
//  WebViewInspector
//
//  Script history management with in-memory caching, configurable limits,
//  default snippets, and optional UserDefaults persistence.
//

import Foundation

// MARK: - Script History Model

/// Script history entry model.
public struct WebViewInspectorScriptHistory: Equatable, Sendable {
    public let script: String
    public var usageCount: Int
    public let timestamp: Date

    public init(script: String, usageCount: Int = 1, timestamp: Date = Date()) {
        self.script = script
        self.usageCount = usageCount
        self.timestamp = timestamp
    }

    /// Truncated script for display (max 50 characters).
    public func truncatedScript(maxLength: Int = 50) -> String {
        if script.count <= maxLength {
            return script
        }
        return String(script.prefix(maxLength)) + "..."
    }

    /// Time ago string for display (English default).
    public var timeAgoString: String {
        return timeAgoString(localizations: .english)
    }

    /// Localized relative time string.
    public func timeAgoString(
        localizations: WebViewInspectorLocalizations,
        now: Date = Date()
    ) -> String {
        return localizations.formatTimeAgo(timestamp, now: now)
    }
}

// MARK: - Script History Manager

/// Manager for script history operations with configurable cap and persistence.
public final class WebViewInspectorScriptHistoryManager: @unchecked Sendable {

    /// Pre-loaded frequently used JavaScript snippets.
    public static let defaultSnippets: [String] = [
        "console.log(\"Hello World\");",
        "document.title",
        "document.body.innerHTML",
        "window.location.href",
        "document.cookie",
        "localStorage.getItem(\"key\")",
        "sessionStorage.getItem(\"key\")",
        "document.querySelector(\"selector\")",
        "document.querySelectorAll(\"selector\")",
        "window.innerWidth + \"x\" + window.innerHeight",
        "navigator.userAgent",
        "document.readyState",
        "Object.keys(window)",
        "document.getElementsByTagName(\"*\").length",
        "performance.now()"
    ]

    public var maxHistoryCount: Int {
        didSet {
            maxHistoryCount = max(1, maxHistoryCount)
            trimAndPersistIfNeeded()
        }
    }

    private let userDefaults: UserDefaults
    private let historyKey: String
    private let persistToUserDefaults: Bool
    private var cachedHistory: [WebViewInspectorScriptHistory]?

    public init(
        maxHistoryCount: Int = WebViewInspectorConstants.maxHistoryCount,
        includeDefaultSnippets: Bool = false,
        persistToUserDefaults: Bool = true,
        userDefaults: UserDefaults = .standard,
        historyKey: String = "WebViewInspectorScriptHistory"
    ) {
        self.maxHistoryCount = max(1, maxHistoryCount)
        self.persistToUserDefaults = persistToUserDefaults
        self.userDefaults = userDefaults
        self.historyKey = historyKey

        if includeDefaultSnippets && loadFromStorage().isEmpty {
            seedDefaultSnippets()
        }
    }

    /// Populate default snippets if the history is empty.
    public func seedDefaultSnippets() {
        let now = Date()
        var seeded: [WebViewInspectorScriptHistory] = []
        for (index, snippet) in Self.defaultSnippets.enumerated() {
            seeded.append(
                WebViewInspectorScriptHistory(
                    script: snippet,
                    usageCount: max(1, Self.defaultSnippets.count - index),
                    timestamp: now.addingTimeInterval(TimeInterval(-index * 60))
                )
            )
        }
        let trimmed = Array(sortHistory(seeded).prefix(maxHistoryCount))
        cachedHistory = trimmed
        if persistToUserDefaults {
            saveHistory(trimmed)
        }
    }

    /// Get all script history sorted by usage count (descending) then recency.
    public func getHistory() -> [WebViewInspectorScriptHistory] {
        if let cached = cachedHistory {
            return cached
        }
        let loaded = sortHistory(loadFromStorage())
        let trimmed = Array(loaded.prefix(maxHistoryCount))
        cachedHistory = trimmed
        return trimmed
    }

    /// Add or update script in history.
    public func addScript(_ script: String) {
        let trimmedScript = script.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedScript.isEmpty else { return }

        var histories = getHistory()
        if let index = histories.firstIndex(where: { $0.script == trimmedScript }) {
            histories[index] = WebViewInspectorScriptHistory(
                script: trimmedScript,
                usageCount: histories[index].usageCount + 1,
                timestamp: Date()
            )
        } else {
            histories.append(WebViewInspectorScriptHistory(script: trimmedScript))
        }

        histories = Array(sortHistory(histories).prefix(maxHistoryCount))
        cachedHistory = histories
        if persistToUserDefaults {
            saveHistory(histories)
        }
    }

    /// Remove script from history.
    public func removeScript(_ script: String) {
        let histories = getHistory().filter { $0.script != script }
        cachedHistory = histories
        if persistToUserDefaults {
            saveHistory(histories)
        }
    }

    /// Clear all script history.
    public func clearHistory() {
        cachedHistory = []
        if persistToUserDefaults {
            userDefaults.removeObject(forKey: historyKey)
        }
    }

    /// Search scripts containing the query.
    public func searchScripts(_ query: String) -> [WebViewInspectorScriptHistory] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return getHistory() }
        return getHistory().filter { $0.script.localizedCaseInsensitiveContains(trimmed) }
    }

    // MARK: - Private Methods

    private func trimAndPersistIfNeeded() {
        var histories = getHistory()
        if histories.count > maxHistoryCount {
            histories = Array(histories.prefix(maxHistoryCount))
            cachedHistory = histories
            if persistToUserDefaults {
                saveHistory(histories)
            }
        }
    }

    private func sortHistory(_ list: [WebViewInspectorScriptHistory]) -> [WebViewInspectorScriptHistory] {
        return list.sorted { lhs, rhs in
            if lhs.usageCount != rhs.usageCount {
                return lhs.usageCount > rhs.usageCount
            }
            return lhs.timestamp > rhs.timestamp
        }
    }

    private func loadFromStorage() -> [WebViewInspectorScriptHistory] {
        guard persistToUserDefaults,
              let data = userDefaults.data(forKey: historyKey),
              let histories = try? JSONDecoder().decode([ScriptHistoryData].self, from: data) else {
            return []
        }
        return histories.map {
            WebViewInspectorScriptHistory(
                script: $0.script,
                usageCount: $0.usageCount,
                timestamp: $0.timestamp
            )
        }
    }

    private func saveHistory(_ histories: [WebViewInspectorScriptHistory]) {
        let data = histories.map {
            ScriptHistoryData(
                script: $0.script,
                usageCount: $0.usageCount,
                timestamp: $0.timestamp
            )
        }
        if let encoded = try? JSONEncoder().encode(data) {
            userDefaults.set(encoded, forKey: historyKey)
        }
    }
}

// MARK: - Script History Controller

/// Controller for script history UI operations.
public final class WebViewInspectorScriptHistoryController: @unchecked Sendable {
    private let manager: WebViewInspectorScriptHistoryManager

    public init(manager: WebViewInspectorScriptHistoryManager = WebViewInspectorScriptHistoryManager()) {
        self.manager = manager
    }

    /// Get formatted history for display.
    public func getFormattedHistory(
        localizations: WebViewInspectorLocalizations = .english
    ) -> [(title: String, metadata: String, script: String)] {
        return manager.getHistory().map { history in
            let title = history.truncatedScript()
            let count = localizations.formatUsageCount(history.usageCount)
            let time = history.timeAgoString(localizations: localizations)
            let metadata = "(\(count), \(time))"
            return (title: title, metadata: metadata, script: history.script)
        }
    }

    /// Add script to history.
    public func addScript(_ script: String) {
        manager.addScript(script)
    }

    /// Remove script from history.
    public func removeScript(_ script: String) {
        manager.removeScript(script)
    }

    /// Clear all history.
    public func clearHistory() {
        manager.clearHistory()
    }

    /// Search scripts.
    public func searchScripts(
        _ query: String,
        localizations: WebViewInspectorLocalizations = .english
    ) -> [(display: String, script: String)] {
        return manager.searchScripts(query).map { history in
            let count = localizations.formatUsageCount(history.usageCount)
            let time = history.timeAgoString(localizations: localizations)
            let display = "\(history.truncatedScript()) (\(count), \(time))"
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
