//
//  WebViewInspectorLocalizations.swift
//  WebViewInspector
//
//  8-language localization presets and BCP-47 language code resolution.
//

import Foundation

/// Localization strings for WebView Inspector UI across 8 languages.
public struct WebViewInspectorLocalizations: Equatable, Sendable {
    public let activeWebView: String
    public let javascriptPlaceholder: String
    public let execute: String
    public let history: String
    public let consoleOutput: String
    public let noHistory: String
    public let noWebViewAvailable: String
    public let title: String
    public let consoleLabel: String
    public let minimizeTooltip: String
    public let mediumTooltip: String
    public let maximizeTooltip: String
    public let closeTooltip: String
    public let clearConsoleTooltip: String
    public let loadingUrl: String
    public let noUrl: String
    public let usageCountSuffix: String
    public let justNow: String
    public let minutesAgoSuffix: String
    public let hoursAgoSuffix: String
    public let daysAgoSuffix: String
    public let filterAll: String
    public let filterBookmarks: String
    public let searchPlaceholder: String
    public let noLogs: String
    public let noMatchingLogs: String
    public let copied: String
    public let copyTooltip: String
    public let bookmarkTooltip: String
    public let searchTooltip: String
    public let treeViewLabel: String
    public let rawViewLabel: String
    public let tabConsole: String
    public let tabNetwork: String
    public let tabStorage: String
    public let tabInfo: String
    public let refreshTooltip: String
    public let addEntryTooltip: String
    public let clearAllTooltip: String
    public let editTooltip: String
    public let deleteTooltip: String
    public let keyPlaceholder: String
    public let valuePlaceholder: String
    public let save: String
    public let cancel: String
    public let noStorageEntries: String
    public let storageSearchPlaceholder: String
    public let storageLoadFailed: String
    public let urlPlaceholder: String
    public let goTooltip: String
    public let backTooltip: String
    public let forwardTooltip: String
    public let reloadTooltip: String
    public let pageInfoTitle: String
    public let pageTitleLabel: String
    public let pageUrlLabel: String
    public let readyStateLabel: String
    public let viewportLabel: String
    public let domNodesLabel: String
    public let loadTimeLabel: String
    public let userAgentLabel: String
    public let networkMonitoringDisabledTitle: String
    public let networkMonitoringDisabledDescription: String
    public let startMonitoring: String
    public let monitoringActive: String
    public let noNetworkLogs: String
    public let noMatchingRequests: String
    public let networkSearchPlaceholder: String
    public let copyCurlTooltip: String
    public let slowBadge: String
    public let failedRequestsSummary: String
    public let requestHeadersLabel: String
    public let requestBodyLabel: String
    public let responseHeadersLabel: String
    public let responseBodyLabel: String
    public let clearNetworkTooltip: String
    public let stopMonitoring: String
    public let autoStartLabel: String
    public let autoStartTooltip: String
    public let parseLargeJsonLabel: String
    public let tabElements: String
    public let inspectElementTooltip: String
    public let pickElement: String
    public let pickElementBannerText: String
    public let clearHighlightTooltip: String
    public let noElementSelected: String
    public let boxModelTitle: String
    public let attributesTitle: String
    public let computedStylesTitle: String
    public let styleSearchPlaceholder: String
    public let parentNodeLabel: String
    public let childrenNodesLabel: String
    public let useInConsoleLabel: String
    public let hideElement: String
    public let showElement: String
    public let duplicateElement: String
    public let deleteElement: String
    public let undoDelete: String
    public let editText: String
    public let addChildHtml: String
    public let editTextReplacesChildrenNote: String

    public init(
        activeWebView: String,
        javascriptPlaceholder: String,
        execute: String,
        history: String,
        consoleOutput: String,
        noHistory: String,
        noWebViewAvailable: String,
        title: String = "WebView Inspector",
        consoleLabel: String = "Console:",
        minimizeTooltip: String = "Minimize",
        mediumTooltip: String = "Medium",
        maximizeTooltip: String = "Maximize",
        closeTooltip: String = "Hide Inspector",
        clearConsoleTooltip: String = "Clear Console",
        loadingUrl: String = "Loading...",
        noUrl: String = "No URL",
        usageCountSuffix: String = "x",
        justNow: String = "Just now",
        minutesAgoSuffix: String = "m ago",
        hoursAgoSuffix: String = "h ago",
        daysAgoSuffix: String = "d ago",
        filterAll: String = "All",
        filterBookmarks: String = "Saved",
        searchPlaceholder: String = "Search logs...",
        noLogs: String = "No console logs yet.",
        noMatchingLogs: String = "No matching logs.",
        copied: String = "Copied",
        copyTooltip: String = "Copy",
        bookmarkTooltip: String = "Bookmark",
        searchTooltip: String = "Search",
        treeViewLabel: String = "Tree",
        rawViewLabel: String = "Raw",
        tabConsole: String = "Console",
        tabNetwork: String = "Network",
        tabStorage: String = "Storage",
        tabInfo: String = "Info",
        refreshTooltip: String = "Refresh",
        addEntryTooltip: String = "Add Entry",
        clearAllTooltip: String = "Clear All",
        editTooltip: String = "Edit",
        deleteTooltip: String = "Delete",
        keyPlaceholder: String = "Key",
        valuePlaceholder: String = "Value",
        save: String = "Save",
        cancel: String = "Cancel",
        noStorageEntries: String = "No entries found.",
        storageSearchPlaceholder: String = "Filter by key or value...",
        storageLoadFailed: String = "Failed to load storage.",
        urlPlaceholder: String = "Enter URL (e.g. https://apple.com)",
        goTooltip: String = "Go",
        backTooltip: String = "Back",
        forwardTooltip: String = "Forward",
        reloadTooltip: String = "Reload",
        pageInfoTitle: String = "Page & Environment",
        pageTitleLabel: String = "Title",
        pageUrlLabel: String = "URL",
        readyStateLabel: String = "Ready State",
        viewportLabel: String = "Viewport",
        domNodesLabel: String = "DOM Nodes",
        loadTimeLabel: String = "Load Time",
        userAgentLabel: String = "User Agent",
        networkMonitoringDisabledTitle: String = "Network monitoring is off",
        networkMonitoringDisabledDescription: String = "Opt-in to capture fetch & XHR requests for this WebView.",
        startMonitoring: String = "Start Monitoring",
        monitoringActive: String = "Live",
        noNetworkLogs: String = "No network requests captured yet.",
        noMatchingRequests: String = "No matching requests.",
        networkSearchPlaceholder: String = "Filter by URL, method, or status...",
        copyCurlTooltip: String = "Copy cURL",
        slowBadge: String = "SLOW",
        failedRequestsSummary: String = "failed",
        requestHeadersLabel: String = "Request Headers",
        requestBodyLabel: String = "Request Body",
        responseHeadersLabel: String = "Response Headers",
        responseBodyLabel: String = "Response Body",
        clearNetworkTooltip: String = "Clear Network",
        stopMonitoring: String = "Stop",
        autoStartLabel: String = "Auto-start",
        autoStartTooltip: String = "Auto-start network monitoring on new WebViews & navigation",
        parseLargeJsonLabel: String = "Parse JSON",
        tabElements: String = "Elements",
        inspectElementTooltip: String = "Inspect element",
        pickElement: String = "Pick Element",
        pickElementBannerText: String = "Touch & drag on the page to inspect an element",
        clearHighlightTooltip: String = "Clear highlight",
        noElementSelected: String = "Tap \"Pick Element\" to inspect any HTML element on the page.",
        boxModelTitle: String = "Box Model",
        attributesTitle: String = "Attributes",
        computedStylesTitle: String = "Computed Styles",
        styleSearchPlaceholder: String = "Filter styles...",
        parentNodeLabel: String = "Parent",
        childrenNodesLabel: String = "Children",
        useInConsoleLabel: String = "Use $0 in Console",
        hideElement: String = "Hide",
        showElement: String = "Show",
        duplicateElement: String = "Duplicate",
        deleteElement: String = "Delete",
        undoDelete: String = "Undo",
        editText: String = "Edit Text",
        addChildHtml: String = "+ HTML",
        editTextReplacesChildrenNote: String = "Note: replaces child nodes"
    ) {
        self.activeWebView = activeWebView
        self.javascriptPlaceholder = javascriptPlaceholder
        self.execute = execute
        self.history = history
        self.consoleOutput = consoleOutput
        self.noHistory = noHistory
        self.noWebViewAvailable = noWebViewAvailable
        self.title = title
        self.consoleLabel = consoleLabel
        self.minimizeTooltip = minimizeTooltip
        self.mediumTooltip = mediumTooltip
        self.maximizeTooltip = maximizeTooltip
        self.closeTooltip = closeTooltip
        self.clearConsoleTooltip = clearConsoleTooltip
        self.loadingUrl = loadingUrl
        self.noUrl = noUrl
        self.usageCountSuffix = usageCountSuffix
        self.justNow = justNow
        self.minutesAgoSuffix = minutesAgoSuffix
        self.hoursAgoSuffix = hoursAgoSuffix
        self.daysAgoSuffix = daysAgoSuffix
        self.filterAll = filterAll
        self.filterBookmarks = filterBookmarks
        self.searchPlaceholder = searchPlaceholder
        self.noLogs = noLogs
        self.noMatchingLogs = noMatchingLogs
        self.copied = copied
        self.copyTooltip = copyTooltip
        self.bookmarkTooltip = bookmarkTooltip
        self.searchTooltip = searchTooltip
        self.treeViewLabel = treeViewLabel
        self.rawViewLabel = rawViewLabel
        self.tabConsole = tabConsole
        self.tabNetwork = tabNetwork
        self.tabStorage = tabStorage
        self.tabInfo = tabInfo
        self.refreshTooltip = refreshTooltip
        self.addEntryTooltip = addEntryTooltip
        self.clearAllTooltip = clearAllTooltip
        self.editTooltip = editTooltip
        self.deleteTooltip = deleteTooltip
        self.keyPlaceholder = keyPlaceholder
        self.valuePlaceholder = valuePlaceholder
        self.save = save
        self.cancel = cancel
        self.noStorageEntries = noStorageEntries
        self.storageSearchPlaceholder = storageSearchPlaceholder
        self.storageLoadFailed = storageLoadFailed
        self.urlPlaceholder = urlPlaceholder
        self.goTooltip = goTooltip
        self.backTooltip = backTooltip
        self.forwardTooltip = forwardTooltip
        self.reloadTooltip = reloadTooltip
        self.pageInfoTitle = pageInfoTitle
        self.pageTitleLabel = pageTitleLabel
        self.pageUrlLabel = pageUrlLabel
        self.readyStateLabel = readyStateLabel
        self.viewportLabel = viewportLabel
        self.domNodesLabel = domNodesLabel
        self.loadTimeLabel = loadTimeLabel
        self.userAgentLabel = userAgentLabel
        self.networkMonitoringDisabledTitle = networkMonitoringDisabledTitle
        self.networkMonitoringDisabledDescription = networkMonitoringDisabledDescription
        self.startMonitoring = startMonitoring
        self.monitoringActive = monitoringActive
        self.noNetworkLogs = noNetworkLogs
        self.noMatchingRequests = noMatchingRequests
        self.networkSearchPlaceholder = networkSearchPlaceholder
        self.copyCurlTooltip = copyCurlTooltip
        self.slowBadge = slowBadge
        self.failedRequestsSummary = failedRequestsSummary
        self.requestHeadersLabel = requestHeadersLabel
        self.requestBodyLabel = requestBodyLabel
        self.responseHeadersLabel = responseHeadersLabel
        self.responseBodyLabel = responseBodyLabel
        self.clearNetworkTooltip = clearNetworkTooltip
        self.stopMonitoring = stopMonitoring
        self.autoStartLabel = autoStartLabel
        self.autoStartTooltip = autoStartTooltip
        self.parseLargeJsonLabel = parseLargeJsonLabel
        self.tabElements = tabElements
        self.inspectElementTooltip = inspectElementTooltip
        self.pickElement = pickElement
        self.pickElementBannerText = pickElementBannerText
        self.clearHighlightTooltip = clearHighlightTooltip
        self.noElementSelected = noElementSelected
        self.boxModelTitle = boxModelTitle
        self.attributesTitle = attributesTitle
        self.computedStylesTitle = computedStylesTitle
        self.styleSearchPlaceholder = styleSearchPlaceholder
        self.parentNodeLabel = parentNodeLabel
        self.childrenNodesLabel = childrenNodesLabel
        self.useInConsoleLabel = useInConsoleLabel
        self.hideElement = hideElement
        self.showElement = showElement
        self.duplicateElement = duplicateElement
        self.deleteElement = deleteElement
        self.undoDelete = undoDelete
        self.editText = editText
        self.addChildHtml = addChildHtml
        self.editTextReplacesChildrenNote = editTextReplacesChildrenNote
    }

    /// Format usage count for display in history list.
    public func formatUsageCount(_ count: Int) -> String {
        return "\(count)\(usageCountSuffix)"
    }

    /// Format relative time ago string for history items.
    public func formatTimeAgo(_ timestamp: Date, now: Date = Date()) -> String {
        let interval = max(0, now.timeIntervalSince(timestamp))
        let minutes = Int(interval / 60)
        let hours = Int(interval / 3600)
        let days = Int(interval / 86400)

        if minutes < 1 {
            return justNow
        } else if hours < 1 {
            return "\(minutes)\(minutesAgoSuffix)"
        } else if days < 1 {
            return "\(hours)\(hoursAgoSuffix)"
        } else {
            return "\(days)\(daysAgoSuffix)"
        }
    }

    // MARK: - Language Resolution

    /// Resolve localization preset matching the current system preferred language.
    public static var current: WebViewInspectorLocalizations {
        let code = Locale.preferredLanguages.first ?? Locale.current.identifier
        return byLanguageCode(code)
    }

    /// Resolve localization preset by ISO-639 / BCP-47 language code (e.g. `"ko"`, `"ko-KR"`, `"zh_Hans_CN"`).
    public static func byLanguageCode(_ languageCode: String) -> WebViewInspectorLocalizations {
        let normalized = languageCode
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "_", with: "-")
        let primary = normalized.split(separator: "-").first.map(String.init) ?? normalized

        switch primary {
        case "ko": return .korean
        case "ja": return .japanese
        case "es": return .spanish
        case "fr": return .french
        case "de": return .german
        case "zh": return .chineseSimplified
        case "pt": return .portuguese
        default: return .english
        }
    }

    // MARK: - 8 Language Presets

    public static let english = WebViewInspectorLocalizations(
        activeWebView: "Active WebView:",
        javascriptPlaceholder: "Enter JavaScript...",
        execute: "Execute",
        history: "History",
        consoleOutput: "Console Output",
        noHistory: "No history available.",
        noWebViewAvailable: "No WebView available"
    )

    public static let korean = WebViewInspectorLocalizations(
        activeWebView: "활성화된 웹뷰:",
        javascriptPlaceholder: "JavaScript를 입력해주세요...",
        execute: "실행",
        history: "히스토리",
        consoleOutput: "콘솔 출력",
        noHistory: "히스토리가 없습니다.",
        noWebViewAvailable: "웹뷰가 없습니다",
        title: "WebView Inspector",
        consoleLabel: "콘솔:",
        minimizeTooltip: "최소화",
        mediumTooltip: "중간",
        maximizeTooltip: "최대",
        closeTooltip: "인스펙터 숨기기",
        clearConsoleTooltip: "콘솔 지우기",
        loadingUrl: "읽는 중...",
        noUrl: "URL 없음",
        usageCountSuffix: "회",
        justNow: "방금 전",
        minutesAgoSuffix: "분 전",
        hoursAgoSuffix: "시간 전",
        daysAgoSuffix: "일 전",
        filterAll: "전체",
        filterBookmarks: "북마크",
        searchPlaceholder: "로그 검색...",
        noLogs: "콘솔 로그가 아직 없습니다.",
        noMatchingLogs: "일치하는 로그가 없습니다.",
        copied: "복사됨",
        copyTooltip: "복사",
        bookmarkTooltip: "북마크",
        searchTooltip: "검색",
        treeViewLabel: "트리",
        rawViewLabel: "원본",
        tabConsole: "콘솔",
        tabNetwork: "네트워크",
        tabStorage: "스토리지",
        tabInfo: "정보",
        refreshTooltip: "새로고침",
        addEntryTooltip: "항목 추가",
        clearAllTooltip: "전체 삭제",
        editTooltip: "수정",
        deleteTooltip: "삭제",
        keyPlaceholder: "키",
        valuePlaceholder: "값",
        save: "저장",
        cancel: "취소",
        noStorageEntries: "저장된 항목이 없습니다.",
        storageSearchPlaceholder: "키 또는 값으로 검색...",
        storageLoadFailed: "스토리지를 불러오지 못했습니다.",
        urlPlaceholder: "URL 입력 (예: https://apple.com)",
        goTooltip: "이동",
        backTooltip: "뒤로",
        forwardTooltip: "앞으로",
        reloadTooltip: "새로고침",
        pageInfoTitle: "페이지 및 환경 정보",
        pageTitleLabel: "제목",
        pageUrlLabel: "URL",
        readyStateLabel: "로드 상태",
        viewportLabel: "뷰포트",
        domNodesLabel: "DOM 노드",
        loadTimeLabel: "로드 시간",
        userAgentLabel: "User Agent",
        networkMonitoringDisabledTitle: "네트워크 모니터링이 꺼져 있습니다",
        networkMonitoringDisabledDescription: "활성화하면 이 웹뷰의 fetch / XHR 요청을 실시간으로 캡처합니다.",
        startMonitoring: "모니터링 시작",
        monitoringActive: "수집 중",
        noNetworkLogs: "캡처된 네트워크 요청이 아직 없습니다.",
        noMatchingRequests: "일치하는 요청이 없습니다.",
        networkSearchPlaceholder: "URL, 메서드 또는 상태로 검색...",
        copyCurlTooltip: "cURL 복사",
        slowBadge: "SLOW",
        failedRequestsSummary: "실패",
        requestHeadersLabel: "요청 헤더",
        requestBodyLabel: "요청 본문",
        responseHeadersLabel: "응답 헤더",
        responseBodyLabel: "응답 본문",
        clearNetworkTooltip: "네트워크 지우기",
        stopMonitoring: "정지",
        autoStartLabel: "자동 시작",
        autoStartTooltip: "새 웹뷰 및 페이지 이동 시 네트워크 모니터링 자동 시작",
        parseLargeJsonLabel: "JSON 펼치기",
        tabElements: "요소",
        inspectElementTooltip: "요소 검사",
        pickElement: "요소 선택",
        pickElementBannerText: "페이지를 터치·드래그하여 요소를 선택하세요",
        clearHighlightTooltip: "하이라이트 지우기",
        noElementSelected: "\"요소 선택\"을 눌러 페이지의 HTML 요소를 검사하세요.",
        boxModelTitle: "박스 모델",
        attributesTitle: "속성",
        computedStylesTitle: "계산된 스타일",
        styleSearchPlaceholder: "스타일 검색...",
        parentNodeLabel: "부모",
        childrenNodesLabel: "자식",
        useInConsoleLabel: "콘솔에서 $0 사용",
        hideElement: "숨기기",
        showElement: "보이기",
        duplicateElement: "복제",
        deleteElement: "삭제",
        undoDelete: "되돌리기",
        editText: "텍스트 편집",
        addChildHtml: "+ HTML",
        editTextReplacesChildrenNote: "참고: 자식 노드가 텍스트로 대체됩니다"
    )

    public static let japanese = WebViewInspectorLocalizations(
        activeWebView: "アクティブWebView:",
        javascriptPlaceholder: "JavaScriptを入力してください...",
        execute: "実行",
        history: "履歴",
        consoleOutput: "コンソール出力",
        noHistory: "履歴がありません。",
        noWebViewAvailable: "WebViewがありません",
        title: "WebView Inspector",
        consoleLabel: "コンソール:",
        minimizeTooltip: "最小化",
        mediumTooltip: "中サイズ",
        maximizeTooltip: "最大化",
        closeTooltip: "インスペクターを隠す",
        clearConsoleTooltip: "コンソールをクリア",
        loadingUrl: "読み込み中...",
        noUrl: "URLなし",
        usageCountSuffix: "回",
        justNow: "たった今",
        minutesAgoSuffix: "分前",
        hoursAgoSuffix: "時間前",
        daysAgoSuffix: "日前",
        filterAll: "すべて",
        filterBookmarks: "保存済み",
        searchPlaceholder: "ログを検索...",
        noLogs: "コンソールログはまだありません。",
        noMatchingLogs: "一致するログがありません。",
        copied: "コピーしました",
        copyTooltip: "コピー",
        bookmarkTooltip: "ブックマーク",
        searchTooltip: "検索",
        treeViewLabel: "ツリー",
        rawViewLabel: "Raw",
        tabConsole: "コンソール",
        tabNetwork: "ネットワーク",
        tabStorage: "ストレージ",
        tabInfo: "情報",
        refreshTooltip: "更新",
        addEntryTooltip: "項目を追加",
        clearAllTooltip: "すべて削除",
        editTooltip: "編集",
        deleteTooltip: "削除",
        keyPlaceholder: "キー",
        valuePlaceholder: "値",
        save: "保存",
        cancel: "キャンセル",
        noStorageEntries: "項目がありません。",
        storageSearchPlaceholder: "キーまたは値で検索...",
        storageLoadFailed: "ストレージの読み込みに失敗しました。",
        urlPlaceholder: "URLを入力 (例: https://apple.com)",
        goTooltip: "移動",
        backTooltip: "戻る",
        forwardTooltip: "進む",
        reloadTooltip: "再読み込み",
        pageInfoTitle: "ページ・環境情報",
        pageTitleLabel: "タイトル",
        pageUrlLabel: "URL",
        readyStateLabel: "読み込み状態",
        viewportLabel: "ビューポート",
        domNodesLabel: "DOMノード数",
        loadTimeLabel: "読み込み時間",
        userAgentLabel: "User Agent",
        networkMonitoringDisabledTitle: "ネットワーク監視はオフです",
        networkMonitoringDisabledDescription: "有効にすると、このWebViewの fetch / XHR リクエストをキャプチャします。",
        startMonitoring: "監視を開始",
        monitoringActive: "監視中",
        noNetworkLogs: "キャプチャされたリクエストはまだありません。",
        noMatchingRequests: "一致するリクエストがありません。",
        networkSearchPlaceholder: "URL・メソッド・ステータスで検索...",
        copyCurlTooltip: "cURLをコピー",
        slowBadge: "SLOW",
        failedRequestsSummary: "エラー",
        requestHeadersLabel: "リクエストヘッダー",
        requestBodyLabel: "リクエストボディ",
        responseHeadersLabel: "レスポンスヘッダー",
        responseBodyLabel: "レスポンスボディ",
        clearNetworkTooltip: "ネットワークをクリア",
        stopMonitoring: "停止",
        autoStartLabel: "自動開始",
        autoStartTooltip: "新しいWebViewやページ遷移時にネットワーク監視を自動開始",
        parseLargeJsonLabel: "JSONを展開",
        tabElements: "要素",
        inspectElementTooltip: "要素を検査",
        pickElement: "要素を選択",
        pickElementBannerText: "ページをタッチ・ドラッグして要素を選択",
        clearHighlightTooltip: "ハイライトを消去",
        noElementSelected: "「要素を選択」をタップしてHTML要素を検査します。",
        boxModelTitle: "ボックスモデル",
        attributesTitle: "属性",
        computedStylesTitle: "計算済みスタイル",
        styleSearchPlaceholder: "スタイルを検索...",
        parentNodeLabel: "親",
        childrenNodesLabel: "子",
        useInConsoleLabel: "コンソールで $0 を使う",
        hideElement: "非表示",
        showElement: "表示",
        duplicateElement: "複製",
        deleteElement: "削除",
        undoDelete: "元に戻す",
        editText: "テキスト編集",
        addChildHtml: "+ HTML",
        editTextReplacesChildrenNote: "注意: 子ノードが置換されます"
    )

    public static let spanish = WebViewInspectorLocalizations(
        activeWebView: "WebView Activo:",
        javascriptPlaceholder: "Ingrese JavaScript...",
        execute: "Ejecutar",
        history: "Historial",
        consoleOutput: "Salida de Consola",
        noHistory: "No hay historial disponible.",
        noWebViewAvailable: "WebView no disponible",
        title: "WebView Inspector",
        consoleLabel: "Consola:",
        minimizeTooltip: "Minimizar",
        mediumTooltip: "Mediano",
        maximizeTooltip: "Maximizar",
        closeTooltip: "Ocultar Inspector",
        clearConsoleTooltip: "Limpiar Consola",
        loadingUrl: "Cargando...",
        noUrl: "Sin URL",
        usageCountSuffix: "x",
        justNow: "Ahora mismo",
        minutesAgoSuffix: " min",
        hoursAgoSuffix: " h",
        daysAgoSuffix: " d",
        filterAll: "Todo",
        filterBookmarks: "Guardados",
        searchPlaceholder: "Buscar logs...",
        noLogs: "Aún no hay logs.",
        noMatchingLogs: "Sin resultados.",
        copied: "Copiado",
        copyTooltip: "Copiar",
        bookmarkTooltip: "Marcador",
        searchTooltip: "Buscar",
        treeViewLabel: "Árbol",
        rawViewLabel: "Texto",
        tabConsole: "Consola",
        tabNetwork: "Red",
        tabStorage: "Almacen.",
        tabInfo: "Info",
        refreshTooltip: "Actualizar",
        addEntryTooltip: "Añadir",
        clearAllTooltip: "Borrar todo",
        editTooltip: "Editar",
        deleteTooltip: "Eliminar",
        keyPlaceholder: "Clave",
        valuePlaceholder: "Valor",
        save: "Guardar",
        cancel: "Cancelar",
        noStorageEntries: "No hay entradas.",
        storageSearchPlaceholder: "Filtrar por clave o valor...",
        storageLoadFailed: "Error al cargar almacenamiento.",
        urlPlaceholder: "Ingrese URL (ej. https://apple.com)",
        goTooltip: "Ir",
        backTooltip: "Atrás",
        forwardTooltip: "Adelante",
        reloadTooltip: "Recargar",
        pageInfoTitle: "Página y Entorno",
        pageTitleLabel: "Título",
        pageUrlLabel: "URL",
        readyStateLabel: "Estado",
        viewportLabel: "Viewport",
        domNodesLabel: "Nodos DOM",
        loadTimeLabel: "Carga",
        userAgentLabel: "User Agent",
        networkMonitoringDisabledTitle: "Monitoreo de red desactivado",
        networkMonitoringDisabledDescription: "Activa para capturar peticiones fetch y XHR de este WebView.",
        startMonitoring: "Iniciar monitoreo",
        monitoringActive: "Activo",
        noNetworkLogs: "Aún no hay peticiones capturadas.",
        noMatchingRequests: "Sin peticiones coincidentes.",
        networkSearchPlaceholder: "Filtrar por URL, método o estado...",
        copyCurlTooltip: "Copiar cURL",
        slowBadge: "LENTO",
        failedRequestsSummary: "con error",
        requestHeadersLabel: "Encabezados de solicitud",
        requestBodyLabel: "Cuerpo de solicitud",
        responseHeadersLabel: "Encabezados de respuesta",
        responseBodyLabel: "Cuerpo de respuesta",
        clearNetworkTooltip: "Limpiar red",
        stopMonitoring: "Detener",
        autoStartLabel: "Auto-inicio",
        autoStartTooltip: "Iniciar monitoreo automáticamente en nuevas WebViews y navegaciones",
        parseLargeJsonLabel: "Analizar JSON",
        tabElements: "Elementos",
        inspectElementTooltip: "Inspeccionar elemento",
        pickElement: "Elegir elemento",
        pickElementBannerText: "Toca y arrastra en la página para inspeccionar",
        clearHighlightTooltip: "Quitar resaltado",
        noElementSelected: "Toca \"Elegir elemento\" para inspeccionar un elemento HTML.",
        boxModelTitle: "Modelo de caja",
        attributesTitle: "Atributos",
        computedStylesTitle: "Estilos calculados",
        styleSearchPlaceholder: "Filtrar estilos...",
        parentNodeLabel: "Padre",
        childrenNodesLabel: "Hijos",
        useInConsoleLabel: "Usar $0 en consola",
        hideElement: "Ocultar",
        showElement: "Mostrar",
        duplicateElement: "Duplicar",
        deleteElement: "Eliminar",
        undoDelete: "Deshacer",
        editText: "Editar texto",
        addChildHtml: "+ HTML",
        editTextReplacesChildrenNote: "Nota: reemplaza los nodos hijos"
    )

    public static let french = WebViewInspectorLocalizations(
        activeWebView: "WebView Active:",
        javascriptPlaceholder: "Entrez du JavaScript...",
        execute: "Exécuter",
        history: "Historique",
        consoleOutput: "Sortie Console",
        noHistory: "Aucun historique disponible.",
        noWebViewAvailable: "Aucune WebView disponible",
        title: "WebView Inspector",
        consoleLabel: "Console:",
        minimizeTooltip: "Réduire",
        mediumTooltip: "Moyen",
        maximizeTooltip: "Agrandir",
        closeTooltip: "Masquer l'inspecteur",
        clearConsoleTooltip: "Effacer la console",
        loadingUrl: "Chargement...",
        noUrl: "Aucune URL",
        usageCountSuffix: "x",
        justNow: "À l'instant",
        minutesAgoSuffix: " min",
        hoursAgoSuffix: " h",
        daysAgoSuffix: " j",
        filterAll: "Tout",
        filterBookmarks: "Favoris",
        searchPlaceholder: "Rechercher...",
        noLogs: "Aucun journal pour le moment.",
        noMatchingLogs: "Aucun résultat.",
        copied: "Copié",
        copyTooltip: "Copier",
        bookmarkTooltip: "Favori",
        searchTooltip: "Rechercher",
        treeViewLabel: "Arbre",
        rawViewLabel: "Brut",
        tabConsole: "Console",
        tabNetwork: "Réseau",
        tabStorage: "Stockage",
        tabInfo: "Info",
        refreshTooltip: "Actualiser",
        addEntryTooltip: "Ajouter",
        clearAllTooltip: "Tout effacer",
        editTooltip: "Modifier",
        deleteTooltip: "Supprimer",
        keyPlaceholder: "Clé",
        valuePlaceholder: "Valeur",
        save: "Enregistrer",
        cancel: "Annuler",
        noStorageEntries: "Aucune entrée.",
        storageSearchPlaceholder: "Filtrer par clé ou valeur...",
        storageLoadFailed: "Échec du chargement du stockage.",
        urlPlaceholder: "URL (ex. https://apple.com)",
        goTooltip: "Aller",
        backTooltip: "Retour",
        forwardTooltip: "Avancer",
        reloadTooltip: "Recharger",
        pageInfoTitle: "Page et Environnement",
        pageTitleLabel: "Titre",
        pageUrlLabel: "URL",
        readyStateLabel: "État",
        viewportLabel: "Viewport",
        domNodesLabel: "Nœuds DOM",
        loadTimeLabel: "Temps",
        userAgentLabel: "User Agent",
        networkMonitoringDisabledTitle: "Surveillance réseau désactivée",
        networkMonitoringDisabledDescription: "Activez la capture des requêtes fetch et XHR pour cette WebView.",
        startMonitoring: "Activer",
        monitoringActive: "Actif",
        noNetworkLogs: "Aucune requête capturée.",
        noMatchingRequests: "Aucune requête correspondante.",
        networkSearchPlaceholder: "Filtrer par URL, méthode ou statut...",
        copyCurlTooltip: "Copier cURL",
        slowBadge: "LENT",
        failedRequestsSummary: "échecs",
        requestHeadersLabel: "En-têtes de requête",
        requestBodyLabel: "Corps de requête",
        responseHeadersLabel: "En-têtes de réponse",
        responseBodyLabel: "Corps de réponse",
        clearNetworkTooltip: "Effacer le réseau",
        stopMonitoring: "Arrêter",
        autoStartLabel: "Auto",
        autoStartTooltip: "Démarrer automatiquement la surveillance sur les nouvelles WebViews",
        parseLargeJsonLabel: "Analyser JSON",
        tabElements: "Éléments",
        inspectElementTooltip: "Inspecter un élément",
        pickElement: "Sélectionner",
        pickElementBannerText: "Touchez et glissez sur la page pour inspecter",
        clearHighlightTooltip: "Effacer le surlignage",
        noElementSelected: "Touchez « Sélectionner » pour inspecter un élément HTML.",
        boxModelTitle: "Modèle de boîte",
        attributesTitle: "Attributs",
        computedStylesTitle: "Styles calculés",
        styleSearchPlaceholder: "Filtrer les styles...",
        parentNodeLabel: "Parent",
        childrenNodesLabel: "Enfants",
        useInConsoleLabel: "Utiliser $0 en console",
        hideElement: "Masquer",
        showElement: "Afficher",
        duplicateElement: "Dupliquer",
        deleteElement: "Supprimer",
        undoDelete: "Annuler",
        editText: "Texte",
        addChildHtml: "+ HTML",
        editTextReplacesChildrenNote: "Note : remplace les nœuds enfants"
    )

    public static let german = WebViewInspectorLocalizations(
        activeWebView: "Aktive WebView:",
        javascriptPlaceholder: "JavaScript eingeben...",
        execute: "Ausführen",
        history: "Verlauf",
        consoleOutput: "Konsolen-Ausgabe",
        noHistory: "Kein Verlauf verfügbar.",
        noWebViewAvailable: "Keine WebView verfügbar",
        title: "WebView Inspector",
        consoleLabel: "Konsole:",
        minimizeTooltip: "Minimieren",
        mediumTooltip: "Mittel",
        maximizeTooltip: "Maximieren",
        closeTooltip: "Inspektor ausblenden",
        clearConsoleTooltip: "Konsole leeren",
        loadingUrl: "Lädt...",
        noUrl: "Keine URL",
        usageCountSuffix: "x",
        justNow: "Gerade eben",
        minutesAgoSuffix: " Min.",
        hoursAgoSuffix: " Std.",
        daysAgoSuffix: " T.",
        filterAll: "Alle",
        filterBookmarks: "Gemerkt",
        searchPlaceholder: "Logs durchsuchen...",
        noLogs: "Noch keine Konsolen-Logs.",
        noMatchingLogs: "Keine Treffer.",
        copied: "Kopiert",
        copyTooltip: "Kopieren",
        bookmarkTooltip: "Lesezeichen",
        searchTooltip: "Suchen",
        treeViewLabel: "Baum",
        rawViewLabel: "Roh",
        tabConsole: "Konsole",
        tabNetwork: "Netzwerk",
        tabStorage: "Speicher",
        tabInfo: "Info",
        refreshTooltip: "Aktualisieren",
        addEntryTooltip: "Hinzufügen",
        clearAllTooltip: "Alle löschen",
        editTooltip: "Bearbeiten",
        deleteTooltip: "Löschen",
        keyPlaceholder: "Schlüssel",
        valuePlaceholder: "Wert",
        save: "Speichern",
        cancel: "Abbrechen",
        noStorageEntries: "Keine Einträge.",
        storageSearchPlaceholder: "Nach Schlüssel/Wert filtern...",
        storageLoadFailed: "Speicher konnte nicht geladen werden.",
        urlPlaceholder: "URL eingeben (z. B. https://apple.com)",
        goTooltip: "Öffnen",
        backTooltip: "Zurück",
        forwardTooltip: "Vorwärts",
        reloadTooltip: "Neu laden",
        pageInfoTitle: "Seite & Umgebung",
        pageTitleLabel: "Titel",
        pageUrlLabel: "URL",
        readyStateLabel: "Status",
        viewportLabel: "Viewport",
        domNodesLabel: "DOM-Knoten",
        loadTimeLabel: "Ladezeit",
        userAgentLabel: "User Agent",
        networkMonitoringDisabledTitle: "Netzwerküberwachung aus",
        networkMonitoringDisabledDescription: "Aktivieren, um fetch- & XHR-Anfragen dieser WebView aufzuzeichnen.",
        startMonitoring: "Starten",
        monitoringActive: "Aktiv",
        noNetworkLogs: "Noch keine Anfragen aufgezeichnet.",
        noMatchingRequests: "Keine passenden Anfragen.",
        networkSearchPlaceholder: "Nach URL, Methode oder Status filtern...",
        copyCurlTooltip: "cURL kopieren",
        slowBadge: "SLOW",
        failedRequestsSummary: "fehlgeschlagen",
        requestHeadersLabel: "Anfrage-Header",
        requestBodyLabel: "Anfrage-Body",
        responseHeadersLabel: "Antwort-Header",
        responseBodyLabel: "Antwort-Body",
        clearNetworkTooltip: "Netzwerk leeren",
        stopMonitoring: "Stoppen",
        autoStartLabel: "Auto-Start",
        autoStartTooltip: "Netzwerküberwachung bei neuen WebViews & Navigation automatisch starten",
        parseLargeJsonLabel: "JSON parsen",
        tabElements: "Elemente",
        inspectElementTooltip: "Element untersuchen",
        pickElement: "Auswählen",
        pickElementBannerText: "Auf der Seite tippen & ziehen zum Untersuchen",
        clearHighlightTooltip: "Markierung entfernen",
        noElementSelected: "Tippe auf „Auswählen“, um ein HTML-Element zu untersuchen.",
        boxModelTitle: "Box-Modell",
        attributesTitle: "Attribute",
        computedStylesTitle: "Berechnete Stile",
        styleSearchPlaceholder: "Stile filtern...",
        parentNodeLabel: "Eltern",
        childrenNodesLabel: "Kinder",
        useInConsoleLabel: "$0 in Konsole nutzen",
        hideElement: "Ausblenden",
        showElement: "Einblenden",
        duplicateElement: "Duplizieren",
        deleteElement: "Löschen",
        undoDelete: "Rückgängig",
        editText: "Text",
        addChildHtml: "+ HTML",
        editTextReplacesChildrenNote: "Hinweis: ersetzt Kindknoten"
    )

    public static let chineseSimplified = WebViewInspectorLocalizations(
        activeWebView: "活动WebView:",
        javascriptPlaceholder: "输入JavaScript...",
        execute: "执行",
        history: "历史记录",
        consoleOutput: "控制台输出",
        noHistory: "没有历史记录。",
        noWebViewAvailable: "没有可用的WebView",
        title: "WebView Inspector",
        consoleLabel: "控制台:",
        minimizeTooltip: "最小化",
        mediumTooltip: "中等",
        maximizeTooltip: "最大化",
        closeTooltip: "隐藏检查器",
        clearConsoleTooltip: "清空控制台",
        loadingUrl: "加载中...",
        noUrl: "无URL",
        usageCountSuffix: "次",
        justNow: "刚刚",
        minutesAgoSuffix: "分钟前",
        hoursAgoSuffix: "小时前",
        daysAgoSuffix: "天前",
        filterAll: "全部",
        filterBookmarks: "收藏",
        searchPlaceholder: "搜索日志...",
        noLogs: "暂无控制台日志。",
        noMatchingLogs: "没有匹配的日志。",
        copied: "已复制",
        copyTooltip: "复制",
        bookmarkTooltip: "收藏",
        searchTooltip: "搜索",
        treeViewLabel: "树形",
        rawViewLabel: "原文",
        tabConsole: "控制台",
        tabNetwork: "网络",
        tabStorage: "存储",
        tabInfo: "信息",
        refreshTooltip: "刷新",
        addEntryTooltip: "新增项",
        clearAllTooltip: "全部清空",
        editTooltip: "编辑",
        deleteTooltip: "删除",
        keyPlaceholder: "键",
        valuePlaceholder: "值",
        save: "保存",
        cancel: "取消",
        noStorageEntries: "暂无数据项。",
        storageSearchPlaceholder: "按键或值筛选...",
        storageLoadFailed: "加载存储失败。",
        urlPlaceholder: "输入 URL (例如 https://apple.com)",
        goTooltip: "前往",
        backTooltip: "后退",
        forwardTooltip: "前进",
        reloadTooltip: "重新加载",
        pageInfoTitle: "页面与环境信息",
        pageTitleLabel: "标题",
        pageUrlLabel: "URL",
        readyStateLabel: "加载状态",
        viewportLabel: "视口",
        domNodesLabel: "DOM 节点",
        loadTimeLabel: "加载耗时",
        userAgentLabel: "User Agent",
        networkMonitoringDisabledTitle: "网络监控未开启",
        networkMonitoringDisabledDescription: "按需开启以捕获此 WebView 的 fetch 与 XHR 请求。",
        startMonitoring: "开启监控",
        monitoringActive: "监控中",
        noNetworkLogs: "暂未捕获到网络请求。",
        noMatchingRequests: "没有匹配的请求。",
        networkSearchPlaceholder: "按 URL、方法或状态筛选...",
        copyCurlTooltip: "复制 cURL",
        slowBadge: "慢",
        failedRequestsSummary: "失败",
        requestHeadersLabel: "请求头",
        requestBodyLabel: "请求体",
        responseHeadersLabel: "响应头",
        responseBodyLabel: "响应体",
        clearNetworkTooltip: "清空网络记录",
        stopMonitoring: "停止",
        autoStartLabel: "自动开启",
        autoStartTooltip: "新建 WebView 和页面跳转时自动开启网络监控",
        parseLargeJsonLabel: "解析 JSON",
        tabElements: "元素",
        inspectElementTooltip: "检查元素",
        pickElement: "选取元素",
        pickElementBannerText: "在页面上触摸并拖动以检查元素",
        clearHighlightTooltip: "清除高亮",
        noElementSelected: "点击「选取元素」以检查页面上的任意 HTML 元素。",
        boxModelTitle: "盒模型",
        attributesTitle: "属性",
        computedStylesTitle: "计算样式",
        styleSearchPlaceholder: "筛选样式...",
        parentNodeLabel: "父节点",
        childrenNodesLabel: "子节点",
        useInConsoleLabel: "在控制台使用 $0",
        hideElement: "隐藏",
        showElement: "显示",
        duplicateElement: "复制",
        deleteElement: "删除",
        undoDelete: "撤销",
        editText: "编辑文本",
        addChildHtml: "+ HTML",
        editTextReplacesChildrenNote: "注意：将替换子节点"
    )

    public static let portuguese = WebViewInspectorLocalizations(
        activeWebView: "WebView Ativa:",
        javascriptPlaceholder: "Digite JavaScript...",
        execute: "Executar",
        history: "Histórico",
        consoleOutput: "Saída do Console",
        noHistory: "Nenhum histórico disponível.",
        noWebViewAvailable: "Nenhuma WebView disponível",
        title: "WebView Inspector",
        consoleLabel: "Console:",
        minimizeTooltip: "Minimizar",
        mediumTooltip: "Médio",
        maximizeTooltip: "Maximizar",
        closeTooltip: "Ocultar Inspetor",
        clearConsoleTooltip: "Limpar Console",
        loadingUrl: "Carregando...",
        noUrl: "Sem URL",
        usageCountSuffix: "x",
        justNow: "Agora mesmo",
        minutesAgoSuffix: " min",
        hoursAgoSuffix: " h",
        daysAgoSuffix: " d",
        filterAll: "Tudo",
        filterBookmarks: "Salvos",
        searchPlaceholder: "Pesquisar logs...",
        noLogs: "Nenhum log ainda.",
        noMatchingLogs: "Nenhum log encontrado.",
        copied: "Copiado",
        copyTooltip: "Copiar",
        bookmarkTooltip: "Salvar",
        searchTooltip: "Pesquisar",
        treeViewLabel: "Árvore",
        rawViewLabel: "Bruto",
        tabConsole: "Console",
        tabNetwork: "Rede",
        tabStorage: "Armazen.",
        tabInfo: "Info",
        refreshTooltip: "Atualizar",
        addEntryTooltip: "Adicionar",
        clearAllTooltip: "Limpar tudo",
        editTooltip: "Editar",
        deleteTooltip: "Excluir",
        keyPlaceholder: "Chave",
        valuePlaceholder: "Valor",
        save: "Salvar",
        cancel: "Cancelar",
        noStorageEntries: "Nenhum item encontrado.",
        storageSearchPlaceholder: "Filtrar por chave ou valor...",
        storageLoadFailed: "Falha ao carregar armazenamento.",
        urlPlaceholder: "Digite a URL (ex. https://apple.com)",
        goTooltip: "Ir",
        backTooltip: "Voltar",
        forwardTooltip: "Avançar",
        reloadTooltip: "Recarregar",
        pageInfoTitle: "Página e Ambiente",
        pageTitleLabel: "Título",
        pageUrlLabel: "URL",
        readyStateLabel: "Estado",
        viewportLabel: "Viewport",
        domNodesLabel: "Nós DOM",
        loadTimeLabel: "Carregamento",
        userAgentLabel: "User Agent",
        networkMonitoringDisabledTitle: "Monitoramento de rede desativado",
        networkMonitoringDisabledDescription: "Ative para capturar requisições fetch e XHR desta WebView.",
        startMonitoring: "Iniciar monitoramento",
        monitoringActive: "Ativo",
        noNetworkLogs: "Nenhuma requisição capturada ainda.",
        noMatchingRequests: "Nenhuma requisição correspondente.",
        networkSearchPlaceholder: "Filtrar por URL, método ou status...",
        copyCurlTooltip: "Copiar cURL",
        slowBadge: "LENTO",
        failedRequestsSummary: "com erro",
        requestHeadersLabel: "Cabeçalhos da requisição",
        requestBodyLabel: "Corpo da requisição",
        responseHeadersLabel: "Cabeçalhos da resposta",
        responseBodyLabel: "Corpo da resposta",
        clearNetworkTooltip: "Limpar rede",
        stopMonitoring: "Parar",
        autoStartLabel: "Auto-iniciar",
        autoStartTooltip: "Iniciar monitoramento automaticamente em novas WebViews e navegações",
        parseLargeJsonLabel: "Analisar JSON",
        tabElements: "Elementos",
        inspectElementTooltip: "Inspecionar elemento",
        pickElement: "Selecionar",
        pickElementBannerText: "Toque e arraste na página para inspecionar",
        clearHighlightTooltip: "Limpar destaque",
        noElementSelected: "Toque em \"Selecionar\" para inspecionar um elemento HTML.",
        boxModelTitle: "Box Model",
        attributesTitle: "Atributos",
        computedStylesTitle: "Estilos computados",
        styleSearchPlaceholder: "Filtrar estilos...",
        parentNodeLabel: "Pai",
        childrenNodesLabel: "Filhos",
        useInConsoleLabel: "Usar $0 no console",
        hideElement: "Ocultar",
        showElement: "Mostrar",
        duplicateElement: "Duplicar",
        deleteElement: "Excluir",
        undoDelete: "Desfazer",
        editText: "Editar texto",
        addChildHtml: "+ HTML",
        editTextReplacesChildrenNote: "Nota: substitui os nós filhos"
    )
}
