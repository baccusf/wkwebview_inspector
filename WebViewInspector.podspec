Pod::Spec.new do |spec|
  spec.name         = "WebViewInspector"
  spec.version      = "1.0.0"
  spec.summary      = "A modern WebView DevTools suite for iOS WKWebView applications"
  spec.description  = <<-DESC
                     WebView Inspector provides real-time console monitoring with JSON tree viewer,
                     opt-in fetch/XHR network monitoring with cURL export, localStorage/sessionStorage/Cookies
                     (including HttpOnly via WKHTTPCookieStore) management, page diagnostics,
                     multi-WebView switching, 8-language localization, and dark/light/system DevTools themes.
                     DESC

  spec.homepage     = "https://github.com/baccusf/wkwebview_inspector"
  spec.license      = { :type => "MIT", :file => "LICENSE" }
  spec.author       = { "Seungho" => "baccusf@gmail.com" }

  spec.platform     = :ios, "15.0"
  spec.swift_version = "5.7"

  spec.source       = { :git => "https://github.com/baccusf/wkwebview_inspector.git", :tag => "#{spec.version}" }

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