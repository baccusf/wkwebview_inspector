# WebView Inspector 🔍

[![Swift](https://img.shields.io/badge/Swift-5.7+%20%7C%206%20Ready-orange.svg)](https://swift.org)
[![Platform](https://img.shields.io/badge/Platform-iOS%2015%2B%20%7C%20macOS%2012%2B-blue.svg)](https://developer.apple.com)
[![SPM Compatible](https://img.shields.io/badge/SPM-Compatible-brightgreen.svg)](https://swift.org/package-manager)
[![CocoaPods Compatible](https://img.shields.io/badge/CocoaPods-Compatible-green.svg)](https://cocoapods.org)
[![Version](https://img.shields.io/badge/Version-1.0.0-blue.svg)](https://github.com/baccusf/wkwebview_inspector/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Built with Claude](https://img.shields.io/badge/Built%20with-Claude-5A67D8.svg)](https://claude.ai)
[![Built with Codex](https://img.shields.io/badge/Built%20with-Codex-10a37f.svg)](https://openai.com/codex)

**他の言語で読む**: [English](README.md) | [한국어](README_ko.md) | **日本語**

---

### 🎯 iOS `WKWebView` 向けモダン・インアプリ DevTools スイート

**WebView Inspector** は、外部依存ゼロの純粋な Swift/UIKit (+ SwiftUI) 製 `WKWebView` デバッグスイートです。**4タブ DevTools インターフェース**（`コンソール`・`ネットワーク`・`ストレージ`・`情報`）、折りたたみ可能な JSON ツリービューア、WebView 開始時から収集可能なネットワークモニター（POSIX cURL コピー対応）、`WKHTTPCookieStore` による `HttpOnly` Cookie 検査、8言語ローカライズ、ダーク/ライト/システムテーマをフローティングオーバーレイまたは埋め込みパネルとして提供します。

---

## ✨ 主な機能

### 💻 **リッチコンソール & キャッシュ付き JSON ツリービューア**
- **リアルタイムコンソール監視**: `console.log` / `warn` / `error` / `info` / `debug` を WebView ごとに正確に取得（循環参照安全なシリアライズ対応）。
- **フィルター・検索・ブックマーク・コピー**: レベルフィルターチップ、キーワード検索、ブックマーク、ワンタップコピー。
- **JSON ツリー (`WebViewInspectorJsonTreeView`)**: シンタックスハイライト、`ツリー`/`Raw` 切替、`path: value` コピー、`NSCache` による高速キャッシュ、10KB 超ペイロードのオンデマンド `JSONを展開`。
- **強化された JS 実行エンジン (`WebViewInspectorScriptUtils`)**: UTF-8 安全な Base64 デコード（日本語・韓国語・絵文字対応）、複数行・オブジェクトリテラル・トップレベル `return`、DOM / 循環参照の安全なシリアライズ。

### 🌐 **ネットワークモニター (`fetch` / `XHR`) — Opt-in & WebView 開始時収集**
- **オーバーレイ表示前からの自動収集**:
  - グローバル設定（`enableNetworkMonitoring: true`）、WebView 登録時パラメーター（`registerInspector(..., enableNetworkMonitoring: true)`）、または生成前フック（`WebViewInspector.prepare(configuration, webViewId:enableNetworkMonitoring:)`）により初回ロード 0ms から収集可能。
- **ワンタップ開始 / 停止 & 自動開始トグル**: 停止時は元の `fetch`/`XHR` を復元し、既存ログとホストアプリの `WKUserScript` を保持。
- **フィルター & cURL コピー**: メソッド / `ERR` / `SLOW` フィルター、エラーサマリーバナー、JSON ツリー詳細表示、ワンクリック **cURL コピー**。

### 🗄️ **ストレージ & Cookie (`WKHTTPCookieStore` + `document.cookie`)**
- `localStorage`、`sessionStorage`、`Cookies` の検索・コピー・追加・編集・削除・全削除に対応。
- **ネイティブ `HttpOnly` / `Secure` Cookie 対応**: `WKHTTPCookieStore` との統合により JS から参照できない `HttpOnly` Cookie も確認・削除可能。JSON 値はインラインツリーで展開表示。

### 🧭 **ナビゲーション & ページ情報**
- 戻る / 進む / 再読み込み、自動 `https://` 補完 URL バー、タップでコピー可能な診断カード（タイトル・URL・読み込み状態・ビューポート/DPR・DOM ノード数・読み込み時間・User Agent）。

### ⚡ **Zero-Wrapper DX・エントリートリガー・埋め込みパネル**
- `WKWebView.registerInspector(id:url:observeURL:enableNetworkMonitoring:)`（弱参照 `NSMapTable` + 自動 ID + `observeURL` KVO 制御）。
- 隠し 5 タップトリガー（`UIView.addWebViewInspectorTapTrigger`）、エッジスナップ付きフローティングボタン（`WebViewInspector.showFloatingButton()`）。
- iOS 15+ ボトムシート（`WebViewInspectorPanelViewController.presentSheet(from:)`）、UIKit（`WebViewInspectorPanelView`）、SwiftUI（`WebViewInspectorPanel`）埋め込み対応。

---

## 📸 スクリーンショット

<table>
  <tr>
    <td align="center"><img src="screenshots/ios_console_dark.png" width="210" alt="Console Tab (Dark)"><br><sub><b>コンソール (Dark)</b><br>JSON ツリー · フィルター · フローティングボタン</sub></td>
    <td align="center"><img src="screenshots/ios_network_dark.png" width="210" alt="Network Tab"><br><sub><b>ネットワーク</b><br>監視中 · 停止/自動開始 · SLOW · cURL</sub></td>
    <td align="center"><img src="screenshots/ios_storage_dark.png" width="210" alt="Storage & Cookies Tab"><br><sub><b>ストレージ &amp; Cookie</b><br>localStorage JSON · WKHTTPCookieStore</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/ios_info_dark.png" width="210" alt="Info Tab"><br><sub><b>ナビゲーション &amp; ページ情報</b><br>URL バー · ビューポート / DOM / 読み込み時間</sub></td>
    <td align="center"><img src="screenshots/ios_console_light.png" width="210" alt="Light Theme"><br><sub><b>ライトテーマ</b><br>高コントラストライト / システムテーマ</sub></td>
    <td></td>
  </tr>
</table>

---

## 📦 インストール

### Swift Package Manager

```swift
dependencies: [
    .package(url: "https://github.com/baccusf/wkwebview_inspector.git", from: "1.0.0")
]
```

### CocoaPods

```ruby
pod 'WebViewInspector', '~> 1.0.0'
```

---

## 🚀 クイックスタート

```swift
import UIKit
import WebKit
import WebViewInspector

final class WebViewController: UIViewController {
    private var webView: WKWebView!

    override func viewDidLoad() {
        super.viewDidLoad()

        #if DEBUG
        WebViewInspector.initializeDevelopment(
            enableNetworkMonitoring: true, // オーバーレイを閉じる前・開く前から収集
            localizations: .current,
            theme: .system
        )
        #endif

        let configuration = WKWebViewConfiguration()
        #if DEBUG
        // オプション: WKWebView 生成前に呼ぶと初回ロード 0ms のリクエスト・ログも取りこぼさず収集
        WebViewInspector.prepare(configuration, webViewId: "main", enableNetworkMonitoring: true)
        #endif

        webView = WKWebView(frame: view.bounds, configuration: configuration)
        view.addSubview(webView)

        #if DEBUG
        webView.registerInspector(
            id: "main",
            observeURL: true,
            enableNetworkMonitoring: true
        )
        WebViewInspector.showFloatingButton()
        #endif

        webView.load(URLRequest(url: URL(string: "https://apple.com")!))
    }

    deinit {
        #if DEBUG
        webView?.unregisterInspector()
        #endif
    }
}
```

### エントリートリガー & 埋め込みパネル

```swift
// 任意の UIView に隠し 5 タップトリガーを追加
logoView.addWebViewInspectorTapTrigger(tapCount: 5, window: 2.0, enabled: true)

// フローティングボタンの表示・非表示
WebViewInspector.showFloatingButton(initialAlignment: .bottomRight)
WebViewInspector.hideFloatingButton()

// iOS 15+ リサイズ可能シートで表示
WebViewInspectorPanelViewController.presentSheet(from: self, initialTab: .network)

// SwiftUI への埋め込み
// WebViewInspectorPanel(initialTab: .console)
```

---

## 🔄 マイグレーションガイド (v0.0.9 → v1.0.0)

1. **最小サポート OS**: `iOS 13.0` → **`iOS 15.0`**（SwiftPM 単体テスト用に `macOS 12.0`）。
2. **Zero-Wrapper 拡張**: `webView.registerInspector(id:observeURL:enableNetworkMonitoring:)` により `WKNavigationDelegate` のボイラープレートなしで URL 追跡とネットワーク収集を制御できます。
3. **WebView 開始時ネットワーク収集**: `initializeDevelopment(enableNetworkMonitoring: true)`、`registerInspector(..., enableNetworkMonitoring: true)`、または `WebViewInspector.prepare(configuration, webViewId:enableNetworkMonitoring: true)` を利用できます。

---

## 📱 要件

- **iOS 15.0+**（SwiftPM 単体テスト用に `macOS 12.0+`）
- **Swift 5.7+ / Swift 6 Strict Concurrency (`Sendable`) 対応**
- **Xcode 14.0+**

## 📄 ライセンス

MIT ライセンス — 詳細は [LICENSE](LICENSE) をご覧ください。
