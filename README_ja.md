# WebView Inspector

[![Swift](https://img.shields.io/badge/Swift-5.7+-orange.svg)](https://swift.org)
[![Platform](https://img.shields.io/badge/Platform-iOS%2013%2B%20%7C%20macOS%2011%2B-blue.svg)](https://developer.apple.com)
[![SPM Compatible](https://img.shields.io/badge/SPM-Compatible-brightgreen.svg)](https://swift.org/package-manager)
[![CocoaPods Compatible](https://img.shields.io/badge/CocoaPods-Compatible-green.svg)](https://cocoapods.org)
[![Version](https://img.shields.io/badge/Version-0.0.9-red.svg)](https://github.com/baccusf/wkwebview_inspector/releases)
[![License](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Built with Claude](https://img.shields.io/badge/Built%20with-Claude-5A67D8.svg)](https://claude.ai)
[![Built with Codex](https://img.shields.io/badge/Built%20with-Codex-10a37f.svg)](https://openai.com/codex)

**他の言語で読む**: [English](README.md) | [한국어](README_ko.md)

---

### 🎯 iOS向けゼロ設定WebViewデバッグツール

WebView Inspectorは、iOSアプリケーションのWKWebViewに対してリアルタイムコンソール監視とJavaScript実行機能を提供する強力なデバッグツールです。自動UI注入と外部依存関係なしの構造により、開発ワークフローにシームレスに統合されます。

### ✨ 主な機能

- 🚀 **ゼロ設定自動UI注入** - 手動設定不要
- 📊 **リアルタイムコンソール監視** - ログ、警告、エラーを即座に表示
- 💻 **強化されたJavaScript実行** - インテリジェントな結果処理でスクリプトを実行
- 📝 **スマートスクリプト履歴** - 検索と管理機能を備えた永続的な保存
- 🔄 **マルチWebViewサポート** - 複数のWebView間でシームレスに切り替え
- 🎨 **ドラッグ可能なオーバーレイインターフェース** - 最小、通常、フルスクリーンモード
- 🏗️ **Pure Swift実装** - 外部依存関係なし

### 📦 インストール

#### Swift Package Manager

`Package.swift`に追加:

```swift
dependencies: [
    .package(url: "https://github.com/baccusf/wkwebview_inspector.git", from: "0.0.9")
]
```

またはXcodeで:
1. File → Add Package Dependencies
2. 入力: `https://github.com/baccusf/wkwebview_inspector.git`
3. バージョン: `0.0.9`
4. Add Packageをクリック

#### CocoaPods

`Podfile`に追加:

```ruby
pod 'WebViewInspector', '~> 0.0.9'
```

その後実行:
```bash
pod install
```

### 🚀 クイックスタート

```swift
import WebViewInspector
import WebKit

class ViewController: UIViewController {
    @IBOutlet weak var webView: WKWebView!

    override func viewDidLoad() {
        super.viewDidLoad()

        // 開発モードで初期化
        #if DEBUG
        WebViewInspector.quickSetupDevelopment(
            webView: webView,
            id: "main"
        )
        #endif

        // Webコンテンツをロード
        webView.load(URLRequest(url: URL(string: "https://example.com")!))
    }

    deinit {
        #if DEBUG
        WebViewInspector.unregisterWebView("main")
        #endif
    }
}
```

### 🎮 使用方法

#### Inspectorの表示/非表示

```swift
// Inspectorオーバーレイを表示
WebViewInspector.show()

// Inspectorオーバーレイを非表示
WebViewInspector.hide()

// 表示状態をトグル
WebViewInspector.toggle()
```

#### JavaScriptの実行

```swift
// 同期実行
if let result = WebViewInspector.executeScript("document.title") {
    print("ページタイトル: \(result)")
}

// 非同期実行
Task {
    if let result = await WebViewInspector.executeScriptAsync("fetch('/api/data')") {
        print("API結果: \(result)")
    }
}
```

#### マルチWebView管理

```swift
// 複数のWebViewを登録
WebViewInspector.registerWebView("tab1", webView: webView1)
WebViewInspector.registerWebView("tab2", webView: webView2)

// アクティブなWebViewを切り替え
WebViewInspector.setActiveWebView("tab2")

// 登録されたすべてのWebViewを取得
let webViewIds = WebViewInspector.getRegisteredWebViewIds()
```

### ⚙️ 詳細設定

```swift
let config = WebViewInspectorConfig(
    maxConsoleLogCount: 500,           // 保持する最大コンソールログ数
    enableScriptHistory: true,         // 永続的なスクリプト履歴を有効化
    enableAutoResultLogging: true,     // 実行結果の自動ログ
    enableBase64ScriptEncoding: false, // スクリプトのBase64エンコード
    debugMode: true                    // デバッグログを有効化
)

WebViewInspector.initialize(config: config)
```

### 🎨 UIカスタマイズ

Inspectorオーバーレイは3つの表示モードを提供します：
- **最小モード**: 必須情報のみを表示するコンパクトビュー
- **通常モード**: コンソールとコントロールのバランスが取れたビュー
- **フルモード**: 最大の可視性を提供する拡張ビュー

ユーザーはオーバーレイをドラッグして画面上のどこにでも再配置できます。

### 📱 要件

- iOS 13.0+ / macOS 11.0+
- Swift 5.7+
- Xcode 14.0+

### 🤝 貢献

貢献を歓迎します！お気軽にPull Requestを提出してください。

### 📄 ライセンス

MITライセンス - 詳細は[LICENSE](LICENSE)ファイルをご覧ください。

### 🔗 リンク

- [ドキュメント](https://github.com/baccusf/wkwebview_inspector/wiki)
- [問題を報告](https://github.com/baccusf/wkwebview_inspector/issues)
- [サンプルプロジェクト](https://github.com/baccusf/wkwebview_inspector/tree/main/Example)
