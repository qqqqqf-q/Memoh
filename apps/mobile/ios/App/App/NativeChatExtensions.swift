import UIKit
import SwiftUI
import WebKit
import SafariServices
import Photos
import PhotosUI

// MARK: - Composer Model & Reasoning Sheet Models

struct NativeComposerModelOption: Equatable, Identifiable {
    var id: String { value.isEmpty ? "__none__" : value }
    let value: String
    let label: String
    let modelId: String
    let description: String?
    let keywords: [String]

    func matches(query: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        if label.localizedCaseInsensitiveContains(trimmed) { return true }
        if modelId.localizedCaseInsensitiveContains(trimmed) { return true }
        if let description, description.localizedCaseInsensitiveContains(trimmed) { return true }
        return keywords.contains { $0.localizedCaseInsensitiveContains(trimmed) }
    }
}

struct NativeComposerModelGroup: Equatable, Identifiable {
    var id: String { key.isEmpty ? "__ungrouped__" : key }
    let key: String
    let label: String
    var items: [NativeComposerModelOption]
}

struct NativeComposerReasoningOption: Equatable, Identifiable {
    var id: String { value.isEmpty ? "__default__" : value }
    let value: String
    let label: String
    let description: String?
}

struct NativeComposerModelLabels: Equatable {
    var title = "Model"
    var done = "Done"
    var reasoningSection = "Reasoning"
    var searchPlaceholder = "Search models…"
    var noModels = "No models available"
    var loading = "Loading…"
    var retry = "Retry"
    var openSettings = "Open Settings"
}

struct NativeComposerModelState: Equatable {
    var labels = NativeComposerModelLabels()
    var selectedModelId = ""
    var loading = false
    var error = ""
    var authRequired = false
    var noneOption: NativeComposerModelOption?
    var showGroupLabels = false
    var groups: [NativeComposerModelGroup] = []
    var totalModelCount = 0
    var showReasoning = false
    var currentReasoningEffort = ""
    var reasoningEfforts: [NativeComposerReasoningOption] = []

    static func parse(from body: [String: Any]) -> NativeComposerModelState {
        var s = NativeComposerModelState()
        if let l = body["labels"] as? [String: Any] {
            if let v = l["title"] as? String, !v.isEmpty { s.labels.title = v }
            if let v = l["done"] as? String, !v.isEmpty { s.labels.done = v }
            if let v = l["reasoningSection"] as? String, !v.isEmpty { s.labels.reasoningSection = v }
            if let v = l["searchPlaceholder"] as? String, !v.isEmpty { s.labels.searchPlaceholder = v }
            if let v = l["noModels"] as? String, !v.isEmpty { s.labels.noModels = v }
            if let v = l["loading"] as? String, !v.isEmpty { s.labels.loading = v }
            if let v = l["retry"] as? String, !v.isEmpty { s.labels.retry = v }
            if let v = l["openSettings"] as? String, !v.isEmpty { s.labels.openSettings = v }
        }

        s.selectedModelId = body["selectedModelId"] as? String ?? ""
        s.loading = body["loading"] as? Bool ?? false
        s.error = body["error"] as? String ?? ""
        s.authRequired = body["authRequired"] as? Bool ?? false
        s.showGroupLabels = body["showGroupLabels"] as? Bool ?? false

        if let noneDict = body["noneOption"] as? [String: Any],
           let label = noneDict["label"] as? String, !label.isEmpty {
            let val = noneDict["value"] as? String ?? ""
            s.noneOption = NativeComposerModelOption(
                value: val,
                label: label,
                modelId: "",
                description: nil,
                keywords: [label]
            )
        }

        let rawGroups = body["groups"] as? [[String: Any]] ?? []
        s.groups = rawGroups.compactMap { grp in
            let key = grp["key"] as? String ?? ""
            let label = grp["label"] as? String ?? ""
            let rawItems = grp["items"] as? [[String: Any]] ?? []
            let items: [NativeComposerModelOption] = rawItems.compactMap { item in
                guard let value = item["value"] as? String,
                      let itemLabel = item["label"] as? String else { return nil }
                let desc = (item["description"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
                return NativeComposerModelOption(
                    value: value,
                    label: itemLabel,
                    modelId: item["modelId"] as? String ?? "",
                    description: (desc?.isEmpty == false) ? desc : nil,
                    keywords: item["keywords"] as? [String] ?? []
                )
            }
            guard !items.isEmpty else { return nil }
            return NativeComposerModelGroup(key: key, label: label, items: items)
        }

        let fallbackTotal = s.groups.reduce(0) { $0 + $1.items.count } + (s.noneOption != nil ? 1 : 0)
        if let explicitCount = body["totalModelCount"] as? Int {
            s.totalModelCount = explicitCount
        } else if let numCount = body["totalModelCount"] as? NSNumber {
            s.totalModelCount = numCount.intValue
        } else {
            s.totalModelCount = fallbackTotal
        }

        s.showReasoning = body["showReasoning"] as? Bool ?? false
        s.currentReasoningEffort = body["currentReasoningEffort"] as? String ?? ""

        let rawEfforts = body["reasoningEfforts"] as? [[String: Any]] ?? []
        s.reasoningEfforts = rawEfforts.compactMap { item in
            guard let label = item["label"] as? String, !label.isEmpty else { return nil }
            let value = item["value"] as? String ?? ""
            let desc = (item["description"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            return NativeComposerReasoningOption(
                value: value,
                label: label,
                description: (desc?.isEmpty == false) ? desc : nil
            )
        }

        return s
    }
}

// MARK: - Observable Store

@MainActor
@Observable
final class ComposerModelSheetStore {
    var state = NativeComposerModelState()
    var searchText = ""

    var onSelectModel: ((String) -> Void)?
    var onSelectReasoningEffort: ((String) -> Void)?
    var onRetry: (() -> Void)?
    var onOpenSettings: (() -> Void)?

    func apply(body: [String: Any], resetSearch: Bool) {
        state = NativeComposerModelState.parse(from: body)
        if resetSearch {
            searchText = ""
        }
    }
}

// MARK: - SwiftUI Sheet Views

struct NativeComposerModelSheetView: View {
    @Bindable var store: ComposerModelSheetStore
    let onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            Group {
                if store.state.totalModelCount > 6 {
                    NativeComposerModelListContent(store: store, onDismiss: onDismiss)
                        .searchable(
                            text: $store.searchText,
                            placement: .navigationBarDrawer(displayMode: .always),
                            prompt: store.state.labels.searchPlaceholder
                        )
                } else {
                    NativeComposerModelListContent(store: store, onDismiss: onDismiss)
                }
            }
            .navigationTitle(store.state.labels.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(store.state.labels.done) {
                        onDismiss()
                    }
                    .fontWeight(.semibold)
                    .accessibilityIdentifier("composerModel.done")
                }
            }
        }
    }
}

private struct NativeComposerModelListContent: View {
    @Bindable var store: ComposerModelSheetStore
    let onDismiss: () -> Void

    private var filteredNoneOption: NativeComposerModelOption? {
        guard let opt = store.state.noneOption, opt.matches(query: store.searchText) else {
            return nil
        }
        return opt
    }

    private var filteredGroups: [NativeComposerModelGroup] {
        let query = store.searchText
        return store.state.groups.compactMap { group in
            let matching = group.items.filter { $0.matches(query: query) }
            guard !matching.isEmpty else { return nil }
            return NativeComposerModelGroup(key: group.key, label: group.label, items: matching)
        }
    }

    private var selectedReasoningDescription: String? {
        store.state.reasoningEfforts
            .first(where: { $0.value == store.state.currentReasoningEffort })?
            .description
    }

    private var shouldUseSegmentedReasoning: Bool {
        let efforts = store.state.reasoningEfforts
        guard efforts.count >= 2 && efforts.count <= 4 else { return false }
        return efforts.allSatisfy { $0.label.count <= 10 }
    }

    var body: some View {
        List {
            if store.state.showReasoning
                && !store.state.reasoningEfforts.isEmpty
                && !store.state.loading
                && store.state.error.isEmpty {
                Section {
                    if shouldUseSegmentedReasoning {
                        Picker(
                            store.state.labels.reasoningSection,
                            selection: Binding(
                                get: { store.state.currentReasoningEffort },
                                set: { next in
                                    guard next != store.state.currentReasoningEffort else { return }
                                    UISelectionFeedbackGenerator().selectionChanged()
                                    store.state.currentReasoningEffort = next
                                    store.onSelectReasoningEffort?(next)
                                }
                            )
                        ) {
                            ForEach(store.state.reasoningEfforts) { option in
                                Text(option.label).tag(option.value)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .padding(.vertical, 2)
                        .accessibilityIdentifier("composerModel.reasoningSegmented")
                    } else {
                        ForEach(store.state.reasoningEfforts) { option in
                            let isSelected = (store.state.currentReasoningEffort == option.value)
                            Button {
                                guard !isSelected else { return }
                                UISelectionFeedbackGenerator().selectionChanged()
                                store.state.currentReasoningEffort = option.value
                                store.onSelectReasoningEffort?(option.value)
                            } label: {
                                HStack(spacing: 12) {
                                    Text(option.label)
                                        .foregroundStyle(.primary)
                                    Spacer(minLength: 8)
                                    if isSelected {
                                        Image(systemName: "checkmark")
                                            .font(.body.weight(.semibold))
                                            .foregroundStyle(Color.accentColor)
                                    }
                                }
                                .contentShape(.rect)
                            }
                            .tint(.primary)
                            .accessibilityIdentifier("composerModel.reasoning.\(option.value.isEmpty ? "default" : option.value)")
                            .accessibilityAddTraits(isSelected ? .isSelected : [])
                        }
                    }
                } header: {
                    Text(store.state.labels.reasoningSection)
                } footer: {
                    if let desc = selectedReasoningDescription, !desc.isEmpty {
                        Text(desc)
                    }
                }
            }

            if store.state.loading && store.state.groups.isEmpty && store.state.noneOption == nil {
                Section {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text(store.state.labels.loading)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                    .accessibilityIdentifier("composerModel.loading")
                }
            } else if !store.state.error.isEmpty {
                Section {
                    Text(store.state.error)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button(store.state.authRequired ? store.state.labels.openSettings : store.state.labels.retry) {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        if store.state.authRequired {
                            store.onOpenSettings?()
                        } else {
                            store.onRetry?()
                        }
                    }
                    .accessibilityIdentifier("composerModel.errorAction")
                }
            } else {
                if let noneOpt = filteredNoneOption {
                    Section {
                        NativeComposerModelRow(
                            option: noneOpt,
                            isSelected: store.state.selectedModelId == noneOpt.value,
                            onSelect: { selectModel(noneOpt.value) }
                        )
                    }
                }

                let visibleGroups = filteredGroups
                if visibleGroups.isEmpty && filteredNoneOption == nil {
                    Section {
                        Text(store.state.labels.noModels)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("composerModel.empty")
                    }
                } else {
                    ForEach(visibleGroups) { group in
                        Section {
                            ForEach(group.items) { option in
                                NativeComposerModelRow(
                                    option: option,
                                    isSelected: store.state.selectedModelId == option.value,
                                    onSelect: { selectModel(option.value) }
                                )
                            }
                        } header: {
                            if store.state.showGroupLabels && !group.label.isEmpty {
                                Text(group.label)
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .accessibilityIdentifier("composerModel.list")
    }

    private func selectModel(_ value: String) {
        UISelectionFeedbackGenerator().selectionChanged()
        store.state.selectedModelId = value
        store.onSelectModel?(value)
        onDismiss()
    }
}

private struct NativeComposerModelRow: View {
    let option: NativeComposerModelOption
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(option.label)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    if let description = option.description, !description.isEmpty {
                        Text(description)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                Spacer(minLength: 8)
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                }
            }
            .contentShape(.rect)
        }
        .tint(.primary)
        .accessibilityIdentifier("composerModel.option.\(option.value.isEmpty ? "default" : option.value)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Sheet Host Controller (UISheetPresentationController)

@MainActor
final class NativeComposerModelSheetHostController: UIHostingController<NativeComposerModelSheetView>, UIAdaptivePresentationControllerDelegate {
    var onDidDismiss: (() -> Void)?
    private var didNotifyDismiss = false

    init(store: ComposerModelSheetStore) {
        weak var weakSelf: NativeComposerModelSheetHostController?
        let rootView = NativeComposerModelSheetView(
            store: store,
            onDismiss: {
                weakSelf?.dismissSheet()
            }
        )
        super.init(rootView: rootView)
        weakSelf = self

        modalPresentationStyle = .pageSheet
        presentationController?.delegate = self
        if let sheet = sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
            sheet.prefersScrollingExpandsWhenScrolledToEdge = true
            sheet.preferredCornerRadius = 32
        }
    }

    @available(*, unavailable)
    required dynamic init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func dismissSheet() {
        guard !isBeingDismissed else { return }
        dismiss(animated: true) { [weak self] in
            self?.notifyDismissOnce()
        }
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        notifyDismissOnce()
    }

    private func notifyDismissOnce() {
        guard !didNotifyDismiss else { return }
        didNotifyDismiss = true
        onDidDismiss?()
    }
}

// MARK: - Forwarding WKNavigationDelegate Proxy (Blocks memoh-msg:// & Opens External Links In-App)

@MainActor
final class NativeWebNavigationDelegateProxy: NSObject, WKNavigationDelegate {
    weak var forwardingDelegate: (any WKNavigationDelegate)?
    var onOpenExternalURL: ((URL) -> Void)?

    init(forwardingDelegate: (any WKNavigationDelegate)?) {
        self.forwardingDelegate = forwardingDelegate
        super.init()
    }

    override func responds(to aSelector: Selector!) -> Bool {
        if super.responds(to: aSelector) {
            return true
        }
        if let delegate = forwardingDelegate as? NSObjectProtocol {
            return delegate.responds(to: aSelector)
        }
        return false
    }

    override func forwardingTarget(for aSelector: Selector!) -> Any? {
        if !super.responds(to: aSelector),
           let delegate = forwardingDelegate as? NSObjectProtocol,
           delegate.responds(to: aSelector) {
            return delegate
        }
        return super.forwardingTarget(for: aSelector)
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
    ) {
        if let url = navigationAction.request.url {
            if url.scheme == "memoh-msg" {
                decisionHandler(.cancel)
                return
            }
            if navigationAction.navigationType == .linkActivated,
               let scheme = url.scheme?.lowercased(),
               (scheme == "http" || scheme == "https"),
               let currentHost = webView.url?.host,
               let targetHost = url.host,
               targetHost != currentHost {
                decisionHandler(.cancel)
                onOpenExternalURL?(url)
                return
            }
        }
        if let delegate = forwardingDelegate {
            if delegate.webView?(webView, decidePolicyFor: navigationAction, decisionHandler: decisionHandler) == nil {
                decisionHandler(.allow)
            }
        } else {
            decisionHandler(.allow)
        }
    }
}

// MARK: - Forwarding WKUIDelegate Proxy (Preserves Capacitor WebViewDelegationHandler 100%)

@MainActor
final class NativeWebUIDelegateProxy: NSObject, WKUIDelegate {
    weak var forwardingDelegate: (any WKUIDelegate)?
    var onBubbleMenuAction: ((_ messageId: String, _ action: String) -> Void)?
    var onContextMenuStateChanged: ((Bool) -> Void)?

    private var pendingEditMessageId: String?
    private var pendingEditFallbackWork: DispatchWorkItem?

    init(forwardingDelegate: (any WKUIDelegate)?) {
        self.forwardingDelegate = forwardingDelegate
        super.init()
    }

    override func responds(to aSelector: Selector!) -> Bool {
        if super.responds(to: aSelector) {
            return true
        }
        if let delegate = forwardingDelegate as? NSObjectProtocol {
            return delegate.responds(to: aSelector)
        }
        return false
    }

    override func forwardingTarget(for aSelector: Selector!) -> Any? {
        if !super.responds(to: aSelector),
           let delegate = forwardingDelegate as? NSObjectProtocol,
           delegate.responds(to: aSelector) {
            return delegate
        }
        return super.forwardingTarget(for: aSelector)
    }

    func webView(
        _ webView: WKWebView,
        contextMenuConfigurationForElement elementInfo: WKContextMenuElementInfo,
        completionHandler: @escaping @MainActor (UIContextMenuConfiguration?) -> Void
    ) {
        guard let url = elementInfo.linkURL,
              url.scheme == "memoh-msg",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            completionHandler(nil)
            return
        }

        let items = components.queryItems ?? []
        func queryValue(_ name: String) -> String? {
            items.first(where: { $0.name == name })?.value
        }

        guard let messageId = queryValue("id"), !messageId.isEmpty else {
            completionHandler(nil)
            return
        }

        let canEdit = (queryValue("canEdit") == "1")
        let copyLabel = (queryValue("copyLabel")?.isEmpty == false) ? queryValue("copyLabel")! : "Copy"
        let editLabel = (queryValue("editLabel")?.isEmpty == false) ? queryValue("editLabel")! : "Edit"

        let config = UIContextMenuConfiguration(
            identifier: messageId as NSString,
            previewProvider: nil
        ) { [weak self] _ in
            var menuActions: [UIMenuElement] = []

            let copyAction = UIAction(
                title: copyLabel,
                image: UIImage(systemName: "doc.on.doc")
            ) { [weak self] _ in
                self?.onBubbleMenuAction?(messageId, "copy")
            }
            menuActions.append(copyAction)

            if canEdit {
                let editAction = UIAction(
                    title: editLabel,
                    image: UIImage(systemName: "pencil")
                ) { [weak self] _ in
                    self?.scheduleEditAfterDismiss(messageId: messageId)
                }
                menuActions.append(editAction)
            }

            return UIMenu(title: "", children: menuActions)
        }

        completionHandler(config)
    }

    func webView(
        _ webView: WKWebView,
        contextMenuWillPresentForElement elementInfo: WKContextMenuElementInfo
    ) {
        onContextMenuStateChanged?(true)
    }

    func webView(
        _ webView: WKWebView,
        contextMenuForElement elementInfo: WKContextMenuElementInfo,
        willCommitWithAnimator animator: any UIContextMenuInteractionCommitAnimating
    ) {
        // Intentional no-op: tapping the lifted user message bubble preview
        // dismisses the context menu back into place without navigating.
    }

    func webView(
        _ webView: WKWebView,
        contextMenuDidEndForElement elementInfo: WKContextMenuElementInfo
    ) {
        onContextMenuStateChanged?(false)
        flushPendingEdit()
    }

    private func scheduleEditAfterDismiss(messageId: String) {
        pendingEditFallbackWork?.cancel()
        pendingEditMessageId = messageId
        let work = DispatchWorkItem { [weak self] in
            self?.flushPendingEdit()
        }
        pendingEditFallbackWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: work)
    }

    private func flushPendingEdit() {
        pendingEditFallbackWork?.cancel()
        pendingEditFallbackWork = nil
        guard let messageId = pendingEditMessageId else { return }
        pendingEditMessageId = nil
        onBubbleMenuAction?(messageId, "edit")
    }
}

// MARK: - Native Liquid Glass Chat Composer
//
// The chat input row is a thin system bar: a `+` glass circle (system Menu) and
// one glass capsule holding a vertical-axis SwiftUI TextField, a compact model
// pill and the send/stop circle. Everything stacked above the row (attachments,
// slash list, ask_user, approvals) stays in the Web dock, which the host docks
// right on top of this bar via `__setIosComposerInset`.

struct NativeComposerMenuItem: Equatable, Identifiable {
    let id: String
    let title: String
    let icon: String?
    let checked: Bool
    let disabled: Bool
    let children: [NativeComposerMenuItem]

    static func parse(_ raw: Any?) -> [NativeComposerMenuItem] {
        guard let list = raw as? [[String: Any]] else { return [] }
        return list.compactMap { item in
            guard let id = item["id"] as? String, let title = item["title"] as? String else { return nil }
            return NativeComposerMenuItem(
                id: id,
                title: title,
                icon: item["icon"] as? String,
                checked: item["checked"] as? Bool ?? false,
                disabled: item["disabled"] as? Bool ?? false,
                children: parse(item["children"])
            )
        }
    }
}

@MainActor
@Observable
final class NativeChatComposerStore {
    var webVisible = false
    var isWelcome = false
    var text = ""
    var placeholder = "Message"
    var modelLabel = ""
    var showModel = false
    var modelDisabled = false
    var sendDisabled = true
    var icon = "send"
    var busy = false
    var inputDisabled = false
    var sendLabel = "Send"
    var menuLabel = "Actions"
    var menuItems: [NativeComposerMenuItem] = []
    var isFocused = false
    var safeAreaBottom: CGFloat = 34
    var keyboardVisible = false
    var contentHeight: CGFloat = 92
    var layoutRevision = 0

    @ObservationIgnored weak var textView: UITextView?
    @ObservationIgnored var pendingFocus = false

    /// Text most recently written by Web; its echo is not sent back.
    @ObservationIgnored var webAppliedText: String?

    @ObservationIgnored var onTextChange: ((String) -> Void)?
    @ObservationIgnored var onSendOrStop: (() -> Void)?
    @ObservationIgnored var onOpenModel: (() -> Void)?
    @ObservationIgnored var onMenuSelect: ((String) -> Void)?
    @ObservationIgnored var onFocusChange: ((Bool) -> Void)?
    @ObservationIgnored var onContentHeightChange: ((CGFloat) -> Void)?

    func apply(body: [String: Any]) {
        webVisible = body["visible"] as? Bool ?? false
        isWelcome = body["isWelcome"] as? Bool ?? false
        if let next = body["text"] as? String, next != text {
            if let tv = textView, tv.markedTextRange != nil {
                // Preserve active IME marked-text composition until commit.
            } else {
                webAppliedText = next
                text = next
                if let tv = textView as? ComposerNativeTextView, tv.markedTextRange == nil, tv.text != next {
                    tv.text = next
                    tv.syncPlaceholderVisibility()
                    layoutRevision &+= 1
                }
            }
        }
        placeholder = body["placeholder"] as? String ?? placeholder
        modelLabel = body["modelLabel"] as? String ?? ""
        showModel = body["showModel"] as? Bool ?? false
        modelDisabled = body["modelDisabled"] as? Bool ?? false
        sendDisabled = body["sendDisabled"] as? Bool ?? true
        icon = body["icon"] as? String ?? "send"
        busy = body["busy"] as? Bool ?? false
        inputDisabled = body["inputDisabled"] as? Bool ?? false
        if let v = body["sendLabel"] as? String, !v.isEmpty { sendLabel = v }
        if let v = body["menuLabel"] as? String, !v.isEmpty { menuLabel = v }
        let items = NativeComposerMenuItem.parse(body["menuItems"])
        if items != menuItems { menuItems = items }
    }

    func updateLayoutMetrics(safeAreaBottom: CGFloat, keyboardVisible: Bool) {
        if abs(self.safeAreaBottom - safeAreaBottom) > 0.5 {
            self.safeAreaBottom = safeAreaBottom
        }
        if self.keyboardVisible != keyboardVisible {
            self.keyboardVisible = keyboardVisible
        }
    }

    func focusNow() {
        guard !inputDisabled else { return }
        if let tv = textView {
            _ = tv.becomeFirstResponder()
        } else {
            pendingFocus = true
        }
    }

    func resign() {
        pendingFocus = false
        if let tv = textView, tv.isFirstResponder {
            _ = tv.resignFirstResponder()
        }
    }

    func focus() {
        guard !inputDisabled else { return }
        if let tv = textView {
            if !tv.isFirstResponder {
                _ = tv.becomeFirstResponder()
            }
        } else {
            pendingFocus = true
        }
    }
}

/// UIKit-backed composer text view filling 100% of the available field bounds so
/// zero SwiftUI outer-padding dead zones exist and first-tap focus occurs at 0ms.
@MainActor
final class ComposerNativeTextView: UITextView {
    static let textInsets = UIEdgeInsets(top: 7, left: 10, bottom: 7, right: 6)
    static let minFieldHeight: CGFloat = 34

    let placeholderLabel = UILabel()
    private var touchDownPoint: CGPoint?

    init() {
        super.init(frame: .zero, textContainer: nil)
        backgroundColor = .clear
        isOpaque = false
        delaysContentTouches = false
        canCancelContentTouches = true
        showsHorizontalScrollIndicator = false
        alwaysBounceVertical = false
        alwaysBounceHorizontal = false
        contentInsetAdjustmentBehavior = .never
        isScrollEnabled = false

        font = .preferredFont(forTextStyle: .body)
        adjustsFontForContentSizeCategory = true
        textColor = .label
        textContainer.lineFragmentPadding = 0
        textContainer.widthTracksTextView = true
        textContainerInset = Self.textInsets
        accessibilityIdentifier = "composer.textField"

        placeholderLabel.font = .preferredFont(forTextStyle: .body)
        placeholderLabel.adjustsFontForContentSizeCategory = true
        placeholderLabel.textColor = .secondaryLabel
        placeholderLabel.numberOfLines = 1
        placeholderLabel.lineBreakMode = .byTruncatingTail
        placeholderLabel.isUserInteractionEnabled = false
        placeholderLabel.isAccessibilityElement = false
        addSubview(placeholderLabel)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let lineH = (font ?? .preferredFont(forTextStyle: .body)).lineHeight
        let maxW = max(0, bounds.width - Self.textInsets.left - Self.textInsets.right)
        placeholderLabel.frame = CGRect(
            x: Self.textInsets.left,
            y: Self.textInsets.top,
            width: maxW,
            height: ceil(lineH)
        )
    }

    func syncPlaceholderVisibility() {
        let hasContent = !(text ?? "").isEmpty || markedTextRange != nil
        placeholderLabel.isHidden = hasContent
    }

    func measuredHeight(forWidth width: CGFloat) -> CGFloat {
        let resolvedFont = font ?? .preferredFont(forTextStyle: .body)
        let inset = Self.textInsets
        let maxHeight = ceil(resolvedFont.lineHeight * 6 + inset.top + inset.bottom)
        guard width > 1 else { return Self.minFieldHeight }
        let fitting = sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height
        let shouldScroll = fitting > maxHeight + 1
        if isScrollEnabled != shouldScroll {
            isScrollEnabled = shouldScroll
            if !shouldScroll && contentOffset.y != 0 {
                contentOffset = .zero
            }
        }
        return min(maxHeight, max(Self.minFieldHeight, round(fitting)))
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchDownPoint = touches.first?.location(in: self)
        super.touchesBegan(touches, with: event)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        let start = touchDownPoint
        touchDownPoint = nil
        super.touchesEnded(touches, with: event)
        guard window != nil,
              isEditable,
              !isFirstResponder,
              !isDragging,
              !isDecelerating,
              let touch = touches.first else {
            return
        }
        let end = touch.location(in: self)
        guard bounds.contains(end) else { return }
        if let start, hypot(end.x - start.x, end.y - start.y) > 14 {
            return
        }
        _ = becomeFirstResponder()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchDownPoint = nil
        super.touchesCancelled(touches, with: event)
    }
}

private struct ComposerTextViewRepresentable: UIViewRepresentable {
    let store: NativeChatComposerStore

    final class Coordinator: NSObject, UITextViewDelegate {
        var store: NativeChatComposerStore
        var lastMeasuredHeight: CGFloat = ComposerNativeTextView.minFieldHeight

        init(store: NativeChatComposerStore) {
            self.store = store
        }

        func textViewDidBeginEditing(_ textView: UITextView) {
            store.isFocused = true
            store.layoutRevision &+= 1
            store.onFocusChange?(true)
        }

        func textViewDidEndEditing(_ textView: UITextView) {
            store.isFocused = false
            store.layoutRevision &+= 1
            store.onFocusChange?(false)
        }

        func textViewDidChange(_ textView: UITextView) {
            if let tv = textView as? ComposerNativeTextView {
                tv.syncPlaceholderVisibility()
                let w = max(1, tv.bounds.width)
                let nextH = tv.measuredHeight(forWidth: w)
                if abs(nextH - lastMeasuredHeight) > 0.5 {
                    lastMeasuredHeight = nextH
                    store.layoutRevision &+= 1
                }
            }
            // Never overwrite or emit partial uncommitted IME marked text!
            guard textView.markedTextRange == nil else { return }
            let next = textView.text ?? ""
            if store.text != next {
                store.webAppliedText = nil
                store.text = next
                store.onTextChange?(next)
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(store: store)
    }

    func makeUIView(context: Context) -> ComposerNativeTextView {
        let tv = ComposerNativeTextView()
        tv.delegate = context.coordinator
        tv.placeholderLabel.text = store.placeholder
        tv.text = store.text
        tv.isEditable = !store.inputDisabled
        tv.isUserInteractionEnabled = !store.inputDisabled
        tv.syncPlaceholderVisibility()
        store.textView = tv
        return tv
    }

    func updateUIView(_ uiView: ComposerNativeTextView, context: Context) {
        context.coordinator.store = store
        store.textView = uiView
        let _ = store.layoutRevision

        if uiView.placeholderLabel.text != store.placeholder {
            uiView.placeholderLabel.text = store.placeholder
        }
        let editable = !store.inputDisabled
        if uiView.isEditable != editable {
            uiView.isEditable = editable
            uiView.isUserInteractionEnabled = editable
            if !editable && uiView.isFirstResponder {
                _ = uiView.resignFirstResponder()
            }
        }
        if uiView.markedTextRange == nil && uiView.text != store.text {
            uiView.text = store.text
        }
        uiView.syncPlaceholderVisibility()

        if store.pendingFocus && editable && uiView.window != nil {
            store.pendingFocus = false
            _ = uiView.becomeFirstResponder()
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: ComposerNativeTextView, context: Context) -> CGSize {
        let _ = store.text
        let _ = store.layoutRevision
        let width: CGFloat
        if let pw = proposal.width {
            width = pw.isFinite ? max(0, pw) : 10_000
        } else {
            width = 240
        }
        let measureW: CGFloat
        if let pw = proposal.width, pw.isFinite {
            measureW = max(1, pw)
        } else {
            measureW = max(1, uiView.bounds.width > 1 ? uiView.bounds.width : 240)
        }
        let height = uiView.measuredHeight(forWidth: measureW)
        context.coordinator.lastMeasuredHeight = height
        return CGSize(width: width, height: height)
    }
}

struct NativeChatComposerView: View {
    @Bindable var store: NativeChatComposerStore
    @Bindable var modelStore: ComposerModelSheetStore

    /// - Welcome page: always full 2-row card (model selection is primary).
    /// - Existing session while idle & empty: compact single-row pill without
    ///   model selector, strictly concentric & 3-side equidistant with the
    ///   iPhone display corner (`R_screen = r_in + p`).
    /// - Focused or has draft text: full 2-row card.
    private var isExpanded: Bool {
        store.isWelcome || store.isFocused || !store.text.isEmpty
    }

    /// 3-side equidistant inset when floating above the curved display bottom:
    /// - Idle 48pt pill (`r = 24pt`): `safeAreaBottom + 4` = `38pt` on iPhone 16 Pro
    ///   (`38 + 24 = 62pt = R_screen`, strictly concentric & equidistant).
    /// - Expanded 2-row card (keyboard down): `safeAreaBottom` = `34pt` on all 3 sides
    ///   (`ConcentricRectangle` automatically resolves `r = R_screen - 34 = 28pt`).
    /// - Keyboard up: flat keyboard edge -> `16pt` horizontal (aligned with chat column)
    ///   and `8pt` above keyboard.
    private var horizontalInset: CGFloat {
        if store.keyboardVisible {
            return 16
        }
        let base = max(24, store.safeAreaBottom)
        return isExpanded ? base : (base + 4)
    }

    private var bottomInset: CGFloat {
        if store.keyboardVisible {
            return 8
        }
        let base = max(24, store.safeAreaBottom)
        return isExpanded ? base : (base + 4)
    }

    /// Concentric corner radius matching `R_screen = r_in + p` without ever
    /// branching the SwiftUI view tree (branching `if/else` around `content`
    /// destroys `ComposerNativeTextView`'s identity and kills the keyboard!).
    private var capsuleCornerRadius: CGFloat {
        if !isExpanded {
            return 24 // exact semicircle for 48pt pill (`38 + 24 = 62pt`)
        }
        if store.keyboardVisible {
            return 24
        }
        // Concentric with iPhone 16/17/18 Pro 62pt corner at `p = 34pt` (`62 - 34 = 28pt`).
        return 28
    }

    var body: some View {
        capsule
            .padding(.horizontal, horizontalInset)
            .padding(.top, 6)
            .padding(.bottom, bottomInset)
            .fixedSize(horizontal: false, vertical: true)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.height
            } action: { height in
                guard abs(store.contentHeight - height) > 0.5 else { return }
                store.contentHeight = height
                store.onContentHeightChange?(height)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .animation(.snappy(duration: 0.22), value: isExpanded)
            .animation(.snappy(duration: 0.22), value: store.keyboardVisible)
    }

    /// Unified Liquid Glass card with ONE single stable SwiftUI tree so
    /// `ComposerNativeTextView` never loses identity, focus, or IME state when
    /// morphing between compact pill, expanded card, and keyboard-up states.
    private var capsule: some View {
        VStack(alignment: .leading, spacing: isExpanded ? 2 : 0) {
            HStack(alignment: .bottom, spacing: 4) {
                if !isExpanded {
                    NativeComposerPlusMenu(store: store, onWillOpen: { store.resign() })
                }
                textField
                if !isExpanded {
                    sendButton
                }
            }
            if isExpanded {
                HStack(spacing: 6) {
                    NativeComposerPlusMenu(store: store, onWillOpen: { store.resign() })
                    Spacer(minLength: 8)
                    if store.showModel { modelPill }
                    sendButton
                }
            }
        }
        .padding(7)
        .frame(minHeight: 48)
        .background {
            Color.clear
                .contentShape(.rect)
                .onTapGesture {
                    store.focusNow()
                }
        }
        .animation(.snappy(duration: 0.22), value: isExpanded)
        .glassEffect(.regular, in: .rect(cornerRadius: capsuleCornerRadius))
    }

    private var textField: some View {
        ComposerTextViewRepresentable(store: store)
    }

    private var modelPill: some View {
        NativeComposerModelMenuButton(
            label: store.modelLabel,
            disabled: store.modelDisabled,
            maxWidth: isExpanded ? 220 : 124,
            modelStore: modelStore
        )
        .fixedSize(horizontal: true, vertical: false)
        .layoutPriority(1)
        .accessibilityIdentifier("composer.modelPill")
    }

    private var sendButton: some View {
        let inactive = store.sendDisabled && !store.busy
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            store.onSendOrStop?()
        } label: {
            ZStack {
                Circle().fill(
                    inactive
                        ? Color(uiColor: .tertiarySystemFill)
                        : Color(uiColor: .label)
                )
                if store.busy {
                    ProgressView()
                        .tint(Color(uiColor: .systemBackground))
                        .controlSize(.small)
                } else {
                    Image(systemName: store.icon == "stop" ? "stop.fill" : "arrow.up")
                        .font(.system(size: store.icon == "stop" ? 13 : 16, weight: .bold))
                        .foregroundStyle(
                            inactive
                                ? Color(uiColor: .tertiaryLabel)
                                : Color(uiColor: .systemBackground)
                        )
                        .contentTransition(.symbolEffect(.replace))
                }
            }
            .frame(width: 34, height: 34)
        }
        .buttonStyle(.plain)
        .disabled(store.sendDisabled)
        .accessibilityLabel(store.sendLabel)
        .accessibilityIdentifier("composer.send")
        .animation(.snappy(duration: 0.2), value: store.icon)
        .animation(.snappy(duration: 0.2), value: store.sendDisabled)
    }
}

/// Pure UIKit `UIButton(showsMenuAsPrimaryAction: true)` for the inline model
/// selector:
/// - Eliminates iOS 27 SwiftUI `Menu`'s lingering gray platter backdrop on dismiss.
/// - Uses real `UIMenu(title:subtitle:)` so the active provider submenu directly
///   shows the currently selected model name right under the provider title.
/// - Uses genuine `UIAction(state: .on/.off)` for native aligned checkmarks.
private struct NativeComposerModelMenuButton: UIViewRepresentable {
    let label: String
    let disabled: Bool
    let maxWidth: CGFloat
    let modelStore: ComposerModelSheetStore

    func makeUIView(context: Context) -> UIButton {
        let btn = UIButton(type: .system)
        var cfg = UIButton.Configuration.plain()
        cfg.baseForegroundColor = .secondaryLabel
        cfg.background.backgroundColor = .clear
        cfg.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 6, bottom: 0, trailing: 6)
        cfg.imagePlacement = .trailing
        cfg.imagePadding = 3
        cfg.titleLineBreakMode = .byTruncatingMiddle
        cfg.image = UIImage(
            systemName: "chevron.up.chevron.down",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 10, weight: .semibold)
        )
        btn.configuration = cfg
        btn.configurationUpdateHandler = { button in
            guard var c = button.configuration else { return }
            c.background.backgroundColor = .clear
            c.baseForegroundColor = button.isEnabled ? .secondaryLabel : .tertiaryLabel
            button.configuration = c
        }
        btn.showsMenuAsPrimaryAction = true
        btn.setContentHuggingPriority(.required, for: .horizontal)
        btn.setContentCompressionResistancePriority(.required, for: .horizontal)
        btn.accessibilityIdentifier = "composer.modelPill"
        return btn
    }

    func updateUIView(_ uiView: UIButton, context: Context) {
        let state = modelStore.state
        uiView.isEnabled = !disabled

        var cfg = uiView.configuration ?? UIButton.Configuration.plain()
        cfg.background.backgroundColor = .clear
        var attrTitle = AttributedString(label)
        attrTitle.font = .systemFont(ofSize: 13, weight: .medium)
        cfg.attributedTitle = attrTitle
        uiView.configuration = cfg

        uiView.menu = buildMenu(state: state)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIButton, context: Context) -> CGSize {
        let fitting = uiView.sizeThatFits(CGSize(width: maxWidth, height: 34))
        return CGSize(width: min(maxWidth, ceil(fitting.width)), height: 34)
    }

    private func buildMenu(state: NativeComposerModelState) -> UIMenu {
        var topElements: [UIMenuElement] = []

        // 1. Reasoning effort submenu when supported by the active model
        if state.showReasoning && !state.reasoningEfforts.isEmpty {
            let selectedEffortLabel = state.reasoningEfforts
                .first(where: { $0.value == state.currentReasoningEffort })?
                .label ?? state.currentReasoningEffort
            let effortActions = state.reasoningEfforts.map { opt in
                UIAction(
                    title: opt.label,
                    state: opt.value == state.currentReasoningEffort ? .on : .off
                ) { _ in
                    UISelectionFeedbackGenerator().selectionChanged()
                    modelStore.onSelectReasoningEffort?(opt.value)
                }
            }
            let reasoningMenu = UIMenu(
                title: state.labels.reasoningSection,
                subtitle: selectedEffortLabel,
                image: UIImage(systemName: "brain"),
                children: effortActions
            )
            topElements.append(UIMenu(options: .displayInline, children: [reasoningMenu]))
        }

        // 2. Models catalog (loading / error / flat / provider submenus)
        let totalModelCount = state.groups.reduce(0) { $0 + $1.items.count }
        if state.loading && state.groups.isEmpty {
            let loadingAction = UIAction(title: state.labels.loading, attributes: .disabled) { _ in }
            topElements.append(loadingAction)
        } else if !state.error.isEmpty && state.groups.isEmpty {
            let retryAction = UIAction(
                title: "\(state.error) · \(state.labels.retry)",
                image: UIImage(systemName: "arrow.clockwise")
            ) { _ in
                modelStore.onRetry?()
            }
            topElements.append(retryAction)
        } else {
            if let noneOpt = state.noneOption {
                let noneAction = UIAction(
                    title: noneOpt.label,
                    state: state.selectedModelId == noneOpt.value ? .on : .off
                ) { _ in
                    UISelectionFeedbackGenerator().selectionChanged()
                    modelStore.onSelectModel?(noneOpt.value)
                }
                topElements.append(UIMenu(options: .displayInline, children: [noneAction]))
            }

            if totalModelCount <= 8 || state.groups.count <= 1 {
                for group in state.groups {
                    let actions = group.items.map { opt in
                        UIAction(
                            title: opt.label,
                            state: opt.value == state.selectedModelId ? .on : .off
                        ) { _ in
                            UISelectionFeedbackGenerator().selectionChanged()
                            modelStore.onSelectModel?(opt.value)
                        }
                    }
                    let sectionTitle = (state.showGroupLabels && state.groups.count > 1) ? group.label : ""
                    topElements.append(UIMenu(title: sectionTitle, options: .displayInline, children: actions))
                }
            } else {
                var providerMenus: [UIMenuElement] = []
                for group in state.groups {
                    let activeOpt = group.items.first(where: { $0.value == state.selectedModelId })
                    let actions = group.items.map { opt in
                        UIAction(
                            title: opt.label,
                            state: opt.value == state.selectedModelId ? .on : .off
                        ) { _ in
                            UISelectionFeedbackGenerator().selectionChanged()
                            modelStore.onSelectModel?(opt.value)
                        }
                    }
                    let submenu = UIMenu(
                        title: group.label,
                        subtitle: activeOpt?.label,
                        children: actions
                    )
                    providerMenus.append(submenu)
                }
                topElements.append(UIMenu(options: .displayInline, children: providerMenus))
            }
        }

        if state.authRequired {
            let settingsAction = UIAction(
                title: state.labels.openSettings,
                image: UIImage(systemName: "gearshape")
            ) { _ in
                modelStore.onOpenSettings?()
            }
            topElements.append(UIMenu(options: .displayInline, children: [settingsAction]))
        }

        return UIMenu(title: "", children: topElements)
    }
}

// MARK: - ChatGPT-Style Custom PhotoKit Half-Height 3-Column Photo Grid Sheet

@MainActor
private final class NativePhotoGridCell: UICollectionViewCell {
    static let reuseId = "NativePhotoGridCell"

    let imageView = UIImageView()
    private let dimOverlay = UIView()
    private let badgeCircle = UIView()
    private let badgeLabel = UILabel()
    var representedAssetId: String = ""
    var imageRequestId: PHImageRequestID = PHInvalidImageRequestID

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.clipsToBounds = true
        contentView.backgroundColor = .secondarySystemFill

        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.frame = contentView.bounds
        imageView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        contentView.addSubview(imageView)

        dimOverlay.backgroundColor = UIColor.black.withAlphaComponent(0.16)
        dimOverlay.isHidden = true
        dimOverlay.frame = contentView.bounds
        dimOverlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        contentView.addSubview(dimOverlay)

        badgeCircle.layer.cornerRadius = 13
        badgeCircle.layer.borderWidth = 1.75
        badgeCircle.layer.borderColor = UIColor.white.cgColor
        badgeCircle.isHidden = true
        contentView.addSubview(badgeCircle)

        badgeLabel.font = .systemFont(ofSize: 13, weight: .bold)
        badgeLabel.textColor = .white
        badgeLabel.textAlignment = .center
        badgeCircle.addSubview(badgeLabel)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let size: CGFloat = 26
        badgeCircle.frame = CGRect(
            x: contentView.bounds.width - size - 8,
            y: contentView.bounds.height - size - 8,
            width: size,
            height: size
        )
        badgeLabel.frame = badgeCircle.bounds
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        representedAssetId = ""
        imageRequestId = PHInvalidImageRequestID
        imageView.image = nil
        applySelectionOrder(nil)
    }

    func applySelectionOrder(_ order: Int?) {
        if let order {
            dimOverlay.isHidden = false
            badgeCircle.isHidden = false
            badgeCircle.backgroundColor = tintColor
            badgeLabel.text = "\(order)"
        } else {
            dimOverlay.isHidden = true
            badgeCircle.isHidden = true
            badgeLabel.text = nil
        }
    }
}

@MainActor
final class NativePhotoGridSheetViewController: UIViewController, UICollectionViewDataSource, UICollectionViewDelegate {

    var onConfirmAssets: (([PHAsset]) -> Void)?

    private struct AlbumChoice {
        let title: String
        let collection: PHAssetCollection?
    }

    private let imageManager = PHCachingImageManager()
    private var fetchResult: PHFetchResult<PHAsset> = PHFetchResult()
    private var albums: [AlbumChoice] = []
    private var currentAlbumIndex = 0
    private var selectedAssetIds: [String] = []
    private var selectedAssetsById: [String: PHAsset] = [:]
    private let maxSelection = 10

    private var collectionView: UICollectionView!
    private var closeButton: UIButton!
    private var actionButton: UIButton!
    private let statusLabel = UILabel()
    private var thumbPixelSize: CGSize = CGSize(width: 300, height: 300)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        let layout = UICollectionViewFlowLayout()
        layout.minimumInteritemSpacing = 2
        layout.minimumLineSpacing = 2
        layout.sectionInset = UIEdgeInsets(top: 0, left: 0, bottom: 96, right: 0)

        collectionView = UICollectionView(frame: view.bounds, collectionViewLayout: layout)
        collectionView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        collectionView.backgroundColor = .systemBackground
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.alwaysBounceVertical = true
        collectionView.register(NativePhotoGridCell.self, forCellWithReuseIdentifier: NativePhotoGridCell.reuseId)
        if #available(iOS 26.0, *) {
            collectionView.bottomEdgeEffect.style = .soft
        }
        view.addSubview(collectionView)

        statusLabel.font = .preferredFont(forTextStyle: .subheadline)
        statusLabel.textColor = .secondaryLabel
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 0
        statusLabel.isHidden = true
        view.addSubview(statusLabel)

        var closeCfg: UIButton.Configuration
        if #available(iOS 26.0, *) {
            closeCfg = .glass()
        } else {
            closeCfg = .gray()
        }
        closeCfg.cornerStyle = .capsule
        closeCfg.image = UIImage(
            systemName: "chevron.left",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold)
        )
        closeButton = UIButton(configuration: closeCfg, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
        view.addSubview(closeButton)

        actionButton = UIButton(type: .system)
        actionButton.addTarget(self, action: #selector(handleActionTap), for: .touchUpInside)
        view.addSubview(actionButton)
        refreshActionButton()

        loadPhotoLibrary()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let w = view.bounds.width
        let h = view.bounds.height
        let spacing: CGFloat = 2
        let itemSide = floor((w - spacing * 2) / 3)
        if let layout = collectionView.collectionViewLayout as? UICollectionViewFlowLayout,
           abs(layout.itemSize.width - itemSide) > 0.5 {
            layout.itemSize = CGSize(width: itemSide, height: itemSide)
            let scale = view.window?.screen.scale ?? 3
            thumbPixelSize = CGSize(width: itemSide * scale, height: itemSide * scale)
        }

        statusLabel.frame = CGRect(x: 24, y: (h - 60) * 0.5, width: max(0, w - 48), height: 60)

        let safeBottom = view.safeAreaInsets.bottom
        let barH: CGFloat = 48
        let barY = h - max(safeBottom, 16) - barH - 6
        closeButton.frame = CGRect(x: 16, y: barY, width: barH, height: barH)

        let actionSize = actionButton.sizeThatFits(CGSize(width: w - 96, height: barH))
        let actionW = min(w - 96, max(124, ceil(actionSize.width)))
        actionButton.frame = CGRect(x: w - 16 - actionW, y: barY, width: actionW, height: barH)
    }

    private func loadPhotoLibrary() {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        if status == .authorized || status == .limited {
            populateAlbumsAndReload()
            return
        }
        if status == .notDetermined {
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { [weak self] next in
                Task { @MainActor in
                    guard let self else { return }
                    if next == .authorized || next == .limited {
                        self.populateAlbumsAndReload()
                    } else {
                        self.showPermissionMessage()
                    }
                }
            }
        } else {
            showPermissionMessage()
        }
    }

    private func showPermissionMessage() {
        statusLabel.text = "Allow Photos access in Settings to pick images."
        statusLabel.isHidden = false
    }

    private func populateAlbumsAndReload() {
        statusLabel.isHidden = true
        var list: [AlbumChoice] = [AlbumChoice(title: "All Photos", collection: nil)]
        let smartSubtypes: [PHAssetCollectionSubtype] = [.smartAlbumFavorites, .smartAlbumScreenshots, .smartAlbumSelfPortraits]
        for subtype in smartSubtypes {
            let res = PHAssetCollection.fetchAssetCollections(with: .smartAlbum, subtype: subtype, options: nil)
            res.enumerateObjects { col, _, _ in
                let opts = PHFetchOptions()
                opts.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)
                if PHAsset.fetchAssets(in: col, options: opts).count > 0,
                   let title = col.localizedTitle, !title.isEmpty {
                    list.append(AlbumChoice(title: title, collection: col))
                }
            }
        }
        albums = list
        currentAlbumIndex = 0
        fetchCurrentAlbum()
        refreshActionButton()
    }

    private func fetchCurrentAlbum() {
        let opts = PHFetchOptions()
        opts.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)
        opts.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        if currentAlbumIndex < albums.count, let col = albums[currentAlbumIndex].collection {
            fetchResult = PHAsset.fetchAssets(in: col, options: opts)
        } else {
            fetchResult = PHAsset.fetchAssets(with: .image, options: opts)
        }
        collectionView.reloadData()
    }

    private func refreshActionButton() {
        let count = selectedAssetIds.count
        var cfg: UIButton.Configuration
        if count > 0 {
            if #available(iOS 26.0, *) {
                cfg = .prominentGlass()
            } else {
                cfg = .filled()
            }
            cfg.cornerStyle = .capsule
            cfg.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20)
            var title = AttributedString(count == 1 ? "Add 1 photo" : "Add \(count) photos")
            title.font = .systemFont(ofSize: 16, weight: .semibold)
            cfg.attributedTitle = title
            actionButton.configuration = cfg
            actionButton.showsMenuAsPrimaryAction = false
            actionButton.menu = nil
        } else {
            if #available(iOS 26.0, *) {
                cfg = .glass()
            } else {
                cfg = .gray()
            }
            cfg.cornerStyle = .capsule
            cfg.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 18, bottom: 0, trailing: 18)
            let albumTitle = currentAlbumIndex < albums.count ? albums[currentAlbumIndex].title : "All Photos"
            var title = AttributedString(albumTitle)
            title.font = .systemFont(ofSize: 16, weight: .semibold)
            cfg.attributedTitle = title
            actionButton.configuration = cfg
            if albums.count > 1 {
                let items = albums.enumerated().map { idx, album in
                    UIAction(title: album.title, state: idx == currentAlbumIndex ? .on : .off) { [weak self] _ in
                        guard let self else { return }
                        self.currentAlbumIndex = idx
                        self.fetchCurrentAlbum()
                        self.refreshActionButton()
                    }
                }
                actionButton.menu = UIMenu(title: "", children: items)
                actionButton.showsMenuAsPrimaryAction = true
            } else {
                actionButton.menu = nil
                actionButton.showsMenuAsPrimaryAction = false
            }
        }
        view.setNeedsLayout()
    }

    @objc private func handleActionTap() {
        guard !selectedAssetIds.isEmpty else { return }
        let ordered = selectedAssetIds.compactMap { selectedAssetsById[$0] }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        dismiss(animated: true) { [onConfirmAssets] in
            onConfirmAssets?(ordered)
        }
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return fetchResult.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: NativePhotoGridCell.reuseId,
            for: indexPath
        ) as? NativePhotoGridCell else {
            return UICollectionViewCell()
        }
        let asset = fetchResult.object(at: indexPath.item)
        let assetId = asset.localIdentifier
        cell.representedAssetId = assetId
        if let idx = selectedAssetIds.firstIndex(of: assetId) {
            cell.applySelectionOrder(idx + 1)
        } else {
            cell.applySelectionOrder(nil)
        }
        let opts = PHImageRequestOptions()
        opts.deliveryMode = .opportunistic
        opts.resizeMode = .fast
        opts.isNetworkAccessAllowed = true
        cell.imageRequestId = imageManager.requestImage(
            for: asset,
            targetSize: thumbPixelSize,
            contentMode: .aspectFill,
            options: opts
        ) { image, _ in
            if cell.representedAssetId == assetId {
                cell.imageView.image = image
            }
        }
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let asset = fetchResult.object(at: indexPath.item)
        let assetId = asset.localIdentifier
        if let existingIdx = selectedAssetIds.firstIndex(of: assetId) {
            selectedAssetIds.remove(at: existingIdx)
            selectedAssetsById.removeValue(forKey: assetId)
        } else if selectedAssetIds.count < maxSelection {
            selectedAssetIds.append(assetId)
            selectedAssetsById[assetId] = asset
        } else {
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            return
        }
        UISelectionFeedbackGenerator().selectionChanged()
        for visible in collectionView.indexPathsForVisibleItems {
            if let cell = collectionView.cellForItem(at: visible) as? NativePhotoGridCell {
                if let idx = selectedAssetIds.firstIndex(of: cell.representedAssetId) {
                    cell.applySelectionOrder(idx + 1)
                } else {
                    cell.applySelectionOrder(nil)
                }
            }
        }
        refreshActionButton()
    }
}

// MARK: - Media Picker Coordinator (Custom Half-Height PhotoKit Grid + Native Camera)

@MainActor
final class NativeComposerMediaPickerCoordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {

    var onAttachFiles: (([[String: String]]) -> Void)?

    func presentPhotosPicker(from presenter: UIViewController) {
        let gridVC = NativePhotoGridSheetViewController()
        gridVC.modalPresentationStyle = .pageSheet
        if let sheet = gridVC.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
            sheet.preferredCornerRadius = 32
        }
        gridVC.onConfirmAssets = { [weak self] assets in
            Task { @MainActor in
                await self?.exportAssets(assets)
            }
        }
        presenter.present(gridVC, animated: true)
    }

    func presentCameraPicker(from presenter: UIViewController) {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            presentPhotosPicker(from: presenter)
            return
        }
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = self
        picker.modalPresentationStyle = .fullScreen
        presenter.present(picker, animated: true)
    }

    private func exportAssets(_ assets: [PHAsset]) async {
        guard !assets.isEmpty else { return }
        let manager = PHImageManager.default()
        let opts = PHImageRequestOptions()
        opts.deliveryMode = .highQualityFormat
        opts.isNetworkAccessAllowed = true
        opts.isSynchronous = false

        var payloads: [[String: String]] = []
        for (idx, asset) in assets.enumerated() {
            let image: UIImage? = await withCheckedContinuation { cont in
                var didResume = false
                manager.requestImage(
                    for: asset,
                    targetSize: CGSize(width: 2048, height: 2048),
                    contentMode: .aspectFit,
                    options: opts
                ) { img, info in
                    let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
                    if !isDegraded && !didResume {
                        didResume = true
                        cont.resume(returning: img)
                    }
                }
            }
            if let img = image, let data = img.jpegData(compressionQuality: 0.88) {
                let name = "photo-\(Int(Date().timeIntervalSince1970))-\(idx + 1).jpg"
                payloads.append([
                    "name": name,
                    "mimeType": "image/jpeg",
                    "base64": data.base64EncodedString(),
                ])
            }
        }
        if !payloads.isEmpty {
            onAttachFiles?(payloads)
        }
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }

    func imagePickerController(
        _ picker: UIImagePickerController,
        didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
    ) {
        picker.dismiss(animated: true)
        guard let img = info[.originalImage] as? UIImage,
              let data = img.jpegData(compressionQuality: 0.88) else {
            return
        }
        let name = "camera-\(Int(Date().timeIntervalSince1970)).jpg"
        onAttachFiles?([[
            "name": name,
            "mimeType": "image/jpeg",
            "base64": data.base64EncodedString(),
        ]])
    }
}

private struct NativeComposerPlusMenu: View {
    let store: NativeChatComposerStore
    let onWillOpen: () -> Void

    var body: some View {
        Menu {
            NativeComposerMenuContent(items: store.menuItems) { id in
                if id == "camera" || id == "photos" || id == "files" || id == "attach" {
                    onWillOpen()
                }
                store.onMenuSelect?(id)
            }
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 34, height: 34)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(store.menuLabel)
        .accessibilityIdentifier("composer.plus")
    }
}

private struct NativeComposerMenuContent: View {
    let items: [NativeComposerMenuItem]
    let onSelect: (String) -> Void

    var body: some View {
        ForEach(items) { item in
            if item.children.isEmpty {
                Button {
                    onSelect(item.id)
                } label: {
                    if item.checked {
                        Label(item.title, systemImage: "checkmark")
                    } else if let icon = item.icon {
                        Label(item.title, systemImage: icon)
                    } else {
                        Text(item.title)
                    }
                }
                .disabled(item.disabled)
            } else {
                Menu {
                    NativeComposerMenuContent(items: item.children, onSelect: onSelect)
                } label: {
                    if let icon = item.icon {
                        Label(item.title, systemImage: icon)
                    } else {
                        Text(item.title)
                    }
                }
                .disabled(item.disabled)
            }
        }
    }
}

@MainActor
final class NativeChatComposerHostController: UIHostingController<NativeChatComposerView> {
    init(store: NativeChatComposerStore, modelStore: ComposerModelSheetStore) {
        super.init(rootView: NativeChatComposerView(store: store, modelStore: modelStore))
        sizingOptions = []
        safeAreaRegions = []
    }

    @available(*, unavailable)
    required dynamic init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
    }
}

// MARK: - Component-Level iOS Native Extensions Overlay (Grok Bot Route: Inline UISwitch + UIMenu for Web Pages)

@MainActor
final class NativeWebExtensionOverlayView: UIView {

    var onSwitchToggle: ((_ id: String, _ checked: Bool) -> Void)?
    var onSelectPick: ((_ id: String, _ value: String) -> Void)?

    private final class PassthroughClipView: UIView {
        override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
            guard self.point(inside: point, with: event) else { return nil }
            for sub in subviews.reversed() where !sub.isHidden && sub.alpha > 0.01 && sub.isUserInteractionEnabled {
                let pt = convert(point, to: sub)
                if let hit = sub.hitTest(pt, with: event) {
                    return hit
                }
            }
            return nil
        }
    }

    private struct SwitchEntry {
        let clipView: PassthroughClipView
        let control: UISwitch
    }

    private struct SelectEntry {
        let clipView: PassthroughClipView
        let button: UIButton
        var lastItemsSignature: String
    }

    private var switches: [String: SwitchEntry] = [:]
    private var selects: [String: SelectEntry] = [:]

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        for sub in subviews.reversed() where !sub.isHidden && sub.alpha > 0.01 {
            let pt = convert(point, to: sub)
            if let hit = sub.hitTest(pt, with: event) {
                return hit
            }
        }
        return nil
    }

    func syncSwitch(body: [String: Any]) {
        guard let id = body["id"] as? String, !id.isEmpty else { return }
        let x = CGFloat((body["x"] as? NSNumber)?.doubleValue ?? -200)
        let y = CGFloat((body["y"] as? NSNumber)?.doubleValue ?? -200)
        let visible = body["visible"] as? Bool ?? false
        let clipTop = CGFloat((body["clipTop"] as? NSNumber)?.doubleValue ?? 0)
        let clipBottom = CGFloat((body["clipBottom"] as? NSNumber)?.doubleValue ?? Double(bounds.height))
        let checked = body["checked"] as? Bool ?? false
        let disabled = body["disabled"] as? Bool ?? false

        let entry: SwitchEntry
        if let existing = switches[id] {
            entry = existing
        } else {
            let clip = PassthroughClipView()
            clip.clipsToBounds = true
            clip.backgroundColor = .clear
            let sw = UISwitch()
            sw.addAction(UIAction { [weak self, weak sw] _ in
                guard let self, let sw else { return }
                self.onSwitchToggle?(id, sw.isOn)
            }, for: .valueChanged)
            clip.addSubview(sw)
            addSubview(clip)
            entry = SwitchEntry(clipView: clip, control: sw)
            switches[id] = entry
        }

        let safeH = max(0, clipBottom - clipTop)
        entry.clipView.frame = CGRect(x: 0, y: clipTop, width: bounds.width, height: safeH)
        entry.clipView.isHidden = !visible
        entry.control.isEnabled = !disabled
        if entry.control.isOn != checked {
            entry.control.setOn(checked, animated: true)
        }
        entry.control.sizeToFit()
        entry.control.center = CGPoint(x: x, y: y - clipTop)
    }

    func unmountSwitch(id: String) {
        guard let entry = switches.removeValue(forKey: id) else { return }
        entry.clipView.removeFromSuperview()
    }

    func syncSelect(body: [String: Any]) {
        guard let id = body["id"] as? String, !id.isEmpty else { return }
        let x = CGFloat((body["x"] as? NSNumber)?.doubleValue ?? -200)
        let y = CGFloat((body["y"] as? NSNumber)?.doubleValue ?? -200)
        let w = CGFloat((body["width"] as? NSNumber)?.doubleValue ?? 0)
        let h = CGFloat((body["height"] as? NSNumber)?.doubleValue ?? 0)
        let visible = body["visible"] as? Bool ?? false
        let clipTop = CGFloat((body["clipTop"] as? NSNumber)?.doubleValue ?? 0)
        let clipBottom = CGFloat((body["clipBottom"] as? NSNumber)?.doubleValue ?? Double(bounds.height))
        let disabled = body["disabled"] as? Bool ?? false
        let rawItems = body["items"] as? [[String: Any]] ?? []

        var entry: SelectEntry
        if let existing = selects[id] {
            entry = existing
        } else {
            let clip = PassthroughClipView()
            clip.clipsToBounds = true
            clip.backgroundColor = .clear
            let btn = UIButton(type: .custom)
            btn.backgroundColor = .clear
            btn.showsMenuAsPrimaryAction = true
            clip.addSubview(btn)
            addSubview(clip)
            entry = SelectEntry(clipView: clip, button: btn, lastItemsSignature: "")
        }

        let safeH = max(0, clipBottom - clipTop)
        entry.clipView.frame = CGRect(x: 0, y: clipTop, width: bounds.width, height: safeH)
        entry.clipView.isHidden = !visible || rawItems.isEmpty
        entry.button.isEnabled = !disabled
        entry.button.frame = CGRect(x: x, y: y - clipTop, width: max(0, w), height: max(0, h))

        let sig = rawItems.map { item in
            let v = item["value"] as? String ?? ""
            let l = item["label"] as? String ?? ""
            let s = (item["selected"] as? Bool ?? false) ? "1" : "0"
            let d = (item["disabled"] as? Bool ?? false) ? "1" : "0"
            return "\(v)|\(l)|\(s)|\(d)"
        }.joined(separator: ";")

        if sig != entry.lastItemsSignature {
            entry.lastItemsSignature = sig
            let actions: [UIAction] = rawItems.compactMap { item in
                guard let val = item["value"] as? String,
                      let lbl = item["label"] as? String else { return nil }
                let selected = item["selected"] as? Bool ?? false
                let itemDisabled = item["disabled"] as? Bool ?? false
                return UIAction(
                    title: lbl,
                    attributes: itemDisabled ? .disabled : [],
                    state: selected ? .on : .off
                ) { [weak self] _ in
                    UISelectionFeedbackGenerator().selectionChanged()
                    self?.onSelectPick?(id, val)
                }
            }
            entry.button.menu = UIMenu(title: "", children: actions)
        }

        selects[id] = entry
    }

    func unmountSelect(id: String) {
        guard let entry = selects.removeValue(forKey: id) else { return }
        entry.clipView.removeFromSuperview()
    }
}
