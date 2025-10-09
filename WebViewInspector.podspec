Pod::Spec.new do |spec|
  spec.name         = "WebViewInspector"
  spec.version      = "0.0.9"
  spec.summary      = "A powerful WebView debugging tool for iOS applications"
  spec.description  = <<-DESC
                     WebView Inspector provides real-time console monitoring,
                     JavaScript execution, and script history management for iOS WebViews.
                     Converted from Flutter to native Swift/UIKit with identical functionality.

                     Features:
                     • Real-time console monitoring (log, warn, error)
                     • JavaScript execution with result display
                     • Script history management with usage tracking
                     • Multi-WebView support with selector interface
                     • Draggable overlay interface with size modes
                     • Zero external dependencies
                     DESC

  spec.homepage     = "https://github.com/seungho/webview-inspector-swift"
  spec.license      = { :type => "MIT", :file => "LICENSE" }
  spec.author       = { "Seungho" => "seungho@example.com" }

  spec.platform     = :ios, "13.0"
  spec.swift_version = "5.7"

  spec.source       = { :git => "https://github.com/seungho/webview-inspector-swift.git", :tag => "#{spec.version}" }

  spec.source_files = "Sources/WebViewInspector/**/*.swift"

  spec.frameworks   = "UIKit", "WebKit"

  spec.requires_arc = true

  # Exclude macOS-specific files if any
  spec.ios.exclude_files = "Sources/WebViewInspector/**/*macOS*"

  # Resource bundles (if needed in the future)
  # spec.resource_bundles = {
  #   'WebViewInspector' => ['Sources/WebViewInspector/Resources/**/*']
  # }

  # Development dependencies for testing
  # spec.test_spec 'Tests' do |test_spec|
  #   test_spec.source_files = 'Tests/WebViewInspectorTests/**/*.swift'
  # end
end