# Repository Guidelines

## Project Structure & Module Organization
- `Sources/`: Primary Swift sources organized by feature domains (`Core/`, `UI/`, `Services/`, `Utils/`, and the `WebViewInspector` bridge layer).
- `Tests/`: XCTest targets mirroring module boundaries; keep new specs colocated with the code under test.
- `Example/` & `integration_test.swift`: Sample host app and exploratory scripts used to validate inspector behavior in real WebView flows.
- Top-level docs (`SWIFT_PORT_PLAN.md`, `PHASE2_EXAMPLE_APP_SUMMARY.md`) capture migration context—update them if architectural assumptions change.

## Build, Test, and Development Commands
- `swift build`: Compiles all Swift Package products; run before opening a PR to catch compile regressions.
- `swift test`: Executes the XCTest suite in `Tests/`. Use `swift test --filter SomeSpec` for targeted runs.
- `xcodebuild -scheme Example -destination 'platform=iOS Simulator,name=iPhone 15'`: Launches the demo app when verifying UI changes.
- `swift run WebViewInspectorCLI`: Helpful for smoke-testing console bindings when available.

## Coding Style & Naming Conventions
- Follow Swift API Design Guidelines: UpperCamelCase for types, lowerCamelCase for methods/properties, and descriptive enum cases.
- Indent with four spaces; avoid tabs. Keep line length ≤ 120 characters.
- Prefer `final` where applicable, mark delegate protocols as `AnyObject`, and extend types in dedicated `extension` blocks.
- Run `swift format --in-place Sources Tests` (if installed) before committing.
- Prefer UI layout adjustments that modify constraint priorities or visibility instead of adding/removing views where possible—this keeps size-mode transitions stable.
- Keep section headers and buttons visually aligned by wrapping labels in padded containers; match console button sizing with a consistent 52×26 footprint.
- When introducing popovers or dropdowns (e.g., script history), ensure their constraints do not conflict at zero height and clamp them to available space so they do not overflow the inspector.
- When customizing list cells, prefer reusable subviews (tagged labels/stack views) rather than re-creating UI from scratch, and separate primary text from metadata so truncation affects only the script string.

## Testing Guidelines
- Add XCTests alongside new features; name files `<Feature>Tests.swift` and methods `test_<behavior>()`.
- Maintain coverage for size-mode transitions and console logging flows—mock the inspector when UI views cannot run headless.
- For UI-heavy work, attach screenshots or simulator recordings in the PR description.

## Commit & Pull Request Guidelines
- Commits should be scoped and imperative (e.g., `Adjust minimal mode layout clamp`). Squash fixup commits before merging.
- PRs must include a summary, testing notes (`swift test`, sim run), and links to tracking issues or Jira tickets.
- Request review from the module owner (Core vs UI) and add `@mention` for cross-team changes.
- Update changelog entries or release notes when SDK-facing APIs change.

## Security & Configuration Tips
- Do not commit production credentials; rely on `.xcconfig` overrides or environment variables.
- When testing WebView scripts, sanitize injected JavaScript and document any new bridging permissions in the PR.
