import UIKit
import SwiftUI
import Charts
import WebKit
import SafariServices
import Capacitor
import ObjectiveC.runtime

// MARK: - SceneDelegate

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let screenBounds: CGRect
        if #available(iOS 26.0, *) {
            screenBounds = windowScene.effectiveGeometry.coordinateSpace.bounds
        } else {
            screenBounds = windowScene.coordinateSpace.bounds
        }
        let window = UIWindow(windowScene: windowScene)
        window.backgroundColor = .systemBackground
        let rootVC = RootContainerViewController(initialBounds: screenBounds)
        window.rootViewController = rootVC
        window.makeKeyAndVisible()
        self.window = window

        SceneDelegateProxy.shared.scene(scene, willConnectTo: session, options: connectionOptions)
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        SceneDelegateProxy.shared.scene(scene, openURLContexts: URLContexts)
    }

    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        SceneDelegateProxy.shared.scene(scene, continue: userActivity)
    }
}

// MARK: - Shared Data Models

struct NativeBotItem: Equatable {
    let id: String
    let name: String
    let selected: Bool
}

struct NativeSessionItem: Equatable {
    let id: String
    let title: String
    let time: String
    let selected: Bool
}

struct NativeToolItem: Equatable {
    let id: String
    let label: String
    let icon: String
}

struct NativeSettingsRowItem: Equatable {
    let name: String
    let title: String
    let icon: String
    let surface: String
}

struct NativeSettingsGroup: Equatable {
    let key: String
    let label: String
    let items: [NativeSettingsRowItem]
}

struct NativeHomeLabels: Equatable {
    var recents = "最近对话"
    var searchSessions = "搜索对话"
    var noSearchResults = "未找到匹配对话"
    var settings = "设置"
    var usage = "用量统计"
    var newSession = "新对话"
    var noSessions = "暂无对话"
    var rename = "重命名"
    var delete = "删除"
    var renameTitle = "重命名对话"
    var deleteTitle = "删除对话"
    var deleteConfirm = "确定要删除这条对话吗？此操作无法撤销。"
    var cancel = "取消"
    var confirm = "确定"
    var backToChat = "返回对话"
    var switchBot = "切换 Bot"
}

// MARK: - Native Usage Models (100% Synced from Vue apps/web/src/pages/usage/index.vue)

struct NativeUsageOption: Equatable {
    let value: String
    let label: String
    let selected: Bool
}

struct NativeUsageModelSlice: Equatable, Identifiable {
    let id: String
    let label: String
    let shortLabel: String
    let provider: String
    let inputTokens: Double
    let outputTokens: Double
    let totalTokens: Double
    let formattedTotal: String
    let formattedInput: String
    let formattedOutput: String
    let sharePercent: String
}

struct NativeUsageDailyPoint: Equatable, Identifiable {
    var id: String { day }
    let day: String
    let shortDay: String
    let inputTokens: Double
    let outputTokens: Double
    let cacheReadTokens: Double
    let noCacheTokens: Double
    let cacheHitRate: Double
}

struct NativeUsageRecordItem: Equatable, Identifiable {
    let id: String
    let time: String
    let harness: String
    let model: String
    let provider: String
    let inputFormatted: String
    let outputFormatted: String
}

struct NativeUsageLabels: Equatable {
    var title = "Usage"
    var filters = "Filters"
    var overview = "Overview"
    var selectBot = "Select Bot"
    var selectBotPlaceholder = "Choose a bot to view usage"
    var timeRange = "Time Range"
    var customRange = "Custom range"
    var dateFrom = "From"
    var dateTo = "To"
    var sessionType = "Session Type"
    var filterByModel = "Filter by Model"
    var totalInputTokens = "Total Input Tokens"
    var totalOutputTokens = "Total Output Tokens"
    var avgCacheHitRate = "Avg Cache Hit Rate"
    var totalReasoningTokens = "Total Reasoning Tokens"
    var modelDistribution = "Model Usage Distribution"
    var chartPie = "Pie"
    var chartBar = "Bar"
    var dailyTokens = "Daily Token Usage"
    var cacheBreakdown = "Cache Breakdown"
    var cacheHitRate = "Cache Hit Rate"
    var totalInputSeries = "Total Input"
    var totalOutputSeries = "Total Output"
    var inputTokensSeries = "Input Tokens"
    var outputTokensSeries = "Output Tokens"
    var cacheReadSeries = "Cache Read"
    var noCacheSeries = "No Cache"
    var tokens = "Tokens"
    var noData = "No usage data for the selected period"
    var records = "Records"
    var noRecords = "No records"
    var colInput = "Input"
    var colOutput = "Output"
    var search = "Search"
    var noResults = "No results found"
}

struct NativeUsageState: Equatable {
    var isInitialized = false
    var labels = NativeUsageLabels()
    var selectedBotId = ""
    var selectedBotDisplay = ""
    var botOptions: [NativeUsageOption] = []
    var activeRangePreset = "7d"
    var showCustomDates = false
    var timeRangeDisplay = ""
    var dateFromInclusive = ""
    var dateToInclusive = ""
    var rangeOptions: [NativeUsageOption] = []
    var selectedSessionType = "all"
    var selectedSessionTypeDisplay = ""
    var sessionTypeOptions: [NativeUsageOption] = []
    var selectedModelId = "all"
    var selectedModelDisplay = ""
    var modelOptions: [NativeUsageOption] = []
    var hasSelectedBot = false
    var isLoading = true
    var isRefreshing = false
    var hasData = false
    var totalInput = "0"
    var totalOutput = "0"
    var avgCacheHitRate = "-"
    var totalReasoning = "0"
    var modelChartType = "pie"
    var modelBreakdown: [NativeUsageModelSlice] = []
    var dailySeries: [NativeUsageDailyPoint] = []
    var isRecordsLoading = false
    var isRecordsFetching = false
    var recordsSummary = ""
    var recordsPage = 1
    var recordsTotalPages = 1
    var records: [NativeUsageRecordItem] = []

    static func parse(from body: [String: Any]) -> NativeUsageState {
        var s = NativeUsageState()
        s.isInitialized = true
        if let l = body["labels"] as? [String: Any] {
            if let v = l["title"] as? String { s.labels.title = v }
            if let v = l["filters"] as? String { s.labels.filters = v }
            if let v = l["overview"] as? String { s.labels.overview = v }
            if let v = l["selectBot"] as? String { s.labels.selectBot = v }
            if let v = l["selectBotPlaceholder"] as? String { s.labels.selectBotPlaceholder = v }
            if let v = l["timeRange"] as? String { s.labels.timeRange = v }
            if let v = l["customRange"] as? String { s.labels.customRange = v }
            if let v = l["dateFrom"] as? String { s.labels.dateFrom = v }
            if let v = l["dateTo"] as? String { s.labels.dateTo = v }
            if let v = l["sessionType"] as? String { s.labels.sessionType = v }
            if let v = l["filterByModel"] as? String { s.labels.filterByModel = v }
            if let v = l["totalInputTokens"] as? String { s.labels.totalInputTokens = v }
            if let v = l["totalOutputTokens"] as? String { s.labels.totalOutputTokens = v }
            if let v = l["avgCacheHitRate"] as? String { s.labels.avgCacheHitRate = v }
            if let v = l["totalReasoningTokens"] as? String { s.labels.totalReasoningTokens = v }
            if let v = l["modelDistribution"] as? String { s.labels.modelDistribution = v }
            if let v = l["chartPie"] as? String { s.labels.chartPie = v }
            if let v = l["chartBar"] as? String { s.labels.chartBar = v }
            if let v = l["dailyTokens"] as? String { s.labels.dailyTokens = v }
            if let v = l["cacheBreakdown"] as? String { s.labels.cacheBreakdown = v }
            if let v = l["cacheHitRate"] as? String { s.labels.cacheHitRate = v }
            if let v = l["totalInputSeries"] as? String { s.labels.totalInputSeries = v }
            if let v = l["totalOutputSeries"] as? String { s.labels.totalOutputSeries = v }
            if let v = l["inputTokensSeries"] as? String { s.labels.inputTokensSeries = v }
            if let v = l["outputTokensSeries"] as? String { s.labels.outputTokensSeries = v }
            if let v = l["cacheReadSeries"] as? String { s.labels.cacheReadSeries = v }
            if let v = l["noCacheSeries"] as? String { s.labels.noCacheSeries = v }
            if let v = l["tokens"] as? String { s.labels.tokens = v }
            if let v = l["noData"] as? String { s.labels.noData = v }
            if let v = l["records"] as? String { s.labels.records = v }
            if let v = l["noRecords"] as? String { s.labels.noRecords = v }
            if let v = l["colInput"] as? String { s.labels.colInput = v }
            if let v = l["colOutput"] as? String { s.labels.colOutput = v }
            if let v = l["search"] as? String { s.labels.search = v }
            if let v = l["noResults"] as? String { s.labels.noResults = v }
        }

        s.selectedBotId = body["selectedBotId"] as? String ?? ""
        s.selectedBotDisplay = body["selectedBotDisplay"] as? String ?? s.labels.selectBotPlaceholder
        s.botOptions = Self.parseOptions(body["botOptions"])

        s.activeRangePreset = body["activeRangePreset"] as? String ?? "7d"
        s.showCustomDates = body["showCustomDates"] as? Bool ?? false
        s.timeRangeDisplay = body["timeRangeDisplay"] as? String ?? ""
        s.dateFromInclusive = body["dateFromInclusive"] as? String ?? ""
        s.dateToInclusive = body["dateToInclusive"] as? String ?? ""
        s.rangeOptions = Self.parseOptions(body["rangeOptions"])

        s.selectedSessionType = body["selectedSessionType"] as? String ?? "all"
        s.selectedSessionTypeDisplay = body["selectedSessionTypeDisplay"] as? String ?? ""
        s.sessionTypeOptions = Self.parseOptions(body["sessionTypeOptions"])

        s.selectedModelId = body["selectedModelId"] as? String ?? "all"
        s.selectedModelDisplay = body["selectedModelDisplay"] as? String ?? ""
        s.modelOptions = Self.parseOptions(body["modelOptions"])

        s.hasSelectedBot = body["hasSelectedBot"] as? Bool ?? false
        s.isLoading = body["isLoading"] as? Bool ?? false
        s.isRefreshing = body["isRefreshing"] as? Bool ?? false
        s.hasData = body["hasData"] as? Bool ?? false

        if let ov = body["overview"] as? [String: Any] {
            s.totalInput = ov["totalInput"] as? String ?? "0"
            s.totalOutput = ov["totalOutput"] as? String ?? "0"
            s.avgCacheHitRate = ov["avgCacheHitRate"] as? String ?? "-"
            s.totalReasoning = ov["totalReasoning"] as? String ?? "0"
        }

        s.modelChartType = body["modelChartType"] as? String ?? "pie"

        let rawModels = body["modelBreakdown"] as? [[String: Any]] ?? []
        s.modelBreakdown = rawModels.compactMap { item in
            guard let id = item["id"] as? String else { return nil }
            return NativeUsageModelSlice(
                id: id,
                label: item["label"] as? String ?? id,
                shortLabel: item["shortLabel"] as? String ?? id,
                provider: item["provider"] as? String ?? "",
                inputTokens: doubleVal(item["inputTokens"]),
                outputTokens: doubleVal(item["outputTokens"]),
                totalTokens: doubleVal(item["totalTokens"]),
                formattedTotal: item["formattedTotal"] as? String ?? "0",
                formattedInput: item["formattedInput"] as? String ?? "0",
                formattedOutput: item["formattedOutput"] as? String ?? "0",
                sharePercent: item["sharePercent"] as? String ?? "0%"
            )
        }

        let rawDaily = body["dailySeries"] as? [[String: Any]] ?? []
        s.dailySeries = rawDaily.compactMap { item in
            guard let day = item["day"] as? String else { return nil }
            return NativeUsageDailyPoint(
                day: day,
                shortDay: item["shortDay"] as? String ?? String(day.suffix(5)),
                inputTokens: doubleVal(item["inputTokens"]),
                outputTokens: doubleVal(item["outputTokens"]),
                cacheReadTokens: doubleVal(item["cacheReadTokens"]),
                noCacheTokens: doubleVal(item["noCacheTokens"]),
                cacheHitRate: doubleVal(item["cacheHitRate"])
            )
        }

        s.isRecordsLoading = body["isRecordsLoading"] as? Bool ?? false
        s.isRecordsFetching = body["isRecordsFetching"] as? Bool ?? false
        s.recordsSummary = body["recordsSummary"] as? String ?? ""
        s.recordsPage = Int(doubleVal(body["recordsPage"], fallback: 1))
        s.recordsTotalPages = max(1, Int(doubleVal(body["recordsTotalPages"], fallback: 1)))

        let rawRecords = body["records"] as? [[String: Any]] ?? []
        s.records = rawRecords.compactMap { item in
            guard let id = item["id"] as? String else { return nil }
            return NativeUsageRecordItem(
                id: id,
                time: item["time"] as? String ?? "",
                harness: item["harness"] as? String ?? "",
                model: item["model"] as? String ?? "",
                provider: item["provider"] as? String ?? "",
                inputFormatted: item["inputFormatted"] as? String ?? "0",
                outputFormatted: item["outputFormatted"] as? String ?? "0"
            )
        }

        return s
    }

    private static func parseOptions(_ any: Any?) -> [NativeUsageOption] {
        guard let arr = any as? [[String: Any]] else { return [] }
        return arr.compactMap { item in
            guard let value = item["value"] as? String,
                  let label = item["label"] as? String else { return nil }
            return NativeUsageOption(
                value: value,
                label: label,
                selected: item["selected"] as? Bool ?? false
            )
        }
    }
}

// MARK: - Root Single-Process Container (Zero Cross-Process NavBar Lag)

@MainActor
final class RootContainerViewController: UIViewController, UIGestureRecognizerDelegate, UINavigationControllerDelegate, UIAdaptivePresentationControllerDelegate {

    private let initialBounds: CGRect
    let mobileHomeView = NativeMobileHomeView()
    let chatHostView = UIView()
    let bridgeVC = DemoBridgeViewController()
    let chatWebHostVC = WebSurfaceHostViewController()
    private(set) lazy var chatNavController = UINavigationController(rootViewController: chatWebHostVC)
    private var settingsNavController: UINavigationController?
    private var lastShownSettingsNavCount: Int = 1
    private var isDismissingSettingsSheet = false

    private let chatTapShieldButton = UIButton(type: .custom)

    private var drawerX: CGFloat = 0
    fileprivate(set) var isDrawerOpen = false
    private var canSwipeBack = false
    private var returnToDrawerOnBack = false
    private var canOpenDrawer = false
    private var webPanBlocked = false
    private var webSettingsCanPopToSettingsList = false

    private var pagerAnimator: UIViewPropertyAnimator?
    private var animStartDrawerX: CGFloat = 0
    private var pagerCompletionHandlers: [(Bool) -> Void] = []
    private var panStartDrawerX: CGFloat = 0
    private var isDraggingPager = false
    private var isDraggingBackToDrawer = false
    private var isDraggingSubpageBack = false

    private var awaitingWebDrawerCloseAck = false
    private var awaitingWebDrawerCloseAckWork: DispatchWorkItem?

    private var currentSettingsGroups: [NativeSettingsGroup] = []
    private var currentLabels = NativeHomeLabels()
    private var latestUsageState = NativeUsageState()
    let schemaStore = SchemaBridgeStore()
    let composerModelStore = ComposerModelSheetStore()
    let chatComposerStore = NativeChatComposerStore()
    private lazy var chatComposerHost = NativeChatComposerHostController(
        store: chatComposerStore,
        modelStore: composerModelStore
    )
    private lazy var mediaPickerCoordinator = NativeComposerMediaPickerCoordinator()
    private var chatComposerChromeAllowed = false
    fileprivate var isWebContextMenuActive = false

    private struct WeakSchemaRoot {
        weak var controller: NativeSchemaPageHostController?
    }

    private var schemaRootsByPageId: [String: WeakSchemaRoot] = [:]
    private weak var activeSettingsListVC: NativeSettingsListViewController?
    private weak var activeUsageVC: NativeUsageViewController?
    private weak var activeWebSettingsVC: WebSurfaceHostViewController?
    private weak var activeComposerModelSheetVC: NativeComposerModelSheetHostController?
    private var pendingWebSettingsRequestId: Int?
    private var nextWebSettingsRequestId: Int = 1
    private var pendingWebSettingsFallbackWork: DispatchWorkItem?
    private var lastShownNavCount: Int = 1
    private var awaitingWebRouteAckTarget: String?
    private var awaitingWebRouteAckTimeoutWork: DispatchWorkItem?
    private var deferredStackParams: (
        stackTarget: String,
        returnToDrawerOnBack: Bool,
        webSettingsCanPopToSettingsList: Bool,
        webSettingsTitle: String,
        schemaPageId: String,
        schemaFallbackTitle: String
    )?
    private var isObservingNavTransition = false

    fileprivate weak var activeSearchController: NativeSessionSearchViewController?

    init(initialBounds: CGRect) {
        self.initialBounds = initialBounds
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        let root = UIView(frame: initialBounds)
        root.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        self.view = root
    }

    private lazy var leftEdgeGesture: UIScreenEdgePanGestureRecognizer = {
        let gr = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(handleLeftEdgePan(_:)))
        gr.edges = .left
        gr.delegate = self
        return gr
    }()

    private lazy var pagerPanGesture: UIPanGestureRecognizer = {
        let gr = UIPanGestureRecognizer(target: self, action: #selector(handlePagerPan(_:)))
        gr.delegate = self
        gr.cancelsTouchesInView = true
        return gr
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        bridgeVC.rootContainer = self
        schemaStore.onAction = { [weak self] payload in
            self?.bridgeVC.sendToWebAny(payload)
        }
        composerModelStore.onSelectModel = { [weak self] value in
            self?.bridgeVC.sendToWebAny([
                "type": "composerModelAction",
                "action": "selectModel",
                "value": value,
            ])
        }
        composerModelStore.onSelectReasoningEffort = { [weak self] value in
            self?.bridgeVC.sendToWebAny([
                "type": "composerModelAction",
                "action": "setReasoningEffort",
                "value": value,
            ])
        }
        composerModelStore.onRetry = { [weak self] in
            self?.bridgeVC.sendToWebAny([
                "type": "composerModelAction",
                "action": "retry",
            ])
        }
        composerModelStore.onOpenSettings = { [weak self] in
            guard let self else { return }
            if let sheetVC = self.activeComposerModelSheetVC, !sheetVC.isBeingDismissed {
                sheetVC.dismiss(animated: true) { [weak self] in
                    self?.activeComposerModelSheetVC = nil
                    self?.bridgeVC.sendToWebAny([
                        "type": "composerModelAction",
                        "action": "openSettings",
                    ])
                }
            } else {
                self.bridgeVC.sendToWebAny([
                    "type": "composerModelAction",
                    "action": "openSettings",
                ])
            }
        }

        // 1. Left peer page: Genuine UIKit + iOS 27 Liquid Glass Mobile Home
        mobileHomeView.onCloseToChat = { [weak self] in
            guard let self else { return }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            self.armAwaitingWebDrawerCloseAck()
            self.setDrawerOpen(false, velocity: -420, notifyWeb: true)
        }
        mobileHomeView.onSelectBot = { [weak self] botId in
            UISelectionFeedbackGenerator().selectionChanged()
            self?.bridgeVC.sendToWeb(["type": "selectBot", "id": botId])
        }
        mobileHomeView.onSelectTool = { [weak self] toolId in
            guard let self else { return }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            switch toolId {
            case "files":
                self.armAwaitingWebDrawerCloseAck()
                self.setDrawerOpen(false, velocity: -420, notifyWeb: false)
                self.bridgeVC.sendToWeb(["type": "openHomeSubview", "view": "files"])
            case "schedule":
                self.armAwaitingWebDrawerCloseAck()
                self.setDrawerOpen(false, velocity: -420, notifyWeb: false)
                self.bridgeVC.sendToWeb(["type": "openHomeSubview", "view": "schedule"])
            case "bot-settings":
                self.armAwaitingWebDrawerCloseAck()
                self.setDrawerOpen(false, velocity: -420, notifyWeb: false)
                self.bridgeVC.sendToWeb(["type": "openBotSettingsFromNav"])
            default:
                break
            }
        }
        mobileHomeView.onSelectSession = { [weak self] session in
            guard let self else { return }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            self.armAwaitingWebDrawerCloseAck()
            self.setDrawerOpen(false, velocity: -420, notifyWeb: false)
            self.bridgeVC.sendToWeb([
                "type": "selectSession",
                "id": session.id,
                "title": session.title,
            ])
        }
        mobileHomeView.onRenameSession = { [weak self] session, labels in
            self?.presentRenameDialog(for: session, labels: labels)
        }
        mobileHomeView.onDeleteSession = { [weak self] session, labels in
            self?.presentDeleteConfirm(for: session, labels: labels)
        }
        mobileHomeView.onLoadMoreSessions = { [weak self] in
            self?.bridgeVC.sendToWeb(["type": "loadMoreSessions"])
        }
        mobileHomeView.onTapSearch = { [weak self] in
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            self?.presentNativeSessionSearch()
        }
        mobileHomeView.onTapSettings = { [weak self] in
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            self?.presentNativeSettingsSheet(notifyWeb: true)
        }
        mobileHomeView.onTapNewSession = { [weak self] in
            guard let self else { return }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            self.armAwaitingWebDrawerCloseAck()
            self.setDrawerOpen(false, velocity: -420, notifyWeb: false)
            self.bridgeVC.sendToWeb(["type": "newSession"])
        }
        let initScale = max(1, traitCollection.displayScale)
        mobileHomeView.frame = CGRect(
            x: -initialBounds.width,
            y: 0,
            width: initialBounds.width + (1.0 / initScale),
            height: initialBounds.height
        )
        mobileHomeView.isUserInteractionEnabled = false
        mobileHomeView.accessibilityElementsHidden = true
        view.addSubview(mobileHomeView)

        // 2. Right peer page: UINavigationController + Web/Native ViewControllers
        chatHostView.frame = initialBounds
        chatHostView.backgroundColor = .systemBackground
        chatHostView.isOpaque = true
        chatHostView.clipsToBounds = false
        chatHostView.layer.shadowOpacity = 0
        view.addSubview(chatHostView)

        chatWebHostVC.loadViewIfNeeded()
        chatWebHostVC.view.frame = initialBounds
        chatWebHostVC.onTapJumpToBottom = { [weak self] in
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            self?.bridgeVC.sendToWeb(["type": "chatJumpToBottom"])
        }
        attachBridge(to: chatWebHostVC)
        setupChatComposer()

        chatNavController.delegate = self
        chatNavController.interactivePopGestureRecognizer?.delegate = self
        chatNavController.interactivePopGestureRecognizer?.isEnabled = true
        chatNavController.setNavigationBarHidden(true, animated: false)

        addChild(chatNavController)
        chatNavController.view.frame = initialBounds
        chatNavController.view.backgroundColor = .systemBackground
        chatNavController.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        chatHostView.addSubview(chatNavController.view)
        chatNavController.didMove(toParent: self)

        chatTapShieldButton.backgroundColor = .clear
        chatTapShieldButton.isHidden = true
        chatTapShieldButton.addTarget(self, action: #selector(handleShieldTap), for: .touchUpInside)
        chatHostView.addSubview(chatTapShieldButton)

        view.addGestureRecognizer(leftEdgeGesture)
        view.addGestureRecognizer(pagerPanGesture)
        pagerPanGesture.require(toFail: leftEdgeGesture)
        if let popGR = chatNavController.interactivePopGestureRecognizer {
            leftEdgeGesture.require(toFail: popGR)
            pagerPanGesture.require(toFail: popGR)
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let bounds = view.bounds
        chatNavController.view.frame = bounds
        chatTapShieldButton.frame = bounds

        if pagerAnimator == nil && !isDraggingPager && !isDraggingBackToDrawer && !isDraggingSubpageBack {
            drawerX = isDrawerOpen ? bounds.width : 0
            applyDrawerPositions(drawerX)
        }
    }

    // MARK: - Native Liquid Glass Chat Composer

    private func setupChatComposer() {
        let store = chatComposerStore
        store.onTextChange = { [weak self] text in
            self?.bridgeVC.sendToWebAny(["type": "composerSetText", "text": text])
        }
        store.onSendOrStop = { [weak self] in
            self?.bridgeVC.sendToWebAny(["type": "composerTapSendOrStop"])
        }
        store.onOpenModel = { [weak self] in
            self?.bridgeVC.sendToWebAny(["type": "composerOpenModelPicker"])
        }
        mediaPickerCoordinator.onAttachFiles = { [weak self] files in
            self?.bridgeVC.sendToWebAny([
                "type": "composerAttachFiles",
                "files": files,
            ])
        }
        store.onMenuSelect = { [weak self] id in
            guard let self else { return }
            if id == "photos" {
                self.mediaPickerCoordinator.presentPhotosPicker(from: self)
                return
            }
            if id == "camera" {
                self.mediaPickerCoordinator.presentCameraPicker(from: self)
                return
            }
            self.bridgeVC.sendToWebAny(["type": "composerMenuSelect", "id": id])
        }
        store.onFocusChange = { [weak self] focused in
            self?.bridgeVC.sendToWebAny(["type": "composerFocusChanged", "focused": focused])
        }
        store.onContentHeightChange = { [weak self] height in
            self?.chatWebHostVC.updateComposerHeight(height)
        }
        chatWebHostVC.onComposerInsetChanged = { [weak self] occlusion, keyboardVisible in
            self?.bridgeVC.webView?.evaluateJavaScript(
                "window.__setIosComposerInset && window.__setIosComposerInset(\(occlusion), \(keyboardVisible));",
                completionHandler: nil
            )
        }
        chatWebHostVC.onComposerMetricsChanged = { [weak self] safeBottom, keyboardVisible in
            self?.chatComposerStore.updateLayoutMetrics(
                safeAreaBottom: safeBottom,
                keyboardVisible: keyboardVisible
            )
        }
        chatWebHostVC.installComposer(chatComposerHost, initialHeight: store.contentHeight)
    }

    func applyChatComposerSync(_ body: [String: Any]) {
        chatComposerStore.apply(body: body)
        updateChatComposerVisibility()
    }

    func setChatComposerChromeAllowed(_ allowed: Bool) {
        guard chatComposerChromeAllowed != allowed else { return }
        chatComposerChromeAllowed = allowed
        updateChatComposerVisibility()
    }

    private var pendingComposerHide: DispatchWorkItem?

    private func updateChatComposerVisibility() {
        let active = chatComposerStore.webVisible && chatComposerChromeAllowed
        if active {
            pendingComposerHide?.cancel()
            pendingComposerHide = nil
            chatWebHostVC.setComposerActive(true)
            return
        }
        guard chatWebHostVC.isComposerActive else { return }
        // Navigation away hides at once; a Web-side flicker (the draft pane
        // handing over to the new session's pane on first send) must not drop
        // the keyboard, so Web-only hides settle for a beat first.
        let commit = { [weak self] in
            guard let self else { return }
            self.pendingComposerHide = nil
            guard !(self.chatComposerStore.webVisible && self.chatComposerChromeAllowed) else { return }
            if self.chatComposerStore.isFocused {
                self.chatComposerStore.resign()
            }
            self.chatWebHostVC.setComposerActive(false)
        }
        if !chatComposerChromeAllowed {
            pendingComposerHide?.cancel()
            commit()
            return
        }
        guard pendingComposerHide == nil else { return }
        let work = DispatchWorkItem(block: commit)
        pendingComposerHide = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: work)
    }

    func resignChatComposer() {
        chatComposerStore.resign()
    }

    func focusChatComposer() {
        guard chatWebHostVC.isComposerActive, !chatComposerStore.inputDisabled else { return }
        chatComposerStore.focus()
    }

    // MARK: - Re-parenting BridgeVC Between Root Chat Host & Pushed Web Settings Host

    func attachBridge(to hostVC: WebSurfaceHostViewController) {
        guard bridgeVC.parent !== hostVC else {
            hostVC.ensurePocketOnTop(of: bridgeVC.view)
            return
        }
        if bridgeVC.parent != nil {
            bridgeVC.willMove(toParent: nil)
            bridgeVC.view.removeFromSuperview()
            bridgeVC.removeFromParent()
        }
        hostVC.loadViewIfNeeded()
        hostVC.addChild(bridgeVC)
        bridgeVC.view.frame = hostVC.view.bounds
        bridgeVC.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        hostVC.installWebSurface(bridgeVC.view)
        bridgeVC.didMove(toParent: hostVC)
        DispatchQueue.main.async { [weak self] in
            self?.bridgeVC.reportInsetsToWeb(force: true)
        }
    }

    // MARK: - Native Settings & Usage Modal Sheet (`UISheetPresentationController` .pageSheet)

    private func ensureSettingsSheetNavController() -> UINavigationController {
        if let existing = settingsNavController, !existing.isBeingDismissed {
            return existing
        }
        let settingsVC = ensureSettingsListController()
        let nav = UINavigationController(rootViewController: settingsVC)
        nav.delegate = self
        nav.interactivePopGestureRecognizer?.delegate = self
        nav.interactivePopGestureRecognizer?.isEnabled = true
        nav.modalPresentationStyle = .pageSheet
        nav.presentationController?.delegate = self
        settingsNavController = nav
        lastShownSettingsNavCount = 1
        return nav
    }

    func presentNativeSettingsSheet(notifyWeb: Bool = true) {
        cancelPendingWebSettingsPush()
        isDismissingSettingsSheet = false
        attachBridge(to: chatWebHostVC)

        let nav = ensureSettingsSheetNavController()
        if nav.presentingViewController == nil {
            if let existingPresented = presentedViewController, existingPresented !== nav {
                existingPresented.dismiss(animated: false)
            }
            present(nav, animated: true)
        }
        if notifyWeb {
            setAwaitingWebRouteAck("settings-list")
            bridgeVC.sendToWeb(["type": "openSettingsFromNav"])
        }
    }

    private func dismissNativeSettingsSheet(animated: Bool = true, notifyWeb: Bool = true) {
        guard let nav = settingsNavController, !isDismissingSettingsSheet else { return }
        isDismissingSettingsSheet = true
        cancelPendingWebSettingsPush()
        activeWebSettingsVC = nil
        attachBridge(to: chatWebHostVC)

        if notifyWeb {
            setAwaitingWebRouteAck("chat")
            bridgeVC.sendToWeb(["type": "dismissSettingsSheet"])
        }
        if nav.presentingViewController != nil {
            nav.dismiss(animated: animated) { [weak self] in
                guard let self else { return }
                if self.settingsNavController === nav {
                    self.settingsNavController = nil
                }
                self.isDismissingSettingsSheet = false
            }
        } else {
            settingsNavController = nil
            isDismissingSettingsSheet = false
        }
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        guard presentationController.presentedViewController === settingsNavController else { return }
        cancelPendingWebSettingsPush()
        activeWebSettingsVC = nil
        attachBridge(to: chatWebHostVC)
        settingsNavController = nil
        isDismissingSettingsSheet = false
        setAwaitingWebRouteAck("chat")
        bridgeVC.sendToWeb(["type": "dismissSettingsSheet"])
    }

    private func ensureSettingsListController() -> NativeSettingsListViewController {
        if let existing = activeSettingsListVC {
            existing.configure(
                title: currentLabels.settings,
                groups: currentSettingsGroups
            )
            return existing
        }
        let vc = NativeSettingsListViewController(
            title: currentLabels.settings,
            groups: currentSettingsGroups
        )
        vc.onDismiss = { [weak self] in
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            self?.dismissNativeSettingsSheet(animated: true, notifyWeb: true)
        }
        vc.onSelectItem = { [weak self] item in
            self?.handleSelectSettingsItem(item)
        }
        activeSettingsListVC = vc
        return vc
    }

    private func handleSelectSettingsItem(_ item: NativeSettingsRowItem) {
        cancelPendingWebSettingsPush()
        clearAwaitingWebRouteAck()

        let nav = ensureSettingsSheetNavController()
        if nav.presentingViewController == nil {
            present(nav, animated: true)
        }

        if item.surface == "native-usage" || item.name == "usage" {
            let usageVC = makeOrReuseUsageController()
            bridgeVC.sendToWeb(["type": "openSettingsItem", "name": item.name])
            if !nav.viewControllers.contains(where: { $0 === usageVC }) {
                nav.pushViewController(usageVC, animated: true)
            }
            return
        }

        if item.surface == "native-schema" {
            let schemaVC = makeOrReuseSchemaController(pageId: item.name, fallbackTitle: item.title)
            bridgeVC.sendToWeb(["type": "openSettingsItem", "name": item.name])
            if !nav.viewControllers.contains(where: { $0 === schemaVC }) {
                nav.pushViewController(schemaVC, animated: true)
            }
            return
        }

        let reqId = nextWebSettingsRequestId
        nextWebSettingsRequestId += 1
        pendingWebSettingsRequestId = reqId

        bridgeVC.sendToWebAny([
            "type": "openSettingsItem",
            "name": item.name,
            "requestId": reqId,
        ])

        let fallback = DispatchWorkItem { [weak self] in
            guard let self, self.pendingWebSettingsRequestId == reqId else { return }
            self.completePendingWebSettingsPush(requestId: reqId)
        }
        pendingWebSettingsFallbackWork = fallback
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: fallback)
    }

    fileprivate var isAwaitingSettingsListAck: Bool {
        awaitingWebRouteAckTarget == "settings-list"
    }

    private func setAwaitingWebRouteAck(_ target: String) {
        awaitingWebRouteAckTimeoutWork?.cancel()
        awaitingWebRouteAckTarget = target
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.awaitingWebRouteAckTarget == target else { return }
            self.awaitingWebRouteAckTarget = nil
            self.awaitingWebRouteAckTimeoutWork = nil
        }
        awaitingWebRouteAckTimeoutWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.60, execute: work)
    }

    private func clearAwaitingWebRouteAck() {
        awaitingWebRouteAckTimeoutWork?.cancel()
        awaitingWebRouteAckTimeoutWork = nil
        awaitingWebRouteAckTarget = nil
    }

    private func armAwaitingWebDrawerCloseAck() {
        awaitingWebDrawerCloseAckWork?.cancel()
        awaitingWebDrawerCloseAck = true
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.awaitingWebDrawerCloseAck = false
            self.awaitingWebDrawerCloseAckWork = nil
        }
        awaitingWebDrawerCloseAckWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.60, execute: work)
    }

    private func clearAwaitingWebDrawerCloseAck() {
        awaitingWebDrawerCloseAckWork?.cancel()
        awaitingWebDrawerCloseAckWork = nil
        awaitingWebDrawerCloseAck = false
    }

    func completePendingWebSettingsPush(requestId: Int) {
        guard pendingWebSettingsRequestId == requestId else { return }
        cancelPendingWebSettingsPush()
        pushWebSettingsController(animated: true)
    }

    private func cancelPendingWebSettingsPush() {
        pendingWebSettingsRequestId = nil
        pendingWebSettingsFallbackWork?.cancel()
        pendingWebSettingsFallbackWork = nil
    }

    private func makeOrReuseUsageController() -> NativeUsageViewController {
        if let existing = activeUsageVC {
            existing.apply(state: latestUsageState, fallbackTitle: currentLabels.usage)
            return existing
        }
        let vc = NativeUsageViewController(
            initialState: latestUsageState,
            fallbackTitle: currentLabels.usage
        )
        vc.onAction = { [weak self] payload in
            self?.bridgeVC.sendToWebAny(payload)
        }
        activeUsageVC = vc
        return vc
    }

    private func pushWebSettingsController(animated: Bool) {
        let nav = ensureSettingsSheetNavController()
        let settingsVC = ensureSettingsListController()
        let webVC = WebSurfaceHostViewController()
        webVC.configureWebSettingsBar(
            title: "",
            canPopNatively: true,
            onSublevelBack: { [weak self] in
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                self?.bridgeVC.sendToWeb(["type": "nativeBack"])
            }
        )
        activeWebSettingsVC = webVC
        attachBridge(to: webVC)

        if nav.presentingViewController == nil {
            nav.setViewControllers([settingsVC, webVC], animated: false)
            present(nav, animated: true)
        } else if nav.topViewController === settingsVC {
            nav.pushViewController(webVC, animated: animated)
        } else {
            nav.setViewControllers([settingsVC, webVC], animated: animated)
        }
    }

    private func makeOrReuseSchemaController(pageId: String, fallbackTitle: String) -> NativeSchemaPageHostController {
        if let existing = schemaRootsByPageId[pageId]?.controller {
            existing.updateFallbackTitle(fallbackTitle)
            return existing
        }
        let vc = NativeSchemaPageHostController(
            store: schemaStore,
            rootPageId: pageId,
            subpagePath: [],
            fallbackTitle: fallbackTitle
        )
        schemaRootsByPageId[pageId] = WeakSchemaRoot(controller: vc)
        return vc
    }

    func updateSettingsCatalog(groups: [NativeSettingsGroup], labels: NativeHomeLabels) {
        self.currentSettingsGroups = groups
        self.currentLabels = labels
        activeSettingsListVC?.configure(
            title: labels.settings,
            groups: groups
        )
        if !latestUsageState.isInitialized {
            activeUsageVC?.updateFallbackTitle(labels.usage)
        }
        for grp in groups {
            for item in grp.items {
                schemaRootsByPageId[item.name]?.controller?.updateFallbackTitle(item.title)
            }
        }
    }

    func applyUsageState(_ state: NativeUsageState) {
        self.latestUsageState = state
        activeUsageVC?.apply(state: state, fallbackTitle: currentLabels.usage)
    }

    func reconcileStack(
        stackTarget: String,
        returnToDrawerOnBack: Bool,
        webSettingsCanPopToSettingsList: Bool,
        webSettingsTitle: String,
        schemaPageId: String = "",
        schemaFallbackTitle: String = ""
    ) {
        self.webSettingsCanPopToSettingsList = webSettingsCanPopToSettingsList

        activeWebSettingsVC?.configureWebSettingsBar(
            title: webSettingsTitle,
            canPopNatively: webSettingsCanPopToSettingsList,
            onSublevelBack: { [weak self] in
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                self?.bridgeVC.sendToWeb(["type": "nativeBack"])
            }
        )

        if let expectedAck = awaitingWebRouteAckTarget {
            if stackTarget == expectedAck {
                clearAwaitingWebRouteAck()
            } else {
                return
            }
        }

        guard pendingWebSettingsRequestId == nil,
              !isDismissingSettingsSheet else {
            return
        }

        if let coordinator = settingsNavController?.transitionCoordinator ?? chatNavController.transitionCoordinator {
            deferredStackParams = (
                stackTarget: stackTarget,
                returnToDrawerOnBack: returnToDrawerOnBack,
                webSettingsCanPopToSettingsList: webSettingsCanPopToSettingsList,
                webSettingsTitle: webSettingsTitle,
                schemaPageId: schemaPageId,
                schemaFallbackTitle: schemaFallbackTitle
            )
            if !isObservingNavTransition {
                isObservingNavTransition = true
                coordinator.animate(alongsideTransition: nil) { [weak self] _ in
                    guard let self else { return }
                    self.isObservingNavTransition = false
                    if let pending = self.deferredStackParams {
                        self.deferredStackParams = nil
                        self.reconcileStack(
                            stackTarget: pending.stackTarget,
                            returnToDrawerOnBack: pending.returnToDrawerOnBack,
                            webSettingsCanPopToSettingsList: pending.webSettingsCanPopToSettingsList,
                            webSettingsTitle: pending.webSettingsTitle,
                            schemaPageId: pending.schemaPageId,
                            schemaFallbackTitle: pending.schemaFallbackTitle
                        )
                    }
                }
            }
            return
        }

        deferredStackParams = nil

        switch stackTarget {
        case "chat", "home-subview", "direct-bot-detail", "hidden":
            attachBridge(to: chatWebHostVC)
            if settingsNavController != nil {
                dismissNativeSettingsSheet(animated: true, notifyWeb: false)
            }
            if chatNavController.viewControllers.count > 1 {
                chatNavController.popToRootViewController(animated: false)
            }

        case "settings-list":
            if settingsNavController == nil {
                presentNativeSettingsSheet(notifyWeb: false)
            } else if let nav = settingsNavController {
                if nav.viewControllers.count > 1 {
                    attachBridge(to: chatWebHostVC)
                    nav.popToRootViewController(animated: true)
                }
                if nav.presentingViewController == nil {
                    present(nav, animated: true)
                }
            }

        case "settings-usage":
            let nav = ensureSettingsSheetNavController()
            let settingsVC = ensureSettingsListController()
            let usageVC = makeOrReuseUsageController()
            if !nav.viewControllers.contains(where: { $0 === usageVC }) {
                attachBridge(to: chatWebHostVC)
                if nav.presentingViewController == nil {
                    nav.setViewControllers([settingsVC, usageVC], animated: false)
                    present(nav, animated: true)
                } else if nav.topViewController === settingsVC {
                    nav.pushViewController(usageVC, animated: true)
                } else {
                    nav.setViewControllers([settingsVC, usageVC], animated: false)
                }
            }

        case "native-schema":
            guard !schemaPageId.isEmpty else { break }
            let nav = ensureSettingsSheetNavController()
            let settingsVC = ensureSettingsListController()
            let alreadyMounted = nav.viewControllers.contains { vc in
                guard let host = vc as? NativeSchemaPageHostController else { return false }
                return host.isRootSchemaPage && host.rootPageId == schemaPageId
            }
            if !alreadyMounted {
                let schemaVC = makeOrReuseSchemaController(pageId: schemaPageId, fallbackTitle: schemaFallbackTitle)
                attachBridge(to: chatWebHostVC)
                if nav.presentingViewController == nil {
                    nav.setViewControllers([settingsVC, schemaVC], animated: false)
                    present(nav, animated: true)
                } else if nav.topViewController === settingsVC {
                    nav.pushViewController(schemaVC, animated: true)
                } else {
                    nav.setViewControllers([settingsVC, schemaVC], animated: false)
                }
            }

        case "settings-web":
            let nav = ensureSettingsSheetNavController()
            if activeWebSettingsVC == nil || !nav.viewControllers.contains(where: { $0 === activeWebSettingsVC }) {
                pushWebSettingsController(animated: false)
            } else if let webVC = activeWebSettingsVC {
                attachBridge(to: webVC)
                if nav.presentingViewController == nil {
                    present(nav, animated: true)
                }
            }

        default:
            break
        }
    }

    // MARK: - UINavigationControllerDelegate

    func navigationController(
        _ navigationController: UINavigationController,
        didShow viewController: UIViewController,
        animated: Bool
    ) {
        if navigationController === settingsNavController {
            let prevCount = lastShownSettingsNavCount
            let newCount = navigationController.viewControllers.count
            lastShownSettingsNavCount = newCount
            let didPop = newCount < prevCount

            if viewController === activeSettingsListVC {
                activeWebSettingsVC = nil
                attachBridge(to: chatWebHostVC)
                if didPop && !isDismissingSettingsSheet && pendingWebSettingsRequestId == nil {
                    setAwaitingWebRouteAck("settings-list")
                    bridgeVC.sendToWeb(["type": "didPopToSettingsList"])
                }
            }
            return
        }

        let prevCount = lastShownNavCount
        let newCount = navigationController.viewControllers.count
        lastShownNavCount = newCount
        if newCount < prevCount && viewController === chatWebHostVC {
            attachBridge(to: chatWebHostVC)
        }
    }

    @objc private func handleShieldTap() {
        armAwaitingWebDrawerCloseAck()
        setDrawerOpen(false, velocity: -420, notifyWeb: true)
    }

    private func applyDrawerPositions(_ x: CGFloat) {
        let w = max(1, view.bounds.width)
        let h = view.bounds.height
        let scale = view.window?.screen.scale ?? traitCollection.displayScale
        let s = max(1, scale)
        let snappedX = (x * s).rounded() / s
        let overlap = 1.0 / s
        if let bg = view.backgroundColor, chatHostView.backgroundColor != bg {
            chatHostView.backgroundColor = bg
        }
        mobileHomeView.frame = CGRect(x: snappedX - w, y: 0, width: w + overlap, height: h)
        chatHostView.frame = CGRect(x: snappedX, y: 0, width: w, height: h)
    }

    // MARK: - Sync State from Vue

    func updateNavigationFlags(
        canSwipeBack: Bool,
        returnToDrawerOnBack: Bool,
        canOpenDrawer: Bool,
        mobileNavOpen: Bool,
        canvasColor: UIColor?
    ) {
        self.canSwipeBack = canSwipeBack
        self.returnToDrawerOnBack = returnToDrawerOnBack
        self.canOpenDrawer = canOpenDrawer
        if let canvasColor {
            view.window?.backgroundColor = canvasColor
            view.backgroundColor = canvasColor
            chatHostView.backgroundColor = canvasColor
            chatNavController.view.backgroundColor = canvasColor
            mobileHomeView.applyCanvasColor(canvasColor)
            chatWebHostVC.view.backgroundColor = canvasColor
            activeWebSettingsVC?.view.backgroundColor = canvasColor
        }
        var effectiveMobileNavOpen = mobileNavOpen
        if awaitingWebDrawerCloseAck {
            if !mobileNavOpen {
                clearAwaitingWebDrawerCloseAck()
            } else {
                effectiveMobileNavOpen = false
            }
        }
        if !isDraggingPager
            && !isDraggingBackToDrawer
            && !isDraggingSubpageBack
            && effectiveMobileNavOpen != isDrawerOpen {
            setDrawerOpen(effectiveMobileNavOpen, velocity: effectiveMobileNavOpen ? 420 : -420, notifyWeb: false)
        }
    }

    func setWebPanBlocked(_ blocked: Bool) {
        self.webPanBlocked = blocked
    }

    private func stopPagerAnimatorCapturingCurrentX() {
        guard pagerAnimator != nil else { return }
        if let presX = chatHostView.layer.presentation()?.frame.minX {
            drawerX = presX
        } else {
            drawerX = animStartDrawerX
        }
        pagerAnimator?.stopAnimation(true)
        pagerAnimator = nil
        let interruptedHandlers = pagerCompletionHandlers
        pagerCompletionHandlers.removeAll()
        applyDrawerPositions(drawerX)
        for handler in interruptedHandlers {
            handler(false)
        }
    }

    func setDrawerOpen(
        _ open: Bool,
        velocity: CGFloat,
        notifyWeb: Bool,
        completion: (() -> Void)? = nil,
        onFinish: ((Bool) -> Void)? = nil
    ) {
        let w = max(1, view.bounds.width)
        if open {
            clearAwaitingWebDrawerCloseAck()
        } else if notifyWeb {
            armAwaitingWebDrawerCloseAck()
        }

        if pagerAnimator != nil && isDrawerOpen == open {
            if notifyWeb {
                bridgeVC.sendToWebBool(type: "setMobileNavOpen", open: open)
            }
            if let completion {
                pagerCompletionHandlers.append { _ in completion() }
            }
            if let onFinish {
                pagerCompletionHandlers.append(onFinish)
            }
            return
        }

        stopPagerAnimatorCapturingCurrentX()

        let wasOpen = isDrawerOpen
        isDrawerOpen = open
        mobileHomeView.isUserInteractionEnabled = open
        mobileHomeView.accessibilityElementsHidden = !open
        chatNavController.view.accessibilityElementsHidden = open
        chatTapShieldButton.isHidden = !open
        chatHostView.layer.shadowOpacity = 0

        if open && !wasOpen {
            bridgeVC.webView?.endEditing(true)
            chatComposerStore.resign()
        }
        if notifyWeb {
            bridgeVC.sendToWebBool(type: "setMobileNavOpen", open: open)
        }

        let startX = drawerX
        let targetX: CGFloat = open ? w : 0
        let distance = targetX - startX
        if abs(distance) < 0.5 {
            drawerX = targetX
            applyDrawerPositions(targetX)
            completion?()
            onFinish?(true)
            return
        }

        animStartDrawerX = startX
        if let completion {
            pagerCompletionHandlers.append { _ in completion() }
        }
        if let onFinish {
            pagerCompletionHandlers.append(onFinish)
        }

        let unitV = max(-12, min(12, velocity / distance))
        let timing = UISpringTimingParameters(
            duration: 0.38,
            bounce: 0.0,
            initialVelocity: CGVector(dx: unitV, dy: 0)
        )
        applyDrawerPositions(startX)
        let anim = UIViewPropertyAnimator(duration: 0, timingParameters: timing)
        anim.addAnimations { [weak self] in
            guard let self else { return }
            self.drawerX = targetX
            self.applyDrawerPositions(targetX)
        }
        anim.addCompletion { [weak self] pos in
            guard let self else { return }
            self.pagerAnimator = nil
            let finalX: CGFloat = self.isDrawerOpen ? self.view.bounds.width : 0
            self.drawerX = finalX
            self.applyDrawerPositions(finalX)
            let handlers = self.pagerCompletionHandlers
            self.pagerCompletionHandlers.removeAll()
            for handler in handlers {
                handler(pos == .end)
            }
        }
        pagerAnimator = anim
        anim.startAnimation()
    }

    // MARK: - Native Mobile Home Search & Session Dialogs

    private func presentNativeSessionSearch() {
        guard presentedViewController == nil else { return }
        let searchVC = NativeSessionSearchViewController(
            sessions: mobileHomeView.currentSessions,
            labels: mobileHomeView.currentLabels,
            onSelectSession: { [weak self] session in
                guard let self else { return }
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                self.armAwaitingWebDrawerCloseAck()
                self.setDrawerOpen(false, velocity: -420, notifyWeb: false)
                self.bridgeVC.sendToWeb([
                    "type": "selectSession",
                    "id": session.id,
                    "title": session.title,
                ])
            }
        )
        searchVC.modalPresentationStyle = .pageSheet
        if let sheet = searchVC.sheetPresentationController {
            sheet.detents = [.large()]
            sheet.prefersGrabberVisible = true
            sheet.preferredCornerRadius = 32
        }
        activeSearchController = searchVC
        present(searchVC, animated: true)
    }

    func presentComposerModelSheet(from body: [String: Any]) {
        composerModelStore.apply(body: body, resetSearch: true)
        if let existing = activeComposerModelSheetVC, !existing.isBeingDismissed {
            return
        }
        let sheetVC = NativeComposerModelSheetHostController(store: composerModelStore)
        sheetVC.onDidDismiss = { [weak self, weak sheetVC] in
            guard let self else { return }
            if self.activeComposerModelSheetVC === sheetVC {
                self.activeComposerModelSheetVC = nil
            }
            self.bridgeVC.sendToWebAny(["type": "composerModelPickerClosed"])
        }
        activeComposerModelSheetVC = sheetVC
        let presenter = chatNavController.presentedViewController ?? self
        presenter.present(sheetVC, animated: true)
    }

    func syncComposerModelSheet(from body: [String: Any]) {
        composerModelStore.apply(body: body, resetSearch: false)
    }

    func closeComposerModelSheet() {
        guard let sheetVC = activeComposerModelSheetVC else { return }
        activeComposerModelSheetVC = nil
        if !sheetVC.isBeingDismissed {
            sheetVC.dismiss(animated: true)
        }
    }

    private func presentRenameDialog(for session: NativeSessionItem, labels: NativeHomeLabels) {
        let alert = UIAlertController(title: labels.renameTitle, message: nil, preferredStyle: .alert)
        alert.addTextField { tf in
            tf.text = session.title
            tf.clearButtonMode = .whileEditing
        }
        alert.addAction(UIAlertAction(title: labels.cancel, style: .cancel))
        alert.addAction(UIAlertAction(title: labels.confirm, style: .default) { [weak self, weak alert] _ in
            let nextTitle = alert?.textFields?.first?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !nextTitle.isEmpty else { return }
            self?.bridgeVC.sendToWeb([
                "type": "renameSession",
                "id": session.id,
                "title": nextTitle,
            ])
        })
        present(alert, animated: true)
    }

    private func presentDeleteConfirm(for session: NativeSessionItem, labels: NativeHomeLabels) {
        let sheet = UIAlertController(
            title: labels.deleteTitle,
            message: labels.deleteConfirm,
            preferredStyle: .alert
        )
        sheet.addAction(UIAlertAction(title: labels.cancel, style: .cancel))
        sheet.addAction(UIAlertAction(title: labels.delete, style: .destructive) { [weak self] _ in
            self?.bridgeVC.sendToWeb([
                "type": "deleteSession",
                "id": session.id,
            ])
        })
        present(sheet, animated: true)
    }

    // MARK: - Gesture Coordination (Genuine UINavigationController Interactive Pop + Drawer Pan)

    private var hasAnyPresentedModal: Bool {
        isWebContextMenuActive
            || presentedViewController != nil
            || chatNavController.presentedViewController != nil
            || chatNavController.topViewController?.presentedViewController != nil
    }

    private func shouldUseSystemInteractivePop() -> Bool {
        guard !isDrawerOpen,
              !hasAnyPresentedModal,
              chatNavController.viewControllers.count > 1,
              let topVC = chatNavController.topViewController else {
            return false
        }
        if topVC is NativeUsageOptionPickerViewController
            || topVC is NativeUsageViewController
            || topVC is NativeSchemaPageHostController
            || topVC is NativeSchemaSelectPickerController {
            return true
        }
        if topVC === activeWebSettingsVC {
            return webSettingsCanPopToSettingsList
        }
        return false
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if (gestureRecognizer === pagerPanGesture
            || gestureRecognizer === leftEdgeGesture
            || gestureRecognizer === chatNavController.interactivePopGestureRecognizer),
           !isDrawerOpen,
           chatWebHostVC.composerContains(touch) {
            return false
        }
        if gestureRecognizer === pagerPanGesture {
            if hasAnyPresentedModal { return false }
            if isDrawerOpen {
                let pt = touch.location(in: view)
                if pt.y > view.bounds.height - 104 {
                    return false
                }
                let ptInPills = touch.location(in: mobileHomeView.botPillsScrollView)
                if mobileHomeView.botPillsScrollView.bounds.contains(ptInPills)
                    && mobileHomeView.botPillsScrollView.contentSize.width > mobileHomeView.botPillsScrollView.bounds.width + 2 {
                    return false
                }
                return true
            } else {
                guard chatNavController.viewControllers.count == 1, canOpenDrawer else { return false }
                let pt = touch.location(in: view)
                let navBottom = chatNavController.view.safeAreaInsets.top
                if pt.y < max(navBottom, 96) || pt.y > view.bounds.height - 136 {
                    return false
                }
                return true
            }
        }
        return true
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        if let settingsNav = settingsNavController,
           gestureRecognizer === settingsNav.interactivePopGestureRecognizer {
            guard settingsNav.viewControllers.count > 1,
                  let topVC = settingsNav.topViewController else {
                return false
            }
            if topVC === activeWebSettingsVC {
                return webSettingsCanPopToSettingsList
            }
            return true
        }
        if gestureRecognizer === chatNavController.interactivePopGestureRecognizer {
            return shouldUseSystemInteractivePop()
        }
        if gestureRecognizer === leftEdgeGesture {
            if hasAnyPresentedModal || isDrawerOpen { return false }
            if shouldUseSystemInteractivePop() { return false }
            if chatNavController.topViewController === activeWebSettingsVC && !webSettingsCanPopToSettingsList {
                return true
            }
            return canSwipeBack || canOpenDrawer
        }
        if gestureRecognizer === pagerPanGesture {
            guard !hasAnyPresentedModal else { return false }
            let v = pagerPanGesture.velocity(in: view)
            guard abs(v.x) > abs(v.y) * 1.25 else { return false }
            if isDrawerOpen {
                return v.x < 0
            } else {
                return chatNavController.viewControllers.count == 1 && canOpenDrawer && !webPanBlocked && v.x > 0
            }
        }
        return true
    }

    @objc private func handleLeftEdgePan(_ gr: UIScreenEdgePanGestureRecognizer) {
        // 1. Web Settings drilled into a sub-level (`Bot Detail`, `Provider Detail`, etc.)
        if chatNavController.topViewController === activeWebSettingsVC && !webSettingsCanPopToSettingsList {
            driveInteractiveSubpageBack(gr)
            return
        }

        // 2. Direct Bot Settings / Files / Schedule launched from Mobile Home
        if canSwipeBack && returnToDrawerOnBack {
            driveInteractiveBackToDrawer(gr)
            return
        }

        // 3. Secondary Workspace Panel / Modal on Chat
        if canSwipeBack {
            driveInteractiveSubpageBack(gr)
            return
        }

        // 4. On Chat root: left-edge swipe opens Mobile Home at 120Hz!
        if canOpenDrawer {
            driveInteractivePager(gr)
        }
    }

    @objc private func handlePagerPan(_ gr: UIPanGestureRecognizer) {
        driveInteractivePager(gr)
    }

    private func driveInteractiveBackToDrawer(_ gr: UIPanGestureRecognizer) {
        let w = max(1, view.bounds.width)
        let dx = max(0, gr.translation(in: view).x)
        let vx = gr.velocity(in: view).x

        switch gr.state {
        case .began:
            stopPagerAnimatorCapturingCurrentX()
            isDraggingBackToDrawer = true
            mobileHomeView.isUserInteractionEnabled = true
            bridgeVC.webView?.endEditing(true)

        case .changed:
            guard isDraggingBackToDrawer else { return }
            let clamped = dx > w ? w + rubberBandDistance(dx - w, dimension: 40) : dx
            drawerX = clamped
            applyDrawerPositions(clamped)

        case .ended, .cancelled:
            guard isDraggingBackToDrawer else { return }
            isDraggingBackToDrawer = false
            let projected = drawerX + vx * 0.14
            let commit = gr.state != .cancelled && (projected > w * 0.32 || vx > 420)
            if commit {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                setDrawerOpen(true, velocity: vx, notifyWeb: false)
                bridgeVC.sendToWeb(["type": "nativeBackToDrawer"])
            } else {
                setDrawerOpen(false, velocity: vx, notifyWeb: false)
            }

        default:
            break
        }
    }

    private func driveInteractiveSubpageBack(_ gr: UIPanGestureRecognizer) {
        let dx = max(0, gr.translation(in: view).x)
        let vx = gr.velocity(in: view).x

        switch gr.state {
        case .began:
            stopPagerAnimatorCapturingCurrentX()
            isDraggingSubpageBack = true
            chatHostView.layer.shadowOpacity = 0
            bridgeVC.webView?.endEditing(true)

        case .changed:
            guard isDraggingSubpageBack else { return }
            let scale = max(1, view.window?.screen.scale ?? traitCollection.displayScale)
            let peek = (rubberBandDistance(dx, dimension: 88) * scale).rounded() / scale
            chatHostView.frame = CGRect(x: peek, y: 0, width: view.bounds.width, height: view.bounds.height)

        case .ended, .cancelled:
            guard isDraggingSubpageBack else { return }
            isDraggingSubpageBack = false
            let commit = gr.state != .cancelled && (dx > 42 || vx > 420)
            if commit {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                bridgeVC.sendToWeb(["type": "nativeBack"])
            }
            let timing = UISpringTimingParameters(duration: 0.34, bounce: 0.0)
            let anim = UIViewPropertyAnimator(duration: 0, timingParameters: timing)
            anim.addAnimations { [weak self] in
                guard let self else { return }
                self.chatHostView.frame = CGRect(x: 0, y: 0, width: self.view.bounds.width, height: self.view.bounds.height)
                self.chatHostView.layer.shadowOpacity = 0
            }
            anim.startAnimation()

        default:
            break
        }
    }

    private func driveInteractivePager(_ gr: UIPanGestureRecognizer) {
        let w = max(1, view.bounds.width)
        let dx = gr.translation(in: view).x
        let vx = gr.velocity(in: view).x

        switch gr.state {
        case .began:
            stopPagerAnimatorCapturingCurrentX()
            isDraggingPager = true
            panStartDrawerX = drawerX
            mobileHomeView.isUserInteractionEnabled = true
            bridgeVC.webView?.endEditing(true)

        case .changed:
            guard isDraggingPager else { return }
            let raw = panStartDrawerX + dx
            let clamped: CGFloat
            if raw < 0 {
                clamped = -rubberBandDistance(-raw, dimension: 60)
            } else if raw > w {
                clamped = w + rubberBandDistance(raw - w, dimension: 40)
            } else {
                clamped = raw
            }
            drawerX = clamped
            applyDrawerPositions(clamped)

        case .ended, .cancelled:
            guard isDraggingPager else { return }
            isDraggingPager = false
            if gr.state == .cancelled {
                setDrawerOpen(isDrawerOpen, velocity: 0, notifyWeb: false)
                return
            }
            let projected = drawerX + vx * 0.14
            let nextOpen: Bool
            if isDrawerOpen {
                nextOpen = !(projected < w * 0.55 || vx < -500)
            } else {
                nextOpen = projected > w * 0.38 || vx > 500
            }
            setDrawerOpen(nextOpen, velocity: vx, notifyWeb: true)

        default:
            break
        }
    }
}

// MARK: - Web Surface Host View Controller (Used at Root for Chat & Pushed for Web Settings Pages)

@MainActor
final class WebSurfaceHostViewController: UIViewController {

    private let topPocketScrollView = UIScrollView()
    private var sublevelBackCallback: (() -> Void)?
    private var lastCanPopNatively: Bool?
    private var lastConfiguredTitle: String?
    var onTapJumpToBottom: (() -> Void)?
    private var jumpButtonRequestedVisible = false
    private var jumpButtonContextMenuHidden = false
    private var jumpButtonChatRootActive = true
    private var jumpButtonBottomOffset: CGFloat = 156

    // Native Liquid Glass chat composer (root chat host only).
    private var composerHost: UIViewController?
    private var composerHeightConstraint: NSLayoutConstraint?
    private(set) var isComposerActive = false
    private var lastComposerInset: (CGFloat, Bool) = (-1, false)
    var onComposerInsetChanged: ((CGFloat, Bool) -> Void)?
    var onComposerMetricsChanged: ((CGFloat, Bool) -> Void)?

    private lazy var jumpToBottomButton: UIButton = {
        var cfg: UIButton.Configuration
        if #available(iOS 26.0, *) {
            cfg = .glass()
        } else {
            cfg = .gray()
        }
        cfg.cornerStyle = .capsule
        cfg.baseForegroundColor = .label
        cfg.image = UIImage(
            systemName: "arrow.down",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
        )
        let btn = UIButton(configuration: cfg, primaryAction: UIAction { [weak self] _ in
            self?.onTapJumpToBottom?()
        })
        btn.accessibilityIdentifier = "chat.jumpToBottom"
        btn.accessibilityLabel = "Scroll to latest message"
        btn.alpha = 0
        btn.isHidden = true
        return btn
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        extendedLayoutIncludesOpaqueBars = true
        view.backgroundColor = .systemBackground
        navigationItem.backButtonDisplayMode = .minimal
        if #available(iOS 26.0, *) {
            navigationItem.largeTitleDisplayMode = .never
        }

        // Genuine iOS 27 soft progressive scroll-edge blur (`_UIScrollPocket`) above WKWebView
        topPocketScrollView.frame = view.bounds
        topPocketScrollView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        topPocketScrollView.backgroundColor = .clear
        topPocketScrollView.isOpaque = false
        topPocketScrollView.alpha = 1.0
        topPocketScrollView.isUserInteractionEnabled = false
        topPocketScrollView.showsVerticalScrollIndicator = false
        topPocketScrollView.showsHorizontalScrollIndicator = false
        topPocketScrollView.contentInsetAdjustmentBehavior = .never
        topPocketScrollView.contentSize = CGSize(width: 402, height: 20000)
        if #available(iOS 26.0, *) {
            topPocketScrollView.topEdgeEffect.style = .soft
            topPocketScrollView.bottomEdgeEffect.isHidden = true
        }
        view.addSubview(topPocketScrollView)
        view.addSubview(jumpToBottomButton)
        setContentScrollView(topPocketScrollView, for: .top)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if topPocketScrollView.frame != view.bounds {
            topPocketScrollView.frame = view.bounds
        }
        layoutJumpToBottomButton()
        view.bringSubviewToFront(topPocketScrollView)
        if let composerView = composerHost?.view {
            view.bringSubviewToFront(composerView)
        }
        view.bringSubviewToFront(jumpToBottomButton)
        reportComposerInset()
    }

    // MARK: Native composer bar

    func installComposer(_ host: UIViewController, initialHeight: CGFloat) {
        guard composerHost == nil else { return }
        loadViewIfNeeded()
        addChild(host)
        let composerView = host.view!
        composerView.translatesAutoresizingMaskIntoConstraints = false
        composerView.isHidden = true
        composerView.alpha = 0
        view.addSubview(composerView)

        // Pin flush to the bottom edge (or top of keyboardLayoutGuide when the
        // keyboard is up) so NativeChatComposerView owns both horizontal and
        // bottom insets atomically — enabling true 3-side equidistance and
        // iOS 26/27 ConcentricRectangle alignment with the physical screen corners.
        view.keyboardLayoutGuide.usesBottomSafeArea = false
        let height = composerView.heightAnchor.constraint(equalToConstant: initialHeight)
        let aboveKeyboard = composerView.bottomAnchor.constraint(
            lessThanOrEqualTo: view.keyboardLayoutGuide.topAnchor
        )
        let aboveBottom = composerView.bottomAnchor.constraint(lessThanOrEqualTo: view.bottomAnchor)
        let restAtBottom = composerView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        restAtBottom.priority = .defaultLow
        NSLayoutConstraint.activate([
            composerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            composerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            height,
            aboveKeyboard,
            aboveBottom,
            restAtBottom,
        ])
        host.didMove(toParent: self)
        composerHost = host
        composerHeightConstraint = height

        // Messages scrolling under the glass bar get the system soft bottom
        // scroll-edge pocket, sized to the bar.
        let edgeInteraction = UIScrollEdgeElementContainerInteraction()
        edgeInteraction.scrollView = topPocketScrollView
        edgeInteraction.edge = .bottom
        composerView.addInteraction(edgeInteraction)
    }

    func updateComposerHeight(_ height: CGFloat) {
        guard let constraint = composerHeightConstraint, abs(constraint.constant - height) > 0.5 else { return }
        constraint.constant = ceil(height)
        if isComposerActive {
            UIView.animate(withDuration: 0.22, delay: 0, options: [.beginFromCurrentState, .curveEaseOut]) {
                self.view.layoutIfNeeded()
            }
        } else {
            view.setNeedsLayout()
        }
    }

    func setComposerActive(_ active: Bool) {
        guard let composerView = composerHost?.view, isComposerActive != active else { return }
        isComposerActive = active
        topPocketScrollView.bottomEdgeEffect.isHidden = !active
        if active {
            topPocketScrollView.bottomEdgeEffect.style = .soft
            composerView.isHidden = false
            view.bringSubviewToFront(composerView)
            view.bringSubviewToFront(jumpToBottomButton)
        }
        UIView.animate(withDuration: 0.18, delay: 0, options: [.beginFromCurrentState]) {
            composerView.alpha = active ? 1 : 0
        } completion: { _ in
            if !self.isComposerActive { composerView.isHidden = true }
        }
        lastComposerInset = (-1, false)
        view.setNeedsLayout()
        view.layoutIfNeeded()
    }

    func composerContains(_ touch: UITouch) -> Bool {
        guard isComposerActive, let composerView = composerHost?.view else { return false }
        return composerView.bounds.contains(touch.location(in: composerView))
    }

    func reportComposerInset(force: Bool = false) {
        guard composerHost != nil else { return }
        let safeBottom = view.window?.safeAreaInsets.bottom ?? view.safeAreaInsets.bottom
        let keyboardVisible = view.keyboardLayoutGuide.layoutFrame.height > 1
        onComposerMetricsChanged?(safeBottom, keyboardVisible)
        var occlusion = safeBottom
        if isComposerActive, let composerView = composerHost?.view {
            occlusion = max(safeBottom, view.bounds.height - composerView.frame.minY)
        }
        occlusion = round(occlusion)
        if !force, abs(lastComposerInset.0 - occlusion) < 0.5, lastComposerInset.1 == keyboardVisible { return }
        lastComposerInset = (occlusion, keyboardVisible)
        onComposerInsetChanged?(occlusion, keyboardVisible)
    }

    private func layoutJumpToBottomButton() {
        let size: CGFloat = 38
        let safeBottom = view.window?.safeAreaInsets.bottom ?? view.safeAreaInsets.bottom
        var maxY = max(size + 96, view.bounds.height - safeBottom - jumpButtonBottomOffset)
        if isComposerActive, let composerView = composerHost?.view {
            // Rides with the composer: just clear of the web stack docked on it.
            maxY = max(size + 96, composerView.frame.minY - jumpButtonBottomOffset)
        }
        jumpToBottomButton.frame = CGRect(
            x: round((view.bounds.width - size) * 0.5),
            y: round(maxY - size),
            width: size,
            height: size
        )
    }

    func updateJumpToBottom(visible: Bool, bottomOffset: CGFloat) {
        if bottomOffset > 0, abs(jumpButtonBottomOffset - bottomOffset) > 0.5 {
            jumpButtonBottomOffset = bottomOffset
            layoutJumpToBottomButton()
        }
        jumpButtonRequestedVisible = visible
        applyJumpButtonVisibility(animated: true)
    }

    func setContextMenuActive(_ active: Bool) {
        guard jumpButtonContextMenuHidden != active else { return }
        jumpButtonContextMenuHidden = active
        applyJumpButtonVisibility(animated: true)
    }

    func setChatRootSurfaceActive(_ active: Bool) {
        guard jumpButtonChatRootActive != active else { return }
        jumpButtonChatRootActive = active
        applyJumpButtonVisibility(animated: false)
    }

    private func applyJumpButtonVisibility(animated: Bool) {
        let shouldShow = jumpButtonRequestedVisible && jumpButtonChatRootActive && !jumpButtonContextMenuHidden
        if shouldShow {
            jumpToBottomButton.isHidden = false
            view.bringSubviewToFront(jumpToBottomButton)
        }
        let targetAlpha: CGFloat = shouldShow ? 1.0 : 0.0
        guard abs(jumpToBottomButton.alpha - targetAlpha) > 0.01 else {
            jumpToBottomButton.isHidden = !shouldShow
            return
        }
        if animated {
            UIView.animate(withDuration: 0.16, delay: 0, options: [.beginFromCurrentState, .curveEaseOut]) {
                self.jumpToBottomButton.alpha = targetAlpha
            } completion: { _ in
                let stillShow = self.jumpButtonRequestedVisible && self.jumpButtonChatRootActive && !self.jumpButtonContextMenuHidden
                self.jumpToBottomButton.isHidden = !stillShow
            }
        } else {
            jumpToBottomButton.alpha = targetAlpha
            jumpToBottomButton.isHidden = !shouldShow
        }
    }

    func installWebSurface(_ webSurfaceView: UIView) {
        view.insertSubview(webSurfaceView, belowSubview: topPocketScrollView)
        view.bringSubviewToFront(topPocketScrollView)
        if let composerView = composerHost?.view {
            view.bringSubviewToFront(composerView)
        }
        view.bringSubviewToFront(jumpToBottomButton)
    }

    func ensurePocketOnTop(of webSurfaceView: UIView) {
        if webSurfaceView.superview === view {
            view.bringSubviewToFront(topPocketScrollView)
            if let composerView = composerHost?.view {
                view.bringSubviewToFront(composerView)
            }
            view.bringSubviewToFront(jumpToBottomButton)
        }
    }

    func updatePocketScroll(offsetY: CGFloat, hidden: Bool) {
        topPocketScrollView.isHidden = hidden
        topPocketScrollView.contentOffset = CGPoint(x: 0, y: hidden ? 0 : offsetY)
    }

    func configureWebSettingsBar(
        title: String,
        canPopNatively: Bool,
        onSublevelBack: @escaping () -> Void
    ) {
        self.sublevelBackCallback = onSublevelBack
        if lastConfiguredTitle != title {
            lastConfiguredTitle = title
            navigationItem.title = title.isEmpty ? nil : title
        }
        guard lastCanPopNatively != canPopNatively else { return }
        lastCanPopNatively = canPopNatively

        if canPopNatively {
            navigationItem.hidesBackButton = false
            navigationItem.setLeftBarButton(nil, animated: false)
        } else {
            navigationItem.hidesBackButton = true
            let backItem = UIBarButtonItem(
                image: UIImage(systemName: "chevron.left"),
                primaryAction: UIAction { [weak self] _ in
                    self?.sublevelBackCallback?()
                }
            )
            backItem.identifier = "webSettings.subBack"
            backItem.accessibilityIdentifier = "webSettings.subBack"
            navigationItem.setLeftBarButton(backItem, animated: false)
        }
    }
}

// MARK: - CAPBridgeViewController (WebKit Runtime + Bridge Handler)

private final class MemohWebView: WKWebView {
    override var inputAccessoryView: UIView? { nil }
}

final class DemoBridgeViewController: CAPBridgeViewController, WKScriptMessageHandler {

    private static var didInstallAccessorySuppression = false

    private static func installFormAccessorySuppressionIfNeeded() {
        guard !didInstallAccessorySuppression else { return }
        didInstallAccessorySuppression = true
        guard let contentClass = NSClassFromString("WKContentView") else { return }
        let block: @convention(block) (AnyObject) -> AnyObject? = { _ in nil }
        let imp = imp_implementationWithBlock(block)
        _ = class_replaceMethod(
            contentClass,
            #selector(getter: UIResponder.inputAccessoryView),
            imp,
            "@@:"
        )
    }

    weak var rootContainer: RootContainerViewController?
    private var currentWebScrollY: CGFloat = 0
    private var lastBarSignature = ""
    private var lastReportedInsets: (CGFloat, CGFloat, CGFloat) = (-1, -1, -1)
    private var webUIDelegateProxy: NativeWebUIDelegateProxy?
    private var webNavDelegateProxy: NativeWebNavigationDelegateProxy?

    override func webView(with frame: CGRect, configuration: WKWebViewConfiguration) -> WKWebView {
        Self.installFormAccessorySuppressionIfNeeded()
        return MemohWebView(frame: frame, configuration: configuration)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        extendedLayoutIncludesOpaqueBars = true
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let webView = self.webView, webView.frame != view.bounds {
            webView.frame = view.bounds
        }
        reportInsetsToWeb()
    }

    override func capacitorDidLoad() {
        super.capacitorDidLoad()
        Self.installFormAccessorySuppressionIfNeeded()
        guard let webView = self.webView else { return }

        let uiProxy = NativeWebUIDelegateProxy(forwardingDelegate: webView.uiDelegate)
        uiProxy.onBubbleMenuAction = { [weak self] messageId, action in
            self?.sendToWebAny([
                "type": "iosBubbleMenuAction",
                "messageId": messageId,
                "action": action,
            ])
        }
        uiProxy.onContextMenuStateChanged = { [weak self] active in
            self?.rootContainer?.isWebContextMenuActive = active
            self?.rootContainer?.chatWebHostVC.setContextMenuActive(active)
        }
        self.webUIDelegateProxy = uiProxy
        webView.uiDelegate = uiProxy

        let navProxy = NativeWebNavigationDelegateProxy(forwardingDelegate: webView.navigationDelegate)
        navProxy.onOpenExternalURL = { [weak self] url in
            guard let self, let rootVC = self.rootContainer else { return }
            var presenter: UIViewController = rootVC
            while let next = presenter.presentedViewController, !next.isBeingDismissed {
                presenter = next
            }
            guard !(presenter is SFSafariViewController) else { return }
            let safari = SFSafariViewController(url: url)
            safari.dismissButtonStyle = .done
            presenter.present(safari, animated: true)
        }
        self.webNavDelegateProxy = navProxy
        webView.navigationDelegate = navProxy
        webView.allowsLinkPreview = true

        webView.configuration.userContentController.add(self, name: "memohChrome")
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        if #available(iOS 26.0, *) {
            webView.scrollView.topEdgeEffect.isHidden = true
            webView.scrollView.bottomEdgeEffect.isHidden = true
        }
        webView.allowsBackForwardNavigationGestures = false
        webView.isOpaque = false
        webView.backgroundColor = .clear
    }

    fileprivate func reportInsetsToWeb(force: Bool = false) {
        let appWindow = view.window ?? rootContainer?.view.window
        let statusTop = appWindow?.safeAreaInsets.top ?? 59
        let rawNavBottom = rootContainer?.chatNavController.navigationBar.frame.maxY ?? view.safeAreaInsets.top
        let navBottom = max(statusTop, rawNavBottom)
        let safeBottom = appWindow?.safeAreaInsets.bottom ?? 34
        if !force
            && abs(lastReportedInsets.0 - statusTop) < 0.5
            && abs(lastReportedInsets.1 - navBottom) < 0.5
            && abs(lastReportedInsets.2 - safeBottom) < 0.5 {
            return
        }
        lastReportedInsets = (statusTop, navBottom, safeBottom)
        webView?.evaluateJavaScript(
            "window.__setIosInsets && window.__setIosInsets(\(statusTop), \(navBottom), \(safeBottom));",
            completionHandler: nil
        )
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "memohChrome",
              let body = message.body as? [String: Any],
              let type = body["type"] as? String else {
            return
        }

        switch type {
        case "sync":
            applyChromeState(body)
        case "usageSync":
            let usageState = NativeUsageState.parse(from: body)
            rootContainer?.applyUsageState(usageState)
        case "schemaSync":
            if let pageDict = body["page"] as? [String: Any] {
                rootContainer?.schemaStore.applyPageSnapshot(pageDict)
            }
        case "openComposerModelPicker":
            rootContainer?.presentComposerModelSheet(from: body)
        case "composerModelSync":
            rootContainer?.syncComposerModelSheet(from: body)
        case "closeComposerModelPicker":
            rootContainer?.closeComposerModelSheet()
        case "composerSync":
            rootContainer?.applyChatComposerSync(body)
        case "composerResign":
            rootContainer?.resignChatComposer()
        case "composerFocus":
            rootContainer?.focusChatComposer()
        case "chatJumpToBottomSync":
            let visible = body["visible"] as? Bool ?? false
            let bottomOffset = cgFloat(body["bottomOffset"], fallback: 156)
            rootContainer?.chatWebHostVC.updateJumpToBottom(visible: visible, bottomOffset: bottomOffset)
        case "copyText":
            if let text = body["text"] as? String {
                UIPasteboard.general.string = text
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        case "webSettingsRouteReady":
            let reqId = Int(doubleVal(body["requestId"], fallback: 0))
            rootContainer?.completePendingWebSettingsPush(requestId: reqId)
        case "scroll":
            let y = max(0, cgFloat(body["y"], fallback: 0))
            currentWebScrollY = y
            updateActiveWebPocket()
        case "panBlock":
            let blocked = body["blocked"] as? Bool ?? false
            rootContainer?.setWebPanBlocked(blocked)
        case "haptic":
            fireHaptic(body["style"] as? String ?? "light")
        default:
            break
        }
    }

    private func fireHaptic(_ style: String) {
        switch style {
        case "heavy":
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        case "medium":
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case "selection":
            UISelectionFeedbackGenerator().selectionChanged()
        default:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }

    private func applyChromeState(_ body: [String: Any]) {
        let themePref = body["themePreference"] as? String ?? (body["theme"] as? String ?? "system")
        let targetStyle: UIUserInterfaceStyle
        switch themePref {
        case "dark":
            targetStyle = .dark
        case "light":
            targetStyle = .light
        default:
            // `.unspecified` restores the real iOS system trait collection so WKWebView's
            // `(prefers-color-scheme: dark)` media query tracks OS appearance in `System` mode!
            targetStyle = .unspecified
        }
        let appWindow = view.window ?? rootContainer?.view.window
        if appWindow?.overrideUserInterfaceStyle != targetStyle {
            appWindow?.overrideUserInterfaceStyle = targetStyle
            if targetStyle == .unspecified {
                let osStyle = appWindow?.windowScene?.traitCollection.userInterfaceStyle ?? .dark
                let osTheme = (osStyle == .dark) ? "dark" : "light"
                webView?.evaluateJavaScript(
                    "window.__onIosSystemAppearanceChanged && window.__onIosSystemAppearanceChanged('\(osTheme)');",
                    completionHandler: nil
                )
            }
        }

        var parsedCanvasColor: UIColor?
        if let hex = body["canvasColor"] as? String, let color = UIColor(hexString: hex) {
            parsedCanvasColor = color
            appWindow?.backgroundColor = color
            rootContainer?.chatHostView.backgroundColor = color
            view.backgroundColor = color
            webView?.backgroundColor = color
        }

        let rawBots = body["bots"] as? [[String: Any]] ?? []
        let bots: [NativeBotItem] = rawBots.compactMap { item in
            guard let id = item["id"] as? String, let name = item["name"] as? String else { return nil }
            return NativeBotItem(id: id, name: name, selected: item["selected"] as? Bool ?? false)
        }

        let rawSessions = body["sessions"] as? [[String: Any]] ?? []
        let sessions: [NativeSessionItem] = rawSessions.compactMap { item in
            guard let id = item["id"] as? String else { return nil }
            return NativeSessionItem(
                id: id,
                title: item["title"] as? String ?? "",
                time: item["time"] as? String ?? "",
                selected: item["selected"] as? Bool ?? false
            )
        }

        let rawTools = body["homeTools"] as? [[String: Any]] ?? []
        let tools: [NativeToolItem] = rawTools.compactMap { item in
            guard let id = item["id"] as? String, let label = item["label"] as? String else { return nil }
            return NativeToolItem(id: id, label: label, icon: item["icon"] as? String ?? "folder")
        }

        let rawSettingsGroups = body["settingsGroups"] as? [[String: Any]] ?? []
        let settingsGroups: [NativeSettingsGroup] = rawSettingsGroups.compactMap { grp in
            guard let key = grp["key"] as? String else { return nil }
            let label = grp["label"] as? String ?? ""
            let rawItems = grp["items"] as? [[String: Any]] ?? []
            let items: [NativeSettingsRowItem] = rawItems.compactMap { row in
                guard let name = row["name"] as? String,
                      let title = row["title"] as? String else { return nil }
                return NativeSettingsRowItem(
                    name: name,
                    title: title,
                    icon: row["icon"] as? String ?? "circle",
                    surface: row["surface"] as? String ?? "web"
                )
            }
            guard !items.isEmpty else { return nil }
            return NativeSettingsGroup(key: key, label: label, items: items)
        }

        var labels = NativeHomeLabels()
        if let l = body["labels"] as? [String: Any] {
            if let v = l["recents"] as? String { labels.recents = v }
            if let v = l["searchSessions"] as? String { labels.searchSessions = v }
            if let v = l["noSearchResults"] as? String { labels.noSearchResults = v }
            if let v = l["settings"] as? String { labels.settings = v }
            if let v = l["usage"] as? String { labels.usage = v }
            if let v = l["newSession"] as? String { labels.newSession = v }
            if let v = l["noSessions"] as? String { labels.noSessions = v }
            if let v = l["rename"] as? String { labels.rename = v }
            if let v = l["delete"] as? String { labels.delete = v }
            if let v = l["renameTitle"] as? String { labels.renameTitle = v }
            if let v = l["deleteTitle"] as? String { labels.deleteTitle = v }
            if let v = l["deleteConfirm"] as? String { labels.deleteConfirm = v }
            if let v = l["cancel"] as? String { labels.cancel = v }
            if let v = l["confirm"] as? String { labels.confirm = v }
            if let v = l["backToChat"] as? String { labels.backToChat = v }
            if let v = l["switchBot"] as? String { labels.switchBot = v }
        }

        let hasMoreSessions = body["hasMoreSessions"] as? Bool ?? false
        let loadingSessions = body["loadingSessions"] as? Bool ?? false
        rootContainer?.mobileHomeView.update(
            bots: bots,
            tools: tools,
            sessions: sessions,
            hasMoreSessions: hasMoreSessions,
            loadingSessions: loadingSessions,
            labels: labels
        )
        rootContainer?.activeSearchController?.updateSessions(sessions, labels: labels)
        rootContainer?.updateSettingsCatalog(groups: settingsGroups, labels: labels)

        let stackTarget = body["stackTarget"] as? String ?? "chat"
        let canSwipeBack = body["canSwipeBack"] as? Bool ?? false
        let returnToDrawerOnBack = body["returnToDrawerOnBack"] as? Bool ?? false
        let canOpenDrawer = body["canOpenDrawer"] as? Bool ?? false
        let mobileNavOpen = body["mobileNavOpen"] as? Bool ?? false
        let webSettingsCanPop = body["webSettingsCanPopToSettingsList"] as? Bool ?? false
        let webSettingsTitle = body["webSettingsTitle"] as? String ?? ""
        let schemaPageId = body["schemaPageId"] as? String ?? ""
        let schemaTitle = body["title"] as? String ?? ""

        rootContainer?.chatWebHostVC.setChatRootSurfaceActive(stackTarget == "chat" && canOpenDrawer)
        rootContainer?.updateNavigationFlags(
            canSwipeBack: canSwipeBack,
            returnToDrawerOnBack: returnToDrawerOnBack,
            canOpenDrawer: canOpenDrawer,
            mobileNavOpen: mobileNavOpen,
            canvasColor: parsedCanvasColor
        )
        rootContainer?.reconcileStack(
            stackTarget: stackTarget,
            returnToDrawerOnBack: returnToDrawerOnBack,
            webSettingsCanPopToSettingsList: webSettingsCanPop,
            webSettingsTitle: webSettingsTitle,
            schemaPageId: schemaPageId,
            schemaFallbackTitle: schemaTitle
        )

        let barHidden = body["barHidden"] as? Bool ?? true
        let overlayOpen = body["overlayOpen"] as? Bool ?? false

        let isSettingsSheetTarget = (stackTarget == "settings-list"
            || stackTarget == "settings-usage"
            || stackTarget == "native-schema"
            || stackTarget == "settings-web")

        if let nav = rootContainer?.chatNavController, !isSettingsSheetTarget {
            if nav.isNavigationBarHidden != barHidden {
                nav.setNavigationBarHidden(barHidden, animated: true)
                DispatchQueue.main.async { [weak self] in
                    self?.reportInsetsToWeb(force: true)
                }
            } else {
                reportInsetsToWeb(force: false)
            }

            // Only dim UINavigationBar for Web modal overlays when a Web surface VC is currently on top!
            let topIsWeb = (nav.topViewController is WebSurfaceHostViewController)
            let targetAlpha: CGFloat = (topIsWeb && overlayOpen) ? 0 : 1
            if abs(nav.navigationBar.alpha - targetAlpha) > 0.01 {
                nav.navigationBar.isUserInteractionEnabled = (targetAlpha > 0.5)
                UIView.animate(withDuration: 0.18) {
                    nav.navigationBar.alpha = targetAlpha
                }
            }
        }

        let drawerEffectivelyOpen = rootContainer?.isDrawerOpen ?? mobileNavOpen
        if !isSettingsSheetTarget {
            rootContainer?.setChatComposerChromeAllowed(
                stackTarget == "chat" && !barHidden && !overlayOpen && !drawerEffectivelyOpen
            )
        }
        updateActiveWebPocket(barHidden: barHidden, overlayOpen: overlayOpen)
        if barHidden { return }

        // Only update root `chatWebHostVC.navigationItem` when `stackTarget` belongs to the root Web host!
        guard stackTarget == "chat" || stackTarget == "home-subview" || stackTarget == "direct-bot-detail",
              let rootWebVC = rootContainer?.chatWebHostVC else {
            return
        }

        let title = body["title"] as? String ?? ""
        let subtitle = body["subtitle"] as? String ?? ""
        rootWebVC.navigationItem.title = title.isEmpty ? nil : title
        if #available(iOS 26.0, *) {
            rootWebVC.navigationItem.subtitle = subtitle.isEmpty ? nil : subtitle
        }

        let leftIcon = body["leftIcon"] as? String ?? "chevron.left"
        let rightKind = body["rightKind"] as? String ?? "none"
        let rawMenuItems = body["menuItems"] as? [[String: Any]] ?? []

        let sig = "\(leftIcon)|\(rightKind)|\(rawMenuItems.description)|\(rawBots.description)|\(labels.switchBot)"
        guard sig != lastBarSignature else { return }
        lastBarSignature = sig

        let leftSymbol = (leftIcon == "menu") ? "sidebar.left" : "chevron.left"
        let leftItem = UIBarButtonItem(
            image: UIImage(systemName: leftSymbol),
            primaryAction: UIAction { [weak self] _ in
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                self?.sendToWeb(["type": "leftTap"])
            }
        )
        leftItem.identifier = "nav.left"
        leftItem.accessibilityIdentifier = "nav.left"
        rootWebVC.navigationItem.setLeftBarButton(leftItem, animated: false)

        switch rightKind {
        case "add", "more":
            var elements: [UIMenuElement] = []
            let actions = rawMenuItems.compactMap { item -> UIAction? in
                guard let id = item["id"] as? String,
                      let itemTitle = item["title"] as? String else { return nil }
                let icon = item["icon"] as? String ?? "circle"
                let destructive = item["destructive"] as? Bool ?? false
                return UIAction(
                    title: itemTitle,
                    image: MemohVectorIcons.image(for: icon, pointSize: 18),
                    attributes: destructive ? [.destructive] : []
                ) { [weak self] _ in
                    if id == "open-settings" {
                        self?.rootContainer?.presentNativeSettingsSheet(notifyWeb: true)
                        return
                    }
                    self?.sendToWeb(["type": "menuSelect", "id": id])
                }
            }
            elements.append(contentsOf: actions)

            if bots.count > 1 {
                let botActions = bots.map { b in
                    UIAction(title: b.name, state: b.selected ? .on : .off) { [weak self] _ in
                        self?.sendToWeb(["type": "selectBot", "id": b.id])
                    }
                }
                elements.append(UIMenu(
                    title: labels.switchBot,
                    image: UIImage(systemName: "arrow.triangle.2.circlepath"),
                    children: botActions
                ))
            }

            let rightItem = UIBarButtonItem(
                image: UIImage(systemName: rightKind == "add" ? "plus" : "ellipsis"),
                menu: UIMenu(children: elements)
            )
            rightItem.identifier = "nav.right"
            rightItem.accessibilityIdentifier = "nav.right"
            rootWebVC.navigationItem.setRightBarButton(rightItem, animated: false)
        default:
            rootWebVC.navigationItem.setRightBarButton(nil, animated: false)
        }
    }

    private func updateActiveWebPocket(barHidden: Bool? = nil, overlayOpen: Bool = false) {
        let hidden = barHidden ?? (rootContainer?.chatNavController.isNavigationBarHidden ?? true)
        if let host = parent as? WebSurfaceHostViewController {
            host.updatePocketScroll(offsetY: currentWebScrollY, hidden: hidden || overlayOpen)
        }
    }

    func sendToWeb(_ payload: [String: String]) {
        sendToWebAny(payload)
    }

    func sendToWebBool(type: String, open: Bool) {
        sendToWebAny(["type": type, "open": open])
    }

    func sendToWebAny(_ payload: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let json = String(data: data, encoding: .utf8) else { return }
        webView?.evaluateJavaScript("window.__onIosNativeChromeAction && window.__onIosNativeChromeAction(\(json));", completionHandler: nil)
    }
}

// MARK: - 1:1 Memoh Vector Icon Renderer (`24x24` ViewBox, `1.75` Stroke, `@3x` Crisp Template Images)

@MainActor
enum MemohVectorIcons {

    private enum Shape {
        case path(String, strokeScale: CGFloat = 1.0, flipX: Bool = false)
        case circle(cx: CGFloat, cy: CGFloat, r: CGFloat, strokeScale: CGFloat = 1.0)
        case rect(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, rx: CGFloat, strokeScale: CGFloat = 1.0)
        case line(x1: CGFloat, y1: CGFloat, x2: CGFloat, y2: CGFloat, strokeScale: CGFloat = 1.0)
    }

    private static var cache: [String: UIImage] = [:]

    private static let catalog: [String: [Shape]] = [
        // 10 Memoh Settings Icons (1:1 with apps/web/src/components/settings-sidebar/nav-groups.ts)
        "bots": [
            .path(
                "M4.037 4.688a.495.495 0 0 1 .651-.651l16 6.5a.5.5 0 0 1-.063.947l-6.124 1.58a2 2 0 0 0-1.438 1.435l-1.579 6.126a.5.5 0 0 1-.947.063z",
                flipX: true
            ),
        ],
        "providers": [
            .path("M21 8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16Z"),
            .path("m3.3 7 8.7 5 8.7-5"),
            .path("M12 22V12"),
        ],
        "runtimes": [
            .rect(x: 3, y: 3.9, width: 18, height: 12.6, rx: 1.8),
            .path("M9 20.1h6M12 16.5v3.6"),
        ],
        "supermarket": [
            .path("M10 22V7a1 1 0 0 0-1-1H4a2 2 0 0 0-2 2v12a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-5a1 1 0 0 0-1-1H2"),
            .rect(x: 14, y: 2, width: 8, height: 8, rx: 1),
        ],
        "people": [
            .path("M18 21a8 8 0 0 0-16 0"),
            .circle(cx: 10, cy: 8, r: 5),
            .path("M22 20c0-3.37-2-6.5-4-8a5 5 0 0 0-.45-8.3"),
        ],
        "usage": [
            .path("m12 14 4-4"),
            .path("M3.34 19a10 10 0 1 1 17.32 0"),
        ],
        "profile": [
            .path("M18 20a6 6 0 0 0-12 0"),
            .circle(cx: 12, cy: 10, r: 4),
            .circle(cx: 12, cy: 12, r: 10),
        ],
        "appearance": [
            .circle(cx: 12, cy: 12, r: 10),
            .line(x1: 12, y1: 2, x2: 12, y2: 22),
            .line(x1: 12, y1: 8.11, x2: 20.22, y2: 8.11),
            .line(x1: 12, y1: 12, x2: 21.44, y2: 12),
            .line(x1: 12, y1: 15.89, x2: 20.22, y2: 15.89),
        ],
        "keyboard": [
            .circle(cx: 12, cy: 12, r: 10),
            .path("M8.75 15.25 15.25 8.75"),
            .path("M10.5 8.75h4.75v4.75", strokeScale: 2.0 / 1.75),
        ],
        "about": [
            .circle(cx: 12, cy: 12, r: 10),
            .path("M12 16v-4"),
            .path("M12 8h.01"),
        ],
        // Matching Mobile Home & Toolbar Memoh Outline Icons
        "files": [
            .path("M15 2h-4a2 2 0 0 0-2 2v11a2 2 0 0 0 2 2h8a2 2 0 0 0 2-2V8"),
            .path("M16.706 2.706A2.4 2.4 0 0 0 15 2v5a1 1 0 0 0 1 1h5a2.4 2.4 0 0 0-.706-1.706z"),
            .path("M5 7a2 2 0 0 0-2 2v11a2 2 0 0 0 2 2h8a2 2 0 0 0 1.732-1"),
        ],
        "schedule": [
            .path("M8 2v4"),
            .path("M16 2v4"),
            .rect(x: 3, y: 4, width: 18, height: 18, rx: 2),
            .path("M3 10h18"),
        ],
        "bot-settings": [
            .path("M14 17H5"),
            .path("M19 7h-9"),
            .circle(cx: 17, cy: 17, r: 3),
            .circle(cx: 7, cy: 7, r: 3),
        ],
        "settings": [
            .path("M10.343 3.94c.09-.542.56-.94 1.11-.94h1.093c.55 0 1.02.398 1.11.94l.149.894c.07.424.384.764.78.93.398.164.855.142 1.205-.108l.737-.527a1.125 1.125 0 0 1 1.45.12l.773.774c.39.389.44 1.002.12 1.45l-.527.737c-.25.35-.272.806-.107 1.204.165.397.505.71.93.78l.893.15c.543.09.94.559.94 1.109v1.094c0 .55-.397 1.02-.94 1.11l-.894.149c-.424.07-.764.383-.929.78-.165.398-.143.854.107 1.204l.527.738c.32.447.269 1.06-.12 1.45l-.774.773a1.125 1.125 0 0 1-1.449.12l-.738-.527c-.35-.25-.806-.272-1.203-.107-.398.165-.71.505-.781.929l-.149.894c-.09.542-.56.94-1.11.94h-1.094c-.55 0-1.019-.398-1.11-.94l-.148-.894c-.071-.424-.384-.764-.781-.93-.398-.164-.854-.142-1.204.108l-.738.527c-.447.32-1.06.269-1.45-.12l-.773-.774a1.125 1.125 0 0 1-.12-1.45l.527-.737c.25-.35.272-.806.108-1.204-.165-.397-.506-.71-.93-.78l-.894-.15c-.542-.09-.94-.56-.94-1.109v-1.094c0-.55.398-1.02.94-1.11l.894-.149c.424-.07.765-.383.93-.78.165-.398.143-.854-.108-1.204l-.526-.738a1.125 1.125 0 0 1 .12-1.45l.773-.773a1.125 1.125 0 0 1 1.45-.12l.737.527c.35.25.807.272 1.204.107.397-.165.71-.505.78-.929l.15-.894Z"),
            .path("M15 12a3 3 0 1 1-6 0 3 3 0 0 1 6 0Z"),
        ],
        "search": [
            .path("m21 21-4.34-4.34"),
            .circle(cx: 11, cy: 11, r: 8),
        ],
        "new-session": [
            .path("M12 3H5a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7"),
            .path("M18.375 2.625a1 1 0 0 1 3 3l-9.013 9.014a2 2 0 0 1-.853.505l-2.873.84a.5.5 0 0 1-.62-.62l.84-2.873a2 2 0 0 1 .506-.852z"),
        ],
        "terminal": [
            .path("M12 19h8"),
            .path("m4 17 6-6-6-6"),
        ],
        "globe": [
            .circle(cx: 12, cy: 12, r: 10),
            .path("M12 2a14.5 14.5 0 0 0 0 20 14.5 14.5 0 0 0 0-20"),
            .path("M2 12h20"),
        ],
    ]

    static func image(for key: String, pointSize: CGFloat = 20, baseStroke: CGFloat = 1.75) -> UIImage? {
        guard let shapes = catalog[key] else {
            let symConfig = UIImage.SymbolConfiguration(pointSize: pointSize * 0.85, weight: .regular)
            return UIImage(systemName: key, withConfiguration: symConfig)
        }
        let scale = max(3.0, UITraitCollection.current.displayScale)
        let cacheKey = "\(key)|\(pointSize)|\(baseStroke)|\(scale)"
        if let cached = cache[cacheKey] {
            return cached
        }

        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = false
        let size = CGSize(width: pointSize, height: pointSize)
        let renderer = UIGraphicsImageRenderer(size: size, format: format)

        let rendered = renderer.image { rendererCtx in
            let cg = rendererCtx.cgContext
            let unit = pointSize / 24.0
            cg.saveGState()
            cg.scaleBy(x: unit, y: unit)
            cg.setStrokeColor(UIColor.black.cgColor)
            cg.setLineCap(.round)
            cg.setLineJoin(.round)

            for shape in shapes {
                switch shape {
                case let .path(d, strokeScale, flipX):
                    cg.saveGState()
                    if flipX {
                        cg.translateBy(x: 24.0, y: 0.0)
                        cg.scaleBy(x: -1.0, y: 1.0)
                    }
                    cg.setLineWidth(baseStroke * strokeScale)
                    cg.addPath(SVGPathParser.parse(d))
                    cg.strokePath()
                    cg.restoreGState()

                case let .circle(cx, cy, r, strokeScale):
                    cg.setLineWidth(baseStroke * strokeScale)
                    cg.strokeEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2.0, height: r * 2.0))

                case let .rect(x, y, width, height, rx, strokeScale):
                    cg.setLineWidth(baseStroke * strokeScale)
                    let bz = UIBezierPath(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerRadius: rx)
                    cg.addPath(bz.cgPath)
                    cg.strokePath()

                case let .line(x1, y1, x2, y2, strokeScale):
                    cg.setLineWidth(baseStroke * strokeScale)
                    cg.move(to: CGPoint(x: x1, y: y1))
                    cg.addLine(to: CGPoint(x: x2, y: y2))
                    cg.strokePath()
                }
            }
            cg.restoreGState()
        }.withRenderingMode(.alwaysTemplate)

        cache[cacheKey] = rendered
        return rendered
    }
}

private enum SVGPathParser {

    static func parse(_ d: String) -> CGPath {
        let path = CGMutablePath()
        let chars = Array(d.unicodeScalars)
        let n = chars.count
        var i = 0

        func skipSeparators() {
            while i < n {
                let v = chars[i].value
                if v == 32 || v == 9 || v == 10 || v == 13 || v == 44 {
                    i += 1
                } else {
                    break
                }
            }
        }

        func isCommandScalar(_ s: UnicodeScalar) -> Bool {
            switch s {
            case "M", "m", "L", "l", "H", "h", "V", "v",
                 "C", "c", "S", "s", "Q", "q", "T", "t",
                 "A", "a", "Z", "z":
                return true
            default:
                return false
            }
        }

        func readNumber() -> CGFloat? {
            skipSeparators()
            guard i < n else { return nil }
            let start = i
            var seenDot = false
            var seenExp = false

            if chars[i] == "+" || chars[i] == "-" {
                i += 1
            }
            var hasDigits = false
            while i < n {
                let c = chars[i]
                if c >= "0" && c <= "9" {
                    hasDigits = true
                    i += 1
                } else if c == "." && !seenDot && !seenExp {
                    seenDot = true
                    i += 1
                } else if (c == "e" || c == "E") && hasDigits && !seenExp {
                    seenExp = true
                    i += 1
                    if i < n && (chars[i] == "+" || chars[i] == "-") {
                        i += 1
                    }
                } else {
                    break
                }
            }
            guard hasDigits else {
                i = start
                return nil
            }
            var s = ""
            s.unicodeScalars.append(contentsOf: chars[start..<i])
            guard let val = Double(s) else { return nil }
            return CGFloat(val)
        }

        func readFlag() -> Bool? {
            skipSeparators()
            guard i < n else { return nil }
            if chars[i] == "0" {
                i += 1
                return false
            }
            if chars[i] == "1" {
                i += 1
                return true
            }
            return nil
        }

        var cur = CGPoint.zero
        var subpathStart = CGPoint.zero
        var lastControl: CGPoint?
        var lastCmd: UnicodeScalar = " "

        while i < n {
            skipSeparators()
            guard i < n else { break }

            var cmd = lastCmd
            if isCommandScalar(chars[i]) {
                cmd = chars[i]
                i += 1
            } else if cmd == " " {
                break
            }

            if cmd == "Z" || cmd == "z" {
                path.closeSubpath()
                cur = subpathStart
                lastControl = nil
                lastCmd = cmd
                continue
            }

            switch cmd {
            case "M", "m":
                guard let x = readNumber(), let y = readNumber() else { break }
                let pt = (cmd == "m") ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y)
                path.move(to: pt)
                cur = pt
                subpathStart = pt
                lastControl = nil
                lastCmd = (cmd == "m") ? "l" : "L"

            case "L", "l":
                guard let x = readNumber(), let y = readNumber() else { break }
                let pt = (cmd == "l") ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y)
                path.addLine(to: pt)
                cur = pt
                lastControl = nil
                lastCmd = cmd

            case "H", "h":
                guard let x = readNumber() else { break }
                let pt = CGPoint(x: (cmd == "h") ? cur.x + x : x, y: cur.y)
                path.addLine(to: pt)
                cur = pt
                lastControl = nil
                lastCmd = cmd

            case "V", "v":
                guard let y = readNumber() else { break }
                let pt = CGPoint(x: cur.x, y: (cmd == "v") ? cur.y + y : y)
                path.addLine(to: pt)
                cur = pt
                lastControl = nil
                lastCmd = cmd

            case "C", "c":
                guard let x1 = readNumber(), let y1 = readNumber(),
                      let x2 = readNumber(), let y2 = readNumber(),
                      let x = readNumber(), let y = readNumber() else { break }
                let rel = (cmd == "c")
                let c1 = rel ? CGPoint(x: cur.x + x1, y: cur.y + y1) : CGPoint(x: x1, y: y1)
                let c2 = rel ? CGPoint(x: cur.x + x2, y: cur.y + y2) : CGPoint(x: x2, y: y2)
                let pt = rel ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y)
                path.addCurve(to: pt, control1: c1, control2: c2)
                lastControl = c2
                cur = pt
                lastCmd = cmd

            case "S", "s":
                guard let x2 = readNumber(), let y2 = readNumber(),
                      let x = readNumber(), let y = readNumber() else { break }
                let rel = (cmd == "s")
                let c1: CGPoint
                if let lc = lastControl, (lastCmd == "C" || lastCmd == "c" || lastCmd == "S" || lastCmd == "s") {
                    c1 = CGPoint(x: 2 * cur.x - lc.x, y: 2 * cur.y - lc.y)
                } else {
                    c1 = cur
                }
                let c2 = rel ? CGPoint(x: cur.x + x2, y: cur.y + y2) : CGPoint(x: x2, y: y2)
                let pt = rel ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y)
                path.addCurve(to: pt, control1: c1, control2: c2)
                lastControl = c2
                cur = pt
                lastCmd = cmd

            case "Q", "q":
                guard let x1 = readNumber(), let y1 = readNumber(),
                      let x = readNumber(), let y = readNumber() else { break }
                let rel = (cmd == "q")
                let c1 = rel ? CGPoint(x: cur.x + x1, y: cur.y + y1) : CGPoint(x: x1, y: y1)
                let pt = rel ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y)
                path.addQuadCurve(to: pt, control: c1)
                lastControl = c1
                cur = pt
                lastCmd = cmd

            case "T", "t":
                guard let x = readNumber(), let y = readNumber() else { break }
                let rel = (cmd == "t")
                let c1: CGPoint
                if let lc = lastControl, (lastCmd == "Q" || lastCmd == "q" || lastCmd == "T" || lastCmd == "t") {
                    c1 = CGPoint(x: 2 * cur.x - lc.x, y: 2 * cur.y - lc.y)
                } else {
                    c1 = cur
                }
                let pt = rel ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y)
                path.addQuadCurve(to: pt, control: c1)
                lastControl = c1
                cur = pt
                lastCmd = cmd

            case "A", "a":
                guard let rxRaw = readNumber(),
                      let ryRaw = readNumber(),
                      let xRotDeg = readNumber(),
                      let largeArc = readFlag(),
                      let sweep = readFlag(),
                      let x = readNumber(),
                      let y = readNumber() else { break }
                let rel = (cmd == "a")
                let endPt = rel ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y)
                appendEllipticalArc(
                    to: path,
                    from: cur,
                    end: endPt,
                    rx: rxRaw,
                    ry: ryRaw,
                    xAxisRotationDegrees: xRotDeg,
                    largeArcFlag: largeArc,
                    sweepFlag: sweep
                )
                cur = endPt
                lastControl = nil
                lastCmd = cmd

            default:
                i += 1
            }
        }
        return path
    }

    private static func appendEllipticalArc(
        to path: CGMutablePath,
        from p1: CGPoint,
        end p2: CGPoint,
        rx rxIn: CGFloat,
        ry ryIn: CGFloat,
        xAxisRotationDegrees: CGFloat,
        largeArcFlag: Bool,
        sweepFlag: Bool
    ) {
        if p1 == p2 { return }
        var rx = abs(rxIn)
        var ry = abs(ryIn)
        if rx < 1e-6 || ry < 1e-6 {
            path.addLine(to: p2)
            return
        }

        let phi = xAxisRotationDegrees * .pi / 180.0
        let cosPhi = cos(phi)
        let sinPhi = sin(phi)

        let dx2 = (p1.x - p2.x) * 0.5
        let dy2 = (p1.y - p2.y) * 0.5
        let x1p = cosPhi * dx2 + sinPhi * dy2
        let y1p = -sinPhi * dx2 + cosPhi * dy2

        let x1p2 = x1p * x1p
        let y1p2 = y1p * y1p
        var rx2 = rx * rx
        var ry2 = ry * ry

        let lambda = x1p2 / rx2 + y1p2 / ry2
        if lambda > 1.0 {
            let s = sqrt(lambda)
            rx *= s
            ry *= s
            rx2 = rx * rx
            ry2 = ry * ry
        }

        let num = max(0.0, rx2 * ry2 - rx2 * y1p2 - ry2 * x1p2)
        let den = rx2 * y1p2 + ry2 * x1p2
        let sign: CGFloat = (largeArcFlag == sweepFlag) ? -1.0 : 1.0
        let coef = sign * (den > 1e-9 ? sqrt(num / den) : 0.0)

        let cxp = coef * (rx * y1p / ry)
        let cyp = coef * (-ry * x1p / rx)

        let cx = cosPhi * cxp - sinPhi * cyp + (p1.x + p2.x) * 0.5
        let cy = sinPhi * cxp + cosPhi * cyp + (p1.y + p2.y) * 0.5

        func vecAngle(_ ux: CGFloat, _ uy: CGFloat, _ vx: CGFloat, _ vy: CGFloat) -> CGFloat {
            return atan2(ux * vy - uy * vx, ux * vx + uy * vy)
        }

        let ux = (x1p - cxp) / rx
        let uy = (y1p - cyp) / ry
        let vx = (-x1p - cxp) / rx
        let vy = (-y1p - cyp) / ry

        let theta1 = vecAngle(1.0, 0.0, ux, uy)
        var deltaTheta = vecAngle(ux, uy, vx, vy)
        if !sweepFlag && deltaTheta > 0 {
            deltaTheta -= 2.0 * .pi
        } else if sweepFlag && deltaTheta < 0 {
            deltaTheta += 2.0 * .pi
        }

        let segments = max(1, Int(ceil(abs(deltaTheta) / (.pi * 0.5))))
        let dTheta = deltaTheta / CGFloat(segments)
        let alpha = (4.0 / 3.0) * tan(dTheta * 0.25)

        func mapUnitPoint(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            return CGPoint(
                x: cx + cosPhi * rx * x - sinPhi * ry * y,
                y: cy + sinPhi * rx * x + cosPhi * ry * y
            )
        }

        var t1 = theta1
        for _ in 0..<segments {
            let t2 = t1 + dTheta
            let cos1 = cos(t1), sin1 = sin(t1)
            let cos2 = cos(t2), sin2 = sin(t2)

            let c1 = mapUnitPoint(cos1 - alpha * sin1, sin1 + alpha * cos1)
            let c2 = mapUnitPoint(cos2 + alpha * sin2, sin2 - alpha * cos2)
            let end = mapUnitPoint(cos2, sin2)
            path.addCurve(to: end, control1: c1, control2: c2)
            t1 = t2
        }
    }
}

// MARK: - Genuine iOS 27 Native Settings Index List (`/settings`)

@MainActor
final class NativeSettingsListViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    var onDismiss: (() -> Void)?
    var onSelectItem: ((NativeSettingsRowItem) -> Void)?

    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private var groups: [NativeSettingsGroup]

    init(title: String, groups: [NativeSettingsGroup]) {
        self.groups = groups
        super.init(nibName: nil, bundle: nil)
        self.navigationItem.title = title
        self.navigationItem.backButtonDisplayMode = .minimal
        if #available(iOS 26.0, *) {
            self.navigationItem.largeTitleDisplayMode = .never
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        extendedLayoutIncludesOpaqueBars = true
        view.backgroundColor = .systemGroupedBackground

        tableView.frame = view.bounds
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        tableView.backgroundColor = .systemGroupedBackground
        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 52
        if #available(iOS 26.0, *) {
            tableView.topEdgeEffect.style = .soft
        }
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "SettingsCell")
        view.addSubview(tableView)
        setContentScrollView(tableView, for: .top)

        let closeItem = UIBarButtonItem(
            systemItem: .close,
            primaryAction: UIAction { [weak self] _ in
                self?.onDismiss?()
            }
        )
        closeItem.identifier = "settings.close"
        closeItem.accessibilityIdentifier = "settings.close"
        navigationItem.setLeftBarButton(closeItem, animated: false)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Standard UIKit interactive pop deselection animation
        if let selected = tableView.indexPathForSelectedRow {
            if let coordinator = transitionCoordinator {
                coordinator.animate(alongsideTransition: { [weak self] _ in
                    self?.tableView.deselectRow(at: selected, animated: true)
                }, completion: { [weak self] ctx in
                    if ctx.isCancelled {
                        self?.tableView.selectRow(at: selected, animated: false, scrollPosition: .none)
                    }
                })
            } else {
                tableView.deselectRow(at: selected, animated: animated)
            }
        }
    }

    func configure(title: String, groups: [NativeSettingsGroup]) {
        if navigationItem.title != title {
            navigationItem.title = title
        }
        let groupsChanged = (self.groups != groups)
        self.groups = groups
        if isViewLoaded && groupsChanged {
            if let coordinator = navigationController?.transitionCoordinator {
                coordinator.animate(alongsideTransition: nil) { [weak self] _ in
                    self?.tableView.reloadData()
                }
            } else {
                tableView.reloadData()
            }
        }
    }

    func numberOfSections(in tableView: UITableView) -> Int {
        return groups.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return groups[section].items.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        let label = groups[section].label.trimmingCharacters(in: .whitespacesAndNewlines)
        return label.isEmpty ? nil : label
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "SettingsCell", for: indexPath)
        let item = groups[indexPath.section].items[indexPath.row]

        var content = UIListContentConfiguration.cell()
        content.text = item.title
        content.textProperties.font = .preferredFont(forTextStyle: .body)
        content.textProperties.color = .label

        content.image = MemohVectorIcons.image(for: item.icon, pointSize: 20, baseStroke: 1.75)
            ?? MemohVectorIcons.image(for: "settings", pointSize: 20, baseStroke: 1.75)
        content.imageProperties.tintColor = .secondaryLabel
        content.imageProperties.maximumSize = CGSize(width: 20, height: 20)
        content.imageProperties.reservedLayoutSize = CGSize(width: 24, height: 0)
        content.imageToTextPadding = 12

        cell.contentConfiguration = content
        cell.accessoryType = .disclosureIndicator
        cell.accessibilityIdentifier = "settings.row.\(item.name)"
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let item = groups[indexPath.section].items[indexPath.row]
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        onSelectItem?(item)
    }
}

// MARK: - Genuine iOS 27 Native Usage Page (`/settings/usage`)

@MainActor
final class NativeUsageViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    var onAction: (([String: Any]) -> Void)?

    private enum SectionKind: Equatable {
        case filters
        case status
        case overview
        case emptyData
        case modelDistribution
        case dailyTokens
        case cacheBreakdown
        case cacheHitRate
        case records
    }

    fileprivate enum FilterRowKind: Equatable {
        case bot
        case timeRange
        case dateFrom
        case dateTo
        case sessionType
        case model
    }

    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let refreshControl = UIRefreshControl()
    private var state: NativeUsageState
    private var sections: [SectionKind] = [.filters, .status]
    private var filterRows: [FilterRowKind] = [.bot, .timeRange, .sessionType, .model]

    private var hasEverLoadedOverview = false
    private var hasEverLoadedRecords = false
    private var isUsageRefetching = false
    private var isDatePickerOpen = false
    private var activePopUpMenuCount = 0
    private var pendingReceivedState: NativeUsageState?
    private var isObservingTransition = false

    private weak var activeOptionPickerVC: NativeUsageOptionPickerViewController?
    private var activeOptionPickerKind: FilterRowKind?

    init(initialState: NativeUsageState, fallbackTitle: String) {
        self.state = initialState
        super.init(nibName: nil, bundle: nil)
        self.navigationItem.title = initialState.isInitialized ? initialState.labels.title : fallbackTitle
        self.navigationItem.backButtonDisplayMode = .minimal
        if #available(iOS 26.0, *) {
            self.navigationItem.largeTitleDisplayMode = .never
        }
        updateLoadedWatermarks(from: initialState)
        let structure = Self.computeStructure(for: self.state)
        self.filterRows = structure.filterRows
        self.sections = structure.sections
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        extendedLayoutIncludesOpaqueBars = true
        view.backgroundColor = .systemGroupedBackground

        tableView.frame = view.bounds
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        tableView.backgroundColor = .systemGroupedBackground
        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 52
        if #available(iOS 26.0, *) {
            tableView.topEdgeEffect.style = .soft
        }

        refreshControl.addTarget(self, action: #selector(handlePullToRefresh), for: .valueChanged)
        tableView.refreshControl = refreshControl

        tableView.register(
            NativeUsageNavigationFilterCell.self,
            forCellReuseIdentifier: NativeUsageNavigationFilterCell.reuseId
        )
        tableView.register(
            NativeUsagePopUpFilterCell.self,
            forCellReuseIdentifier: NativeUsagePopUpFilterCell.reuseId
        )
        tableView.register(NativeUsageDatePickerCell.self, forCellReuseIdentifier: NativeUsageDatePickerCell.reuseId)
        tableView.register(NativeUsageOverviewGridCell.self, forCellReuseIdentifier: NativeUsageOverviewGridCell.reuseId)
        tableView.register(NativeUsageStatusCell.self, forCellReuseIdentifier: NativeUsageStatusCell.reuseId)
        tableView.register(NativeUsageRecordCell.self, forCellReuseIdentifier: NativeUsageRecordCell.reuseId)
        tableView.register(NativeUsagePaginationCell.self, forCellReuseIdentifier: NativeUsagePaginationCell.reuseId)
        tableView.register(NativeUsageChartHostingCell.self, forCellReuseIdentifier: NativeUsageChartHostingCell.reuseId)

        view.addSubview(tableView)
        setContentScrollView(tableView, for: .top)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if let selected = tableView.indexPathForSelectedRow {
            if let coordinator = transitionCoordinator {
                coordinator.animate(alongsideTransition: { [weak self] _ in
                    self?.tableView.deselectRow(at: selected, animated: true)
                }, completion: { [weak self] ctx in
                    if ctx.isCancelled {
                        self?.tableView.selectRow(at: selected, animated: false, scrollPosition: .none)
                    }
                })
            } else {
                tableView.deselectRow(at: selected, animated: animated)
            }
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        flushPendingStateIfIdle()
    }

    @objc private func handlePullToRefresh() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        onAction?(["type": "usageAction", "action": "refresh"])
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            guard let self, !self.state.isRefreshing else { return }
            if self.refreshControl.isRefreshing {
                self.refreshControl.endRefreshing()
            }
        }
    }

    func updateFallbackTitle(_ title: String) {
        if !state.isInitialized {
            navigationItem.title = title
        }
    }

    private func updateLoadedWatermarks(from incoming: NativeUsageState) {
        if !incoming.hasSelectedBot {
            hasEverLoadedOverview = false
            hasEverLoadedRecords = false
            return
        }
        if incoming.isInitialized && !incoming.isLoading {
            hasEverLoadedOverview = true
        }
        if incoming.isInitialized && !incoming.isRecordsLoading {
            hasEverLoadedRecords = true
        }
    }

    private func buildDisplayState(from incoming: NativeUsageState) -> NativeUsageState {
        updateLoadedWatermarks(from: incoming)
        var effective = incoming
        isUsageRefetching = incoming.isLoading && hasEverLoadedOverview

        if incoming.hasSelectedBot && incoming.isLoading && hasEverLoadedOverview {
            effective.isLoading = false
            effective.isRefreshing = true
            effective.hasData = self.state.hasData
            effective.totalInput = self.state.totalInput
            effective.totalOutput = self.state.totalOutput
            effective.avgCacheHitRate = self.state.avgCacheHitRate
            effective.totalReasoning = self.state.totalReasoning
            effective.modelBreakdown = self.state.modelBreakdown
            effective.dailySeries = self.state.dailySeries
        }

        if incoming.hasSelectedBot && incoming.isRecordsLoading && hasEverLoadedRecords {
            effective.isRecordsLoading = false
            effective.isRecordsFetching = true
            effective.records = self.state.records
            effective.recordsSummary = self.state.recordsSummary
            effective.recordsTotalPages = max(effective.recordsTotalPages, self.state.recordsTotalPages)
        }

        return effective
    }

    private static func computeStructure(for s: NativeUsageState) -> (sections: [SectionKind], filterRows: [FilterRowKind]) {
        var fRows: [FilterRowKind] = [.bot, .timeRange]
        if s.showCustomDates {
            fRows.append(.dateFrom)
            fRows.append(.dateTo)
        }
        fRows.append(.sessionType)
        fRows.append(.model)

        var secs: [SectionKind] = [.filters]
        if !s.isInitialized || s.isLoading || !s.hasSelectedBot {
            secs.append(.status)
        } else {
            secs.append(.overview)
            if s.hasData {
                if !s.modelBreakdown.isEmpty {
                    secs.append(.modelDistribution)
                }
                secs.append(.dailyTokens)
                secs.append(.cacheBreakdown)
                secs.append(.cacheHitRate)
            } else {
                secs.append(.emptyData)
            }
            secs.append(.records)
        }
        return (secs, fRows)
    }

    private static func recordsRowCount(for s: NativeUsageState) -> Int {
        if s.isRecordsLoading || s.records.isEmpty {
            return 1
        }
        return s.records.count + (s.recordsTotalPages > 1 ? 1 : 0)
    }

    func apply(state incomingState: NativeUsageState, fallbackTitle: String) {
        let targetTitle = incomingState.isInitialized ? incomingState.labels.title : fallbackTitle
        if navigationItem.title != targetTitle {
            navigationItem.title = targetTitle
        }

        if !incomingState.isRefreshing && refreshControl.isRefreshing {
            refreshControl.endRefreshing()
        }

        syncActiveOptionPicker(with: incomingState)

        if isDatePickerOpen || activePopUpMenuCount > 0 {
            pendingReceivedState = incomingState
            return
        }

        if let coordinator = navigationController?.transitionCoordinator {
            pendingReceivedState = incomingState
            // Still update visible filter value labels in place (zero structural mutation) so popping back
            // from Select Bot / Filter by Model shows the newly picked label immediately during the pop!
            applyNonStructuralFilterPreview(from: incomingState)
            observeTransitionCompletion(coordinator)
            return
        }

        pendingReceivedState = nil
        commitStateUpdate(incomingState)
    }

    private func applyNonStructuralFilterPreview(from incoming: NativeUsageState) {
        guard isViewLoaded else { return }
        state.selectedBotId = incoming.selectedBotId
        state.selectedBotDisplay = incoming.selectedBotDisplay
        state.botOptions = incoming.botOptions
        state.selectedModelId = incoming.selectedModelId
        state.selectedModelDisplay = incoming.selectedModelDisplay
        state.modelOptions = incoming.modelOptions
        state.selectedSessionType = incoming.selectedSessionType
        state.selectedSessionTypeDisplay = incoming.selectedSessionTypeDisplay
        state.sessionTypeOptions = incoming.sessionTypeOptions
        state.timeRangeDisplay = incoming.timeRangeDisplay
        state.rangeOptions = incoming.rangeOptions

        for indexPath in (tableView.indexPathsForVisibleRows ?? []) where sections[indexPath.section] == .filters {
            if let cell = tableView.cellForRow(at: indexPath) {
                configureFilterCell(cell, at: indexPath)
            }
        }
    }

    private func observeTransitionCompletion(_ coordinator: UIViewControllerTransitionCoordinator) {
        guard !isObservingTransition else { return }
        isObservingTransition = true
        coordinator.animate(alongsideTransition: nil) { [weak self] _ in
            guard let self else { return }
            self.isObservingTransition = false
            self.flushPendingStateIfIdle()
        }
    }

    private func flushPendingStateIfIdle() {
        guard !isDatePickerOpen,
              activePopUpMenuCount == 0,
              navigationController?.transitionCoordinator == nil,
              let pending = pendingReceivedState else {
            return
        }
        pendingReceivedState = nil
        commitStateUpdate(pending)
    }

    private func syncActiveOptionPicker(with s: NativeUsageState) {
        guard let picker = activeOptionPickerVC, let kind = activeOptionPickerKind else { return }
        switch kind {
        case .bot:
            picker.update(
                title: s.labels.selectBot,
                options: s.botOptions,
                selectedValue: s.selectedBotId,
                searchPlaceholder: s.labels.search,
                noResultsText: s.labels.noResults
            )
        case .model:
            picker.update(
                title: s.labels.filterByModel,
                options: s.modelOptions,
                selectedValue: s.selectedModelId,
                searchPlaceholder: s.labels.search,
                noResultsText: s.labels.noResults
            )
        default:
            break
        }
    }

    private func commitStateUpdate(_ incomingState: NativeUsageState) {
        let prevRefetching = isUsageRefetching
        let nextDisplay = buildDisplayState(from: incomingState)
        guard self.state != nextDisplay || prevRefetching != isUsageRefetching else { return }

        let oldSections = self.sections
        let oldFilterRows = self.filterRows
        let oldRecordsRows = Self.recordsRowCount(for: self.state)
        let oldRecordsHeader = headerTitle(for: .records, in: self.state)

        let nextStructure = Self.computeStructure(for: nextDisplay)
        let nextSections = nextStructure.sections
        let nextFilterRows = nextStructure.filterRows
        let nextRecordsRows = Self.recordsRowCount(for: nextDisplay)

        self.state = nextDisplay
        self.sections = nextSections
        self.filterRows = nextFilterRows

        guard isViewLoaded else { return }

        if view.window == nil {
            tableView.reloadData()
            return
        }

        // 1. Structural section set changed (e.g. cold initial load or switching to/from empty bot)
        if oldSections != nextSections {
            tableView.reloadData()
            return
        }

        // 2. Same sections: animate Custom Range inline date rows if toggled, and/or reload only Records if count changed
        let filterRowsChanged = (oldFilterRows != nextFilterRows)
        let recordsCountChanged = (oldRecordsRows != nextRecordsRows)

        if filterRowsChanged {
            let oldHasDates = oldFilterRows.contains(.dateFrom)
            let nextHasDates = nextFilterRows.contains(.dateFrom)
            if oldHasDates != nextHasDates {
                let datePaths = [IndexPath(row: 2, section: 0), IndexPath(row: 3, section: 0)]
                tableView.performBatchUpdates({
                    if nextHasDates {
                        tableView.insertRows(at: datePaths, with: .fade)
                    } else {
                        tableView.deleteRows(at: datePaths, with: .fade)
                    }
                }, completion: nil)
            } else {
                UIView.performWithoutAnimation {
                    tableView.reloadSections(IndexSet(integer: 0), with: .none)
                }
            }
        }

        if recordsCountChanged, let recordsSectionIndex = nextSections.firstIndex(of: .records) {
            UIView.performWithoutAnimation {
                tableView.reloadSections(IndexSet(integer: recordsSectionIndex), with: .none)
            }
        } else if let recordsSectionIndex = nextSections.firstIndex(of: .records) {
            let newRecordsHeader = headerTitle(for: .records, in: nextDisplay)
            if oldRecordsHeader != newRecordsHeader,
               let header = tableView.headerView(forSection: recordsSectionIndex) {
                header.textLabel?.text = newRecordsHeader
                header.setNeedsLayout()
            }
        }

        // 3. Reconfigure all visible cells smoothly in place — ZERO full-table reloadData() shockwave!
        for indexPath in (tableView.indexPathsForVisibleRows ?? []) {
            if recordsCountChanged && nextSections[indexPath.section] == .records {
                continue
            }
            if let cell = tableView.cellForRow(at: indexPath) {
                reconfigureVisibleCell(cell, at: indexPath)
            }
        }
    }

    private func headerTitle(for kind: SectionKind, in s: NativeUsageState) -> String? {
        switch kind {
        case .filters:
            return s.labels.filters
        case .overview:
            return s.labels.overview
        case .modelDistribution:
            return s.labels.modelDistribution
        case .dailyTokens:
            return s.labels.dailyTokens
        case .cacheBreakdown:
            return s.labels.cacheBreakdown
        case .cacheHitRate:
            return s.labels.cacheHitRate
        case .records:
            if s.recordsSummary.isEmpty {
                return s.labels.records
            }
            return "\(s.labels.records) (\(s.recordsSummary))"
        case .status, .emptyData:
            return nil
        }
    }

    // MARK: - UITableViewDataSource & UITableViewDelegate

    func numberOfSections(in tableView: UITableView) -> Int {
        return sections.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch sections[section] {
        case .filters:
            return filterRows.count
        case .status, .overview, .emptyData, .modelDistribution, .dailyTokens, .cacheBreakdown, .cacheHitRate:
            return 1
        case .records:
            return Self.recordsRowCount(for: state)
        }
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return headerTitle(for: sections[section], in: state)
    }

    func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
        guard sections[indexPath.section] == .filters else { return false }
        let kind = filterRows[indexPath.row]
        switch kind {
        case .bot:
            return !state.botOptions.isEmpty
        case .model:
            return !state.modelOptions.isEmpty
        default:
            return false
        }
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard sections[indexPath.section] == .filters else { return }
        let kind = filterRows[indexPath.row]
        switch kind {
        case .bot:
            guard !state.botOptions.isEmpty else {
                tableView.deselectRow(at: indexPath, animated: true)
                return
            }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            pushOptionPicker(
                kind: .bot,
                title: state.labels.selectBot,
                identifierPrefix: "usage.picker.bot",
                options: state.botOptions,
                selectedValue: state.selectedBotId
            ) { [weak self] picked in
                guard let self else { return }
                self.state.selectedBotId = picked.value
                self.state.selectedBotDisplay = picked.label
                self.onAction?(["type": "usageAction", "action": "selectBot", "value": picked.value])
            }

        case .model:
            guard !state.modelOptions.isEmpty else {
                tableView.deselectRow(at: indexPath, animated: true)
                return
            }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            pushOptionPicker(
                kind: .model,
                title: state.labels.filterByModel,
                identifierPrefix: "usage.picker.model",
                options: state.modelOptions,
                selectedValue: state.selectedModelId
            ) { [weak self] picked in
                guard let self else { return }
                self.state.selectedModelId = picked.value
                self.state.selectedModelDisplay = picked.label
                self.onAction?(["type": "usageAction", "action": "setModel", "value": picked.value])
            }

        default:
            tableView.deselectRow(at: indexPath, animated: false)
        }
    }

    private func pushOptionPicker(
        kind: FilterRowKind,
        title: String,
        identifierPrefix: String,
        options: [NativeUsageOption],
        selectedValue: String,
        onSelect: @escaping (NativeUsageOption) -> Void
    ) {
        guard let nav = navigationController,
              !(nav.topViewController is NativeUsageOptionPickerViewController) else {
            return
        }
        let picker = NativeUsageOptionPickerViewController(
            title: title,
            identifierPrefix: identifierPrefix,
            options: options,
            selectedValue: selectedValue,
            searchPlaceholder: state.labels.search,
            noResultsText: state.labels.noResults,
            onSelect: onSelect
        )
        activeOptionPickerVC = picker
        activeOptionPickerKind = kind
        nav.pushViewController(picker, animated: true)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let sectionKind = sections[indexPath.section]
        switch sectionKind {
        case .filters:
            return dequeueFilterCell(at: indexPath)

        case .status:
            let cell = tableView.dequeueReusableCell(
                withIdentifier: NativeUsageStatusCell.reuseId,
                for: indexPath
            ) as! NativeUsageStatusCell
            configureStatusCell(cell)
            return cell

        case .overview:
            let cell = tableView.dequeueReusableCell(
                withIdentifier: NativeUsageOverviewGridCell.reuseId,
                for: indexPath
            ) as! NativeUsageOverviewGridCell
            configureOverviewCell(cell)
            return cell

        case .emptyData:
            let cell = tableView.dequeueReusableCell(
                withIdentifier: NativeUsageStatusCell.reuseId,
                for: indexPath
            ) as! NativeUsageStatusCell
            cell.configure(loading: false, icon: "chart.bar", message: state.labels.noData)
            return cell

        case .modelDistribution, .dailyTokens, .cacheBreakdown, .cacheHitRate:
            let cell = tableView.dequeueReusableCell(
                withIdentifier: NativeUsageChartHostingCell.reuseId,
                for: indexPath
            ) as! NativeUsageChartHostingCell
            configureChartCell(cell, kind: sectionKind, force: true)
            return cell

        case .records:
            if state.isRecordsLoading {
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: NativeUsageStatusCell.reuseId,
                    for: indexPath
                ) as! NativeUsageStatusCell
                cell.configure(loading: true, icon: nil, message: "")
                return cell
            }
            if state.records.isEmpty {
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: NativeUsageStatusCell.reuseId,
                    for: indexPath
                ) as! NativeUsageStatusCell
                cell.configure(loading: false, icon: "list.bullet.rectangle", message: state.labels.noRecords)
                return cell
            }
            if indexPath.row == state.records.count {
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: NativeUsagePaginationCell.reuseId,
                    for: indexPath
                ) as! NativeUsagePaginationCell
                configurePaginationCell(cell)
                return cell
            }

            let cell = tableView.dequeueReusableCell(
                withIdentifier: NativeUsageRecordCell.reuseId,
                for: indexPath
            ) as! NativeUsageRecordCell
            configureRecordCell(cell, row: indexPath.row)
            return cell
        }
    }

    private func reconfigureVisibleCell(_ cell: UITableViewCell, at indexPath: IndexPath) {
        guard indexPath.section < sections.count else { return }
        let sectionKind = sections[indexPath.section]
        switch sectionKind {
        case .filters:
            configureFilterCell(cell, at: indexPath)
        case .status:
            if let statusCell = cell as? NativeUsageStatusCell {
                configureStatusCell(statusCell)
            }
        case .overview:
            if let ovCell = cell as? NativeUsageOverviewGridCell {
                configureOverviewCell(ovCell)
            }
        case .emptyData:
            if let statusCell = cell as? NativeUsageStatusCell {
                statusCell.configure(loading: false, icon: "chart.bar", message: state.labels.noData)
            }
        case .modelDistribution, .dailyTokens, .cacheBreakdown, .cacheHitRate:
            if let chartCell = cell as? NativeUsageChartHostingCell {
                configureChartCell(chartCell, kind: sectionKind, force: false)
            }
        case .records:
            if state.isRecordsLoading {
                (cell as? NativeUsageStatusCell)?.configure(loading: true, icon: nil, message: "")
            } else if state.records.isEmpty {
                (cell as? NativeUsageStatusCell)?.configure(
                    loading: false,
                    icon: "list.bullet.rectangle",
                    message: state.labels.noRecords
                )
            } else if indexPath.row == state.records.count {
                if let pageCell = cell as? NativeUsagePaginationCell {
                    configurePaginationCell(pageCell)
                }
            } else if indexPath.row < state.records.count {
                if let recCell = cell as? NativeUsageRecordCell {
                    configureRecordCell(recCell, row: indexPath.row)
                }
            }
        }
    }

    private func configureStatusCell(_ cell: NativeUsageStatusCell) {
        let loading = !state.isInitialized || state.isLoading
        cell.configure(
            loading: loading,
            icon: "cpu",
            message: loading ? "" : state.labels.selectBotPlaceholder
        )
    }

    private func configureOverviewCell(_ cell: NativeUsageOverviewGridCell) {
        cell.configure(
            items: [
                (state.labels.totalInputTokens, state.totalInput),
                (state.labels.totalOutputTokens, state.totalOutput),
                (state.labels.avgCacheHitRate, state.avgCacheHitRate),
                (state.labels.totalReasoningTokens, state.totalReasoning),
            ],
            dimmed: isUsageRefetching
        )
    }

    private func configureChartCell(_ cell: NativeUsageChartHostingCell, kind: SectionKind, force: Bool) {
        cell.contentView.alpha = isUsageRefetching ? 0.65 : 1.0
        switch kind {
        case .modelDistribution:
            let slices = state.modelBreakdown
            let chartType = state.modelChartType
            let labels = state.labels
            let sig = "modelDist|\(chartType)|\(slices)|\(labels.chartPie)|\(labels.chartBar)|\(labels.tokens)"
            guard force || cell.lastSignature != sig else { return }
            cell.lastSignature = sig
            cell.contentConfiguration = UIHostingConfiguration {
                NativeModelDistributionCardView(
                    chartType: chartType,
                    pieLabel: labels.chartPie,
                    barLabel: labels.chartBar,
                    inputLabel: labels.inputTokensSeries,
                    outputLabel: labels.outputTokensSeries,
                    tokensLabel: labels.tokens,
                    slices: slices,
                    onChangeChartType: { [weak self] nextType in
                        UISelectionFeedbackGenerator().selectionChanged()
                        self?.onAction?([
                            "type": "usageAction",
                            "action": "setChartType",
                            "value": nextType,
                        ])
                    }
                )
            }
            .margins(.all, 16)

        case .dailyTokens:
            let points = state.dailySeries
            let labels = state.labels
            let sig = "dailyTokens|\(points)|\(labels.totalInputSeries)|\(labels.totalOutputSeries)"
            guard force || cell.lastSignature != sig else { return }
            cell.lastSignature = sig
            cell.contentConfiguration = UIHostingConfiguration {
                NativeDailyStackedBarChartView(
                    points: points,
                    primaryLabel: labels.totalInputSeries,
                    secondaryLabel: labels.totalOutputSeries,
                    mode: .tokens
                )
            }
            .margins(.all, 16)

        case .cacheBreakdown:
            let points = state.dailySeries
            let labels = state.labels
            let sig = "cacheBreakdown|\(points)|\(labels.cacheReadSeries)|\(labels.noCacheSeries)"
            guard force || cell.lastSignature != sig else { return }
            cell.lastSignature = sig
            cell.contentConfiguration = UIHostingConfiguration {
                NativeDailyStackedBarChartView(
                    points: points,
                    primaryLabel: labels.cacheReadSeries,
                    secondaryLabel: labels.noCacheSeries,
                    mode: .cache
                )
            }
            .margins(.all, 16)

        case .cacheHitRate:
            let points = state.dailySeries
            let sig = "cacheHitRate|\(points)"
            guard force || cell.lastSignature != sig else { return }
            cell.lastSignature = sig
            cell.contentConfiguration = UIHostingConfiguration {
                NativeCacheHitRateChartView(points: points)
            }
            .margins(.all, 16)

        default:
            break
        }
    }

    private func configurePaginationCell(_ cell: NativeUsagePaginationCell) {
        let page = state.recordsPage
        let totalPages = state.recordsTotalPages
        cell.configure(
            page: page,
            totalPages: totalPages,
            onPrev: { [weak self] in
                guard page > 1 else { return }
                UISelectionFeedbackGenerator().selectionChanged()
                self?.onAction?(["type": "usageAction", "action": "setRecordsPage", "page": page - 1])
            },
            onNext: { [weak self] in
                guard page < totalPages else { return }
                UISelectionFeedbackGenerator().selectionChanged()
                self?.onAction?(["type": "usageAction", "action": "setRecordsPage", "page": page + 1])
            }
        )
    }

    private func configureRecordCell(_ cell: NativeUsageRecordCell, row: Int) {
        guard row < state.records.count else { return }
        let rec = state.records[row]
        cell.configure(
            item: rec,
            inLabel: state.labels.colInput,
            outLabel: state.labels.colOutput,
            dimmed: state.isRecordsFetching
        )
    }

    private func dequeueFilterCell(at indexPath: IndexPath) -> UITableViewCell {
        let kind = filterRows[indexPath.row]
        let cell: UITableViewCell
        switch kind {
        case .bot, .model:
            cell = tableView.dequeueReusableCell(
                withIdentifier: NativeUsageNavigationFilterCell.reuseId,
                for: indexPath
            )
        case .timeRange, .sessionType:
            cell = tableView.dequeueReusableCell(
                withIdentifier: NativeUsagePopUpFilterCell.reuseId,
                for: indexPath
            )
        case .dateFrom, .dateTo:
            cell = tableView.dequeueReusableCell(
                withIdentifier: NativeUsageDatePickerCell.reuseId,
                for: indexPath
            )
        }
        configureFilterCell(cell, at: indexPath)
        return cell
    }

    private func configureFilterCell(_ cell: UITableViewCell, at indexPath: IndexPath) {
        guard indexPath.row < filterRows.count else { return }
        let kind = filterRows[indexPath.row]
        switch kind {
        case .bot:
            (cell as? NativeUsageNavigationFilterCell)?.configure(
                title: state.labels.selectBot,
                valueText: state.selectedBotDisplay,
                identifier: "usage.filter.bot",
                enabled: !state.botOptions.isEmpty
            )

        case .model:
            (cell as? NativeUsageNavigationFilterCell)?.configure(
                title: state.labels.filterByModel,
                valueText: state.selectedModelDisplay,
                identifier: "usage.filter.model",
                enabled: !state.modelOptions.isEmpty
            )

        case .timeRange:
            (cell as? NativeUsagePopUpFilterCell)?.configure(
                title: state.labels.timeRange,
                valueText: state.timeRangeDisplay,
                identifier: "usage.filter.timeRange",
                options: state.rangeOptions,
                onMenuVisibilityChanged: { [weak self] visible in
                    self?.handlePopUpMenuVisibilityChanged(visible)
                },
                onSelect: { [weak self] picked in
                    UISelectionFeedbackGenerator().selectionChanged()
                    self?.onAction?(["type": "usageAction", "action": "setRangePreset", "value": picked])
                }
            )

        case .sessionType:
            (cell as? NativeUsagePopUpFilterCell)?.configure(
                title: state.labels.sessionType,
                valueText: state.selectedSessionTypeDisplay,
                identifier: "usage.filter.sessionType",
                options: state.sessionTypeOptions,
                onMenuVisibilityChanged: { [weak self] visible in
                    self?.handlePopUpMenuVisibilityChanged(visible)
                },
                onSelect: { [weak self] picked in
                    UISelectionFeedbackGenerator().selectionChanged()
                    self?.onAction?(["type": "usageAction", "action": "setSessionType", "value": picked])
                }
            )

        case .dateFrom:
            let curTo = state.dateToInclusive
            (cell as? NativeUsageDatePickerCell)?.configure(
                title: state.labels.dateFrom,
                isoDate: state.dateFromInclusive,
                maxIsoDate: curTo,
                minIsoDate: nil,
                identifier: "usage.filter.dateFrom",
                onEditingChanged: { [weak self] open in
                    self?.handleDatePickerOpenChanged(open)
                },
                onDatePicked: { [weak self] newFrom in
                    self?.onAction?([
                        "type": "usageAction",
                        "action": "setCustomRange",
                        "from": newFrom,
                        "to": curTo,
                    ])
                }
            )

        case .dateTo:
            let curFrom = state.dateFromInclusive
            (cell as? NativeUsageDatePickerCell)?.configure(
                title: state.labels.dateTo,
                isoDate: state.dateToInclusive,
                maxIsoDate: Self.todayIsoString(),
                minIsoDate: curFrom,
                identifier: "usage.filter.dateTo",
                onEditingChanged: { [weak self] open in
                    self?.handleDatePickerOpenChanged(open)
                },
                onDatePicked: { [weak self] newTo in
                    self?.onAction?([
                        "type": "usageAction",
                        "action": "setCustomRange",
                        "from": curFrom,
                        "to": newTo,
                    ])
                }
            )
        }
    }

    private func handlePopUpMenuVisibilityChanged(_ visible: Bool) {
        if visible {
            activePopUpMenuCount += 1
        } else {
            activePopUpMenuCount = max(0, activePopUpMenuCount - 1)
            if activePopUpMenuCount == 0 {
                flushPendingStateIfIdle()
            }
        }
    }

    private func handleDatePickerOpenChanged(_ open: Bool) {
        isDatePickerOpen = open
        if !open {
            flushPendingStateIfIdle()
        }
    }

    private static func todayIsoString() -> String {
        let fmt = DateFormatter()
        fmt.calendar = Calendar(identifier: .gregorian)
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: Date())
    }
}

// MARK: - Genuine iOS Settings Option Picker (`Select Bot` & `Filter by Model` — Zero Long-Menu Liquid Glass Ripple)

@MainActor
final class NativeUsageOptionPickerViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UISearchResultsUpdating {

    private let identifierPrefix: String
    private var allOptions: [NativeUsageOption]
    private var filteredOptions: [NativeUsageOption]
    private var selectedValue: String
    private var searchPlaceholder: String
    private var noResultsText: String
    private let onSelect: (NativeUsageOption) -> Void

    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private var searchController: UISearchController?
    private var hasCommittedSelection = false
    private var hasScrolledToInitialSelection = false

    init(
        title: String,
        identifierPrefix: String,
        options: [NativeUsageOption],
        selectedValue: String,
        searchPlaceholder: String,
        noResultsText: String,
        onSelect: @escaping (NativeUsageOption) -> Void
    ) {
        self.identifierPrefix = identifierPrefix
        self.allOptions = options
        self.filteredOptions = options
        self.selectedValue = selectedValue
        self.searchPlaceholder = searchPlaceholder
        self.noResultsText = noResultsText
        self.onSelect = onSelect
        super.init(nibName: nil, bundle: nil)
        self.navigationItem.title = title
        self.navigationItem.backButtonDisplayMode = .minimal
        if #available(iOS 26.0, *) {
            self.navigationItem.largeTitleDisplayMode = .never
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        extendedLayoutIncludesOpaqueBars = true
        definesPresentationContext = true
        view.backgroundColor = .systemGroupedBackground

        tableView.frame = view.bounds
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        tableView.backgroundColor = .systemGroupedBackground
        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 52
        tableView.keyboardDismissMode = .onDrag
        if #available(iOS 26.0, *) {
            tableView.topEdgeEffect.style = .soft
            tableView.bottomEdgeEffect.style = .soft
        }
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "OptionCell")
        view.addSubview(tableView)
        setContentScrollView(tableView, for: [.top, .bottom])

        configureSearchIfNeeded()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if !hasScrolledToInitialSelection {
            hasScrolledToInitialSelection = true
            if let idx = filteredOptions.firstIndex(where: { $0.value == selectedValue }), idx >= 6 {
                tableView.layoutIfNeeded()
                tableView.scrollToRow(at: IndexPath(row: idx, section: 0), at: .middle, animated: false)
            }
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        searchController?.searchBar.resignFirstResponder()
    }

    private func configureSearchIfNeeded() {
        if allOptions.count > 8 {
            if searchController == nil {
                let sc = UISearchController(searchResultsController: nil)
                sc.obscuresBackgroundDuringPresentation = false
                sc.hidesNavigationBarDuringPresentation = false
                sc.searchResultsUpdater = self
                sc.searchBar.placeholder = searchPlaceholder
                sc.searchBar.accessibilityIdentifier = "\(identifierPrefix).searchBar"
                sc.searchBar.searchTextField.accessibilityIdentifier = "\(identifierPrefix).search"
                searchController = sc
                navigationItem.searchController = sc
                navigationItem.hidesSearchBarWhenScrolling = false
            } else {
                searchController?.searchBar.placeholder = searchPlaceholder
            }
        } else if navigationItem.searchController != nil {
            navigationItem.searchController = nil
            searchController = nil
        }
    }

    func update(
        title: String,
        options: [NativeUsageOption],
        selectedValue: String,
        searchPlaceholder: String,
        noResultsText: String
    ) {
        guard !hasCommittedSelection else { return }
        if navigationItem.title != title {
            navigationItem.title = title
        }
        let changed = (self.allOptions != options || self.selectedValue != selectedValue)
        self.allOptions = options
        self.selectedValue = selectedValue
        self.searchPlaceholder = searchPlaceholder
        self.noResultsText = noResultsText
        if isViewLoaded {
            configureSearchIfNeeded()
            if changed {
                applyFilter(searchController?.searchBar.text ?? "")
            }
        }
    }

    func updateSearchResults(for searchController: UISearchController) {
        applyFilter(searchController.searchBar.text ?? "")
    }

    private func applyFilter(_ rawQuery: String) {
        let q = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty {
            filteredOptions = allOptions
        } else {
            filteredOptions = allOptions.filter {
                $0.label.localizedCaseInsensitiveContains(q) || $0.value.localizedCaseInsensitiveContains(q)
            }
        }
        if isViewLoaded {
            tableView.reloadData()
        }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return max(1, filteredOptions.count)
    }

    func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
        return !filteredOptions.isEmpty
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "OptionCell", for: indexPath)
        var content = UIListContentConfiguration.cell()
        if filteredOptions.isEmpty {
            content.text = noResultsText
            content.textProperties.font = .preferredFont(forTextStyle: .subheadline)
            content.textProperties.color = .secondaryLabel
            content.textProperties.alignment = .center
            cell.contentConfiguration = content
            cell.accessoryType = .none
            cell.selectionStyle = .none
            cell.accessibilityIdentifier = "\(identifierPrefix).empty"
            return cell
        }

        let opt = filteredOptions[indexPath.row]
        let isSelected = (opt.value == selectedValue)
        content.text = opt.label
        content.textProperties.font = .preferredFont(forTextStyle: .body)
        content.textProperties.color = .label
        content.textProperties.numberOfLines = 1
        cell.contentConfiguration = content
        cell.accessoryType = isSelected ? .checkmark : .none
        cell.selectionStyle = .default
        cell.accessibilityIdentifier = "\(identifierPrefix).option.\(opt.value)"
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard !hasCommittedSelection, indexPath.row < filteredOptions.count else {
            tableView.deselectRow(at: indexPath, animated: true)
            return
        }
        hasCommittedSelection = true
        tableView.deselectRow(at: indexPath, animated: true)

        let picked = filteredOptions[indexPath.row]
        selectedValue = picked.value
        for visiblePath in (tableView.indexPathsForVisibleRows ?? []) where visiblePath.row < filteredOptions.count {
            if let visibleCell = tableView.cellForRow(at: visiblePath) {
                visibleCell.accessoryType = (filteredOptions[visiblePath.row].value == picked.value) ? .checkmark : .none
            }
        }

        UISelectionFeedbackGenerator().selectionChanged()
        onSelect(picked)

        if let sc = searchController, sc.isActive {
            sc.searchBar.resignFirstResponder()
            sc.dismiss(animated: false) { [weak self] in
                self?.navigationController?.popViewController(animated: true)
            }
        } else {
            navigationController?.popViewController(animated: true)
        }
    }
}

// MARK: - Usage UIKit Cells (Settings Navigation Row, Clean Pop-Up Menu Accessory, UIDatePicker, 2x2 Metric Grid, Records)

private final class NativeUsageChartHostingCell: UITableViewCell {
    static let reuseId = "NativeUsageChartHostingCell"
    var lastSignature = ""

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

private final class NativeUsageNavigationFilterCell: UITableViewCell {
    static let reuseId = "NativeUsageNavigationFilterCell"

    private let titleLabel = UILabel()
    private let valueLabel = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        accessoryType = .disclosureIndicator

        titleLabel.font = .preferredFont(forTextStyle: .body)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.textColor = .label
        titleLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        valueLabel.font = .preferredFont(forTextStyle: .body)
        valueLabel.adjustsFontForContentSizeCategory = true
        valueLabel.textColor = .secondaryLabel
        valueLabel.textAlignment = .right
        valueLabel.numberOfLines = 1
        valueLabel.lineBreakMode = .byTruncatingTail
        valueLabel.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(titleLabel)
        contentView.addSubview(valueLabel)

        let h = contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: 52)
        h.priority = .defaultHigh

        let margins = contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            h,
            titleLabel.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            titleLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            titleLabel.topAnchor.constraint(greaterThanOrEqualTo: contentView.topAnchor, constant: 15),
            titleLabel.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -15),

            valueLabel.leadingAnchor.constraint(greaterThanOrEqualTo: titleLabel.trailingAnchor, constant: 14),
            valueLabel.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
            valueLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(title: String, valueText: String, identifier: String, enabled: Bool) {
        titleLabel.text = title
        valueLabel.text = valueText
        accessoryType = .disclosureIndicator
        selectionStyle = enabled ? .default : .none
        accessibilityIdentifier = identifier
        accessibilityValue = valueText
    }
}

private final class NativePopUpAccessoryButton: UIButton {
    var onMenuVisibilityChanged: ((Bool) -> Void)?
    private(set) var isMenuCurrentlyOpen = false

    override func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        willDisplayMenuFor configuration: UIContextMenuConfiguration,
        animator: (any UIContextMenuInteractionAnimating)?
    ) {
        super.contextMenuInteraction(interaction, willDisplayMenuFor: configuration, animator: animator)
        if !isMenuCurrentlyOpen {
            isMenuCurrentlyOpen = true
            onMenuVisibilityChanged?(true)
        }
    }

    override func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        willEndFor configuration: UIContextMenuConfiguration,
        animator: (any UIContextMenuInteractionAnimating)?
    ) {
        super.contextMenuInteraction(interaction, willEndFor: configuration, animator: animator)
        let finish = { [weak self] in
            guard let self, self.isMenuCurrentlyOpen else { return }
            self.isMenuCurrentlyOpen = false
            self.onMenuVisibilityChanged?(false)
        }
        if let animator {
            animator.addCompletion(finish)
        } else {
            finish()
        }
    }
}

private final class NativeUsagePopUpFilterCell: UITableViewCell {
    static let reuseId = "NativeUsagePopUpFilterCell"

    private let titleLabel = UILabel()
    private let popUpButton = NativePopUpAccessoryButton(type: .system)
    private var lastOptionsSignature = ""

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none

        titleLabel.font = .preferredFont(forTextStyle: .body)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.textColor = .label
        titleLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        var cfg = UIButton.Configuration.plain()
        cfg.background.backgroundColor = .clear
        cfg.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 10, bottom: 8, trailing: 0)
        cfg.imagePlacement = .trailing
        cfg.imagePadding = 5
        cfg.titleLineBreakMode = .byTruncatingTail
        cfg.baseForegroundColor = .secondaryLabel
        let symCfg = UIImage.SymbolConfiguration(pointSize: 12, weight: .semibold)
        cfg.image = UIImage(systemName: "chevron.up.chevron.down", withConfiguration: symCfg)
        cfg.imageColorTransformer = UIConfigurationColorTransformer { _ in .tertiaryLabel }

        popUpButton.configuration = cfg
        popUpButton.showsMenuAsPrimaryAction = true
        popUpButton.changesSelectionAsPrimaryAction = false
        popUpButton.preferredMenuElementOrder = .fixed
        popUpButton.contentHorizontalAlignment = .trailing
        popUpButton.setContentHuggingPriority(.required, for: .horizontal)
        popUpButton.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(titleLabel)
        contentView.addSubview(popUpButton)

        let heightConstraint = contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: 52)
        heightConstraint.priority = .defaultHigh

        let margins = contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            heightConstraint,
            titleLabel.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            titleLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            titleLabel.topAnchor.constraint(greaterThanOrEqualTo: contentView.topAnchor, constant: 15),
            titleLabel.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -15),

            popUpButton.leadingAnchor.constraint(greaterThanOrEqualTo: titleLabel.trailingAnchor, constant: 12),
            popUpButton.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
            popUpButton.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            popUpButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(
        title: String,
        valueText: String,
        identifier: String,
        options: [NativeUsageOption],
        onMenuVisibilityChanged: @escaping (Bool) -> Void,
        onSelect: @escaping (String) -> Void
    ) {
        titleLabel.text = title
        popUpButton.onMenuVisibilityChanged = onMenuVisibilityChanged
        popUpButton.accessibilityIdentifier = identifier
        popUpButton.accessibilityLabel = "\(title), \(valueText)"
        popUpButton.isEnabled = !options.isEmpty
        accessibilityIdentifier = "\(identifier).row"

        var cfg = popUpButton.configuration ?? .plain()
        var attr = AttributeContainer()
        attr.font = UIFont.preferredFont(forTextStyle: .body)
        attr.foregroundColor = UIColor.secondaryLabel
        cfg.attributedTitle = AttributedString(valueText, attributes: attr)
        popUpButton.configuration = cfg

        let sig = options.map { "\($0.value):\($0.label):\($0.selected)" }.joined(separator: "|")
        if !popUpButton.isMenuCurrentlyOpen && (sig != lastOptionsSignature || popUpButton.menu == nil) {
            lastOptionsSignature = sig
            let actions = options.map { opt in
                UIAction(
                    title: opt.label,
                    state: opt.selected ? .on : .off
                ) { _ in
                    onSelect(opt.value)
                }
            }
            popUpButton.menu = UIMenu(children: actions)
        }
    }
}

private final class NativeUsageDatePickerCell: UITableViewCell {
    static let reuseId = "NativeUsageDatePickerCell"

    private let titleLabel = UILabel()
    private let datePicker = UIDatePicker()
    private var onDatePicked: ((String) -> Void)?
    private var onEditingChanged: ((Bool) -> Void)?

    private static let isoFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none

        titleLabel.font = .preferredFont(forTextStyle: .body)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.textColor = .secondaryLabel
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        datePicker.datePickerMode = .date
        datePicker.preferredDatePickerStyle = .compact
        datePicker.translatesAutoresizingMaskIntoConstraints = false
        datePicker.addTarget(self, action: #selector(handleDateValueChanged), for: .valueChanged)
        datePicker.addTarget(self, action: #selector(handleEditingDidBegin), for: .editingDidBegin)
        datePicker.addTarget(self, action: #selector(handleEditingDidEnd), for: .editingDidEnd)

        contentView.addSubview(titleLabel)
        contentView.addSubview(datePicker)

        let heightConstraint = contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: 52)
        heightConstraint.priority = .defaultHigh

        let margins = contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            heightConstraint,
            titleLabel.leadingAnchor.constraint(equalTo: margins.leadingAnchor, constant: 12),
            titleLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            titleLabel.topAnchor.constraint(greaterThanOrEqualTo: contentView.topAnchor, constant: 15),
            titleLabel.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -15),

            datePicker.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
            datePicker.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            datePicker.leadingAnchor.constraint(greaterThanOrEqualTo: titleLabel.trailingAnchor, constant: 12),
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(
        title: String,
        isoDate: String,
        maxIsoDate: String?,
        minIsoDate: String?,
        identifier: String,
        onEditingChanged: @escaping (Bool) -> Void,
        onDatePicked: @escaping (String) -> Void
    ) {
        self.onEditingChanged = onEditingChanged
        self.onDatePicked = onDatePicked
        titleLabel.text = title
        self.accessibilityIdentifier = "\(identifier).cell"
        datePicker.accessibilityIdentifier = identifier

        datePicker.minimumDate = minIsoDate.flatMap { Self.isoFormatter.date(from: $0) }
        datePicker.maximumDate = maxIsoDate.flatMap { Self.isoFormatter.date(from: $0) }
        if let parsed = Self.isoFormatter.date(from: isoDate) {
            datePicker.setDate(parsed, animated: false)
        }
    }

    @objc private func handleDateValueChanged() {
        let nextIso = Self.isoFormatter.string(from: datePicker.date)
        onDatePicked?(nextIso)
    }

    @objc private func handleEditingDidBegin() {
        onEditingChanged?(true)
    }

    @objc private func handleEditingDidEnd() {
        onEditingChanged?(false)
    }
}

private final class NativeUsageOverviewGridCell: UITableViewCell {
    static let reuseId = "NativeUsageOverviewGridCell"

    private final class MetricTileView: UIView {
        let label = UILabel()
        let value = UILabel()

        override init(frame: CGRect) {
            super.init(frame: frame)
            backgroundColor = .secondarySystemGroupedBackground
            if #available(iOS 26.0, *) {
                cornerConfiguration = .corners(radius: .fixed(16))
            } else {
                layer.cornerRadius = 16
                layer.cornerCurve = .continuous
            }
            clipsToBounds = true

            label.font = .systemFont(ofSize: 12.5, weight: .medium)
            label.textColor = .secondaryLabel
            label.numberOfLines = 1
            label.adjustsFontSizeToFitWidth = true
            label.minimumScaleFactor = 0.8
            label.translatesAutoresizingMaskIntoConstraints = false

            value.font = .monospacedDigitSystemFont(ofSize: 24, weight: .semibold)
            value.textColor = .label
            value.numberOfLines = 1
            value.adjustsFontSizeToFitWidth = true
            value.minimumScaleFactor = 0.7
            value.translatesAutoresizingMaskIntoConstraints = false

            addSubview(label)
            addSubview(value)

            NSLayoutConstraint.activate([
                label.topAnchor.constraint(equalTo: topAnchor, constant: 14),
                label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
                label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),

                value.topAnchor.constraint(equalTo: label.bottomAnchor, constant: 8),
                value.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
                value.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
                value.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14),
            ])
        }

        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
    }

    private let tiles = [MetricTileView(), MetricTileView(), MetricTileView(), MetricTileView()]

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        backgroundColor = .clear
        backgroundConfiguration = .clear()

        let row1 = UIStackView(arrangedSubviews: [tiles[0], tiles[1]])
        row1.axis = .horizontal
        row1.distribution = .fillEqually
        row1.spacing = 12

        let row2 = UIStackView(arrangedSubviews: [tiles[2], tiles[3]])
        row2.axis = .horizontal
        row2.distribution = .fillEqually
        row2.spacing = 12

        let outer = UIStackView(arrangedSubviews: [row1, row2])
        outer.axis = .vertical
        outer.spacing = 12
        outer.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(outer)
        NSLayoutConstraint.activate([
            outer.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 2),
            outer.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            outer.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            outer.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -2),
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(items: [(String, String)], dimmed: Bool = false) {
        contentView.alpha = dimmed ? 0.65 : 1.0
        for (idx, tile) in tiles.enumerated() where idx < items.count {
            tile.label.text = items[idx].0
            tile.value.text = items[idx].1
            tile.accessibilityIdentifier = "usage.metric.\(idx)"
            tile.isAccessibilityElement = true
            tile.accessibilityLabel = "\(items[idx].0): \(items[idx].1)"
        }
    }
}

private final class NativeUsageStatusCell: UITableViewCell {
    static let reuseId = "NativeUsageStatusCell"

    private let spinner = UIActivityIndicatorView(style: .medium)
    private let iconView = UIImageView()
    private let messageLabel = UILabel()
    private let stack = UIStackView()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none

        spinner.hidesWhenStopped = true
        iconView.tintColor = .tertiaryLabel
        iconView.contentMode = .scaleAspectFit

        messageLabel.font = .systemFont(ofSize: 15, weight: .regular)
        messageLabel.textColor = .secondaryLabel
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0

        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 10
        stack.addArrangedSubview(spinner)
        stack.addArrangedSubview(iconView)
        stack.addArrangedSubview(messageLabel)
        stack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 32),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -32),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(loading: Bool, icon: String?, message: String) {
        if loading {
            spinner.startAnimating()
            iconView.isHidden = true
            messageLabel.isHidden = true
        } else {
            spinner.stopAnimating()
            if let icon {
                let cfg = UIImage.SymbolConfiguration(pointSize: 26, weight: .regular)
                iconView.image = UIImage(systemName: icon, withConfiguration: cfg)
                iconView.isHidden = false
            } else {
                iconView.isHidden = true
            }
            messageLabel.text = message
            messageLabel.isHidden = message.isEmpty
        }
    }
}

private final class NativeUsageRecordCell: UITableViewCell {
    static let reuseId = "NativeUsageRecordCell"

    private let modelLabel = UILabel()
    private let tokensLabel = UILabel()
    private let metaLabel = UILabel()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none

        modelLabel.font = .systemFont(ofSize: 15, weight: .medium)
        modelLabel.textColor = .label
        modelLabel.lineBreakMode = .byTruncatingTail
        modelLabel.translatesAutoresizingMaskIntoConstraints = false

        tokensLabel.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        tokensLabel.textColor = .label
        tokensLabel.textAlignment = .right
        tokensLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        tokensLabel.translatesAutoresizingMaskIntoConstraints = false

        metaLabel.font = .systemFont(ofSize: 12.5, weight: .regular)
        metaLabel.textColor = .secondaryLabel
        metaLabel.lineBreakMode = .byTruncatingTail
        metaLabel.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(modelLabel)
        contentView.addSubview(tokensLabel)
        contentView.addSubview(metaLabel)

        NSLayoutConstraint.activate([
            modelLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 11),
            modelLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            modelLabel.trailingAnchor.constraint(lessThanOrEqualTo: tokensLabel.leadingAnchor, constant: -10),

            tokensLabel.centerYAnchor.constraint(equalTo: modelLabel.centerYAnchor),
            tokensLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),

            metaLabel.topAnchor.constraint(equalTo: modelLabel.bottomAnchor, constant: 4),
            metaLabel.leadingAnchor.constraint(equalTo: modelLabel.leadingAnchor),
            metaLabel.trailingAnchor.constraint(equalTo: tokensLabel.trailingAnchor),
            metaLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -11),
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(item: NativeUsageRecordItem, inLabel: String, outLabel: String, dimmed: Bool) {
        modelLabel.text = item.model
        tokensLabel.text = "\(inLabel) \(item.inputFormatted) · \(outLabel) \(item.outputFormatted)"
        metaLabel.text = "\(item.time) · \(item.harness) · \(item.provider)"
        contentView.alpha = dimmed ? 0.6 : 1.0
    }
}

private final class NativeUsagePaginationCell: UITableViewCell {
    static let reuseId = "NativeUsagePaginationCell"

    private let prevButton = UIButton(type: .system)
    private let pageLabel = UILabel()
    private let nextButton = UIButton(type: .system)
    private var onPrev: (() -> Void)?
    private var onNext: (() -> Void)?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none

        prevButton.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        prevButton.accessibilityIdentifier = "usage.records.prev"
        prevButton.translatesAutoresizingMaskIntoConstraints = false
        prevButton.addAction(UIAction { [weak self] _ in self?.onPrev?() }, for: .touchUpInside)

        pageLabel.font = .monospacedDigitSystemFont(ofSize: 14, weight: .medium)
        pageLabel.textColor = .secondaryLabel
        pageLabel.textAlignment = .center
        pageLabel.translatesAutoresizingMaskIntoConstraints = false

        nextButton.setImage(UIImage(systemName: "chevron.right"), for: .normal)
        nextButton.accessibilityIdentifier = "usage.records.next"
        nextButton.translatesAutoresizingMaskIntoConstraints = false
        nextButton.addAction(UIAction { [weak self] _ in self?.onNext?() }, for: .touchUpInside)

        contentView.addSubview(prevButton)
        contentView.addSubview(pageLabel)
        contentView.addSubview(nextButton)

        let h = contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: 52)
        h.priority = .defaultHigh

        NSLayoutConstraint.activate([
            h,
            prevButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            prevButton.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            prevButton.widthAnchor.constraint(equalToConstant: 44),
            prevButton.heightAnchor.constraint(equalToConstant: 44),

            pageLabel.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            pageLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),

            nextButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            nextButton.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            nextButton.widthAnchor.constraint(equalToConstant: 44),
            nextButton.heightAnchor.constraint(equalToConstant: 44),
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(
        page: Int,
        totalPages: Int,
        onPrev: @escaping () -> Void,
        onNext: @escaping () -> Void
    ) {
        self.onPrev = onPrev
        self.onNext = onNext
        pageLabel.text = "\(page) / \(totalPages)"
        prevButton.isEnabled = page > 1
        nextButton.isEnabled = page < totalPages
    }
}

// MARK: - Genuine Native Swift Charts Views for Usage Page

private struct NativeModelDistributionCardView: View {
    let chartType: String
    let pieLabel: String
    let barLabel: String
    let inputLabel: String
    let outputLabel: String
    let tokensLabel: String
    let slices: [NativeUsageModelSlice]
    let onChangeChartType: (String) -> Void

    private static let palette: [Color] = [
        .primary,
        Color(uiColor: .secondaryLabel),
        Color(uiColor: .tertiaryLabel),
        .blue,
        .teal,
    ]

    private func sliceColor(_ idx: Int) -> Color {
        Self.palette[idx % Self.palette.count]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker(
                "",
                selection: Binding(
                    get: { chartType },
                    set: { next in
                        if next != chartType {
                            onChangeChartType(next)
                        }
                    }
                )
            ) {
                Text(pieLabel).tag("pie")
                Text(barLabel).tag("bar")
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("usage.chartTypePicker")

            if chartType == "bar" {
                Chart {
                    ForEach(slices) { item in
                        BarMark(
                            x: .value("Model", item.shortLabel),
                            y: .value(inputLabel, item.inputTokens)
                        )
                        .foregroundStyle(by: .value("Series", inputLabel))

                        BarMark(
                            x: .value("Model", item.shortLabel),
                            y: .value(outputLabel, item.outputTokens)
                        )
                        .foregroundStyle(by: .value("Series", outputLabel))
                    }
                }
                .chartForegroundStyleScale([
                    inputLabel: Color.primary,
                    outputLabel: Color(uiColor: .tertiaryLabel),
                ])
                .chartYAxis {
                    AxisMarks { value in
                        AxisGridLine()
                        if let v = value.as(Double.self) {
                            AxisValueLabel {
                                Text(formatCompactAxisNumber(v)).font(.system(size: 10))
                            }
                        }
                    }
                }
                .frame(height: 190)
            } else {
                Chart(Array(slices.enumerated()), id: \.element.id) { idx, item in
                    SectorMark(
                        angle: .value(tokensLabel, max(0.001, item.totalTokens)),
                        innerRadius: .ratio(0.58),
                        angularInset: 1.5
                    )
                    .cornerRadius(4)
                    .foregroundStyle(sliceColor(idx))
                }
                .chartLegend(.hidden)
                .frame(height: 176)
            }

            VStack(spacing: 8) {
                ForEach(Array(slices.enumerated()), id: \.element.id) { idx, item in
                    HStack(spacing: 8) {
                        Circle()
                            .fill(sliceColor(idx))
                            .frame(width: 8, height: 8)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.shortLabel)
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Text(item.provider)
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 8)
                        Text("\(item.formattedTotal) (\(item.sharePercent))")
                            .font(.system(size: 13, weight: .medium).monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}

private struct NativeDailyStackedBarChartView: View {
    enum Mode {
        case tokens
        case cache
    }

    let points: [NativeUsageDailyPoint]
    let primaryLabel: String
    let secondaryLabel: String
    let mode: Mode

    private var visibleAxisDays: Set<String> {
        guard !points.isEmpty else { return [] }
        let step = max(1, points.count / 5)
        var out = Set<String>()
        for (idx, pt) in points.enumerated() where idx % step == 0 || idx == points.count - 1 {
            out.insert(pt.shortDay)
        }
        return out
    }

    var body: some View {
        let axisDays = visibleAxisDays
        Chart {
            ForEach(points) { pt in
                let v1 = (mode == .tokens) ? pt.inputTokens : pt.cacheReadTokens
                let v2 = (mode == .tokens) ? pt.outputTokens : pt.noCacheTokens

                BarMark(
                    x: .value("Day", pt.shortDay),
                    y: .value(primaryLabel, v1)
                )
                .foregroundStyle(by: .value("Series", primaryLabel))

                BarMark(
                    x: .value("Day", pt.shortDay),
                    y: .value(secondaryLabel, v2)
                )
                .foregroundStyle(by: .value("Series", secondaryLabel))
            }
        }
        .chartForegroundStyleScale([
            primaryLabel: Color.primary,
            secondaryLabel: Color(uiColor: .tertiaryLabel),
        ])
        .chartYAxis {
            AxisMarks { value in
                AxisGridLine()
                if let v = value.as(Double.self) {
                    AxisValueLabel {
                        Text(formatCompactAxisNumber(v)).font(.system(size: 10))
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: points.map(\.shortDay)) { value in
                if let s = value.as(String.self), axisDays.contains(s) {
                    AxisValueLabel {
                        Text(s).font(.system(size: 10))
                    }
                }
            }
        }
        .frame(height: 185)
    }
}

private struct NativeCacheHitRateChartView: View {
    let points: [NativeUsageDailyPoint]

    private var visibleAxisDays: Set<String> {
        guard !points.isEmpty else { return [] }
        let step = max(1, points.count / 5)
        var out = Set<String>()
        for (idx, pt) in points.enumerated() where idx % step == 0 || idx == points.count - 1 {
            out.insert(pt.shortDay)
        }
        return out
    }

    var body: some View {
        let axisDays = visibleAxisDays
        Chart(points) { pt in
            AreaMark(
                x: .value("Day", pt.shortDay),
                y: .value("Rate", pt.cacheHitRate)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(
                LinearGradient(
                    colors: [Color.primary.opacity(0.18), Color.primary.opacity(0.0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            LineMark(
                x: .value("Day", pt.shortDay),
                y: .value("Rate", pt.cacheHitRate)
            )
            .interpolationMethod(.catmullRom)
            .lineStyle(StrokeStyle(lineWidth: 2))
            .foregroundStyle(Color.primary)
        }
        .chartYScale(domain: 0...100)
        .chartYAxis {
            AxisMarks(values: [0, 50, 100]) { value in
                AxisGridLine()
                if let v = value.as(Int.self) {
                    AxisValueLabel {
                        Text("\(v)%").font(.system(size: 10))
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: points.map(\.shortDay)) { value in
                if let s = value.as(String.self), axisDays.contains(s) {
                    AxisValueLabel {
                        Text(s).font(.system(size: 10))
                    }
                }
            }
        }
        .frame(height: 175)
    }
}

// MARK: - Instant Touch-Down UIKit Row Control (Used by NativeMobileHomeView)

final class InteractiveSheetRowControl: UIControl {

    private let highlightLayerView = UIView()
    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private let trailingImageView = UIImageView()
    private let showsDisclosure: Bool

    weak var topSeparator: UIView?
    weak var bottomSeparator: UIView?

    init(
        iconSystemName: String,
        title: String,
        destructive: Bool = false,
        showsDisclosure: Bool = false,
        height: CGFloat = 52
    ) {
        self.showsDisclosure = showsDisclosure
        super.init(frame: CGRect(x: 0, y: 0, width: 320, height: height))
        isExclusiveTouch = true
        isAccessibilityElement = true
        accessibilityLabel = title
        accessibilityTraits = .button

        highlightLayerView.backgroundColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor.white.withAlphaComponent(0.14)
                : UIColor.black.withAlphaComponent(0.08)
        }
        highlightLayerView.alpha = 0
        highlightLayerView.isUserInteractionEnabled = false
        addSubview(highlightLayerView)

        let tint: UIColor = destructive ? .systemRed : .label
        iconView.image = MemohVectorIcons.image(for: iconSystemName, pointSize: 20, baseStroke: 1.9)
        iconView.tintColor = tint
        iconView.contentMode = .center
        iconView.isUserInteractionEnabled = false

        titleLabel.text = title
        titleLabel.font = .preferredFont(forTextStyle: .body)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.textColor = tint
        titleLabel.isUserInteractionEnabled = false

        addSubview(iconView)
        addSubview(titleLabel)

        if showsDisclosure {
            let chevConfig = UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold)
            trailingImageView.image = UIImage(systemName: "chevron.right", withConfiguration: chevConfig)
            trailingImageView.tintColor = .tertiaryLabel
            trailingImageView.contentMode = .center
            trailingImageView.isUserInteractionEnabled = false
            addSubview(trailingImageView)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width
        let h = bounds.height
        highlightLayerView.frame = bounds
        iconView.frame = CGRect(x: 16, y: (h - 24) / 2, width: 24, height: 24)
        if showsDisclosure {
            trailingImageView.frame = CGRect(x: w - 16 - 14, y: (h - 16) / 2, width: 14, height: 16)
            titleLabel.frame = CGRect(x: 54, y: 0, width: max(0, trailingImageView.frame.minX - 62), height: h)
        } else {
            titleLabel.frame = CGRect(x: 54, y: 0, width: max(0, w - 70), height: h)
        }
    }

    override var isHighlighted: Bool {
        didSet {
            guard isHighlighted != oldValue else { return }
            if isHighlighted {
                highlightLayerView.layer.removeAllAnimations()
                highlightLayerView.alpha = 1
                topSeparator?.alpha = 0
                bottomSeparator?.alpha = 0
            } else {
                UIView.animate(withDuration: 0.22, delay: 0, options: [.curveEaseOut, .allowUserInteraction]) {
                    self.highlightLayerView.alpha = 0
                    self.topSeparator?.alpha = 1
                    self.bottomSeparator?.alpha = 1
                }
            }
        }
    }
}

// MARK: - Bot Pill Control (Selected Avatar Circle + Initials + Inverted Fill)

private final class NativeBotPillControl: UIControl {

    private let avatarCircle = UIView()
    private let avatarLabel = UILabel()
    private let nameLabel = UILabel()
    private let isSelectedBot: Bool

    init(bot: NativeBotItem) {
        self.isSelectedBot = bot.selected
        super.init(frame: .zero)
        isExclusiveTouch = true
        isAccessibilityElement = true
        accessibilityLabel = bot.name
        accessibilityTraits = bot.selected ? [.button, .selected] : [.button]
        accessibilityIdentifier = "home.bot.\(bot.id)"

        if #available(iOS 26.0, *) {
            cornerConfiguration = .capsule()
        } else {
            layer.cornerRadius = 24
            layer.cornerCurve = .continuous
        }
        clipsToBounds = true

        if bot.selected {
            backgroundColor = .label
            avatarCircle.backgroundColor = UIColor { traits in
                traits.userInterfaceStyle == .dark
                    ? UIColor(white: 0.80, alpha: 1.0)
                    : UIColor(white: 0.22, alpha: 1.0)
            }
            avatarLabel.textColor = .systemBackground
            nameLabel.textColor = .systemBackground
            nameLabel.font = .systemFont(ofSize: 15, weight: .semibold)
        } else {
            backgroundColor = .secondarySystemFill
            avatarCircle.isHidden = true
            nameLabel.textColor = .label
            nameLabel.font = .systemFont(ofSize: 15, weight: .medium)
        }

        avatarCircle.isUserInteractionEnabled = false
        if #available(iOS 26.0, *) {
            avatarCircle.cornerConfiguration = .capsule()
        } else {
            avatarCircle.layer.cornerRadius = 18
        }
        avatarLabel.text = Self.computeInitials(bot.name)
        avatarLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        avatarLabel.textAlignment = .center
        avatarLabel.isUserInteractionEnabled = false
        avatarCircle.addSubview(avatarLabel)

        nameLabel.text = bot.name
        nameLabel.lineBreakMode = .byTruncatingTail
        nameLabel.isUserInteractionEnabled = false

        addSubview(avatarCircle)
        addSubview(nameLabel)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    static func computeInitials(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "B" }
        let words = trimmed.split(whereSeparator: { $0.isWhitespace || $0 == "-" || $0 == "_" })
        if words.count >= 2, let c1 = words[0].first, let c2 = words[1].first {
            return "\(c1)\(c2)".uppercased()
        }
        return String(trimmed.prefix(2)).uppercased()
    }

    func preferredWidth() -> CGFloat {
        let font = nameLabel.font ?? .systemFont(ofSize: 15, weight: .medium)
        let textW = ceil(((nameLabel.text ?? "") as NSString).size(withAttributes: [.font: font]).width)
        if isSelectedBot {
            return min(204, max(88, 6 + 36 + 8 + textW + 16))
        }
        return min(172, max(64, 16 + textW + 16))
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let h = bounds.height
        let w = bounds.width
        if isSelectedBot {
            let avSize: CGFloat = 36
            avatarCircle.frame = CGRect(x: 6, y: (h - avSize) / 2, width: avSize, height: avSize)
            avatarLabel.frame = avatarCircle.bounds
            let textX = avatarCircle.frame.maxX + 8
            nameLabel.frame = CGRect(x: textX, y: 0, width: max(0, w - textX - 16), height: h)
        } else {
            nameLabel.frame = CGRect(x: 16, y: 0, width: max(0, w - 32), height: h)
        }
    }

    override var isHighlighted: Bool {
        didSet {
            alpha = isHighlighted ? 0.72 : 1.0
        }
    }
}

// MARK: - Genuine UIKit + iOS 27 Liquid Glass Mobile Home Page

@MainActor
final class NativeMobileHomeView: UIView, UITableViewDataSource, UITableViewDelegate {

    var onCloseToChat: (() -> Void)?
    var onSelectBot: ((String) -> Void)?
    var onSelectTool: ((String) -> Void)?
    var onSelectSession: ((NativeSessionItem) -> Void)?
    var onRenameSession: ((NativeSessionItem, NativeHomeLabels) -> Void)?
    var onDeleteSession: ((NativeSessionItem, NativeHomeLabels) -> Void)?
    var onLoadMoreSessions: (() -> Void)?
    var onTapSearch: (() -> Void)?
    var onTapSettings: (() -> Void)?
    var onTapNewSession: (() -> Void)?

    let botPillsScrollView = UIScrollView()
    private let botPillsMaskWrap = UIView()
    private let botPillsFadeMask = CAGradientLayer()
    private var botPillControls: [NativeBotPillControl] = []
    private var closeToChatButton: UIButton!

    private let tableView = UITableView(frame: .zero, style: .plain)
    private let headerContainer = UIView()
    private let toolsCardView = UIView()
    private var toolRowViews: [InteractiveSheetRowControl] = []
    private var toolSeparators: [UIView] = []
    private let recentsTitleLabel = UILabel()

    private let bottomDockWrap = UIView()
    private var dockGlassContainer: UIVisualEffectView!
    private var searchButton: UIButton!
    private var settingsButton: UIButton!
    private var newSessionButton: UIButton!

    private var bots: [NativeBotItem] = []
    private var tools: [NativeToolItem] = []
    private(set) var currentSessions: [NativeSessionItem] = []
    private var hasMoreSessions = false
    private var loadingSessions = false
    private(set) var currentLabels = NativeHomeLabels()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .systemBackground
        setupHierarchy()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func applyCanvasColor(_ color: UIColor) {
        backgroundColor = color
        tableView.backgroundColor = color
    }

    private func setupHierarchy() {
        botPillsScrollView.delegate = self
        botPillsScrollView.showsHorizontalScrollIndicator = false
        botPillsScrollView.alwaysBounceHorizontal = true
        botPillsScrollView.clipsToBounds = true
        botPillsScrollView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 8)

        botPillsFadeMask.startPoint = CGPoint(x: 0, y: 0.5)
        botPillsFadeMask.endPoint = CGPoint(x: 1, y: 0.5)
        botPillsMaskWrap.addSubview(botPillsScrollView)

        var closeCfg: UIButton.Configuration
        if #available(iOS 26.0, *) {
            closeCfg = .glass()
        } else {
            closeCfg = .gray()
        }
        closeCfg.cornerStyle = .capsule
        closeCfg.image = UIImage(
            systemName: "chevron.right",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
        )
        closeToChatButton = UIButton(configuration: closeCfg, primaryAction: UIAction { [weak self] _ in
            self?.onCloseToChat?()
        })
        closeToChatButton.accessibilityIdentifier = "home.closeToChat"

        addSubview(botPillsMaskWrap)
        addSubview(closeToChatButton)

        tableView.dataSource = self
        tableView.delegate = self
        tableView.separatorStyle = .none
        tableView.showsVerticalScrollIndicator = true
        tableView.backgroundColor = .clear
        if #available(iOS 26.0, *) {
            tableView.bottomEdgeEffect.style = .soft
        }
        tableView.register(NativeSessionCell.self, forCellReuseIdentifier: NativeSessionCell.reuseId)
        addSubview(tableView)

        toolsCardView.backgroundColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(white: 0.14, alpha: 1.0)
                : UIColor(red: 0.949, green: 0.949, blue: 0.969, alpha: 1.0)
        }
        if #available(iOS 26.0, *) {
            toolsCardView.cornerConfiguration = .corners(radius: .fixed(26))
        } else {
            toolsCardView.layer.cornerRadius = 26
            toolsCardView.layer.cornerCurve = .continuous
        }
        toolsCardView.clipsToBounds = true

        recentsTitleLabel.font = .systemFont(ofSize: 14, weight: .medium)
        recentsTitleLabel.textColor = .secondaryLabel
        recentsTitleLabel.text = currentLabels.recents

        headerContainer.addSubview(toolsCardView)
        headerContainer.addSubview(recentsTitleLabel)

        if #available(iOS 26.0, *) {
            let containerEffect = UIGlassContainerEffect()
            containerEffect.spacing = 10
            dockGlassContainer = UIVisualEffectView(effect: containerEffect)

            let edgeInteraction = UIScrollEdgeElementContainerInteraction()
            edgeInteraction.scrollView = tableView
            edgeInteraction.edge = .bottom
            bottomDockWrap.addInteraction(edgeInteraction)
        } else {
            dockGlassContainer = UIVisualEffectView(effect: nil)
        }

        var searchCfg: UIButton.Configuration
        var settingsCfg: UIButton.Configuration
        var newCfg: UIButton.Configuration
        if #available(iOS 26.0, *) {
            searchCfg = .glass()
            settingsCfg = .glass()
            newCfg = .prominentGlass()
        } else {
            searchCfg = .gray()
            settingsCfg = .gray()
            newCfg = .filled()
        }
        searchCfg.cornerStyle = .capsule
        searchCfg.image = MemohVectorIcons.image(for: "search", pointSize: 19, baseStroke: 2.0)
        searchCfg.imagePadding = 8
        searchCfg.titleAlignment = .leading
        searchCfg.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16)
        searchCfg.title = currentLabels.searchSessions

        settingsCfg.cornerStyle = .capsule
        settingsCfg.image = MemohVectorIcons.image(for: "settings", pointSize: 20, baseStroke: 1.85)

        newCfg.cornerStyle = .capsule
        newCfg.image = MemohVectorIcons.image(for: "new-session", pointSize: 19, baseStroke: 2.0)

        searchButton = UIButton(configuration: searchCfg, primaryAction: UIAction { [weak self] _ in
            self?.onTapSearch?()
        })
        searchButton.contentHorizontalAlignment = .leading
        searchButton.accessibilityIdentifier = "home.search"

        settingsButton = UIButton(configuration: settingsCfg, primaryAction: UIAction { [weak self] _ in
            self?.onTapSettings?()
        })
        settingsButton.accessibilityIdentifier = "home.settings"

        newSessionButton = UIButton(configuration: newCfg, primaryAction: UIAction { [weak self] _ in
            self?.onTapNewSession?()
        })
        newSessionButton.accessibilityIdentifier = "home.newSession"

        dockGlassContainer.contentView.addSubview(searchButton)
        dockGlassContainer.contentView.addSubview(settingsButton)
        dockGlassContainer.contentView.addSubview(newSessionButton)
        bottomDockWrap.addSubview(dockGlassContainer)
        addSubview(bottomDockWrap)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width
        let h = bounds.height
        let safeTop = window?.safeAreaInsets.top ?? safeAreaInsets.top
        let safeBottom = window?.safeAreaInsets.bottom ?? safeAreaInsets.bottom

        let topBarY = max(safeTop, 54) + 6
        let topBarH: CGFloat = 48
        closeToChatButton.frame = CGRect(x: w - 16 - 48, y: topBarY, width: 48, height: 48)
        let pillsW = max(0, closeToChatButton.frame.minX - 24)
        botPillsMaskWrap.frame = CGRect(x: 16, y: topBarY, width: pillsW, height: topBarH)
        botPillsScrollView.frame = botPillsMaskWrap.bounds
        layoutBotPills()

        let tableTop = topBarY + topBarH + 8
        tableView.frame = CGRect(x: 0, y: tableTop, width: w, height: max(0, h - tableTop))
        tableView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: max(safeBottom, 16) + 76, right: 0)

        layoutTableHeader(width: w)

        let dockH: CGFloat = 48
        let dockBottomPad = max(safeBottom, 12) + 6
        let dockY = h - dockBottomPad - dockH
        bottomDockWrap.frame = CGRect(x: 16, y: dockY, width: max(0, w - 32), height: dockH)
        dockGlassContainer.frame = bottomDockWrap.bounds

        let dockW = dockGlassContainer.bounds.width
        newSessionButton.frame = CGRect(x: dockW - 48, y: 0, width: 48, height: 48)
        settingsButton.frame = CGRect(x: newSessionButton.frame.minX - 10 - 48, y: 0, width: 48, height: 48)
        searchButton.frame = CGRect(x: 0, y: 0, width: max(0, settingsButton.frame.minX - 10), height: 48)
    }

    private func layoutBotPills() {
        var cursorX: CGFloat = 0
        let pillH: CGFloat = 48
        let pillY: CGFloat = (botPillsScrollView.bounds.height - pillH) / 2
        for pill in botPillControls {
            let pillW = pill.preferredWidth()
            pill.frame = CGRect(x: cursorX, y: pillY, width: pillW, height: pillH)
            cursorX += pillW + 8
        }
        let totalW = max(0, cursorX - 8)
        botPillsScrollView.contentSize = CGSize(width: totalW, height: botPillsScrollView.bounds.height)
        updateBotPillsMask()
    }

    private func updateBotPillsMask() {
        let viewW = botPillsScrollView.bounds.width
        let contentW = botPillsScrollView.contentSize.width
        guard viewW > 0, contentW > viewW + 2 else {
            botPillsMaskWrap.layer.mask = nil
            return
        }

        let offsetX = botPillsScrollView.contentOffset.x
        let clippedLeft = offsetX > 3
        let clippedRight = (offsetX + viewW) < (contentW - 3)

        if !clippedLeft && !clippedRight {
            botPillsMaskWrap.layer.mask = nil
            return
        }

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        botPillsFadeMask.frame = botPillsMaskWrap.bounds
        let leftFadeEnd = min(0.15, 16.0 / viewW)
        let rightFadeStart = max(0.85, 1.0 - (22.0 / viewW))
        botPillsFadeMask.colors = [
            (clippedLeft ? UIColor.clear : UIColor.black).cgColor,
            UIColor.black.cgColor,
            UIColor.black.cgColor,
            (clippedRight ? UIColor.clear : UIColor.black).cgColor,
        ]
        botPillsFadeMask.locations = [
            0.0,
            NSNumber(value: Double(leftFadeEnd)),
            NSNumber(value: Double(rightFadeStart)),
            1.0,
        ]
        botPillsMaskWrap.layer.mask = botPillsFadeMask
        CATransaction.commit()
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        if scrollView === botPillsScrollView {
            updateBotPillsMask()
        }
    }

    private func layoutTableHeader(width: CGFloat) {
        guard width > 0 else { return }
        let cardW = max(0, width - 32)
        let rowH: CGFloat = 52
        let cardH = CGFloat(toolRowViews.count) * rowH
        toolsCardView.isHidden = toolRowViews.isEmpty
        toolsCardView.frame = CGRect(x: 16, y: 6, width: cardW, height: cardH)

        for (idx, row) in toolRowViews.enumerated() {
            row.frame = CGRect(x: 0, y: CGFloat(idx) * rowH, width: cardW, height: rowH)
        }
        for (idx, sep) in toolSeparators.enumerated() {
            sep.frame = CGRect(x: 54, y: CGFloat(idx + 1) * rowH - 0.25, width: max(0, cardW - 70), height: 0.5)
        }

        let recentsY = (cardH > 0 ? cardH + 22 : 8)
        recentsTitleLabel.frame = CGRect(x: 20, y: recentsY, width: cardW, height: 20)
        let totalH = recentsY + 26
        if abs(headerContainer.frame.width - width) > 0.5 || abs(headerContainer.frame.height - totalH) > 0.5 {
            headerContainer.frame = CGRect(x: 0, y: 0, width: width, height: totalH)
            tableView.tableHeaderView = headerContainer
        }
    }

    func update(
        bots: [NativeBotItem],
        tools: [NativeToolItem],
        sessions: [NativeSessionItem],
        hasMoreSessions: Bool,
        loadingSessions: Bool,
        labels: NativeHomeLabels
    ) {
        let botsChanged = self.bots != bots
        let toolsChanged = self.tools != tools
        let sessionsChanged = self.currentSessions != sessions
        let loadingChanged = self.loadingSessions != loadingSessions
        let labelsChanged = self.currentLabels != labels

        self.bots = bots
        self.tools = tools
        self.currentSessions = sessions
        self.hasMoreSessions = hasMoreSessions
        self.loadingSessions = loadingSessions
        self.currentLabels = labels

        if labelsChanged {
            recentsTitleLabel.text = labels.recents
            var cfg = searchButton.configuration
            cfg?.title = labels.searchSessions
            searchButton.configuration = cfg
            closeToChatButton.accessibilityLabel = labels.backToChat
            settingsButton.accessibilityLabel = labels.settings
            newSessionButton.accessibilityLabel = labels.newSession
        }

        if botsChanged {
            rebuildBotPills()
        }
        if toolsChanged {
            rebuildToolsCard()
            layoutTableHeader(width: bounds.width)
        }
        if sessionsChanged || labelsChanged || loadingChanged {
            tableView.reloadData()
        }
    }

    private func rebuildBotPills() {
        for v in botPillControls {
            v.removeFromSuperview()
        }
        botPillControls.removeAll()

        var selectedPill: NativeBotPillControl?
        for bot in bots {
            let pill = NativeBotPillControl(bot: bot)
            let botId = bot.id
            pill.addAction(UIAction { [weak self] _ in
                self?.onSelectBot?(botId)
            }, for: .touchUpInside)
            botPillsScrollView.addSubview(pill)
            botPillControls.append(pill)
            if bot.selected { selectedPill = pill }
        }
        layoutBotPills()
        if let selectedPill {
            botPillsScrollView.scrollRectToVisible(selectedPill.frame.insetBy(dx: -8, dy: 0), animated: true)
        }
    }

    private func rebuildToolsCard() {
        for v in toolRowViews { v.removeFromSuperview() }
        for s in toolSeparators { s.removeFromSuperview() }
        toolRowViews.removeAll()
        toolSeparators.removeAll()

        for (idx, tool) in tools.enumerated() {
            var prevSep: UIView?
            if idx > 0 {
                let line = UIView()
                line.backgroundColor = .separator
                line.isUserInteractionEnabled = false
                toolsCardView.addSubview(line)
                toolSeparators.append(line)
                prevSep = line
            }

            let row = InteractiveSheetRowControl(
                iconSystemName: tool.icon,
                title: tool.label,
                destructive: false,
                showsDisclosure: true,
                height: 52
            )
            row.accessibilityIdentifier = "home.tool.\(tool.id)"
            row.topSeparator = prevSep
            if let prevRow = toolRowViews.last {
                prevRow.bottomSeparator = prevSep
            }
            let toolId = tool.id
            row.addAction(UIAction { [weak self] _ in
                self?.onSelectTool?(toolId)
            }, for: .touchUpInside)
            toolsCardView.addSubview(row)
            toolRowViews.append(row)
        }
        for s in toolSeparators {
            toolsCardView.bringSubviewToFront(s)
        }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return max(1, currentSessions.count)
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return currentSessions.isEmpty ? 64 : 52
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: NativeSessionCell.reuseId,
            for: indexPath
        ) as? NativeSessionCell else {
            return UITableViewCell()
        }

        if currentSessions.isEmpty {
            cell.configureEmpty(text: loadingSessions ? "..." : currentLabels.noSessions)
            return cell
        }

        let item = currentSessions[indexPath.row]
        let labelsSnapshot = currentLabels
        cell.configure(
            item: item,
            renameTitle: labelsSnapshot.rename,
            deleteTitle: labelsSnapshot.delete,
            onRename: { [weak self] in
                self?.onRenameSession?(item, labelsSnapshot)
            },
            onDelete: { [weak self] in
                self?.onDeleteSession?(item, labelsSnapshot)
            }
        )
        return cell
    }

    func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
        return !currentSessions.isEmpty
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard indexPath.row < currentSessions.count else { return }
        onSelectSession?(currentSessions[indexPath.row])
    }

    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        if hasMoreSessions && !loadingSessions && indexPath.row >= max(0, currentSessions.count - 4) {
            onLoadMoreSessions?()
        }
    }
}

// MARK: - Native UIKit Session Search Sheet

@MainActor
final class NativeSessionSearchViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UISearchBarDelegate {

    private var allSessions: [NativeSessionItem]
    private var filteredSessions: [NativeSessionItem]
    private var labels: NativeHomeLabels
    private let onSelectSession: (NativeSessionItem) -> Void

    private let searchBar = UISearchBar()
    private let cancelButton = UIButton(type: .system)
    private let tableView = UITableView(frame: .zero, style: .plain)

    init(
        sessions: [NativeSessionItem],
        labels: NativeHomeLabels,
        onSelectSession: @escaping (NativeSessionItem) -> Void
    ) {
        self.allSessions = sessions
        self.filteredSessions = sessions
        self.labels = labels
        self.onSelectSession = onSelectSession
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func updateSessions(_ sessions: [NativeSessionItem], labels: NativeHomeLabels) {
        self.allSessions = sessions
        self.labels = labels
        applyFilter(searchBar.text ?? "")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        searchBar.placeholder = labels.searchSessions
        searchBar.searchBarStyle = .minimal
        searchBar.delegate = self
        searchBar.accessibilityIdentifier = "search.input"

        cancelButton.setTitle(labels.cancel, for: .normal)
        cancelButton.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
        cancelButton.accessibilityIdentifier = "search.cancel"
        cancelButton.addAction(UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        }, for: .touchUpInside)

        tableView.dataSource = self
        tableView.delegate = self
        tableView.separatorStyle = .none
        tableView.backgroundColor = .clear
        tableView.keyboardDismissMode = .onDrag
        tableView.register(NativeSessionCell.self, forCellReuseIdentifier: NativeSessionCell.reuseId)

        view.addSubview(searchBar)
        view.addSubview(cancelButton)
        view.addSubview(tableView)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        searchBar.becomeFirstResponder()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let w = view.bounds.width
        let h = view.bounds.height
        let cancelW = max(52, ceil((labels.cancel as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: 16, weight: .medium)]).width) + 20)
        cancelButton.frame = CGRect(x: w - cancelW - 10, y: 14, width: cancelW, height: 44)
        searchBar.frame = CGRect(x: 8, y: 10, width: max(0, cancelButton.frame.minX - 8), height: 52)
        tableView.frame = CGRect(x: 0, y: 64, width: w, height: max(0, h - 64))
    }

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        applyFilter(searchText)
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        if let first = filteredSessions.first {
            let picked = first
            dismiss(animated: true) { [onSelectSession] in
                onSelectSession(picked)
            }
        }
    }

    private func applyFilter(_ query: String) {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty {
            filteredSessions = allSessions
        } else {
            filteredSessions = allSessions.filter { $0.title.localizedCaseInsensitiveContains(q) }
        }
        tableView.reloadData()
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return max(1, filteredSessions.count)
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return filteredSessions.isEmpty ? 72 : 52
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: NativeSessionCell.reuseId,
            for: indexPath
        ) as? NativeSessionCell else {
            return UITableViewCell()
        }
        if filteredSessions.isEmpty {
            let q = (searchBar.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            cell.configureEmpty(text: q.isEmpty ? labels.noSessions : labels.noSearchResults)
            return cell
        }
        cell.configureSearchRow(item: filteredSessions[indexPath.row])
        return cell
    }

    func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
        return !filteredSessions.isEmpty
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard indexPath.row < filteredSessions.count else { return }
        let picked = filteredSessions[indexPath.row]
        dismiss(animated: true) { [onSelectSession] in
            onSelectSession(picked)
        }
    }
}

private final class NativeSessionCell: UITableViewCell {
    static let reuseId = "NativeSessionCell"

    private let activeIndicator = UIView()
    private let titleLbl = UILabel()
    private let timeLbl = UILabel()
    private let textStack = UIStackView()
    private let moreBtn = UIButton(type: .system)

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear

        let bg = UIView()
        bg.backgroundColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor.white.withAlphaComponent(0.10)
                : UIColor.black.withAlphaComponent(0.06)
        }
        selectedBackgroundView = bg

        activeIndicator.backgroundColor = .systemBlue
        activeIndicator.layer.cornerRadius = 2
        activeIndicator.translatesAutoresizingMaskIntoConstraints = false

        titleLbl.font = .systemFont(ofSize: 16, weight: .regular)
        titleLbl.textColor = .label
        titleLbl.numberOfLines = 1
        titleLbl.lineBreakMode = .byTruncatingTail

        timeLbl.font = .systemFont(ofSize: 13, weight: .regular)
        timeLbl.textColor = .secondaryLabel
        timeLbl.numberOfLines = 1
        timeLbl.lineBreakMode = .byTruncatingTail

        textStack.axis = .vertical
        textStack.spacing = 1.5
        textStack.alignment = .fill
        textStack.addArrangedSubview(titleLbl)
        textStack.addArrangedSubview(timeLbl)
        textStack.translatesAutoresizingMaskIntoConstraints = false

        moreBtn.setImage(
            UIImage(systemName: "ellipsis", withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)),
            for: .normal
        )
        moreBtn.tintColor = .secondaryLabel
        moreBtn.showsMenuAsPrimaryAction = true
        moreBtn.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(activeIndicator)
        contentView.addSubview(textStack)
        contentView.addSubview(moreBtn)

        NSLayoutConstraint.activate([
            activeIndicator.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 8),
            activeIndicator.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            activeIndicator.widthAnchor.constraint(equalToConstant: 3.5),
            activeIndicator.heightAnchor.constraint(equalToConstant: 24),

            textStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            textStack.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            textStack.trailingAnchor.constraint(equalTo: moreBtn.leadingAnchor, constant: -8),

            moreBtn.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -8),
            moreBtn.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            moreBtn.widthAnchor.constraint(equalToConstant: 44),
            moreBtn.heightAnchor.constraint(equalToConstant: 44),
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configureEmpty(text: String) {
        activeIndicator.isHidden = true
        titleLbl.text = text
        titleLbl.textColor = .secondaryLabel
        titleLbl.font = .preferredFont(forTextStyle: .subheadline)
        timeLbl.text = nil
        timeLbl.isHidden = true
        moreBtn.isHidden = true
    }

    func configureSearchRow(item: NativeSessionItem) {
        activeIndicator.isHidden = !item.selected
        titleLbl.text = item.title
        titleLbl.textColor = .label
        titleLbl.font = .systemFont(ofSize: 16, weight: item.selected ? .semibold : .regular)
        timeLbl.text = item.time
        timeLbl.isHidden = item.time.isEmpty
        moreBtn.isHidden = true
    }

    func configure(
        item: NativeSessionItem,
        renameTitle: String,
        deleteTitle: String,
        onRename: @escaping () -> Void,
        onDelete: @escaping () -> Void
    ) {
        activeIndicator.isHidden = !item.selected
        titleLbl.text = item.title
        titleLbl.textColor = .label
        titleLbl.font = .systemFont(ofSize: 16, weight: item.selected ? .semibold : .regular)
        timeLbl.text = item.time
        timeLbl.isHidden = item.time.isEmpty
        moreBtn.isHidden = false
        moreBtn.menu = UIMenu(children: [
            UIAction(title: renameTitle, image: UIImage(systemName: "pencil")) { _ in
                onRename()
            },
            UIAction(title: deleteTitle, image: UIImage(systemName: "trash"), attributes: [.destructive]) { _ in
                onDelete()
            },
        ])
    }
}

// MARK: - Math & Color Helpers

private func formatCompactAxisNumber(_ v: Double) -> String {
    if v >= 1_000_000 {
        let m = v / 1_000_000
        return m.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(m))M" : String(format: "%.1fM", m)
    }
    if v >= 1_000 {
        let k = v / 1_000
        return k.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(k))K" : String(format: "%.1fK", k)
    }
    return "\(Int(v))"
}

private func cgFloat(_ any: Any?, fallback: CGFloat) -> CGFloat {
    if let v = any as? CGFloat { return v }
    if let v = any as? Double { return CGFloat(v) }
    if let v = any as? Int { return CGFloat(v) }
    if let v = any as? NSNumber { return CGFloat(v.doubleValue) }
    return fallback
}

private func doubleVal(_ any: Any?, fallback: Double = 0) -> Double {
    if let v = any as? Double { return v }
    if let v = any as? Int { return Double(v) }
    if let v = any as? CGFloat { return Double(v) }
    if let v = any as? NSNumber { return v.doubleValue }
    return fallback
}

private func rubberBandDistance(_ distance: CGFloat, dimension: CGFloat, constant: CGFloat = 0.55) -> CGFloat {
    guard dimension > 0 else { return 0 }
    return (1.0 - (1.0 / ((distance * constant / dimension) + 1.0))) * dimension
}

extension UIColor {
    convenience init?(hexString: String) {
        var hex = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        if hex.hasPrefix("#") { hex.removeFirst() }
        guard hex.count == 6, let val = UInt64(hex, radix: 16) else { return nil }
        self.init(
            red: CGFloat((val >> 16) & 0xFF) / 255.0,
            green: CGFloat((val >> 8) & 0xFF) / 255.0,
            blue: CGFloat(val & 0xFF) / 255.0,
            alpha: 1.0
        )
    }
}
