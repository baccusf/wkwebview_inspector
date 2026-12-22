Pod::Spec.new do |spec|
  spec.name         = "WebViewInspector"
  spec.version      = "2.0.0"
  spec.summary      = "A modern 5-tab WebView DevTools suite for iOS WKWebView applications"
  spec.description  = <<-DESC
                     WebView Inspector provides a 5-tab DevTools suite for iOS WKWebView:
                     interactive HTML Element Inspector & live DOM editing with Box Model and Shadow DOM support,
                     real-time console monitoring with JSON tree viewer, opt-in/start-time fetch & XHR network
                     monitoring with cURL export, localStorage/sessionStorage/Cookies (including HttpOnly via
                     WKHTTPCookieStore), page diagnostics, reactive runtime theme/locale switching, and Swift 6 support.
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