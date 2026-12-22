//
//  WebViewInspectorScriptUtils.swift
//  WebViewInspector
//
//  JavaScript normalization, UTF-8 safe Base64 encoding, safe serialization,
//  and enhanced error diagnostics.
//

import Foundation

/// JavaScript execution utilities for handling different result types safely.
public enum WebViewInspectorScriptUtils {

    /// Ordered unsupported type patterns (more specific patterns like `querySelectorAll` must precede `querySelector`).
    public static let orderedUnsupportedTypePatterns: [(type: String, pattern: String)] = [
        ("NodeList", "querySelectorAll"),
        ("HTMLElement", "querySelector|getElementById|getElementsBy"),
        ("HTMLCollection", "getElementsBy|children"),
        ("DOMTokenList", "classList"),
        ("CSSStyleDeclaration", "style"),
        ("Function", "function"),
        ("Promise", "Promise|async|await")
    ]

    /// Common unsupported types and their detection regex patterns.
    public static let unsupportedTypePatterns: [String: String] = Dictionary(
        uniqueKeysWithValues: orderedUnsupportedTypePatterns
    )

    /// Helpful suggestions for common unsupported JavaScript return types.
    public static let typeSuggestions: [String: [String]] = [
        "NodeList": [
            "Use Array.from(document.querySelectorAll(\"selector\")).length to get count",
            "Use Array.from(document.querySelectorAll(\"selector\")).map(el => el.textContent) to get text contents",
            "Use Array.from(document.querySelectorAll(\"selector\")).map(el => ({tagName: el.tagName, textContent: el.textContent})) to get element info"
        ],
        "HTMLElement": [
            "Use element.textContent to get text content",
            "Use element.tagName to get tag name",
            "Use element.className to get CSS classes",
            "Use {tagName: element.tagName, textContent: element.textContent, className: element.className} to get element info"
        ],
        "HTMLCollection": [
            "Use Array.from(collection).length to get count",
            "Use Array.from(collection).map(el => el.textContent) to get text contents"
        ],
        "DOMTokenList": [
            "Use Array.from(element.classList) to get class names as array",
            "Use element.className to get classes as string"
        ],
        "CSSStyleDeclaration": [
            "Use getComputedStyle(element).propertyName to get specific style property",
            "Use element.style.cssText to get inline styles as text"
        ],
        "Function": [
            "Functions cannot be returned. Execute the function and return its result instead",
            "Use function.toString() to get function source code as string"
        ],
        "Promise": [
            "Use await or .then() to resolve Promise before returning",
            "Promises cannot be directly returned from evaluateJavaScript"
        ]
    ]

    /// Normalize Unicode smart quotes to standard ASCII quotes.
    public static func normalizeUnicodeQuotes(_ script: String) -> String {
        return script
            .replacingOccurrences(of: "\u{201C}", with: "\"") // left double quotation mark
            .replacingOccurrences(of: "\u{201D}", with: "\"") // right double quotation mark
            .replacingOccurrences(of: "\u{2018}", with: "'")  // left single quotation mark
            .replacingOccurrences(of: "\u{2019}", with: "'")  // right single quotation mark
    }

    /// Wrap a script in UTF-8 safe Base64 decoding and evaluation.
    public static func encodeScriptAsBase64Wrapper(_ script: String) -> String {
        let base64Script = Data(script.utf8).base64EncodedString()
        return """
        (function() {
            try {
                const __binary = atob("\(base64Script)");
                const __bytes = new Uint8Array(__binary.length);
                for (let i = 0; i < __binary.length; i++) {
                    __bytes[i] = __binary.charCodeAt(i);
                }
                const __decoded = typeof TextDecoder !== 'undefined'
                    ? new TextDecoder('utf-8').decode(__bytes)
                    : decodeURIComponent(escape(__binary));
                return eval(__decoded);
            } catch (e) {
                console.error('Script error:', e && e.message ? e.message : String(e));
                throw e;
            }
        })();
        """
    }

    /// Safely encodes a Swift string as a JavaScript string literal.
    public static func jsonStringLiteral(_ value: String) -> String {
        if let data = try? JSONEncoder().encode(value),
           let encoded = String(data: data, encoding: .utf8) {
            return encoded
                .replacingOccurrences(of: "\u{2028}", with: "\\u2028")
                .replacingOccurrences(of: "\u{2029}", with: "\\u2029")
        }
        let escaped = value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
            .replacingOccurrences(of: "\r", with: "\\r")
            .replacingOccurrences(of: "\u{2028}", with: "\\u2028")
            .replacingOccurrences(of: "\u{2029}", with: "\\u2029")
        return "\"\(escaped)\""
    }

    /// Detect potential unsupported type from script content.
    public static func detectUnsupportedType(_ script: String) -> String? {
        let range = NSRange(script.startIndex..<script.endIndex, in: script)
        for entry in orderedUnsupportedTypePatterns {
            if let regex = try? NSRegularExpression(pattern: entry.pattern, options: [.caseInsensitive]),
               regex.firstMatch(in: script, options: [], range: range) != nil {
                return entry.type
            }
        }
        return nil
    }

    /// Get suggestions for handling an unsupported type.
    public static func getSuggestions(for unsupportedType: String?) -> [String] {
        guard let unsupportedType = unsupportedType else { return [] }
        return typeSuggestions[unsupportedType] ?? []
    }

    /// Create enhanced error message with helpful suggestions.
    public static func createEnhancedErrorMessage(originalError: String, script: String) -> String {
        let unsupportedType = detectUnsupportedType(script)
        let suggestions = getSuggestions(for: unsupportedType)

        var lines: [String] = [
            "❌ JavaScript Execution Error",
            "Original: \(originalError)"
        ]

        if let unsupportedType = unsupportedType {
            lines.append("")
            lines.append("💡 Detected Issue: \(unsupportedType) cannot be serialized to Swift")
            lines.append("")
            lines.append("🔧 Try these alternatives:")
            for (index, suggestion) in suggestions.enumerated() {
                lines.append("\(index + 1). \(suggestion)")
            }
        } else if originalError.lowercased().contains("unsupported type") {
            lines.append("")
            lines.append("💡 This happens when JavaScript returns objects that cannot be converted to Swift types")
            lines.append("")
            lines.append("🔧 General solutions:")
            lines.append("1. Convert objects to JSON: JSON.stringify(yourObject)")
            lines.append("2. Extract specific properties: {prop1: obj.prop1, prop2: obj.prop2}")
            lines.append("3. Convert to primitive types: obj.toString() or obj.valueOf()")
        }

        return lines.joined(separator: "\n")
    }

    /// Wrap script to handle DOM objects, multi-statement scripts, object literals,
    /// top-level `return`, and circular references safely.
    public static func wrapScriptForSafeSerialization(_ script: String) -> String {
        let trimmed = script.trimmingCharacters(in: .whitespacesAndNewlines)

        // Direct document.querySelectorAll(...)
        if matches(trimmed, pattern: #"^document\.querySelectorAll\s*\([^)]+\)\s*;?$"#) {
            let expr = stripTrailingSemicolon(trimmed)
            return """
            (function() {
                try {
                    const nodeList = \(expr);
                    return Array.from(nodeList).map(el => ({
                        tagName: el.tagName,
                        textContent: (el.textContent || '').trim(),
                        className: typeof el.className === 'string' ? el.className : '',
                        id: el.id || '',
                        outerHTML: (el.outerHTML || '').substring(0, 200)
                    }));
                } catch (e) {
                    return { error: e && e.message ? e.message : String(e), type: 'EXECUTION_ERROR' };
                }
            })()
            """
        }

        // Direct document.querySelector(...) or document.getElementById(...)
        if matches(trimmed, pattern: #"^(?:document\.querySelector\s*\([^)]+\)|document\.getElementById\s*\([^)]+\))\s*;?$"#) {
            let expr = stripTrailingSemicolon(trimmed)
            return """
            (function() {
                try {
                    const element = \(expr);
                    if (!element) {
                        return null;
                    }
                    return {
                        type: 'DOM_ELEMENT',
                        tagName: element.tagName,
                        textContent: (element.textContent || '').trim(),
                        className: typeof element.className === 'string' ? element.className : '',
                        id: element.id || '',
                        outerHTML: (element.outerHTML || '').substring(0, 200)
                    };
                } catch (e) {
                    return { error: e && e.message ? e.message : String(e), type: 'EXECUTION_ERROR' };
                }
            })()
            """
        }

        // Direct <expr>.classList
        if matches(trimmed, pattern: #"^[A-Za-z0-9_$.()"\'\[\]]+\.classList\s*;?$"#) {
            let expr = stripTrailingSemicolon(trimmed)
            return """
            (function() {
                try {
                    const classList = \(expr);
                    return Array.from(classList);
                } catch (e) {
                    return { error: e && e.message ? e.message : String(e), type: 'EXECUTION_ERROR' };
                }
            })()
            """
        }

        let trimmedBody = stripTrailingSemicolon(trimmed)
        let isSimpleExpression = !looksLikeMultiStatement(trimmedBody)
        let hasTopLevelReturn = matches(trimmed, pattern: #"\breturn\b"#)
        let encodedScript = jsonStringLiteral(trimmed)

        let executionBlock: String
        if isSimpleExpression {
            // CSP-safe direct expression evaluation (works even when page CSP blocks 'unsafe-eval')
            executionBlock = """
                const __result = (
                \(trimmedBody)
                );
                return __serialize(__result);
            """
        } else if hasTopLevelReturn {
            // CSP-safe IIFE evaluation for scripts with top-level `return`
            executionBlock = """
                const __result = (function() {
                \(trimmed)
                })();
                return __serialize(__result);
            """
        } else {
            // Multi-statement fallback: try indirect eval first, fall back to CSP-safe IIFE on EvalError
            executionBlock = """
                const __source = \(encodedScript);
                let __result;
                try {
                    __result = (0, eval)(__source);
                } catch (__stmtErr) {
                    if (__stmtErr && (__stmtErr.name === 'EvalError' || /unsafe-eval|Content Security Policy/i.test(String(__stmtErr)))) {
                        __result = (function() {
                        \(trimmed)
                        })();
                    } else if (__stmtErr instanceof SyntaxError && /\\breturn\\b/.test(__source)) {
                        __result = (new Function(__source))();
                    } else {
                        throw __stmtErr;
                    }
                }
                return __serialize(__result);
            """
        }

        return """
        (function() {
            const __serialize = function(value, seen) {
                if (value === undefined) {
                    return '(undefined)';
                }
                if (value === null) {
                    return null;
                }
                const valueType = typeof value;
                if (valueType === 'bigint') {
                    return value.toString() + 'n';
                }
                if (valueType === 'symbol') {
                    return value.toString();
                }
                if (valueType === 'function') {
                    return {
                        type: 'FUNCTION',
                        name: value.name || 'anonymous',
                        source: value.toString().substring(0, 100) + '...'
                    };
                }
                if (valueType !== 'object') {
                    return value;
                }
                if ((typeof Node !== 'undefined' && value instanceof Node) || value.nodeType) {
                    return {
                        type: 'DOM_ELEMENT',
                        tagName: value.tagName || value.nodeName || 'unknown',
                        textContent: (value.textContent || '').trim(),
                        className: typeof value.className === 'string' ? value.className : '',
                        id: value.id || ''
                    };
                }
                if ((typeof NodeList !== 'undefined' && value instanceof NodeList) ||
                    (typeof HTMLCollection !== 'undefined' && value instanceof HTMLCollection)) {
                    return {
                        type: 'NODE_COLLECTION',
                        length: value.length,
                        items: Array.from(value).slice(0, 5).map(function(el) {
                            return {
                                tagName: el.tagName || el.nodeName || 'unknown',
                                textContent: (el.textContent || '').trim(),
                                className: typeof el.className === 'string' ? el.className : '',
                                id: el.id || ''
                            };
                        })
                    };
                }
                if (typeof DOMTokenList !== 'undefined' && value instanceof DOMTokenList) {
                    return Array.from(value);
                }
                if (typeof CSSStyleDeclaration !== 'undefined' && value instanceof CSSStyleDeclaration) {
                    return value.cssText || '';
                }
                if (value instanceof Error) {
                    return {
                        type: 'EXECUTION_ERROR',
                        error: value.message || String(value)
                    };
                }
                seen = seen || new WeakSet();
                if (seen.has(value)) {
                    return '[Circular]';
                }
                seen.add(value);
                try {
                    if (Array.isArray(value)) {
                        return value.map(function(item) { return __serialize(item, seen); });
                    }
                    const out = {};
                    const keys = Object.keys(value);
                    const limit = Math.min(keys.length, 50);
                    for (let i = 0; i < limit; i++) {
                        const k = keys[i];
                        try {
                            out[k] = __serialize(value[k], seen);
                        } catch (_) {
                            out[k] = '[Unreadable]';
                        }
                    }
                    if (keys.length > 50) {
                        out['...'] = '(' + (keys.length - 50) + ' more keys)';
                    }
                    return out;
                } catch (_) {
                    return String(value);
                }
            };

            try {
        \(executionBlock)
            } catch (e) {
                return {
                    error: e && e.message ? e.message : String(e),
                    type: 'EXECUTION_ERROR'
                };
            }
        })()
        """
    }

    /// Formats a serialized JavaScript evaluation result into a human-readable string.
    public static func formatEvaluationResult(_ result: Any?) -> String {
        guard let result = result, !(result is NSNull) else {
            return "null"
        }

        if let dict = result as? [String: Any] {
            if let type = dict["type"] as? String {
                switch type {
                case "DOM_ELEMENT":
                    let tagName = dict["tagName"] as? String ?? "unknown"
                    let id = dict["id"] as? String ?? ""
                    let className = dict["className"] as? String ?? ""
                    let textContent = dict["textContent"] as? String ?? ""
                    let idPart = id.isEmpty ? "" : " id=\"\(id)\""
                    let classPart = className.isEmpty ? "" : " class=\"\(className)\""
                    return "DOM Element: <\(tagName)>\(idPart)\(classPart) textContent: \"\(textContent)\""

                case "NODE_COLLECTION":
                    let length = dict["length"] as? Int ?? 0
                    let items = dict["items"] as? [[String: Any]] ?? []
                    let descriptions = items.map(formatElementSummary)
                    return "NodeList (\(length) items): \(descriptions.joined(separator: ", "))"

                case "FUNCTION":
                    let name = dict["name"] as? String ?? "anonymous"
                    let source = dict["source"] as? String ?? ""
                    return "Function: \(name)() { \(source) }"

                default:
                    return encodeJSON(dict) ?? String(describing: dict)
                }
            }
            return encodeJSON(dict) ?? String(describing: dict)
        }

        if let array = result as? [Any] {
            if let elements = result as? [[String: Any]],
               !elements.isEmpty,
               elements.first?["tagName"] != nil {
                let descriptions = elements.map(formatElementSummary)
                return "Elements (\(elements.count)): \(descriptions.joined(separator: ", "))"
            }
            return encodeJSON(array) ?? String(describing: array)
        }

        if let string = result as? String {
            return string
        }

        if let number = result as? NSNumber {
            if CFGetTypeID(number) == CFBooleanGetTypeID() {
                return number.boolValue ? "true" : "false"
            }
            return number.stringValue
        }

        return String(describing: result)
    }

    // MARK: - Helpers

    private static func formatElementSummary(_ item: [String: Any]) -> String {
        let tag = item["tagName"] as? String ?? "unknown"
        let id = item["id"] as? String ?? ""
        let className = item["className"] as? String ?? ""
        let textContent = item["textContent"] as? String ?? ""

        var desc = "<\(tag)"
        if !id.isEmpty { desc += " id=\"\(id)\"" }
        if !className.isEmpty { desc += " class=\"\(className)\"" }
        desc += ">"
        if !textContent.isEmpty { desc += " \"\(textContent)\"" }
        return desc
    }

    private static func encodeJSON(_ object: Any) -> String? {
        guard JSONSerialization.isValidJSONObject(object),
              let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]),
              let string = String(data: data, encoding: .utf8) else {
            return nil
        }
        return string
    }

    private static func matches(_ text: String, pattern: String) -> Bool {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else {
            return false
        }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.firstMatch(in: text, options: [], range: range) != nil
    }

    private static func looksLikeMultiStatement(_ script: String) -> Bool {
        let statementPrefixPattern = #"^(?:const|let|var|if|for|while|do|switch|try|throw|return|class|import|export)\b"#
        if matches(script, pattern: statementPrefixPattern) {
            return true
        }
        if script.contains("\n") || script.contains(";") {
            return true
        }
        return false
    }

    private static func stripTrailingSemicolon(_ text: String) -> String {
        var result = text
        while result.hasSuffix(" ") || result.hasSuffix("\t") || result.hasSuffix("\n") {
            result.removeLast()
        }
        if result.hasSuffix(";") {
            result.removeLast()
        }
        return result
    }
}
