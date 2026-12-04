import UIKit
import SwiftUI
import SafariServices

// MARK: - Platform-Neutral Schema Data Models (Zero Per-Page Hardcoding)

struct SchemaSelectOption: Equatable, Identifiable {
    var id: String { value }
    let value: String
    let label: String
    let subtitle: String?
    let group: String?
    let keywords: [String]
    let swatchBg: String?
    let swatchFg: String?
}

struct SchemaSegmentedOption: Equatable, Identifiable {
    var id: String { value }
    let value: String
    let label: String
    let icon: String?
}

struct SchemaExternalLinkChip: Equatable, Identifiable {
    let id: String
    let label: String
    let url: String
    let icon: String?
}

struct SchemaActionConfirm: Equatable {
    let title: String
    let message: String?
    let confirmLabel: String
    let cancelLabel: String
}

struct SchemaInlineTextEdit: Equatable {
    let actionId: String
    let title: String
    let value: String
    let placeholder: String?
    let cancelLabel: String
    let confirmLabel: String
}

struct SchemaSheetFieldModel: Equatable, Identifiable {
    let id: String
    let label: String
    let kind: String
    let placeholder: String?
    let required: Bool
    let matchFieldId: String?
    let mismatchMessage: String?
}

struct SchemaSheetModel: Equatable, Identifiable {
    let id: String
    let title: String
    let description: String?
    let submitLabel: String
    let cancelLabel: String
    let submitting: Bool
    let errorMessage: String?
    let closeSignal: Int
    let fields: [SchemaSheetFieldModel]
}

struct SchemaIdentityData: Equatable {
    let title: String
    let badge: String?
    let subtitle: String?
    let description: String?
    let avatarUrl: String?
    let avatarFallback: String?
    let avatarShape: String
    let editAction: SchemaInlineTextEdit?
    let secondaryEditAction: SchemaInlineTextEdit?
    let links: [SchemaExternalLinkChip]
}

struct SchemaSegmentedData: Equatable {
    let label: String
    let description: String?
    let value: String
    let options: [SchemaSegmentedOption]
    let disabled: Bool
}

struct SchemaSelectData: Equatable {
    let label: String
    let description: String?
    let value: String
    let valueLabel: String?
    let placeholder: String?
    let searchPlaceholder: String?
    let emptyText: String?
    let options: [SchemaSelectOption]
    let disabled: Bool
}

struct SchemaToggleData: Equatable {
    let label: String
    let description: String?
    let value: Bool
    let disabled: Bool
}

struct SchemaStepperData: Equatable {
    let label: String
    let description: String?
    let value: Double
    let min: Double
    let max: Double
    let step: Double
    let unit: String?
    let disabled: Bool
}

struct SchemaTextData: Equatable {
    let label: String
    let description: String?
    let value: String
    let placeholder: String?
    let monospace: Bool
    let inputType: String
    let cancelLabel: String
    let confirmLabel: String
    let resetLabel: String?
    let disabled: Bool
}

struct SchemaCopyData: Equatable {
    let label: String
    let description: String?
    let value: String
    let copyValue: String
    let monospace: Bool
    let copiedLabel: String?
}

struct SchemaSubpageData: Equatable {
    let label: String
    let description: String?
    let valueLabel: String?
    let icon: String?
    let page: SchemaPageModel
}

struct SchemaSheetFormData: Equatable {
    let label: String
    let description: String?
    let actionLabel: String?
    let sheet: SchemaSheetModel
}

struct SchemaActionData: Equatable {
    let label: String
    let description: String?
    let actionLabel: String?
    let icon: String?
    let url: String?
    let loading: Bool
    let disabled: Bool
    let destructiveAction: Bool
    let avatarUrl: String?
    let avatarFallback: String?
    let confirm: SchemaActionConfirm?
}

struct SchemaDestructiveData: Equatable {
    let label: String
    let description: String?
    let icon: String?
    let loading: Bool
    let disabled: Bool
    let confirm: SchemaActionConfirm?
}

enum SchemaMarkdownBlock: Equatable, Identifiable {
    case heading(id: Int, level: Int, text: AttributedString)
    case bullet(id: Int, indent: Int, marker: String, text: AttributedString)
    case quote(id: Int, text: AttributedString)
    case codeBlock(id: Int, code: String)
    case paragraph(id: Int, text: AttributedString)
    case divider(id: Int)

    var id: Int {
        switch self {
        case let .heading(id, _, _),
             let .bullet(id, _, _, _),
             let .quote(id, _),
             let .codeBlock(id, _),
             let .paragraph(id, _),
             let .divider(id):
            return id
        }
    }
}

struct SchemaInfoData: Equatable {
    let label: String
    let value: String?
    let description: String?
    let monospace: Bool
    let markdown: Bool
    let markdownBlocks: [SchemaMarkdownBlock]
}

indirect enum SchemaRowKind: Equatable {
    case identity(SchemaIdentityData)
    case segmented(SchemaSegmentedData)
    case select(SchemaSelectData)
    case toggle(SchemaToggleData)
    case stepper(SchemaStepperData)
    case text(SchemaTextData)
    case copy(SchemaCopyData)
    case subpage(SchemaSubpageData)
    case sheetForm(SchemaSheetFormData)
    case action(SchemaActionData)
    case destructive(SchemaDestructiveData)
    case info(SchemaInfoData)
}

struct SchemaRowModel: Equatable, Identifiable {
    let id: String
    let kind: SchemaRowKind
}

struct SchemaSectionModel: Equatable, Identifiable {
    let id: String
    let title: String?
    let footer: String?
    let rows: [SchemaRowModel]
}

struct SchemaPageModel: Equatable, Identifiable {
    let id: String
    let title: String
    let loading: Bool
    let footer: String?
    let sections: [SchemaSectionModel]
}

// MARK: - JSON Schema Parser

enum SchemaProtocolParser {

    static func parsePage(_ dict: [String: Any]) -> SchemaPageModel? {
        guard let id = dict["id"] as? String else { return nil }
        let title = dict["title"] as? String ?? ""
        let loading = dict["loading"] as? Bool ?? false
        let footer = nonEmpty(dict["footer"] as? String)
        let rawSections = dict["sections"] as? [[String: Any]] ?? []
        let sections = rawSections.compactMap(parseSection)
        return SchemaPageModel(
            id: id,
            title: title,
            loading: loading,
            footer: footer,
            sections: sections
        )
    }

    private static func parseSection(_ dict: [String: Any]) -> SchemaSectionModel? {
        guard let id = dict["id"] as? String else { return nil }
        let title = nonEmpty(dict["title"] as? String)
        let footer = nonEmpty(dict["footer"] as? String)
        let rawRows = dict["rows"] as? [[String: Any]] ?? []
        let rows = rawRows.compactMap(parseRow)
        guard !rows.isEmpty || footer != nil || title != nil else { return nil }
        return SchemaSectionModel(id: id, title: title, footer: footer, rows: rows)
    }

    private static func parseRow(_ dict: [String: Any]) -> SchemaRowModel? {
        guard let id = dict["id"] as? String,
              let kindStr = dict["kind"] as? String else {
            return nil
        }

        switch kindStr {
        case "identity":
            let rawLinks = dict["links"] as? [[String: Any]] ?? []
            let links: [SchemaExternalLinkChip] = rawLinks.compactMap { item in
                guard let linkId = item["id"] as? String,
                      let label = item["label"] as? String,
                      let url = item["url"] as? String else { return nil }
                return SchemaExternalLinkChip(
                    id: linkId,
                    label: label,
                    url: url,
                    icon: nonEmpty(item["icon"] as? String)
                )
            }
            let data = SchemaIdentityData(
                title: dict["title"] as? String ?? "",
                badge: nonEmpty(dict["badge"] as? String),
                subtitle: nonEmpty(dict["subtitle"] as? String),
                description: nonEmpty(dict["description"] as? String),
                avatarUrl: nonEmpty(dict["avatarUrl"] as? String),
                avatarFallback: nonEmpty(dict["avatarFallback"] as? String),
                avatarShape: dict["avatarShape"] as? String ?? "circle",
                editAction: parseInlineEdit(dict["editAction"]),
                secondaryEditAction: parseInlineEdit(dict["secondaryEditAction"]),
                links: links
            )
            return SchemaRowModel(id: id, kind: .identity(data))

        case "segmented":
            let rawOpts = dict["options"] as? [[String: Any]] ?? []
            let options: [SchemaSegmentedOption] = rawOpts.compactMap { item in
                guard let value = item["value"] as? String,
                      let label = item["label"] as? String else { return nil }
                return SchemaSegmentedOption(
                    value: value,
                    label: label,
                    icon: nonEmpty(item["icon"] as? String)
                )
            }
            let data = SchemaSegmentedData(
                label: dict["label"] as? String ?? "",
                description: nonEmpty(dict["description"] as? String),
                value: dict["value"] as? String ?? "",
                options: options,
                disabled: dict["disabled"] as? Bool ?? false
            )
            return SchemaRowModel(id: id, kind: .segmented(data))

        case "select":
            let rawOpts = dict["options"] as? [[String: Any]] ?? []
            let options: [SchemaSelectOption] = rawOpts.compactMap { item in
                guard let value = item["value"] as? String,
                      let label = item["label"] as? String else { return nil }
                return SchemaSelectOption(
                    value: value,
                    label: label,
                    subtitle: nonEmpty(item["subtitle"] as? String),
                    group: nonEmpty(item["group"] as? String),
                    keywords: (item["keywords"] as? [String]) ?? [],
                    swatchBg: nonEmpty(item["swatchBg"] as? String),
                    swatchFg: nonEmpty(item["swatchFg"] as? String)
                )
            }
            let data = SchemaSelectData(
                label: dict["label"] as? String ?? "",
                description: nonEmpty(dict["description"] as? String),
                value: dict["value"] as? String ?? "",
                valueLabel: nonEmpty(dict["valueLabel"] as? String),
                placeholder: nonEmpty(dict["placeholder"] as? String),
                searchPlaceholder: nonEmpty(dict["searchPlaceholder"] as? String),
                emptyText: nonEmpty(dict["emptyText"] as? String),
                options: options,
                disabled: dict["disabled"] as? Bool ?? false
            )
            return SchemaRowModel(id: id, kind: .select(data))

        case "toggle":
            let data = SchemaToggleData(
                label: dict["label"] as? String ?? "",
                description: nonEmpty(dict["description"] as? String),
                value: dict["value"] as? Bool ?? false,
                disabled: dict["disabled"] as? Bool ?? false
            )
            return SchemaRowModel(id: id, kind: .toggle(data))

        case "stepper":
            let data = SchemaStepperData(
                label: dict["label"] as? String ?? "",
                description: nonEmpty(dict["description"] as? String),
                value: numberVal(dict["value"], fallback: 0),
                min: numberVal(dict["min"], fallback: 0),
                max: numberVal(dict["max"], fallback: 100),
                step: max(0.001, numberVal(dict["step"], fallback: 1)),
                unit: nonEmpty(dict["unit"] as? String),
                disabled: dict["disabled"] as? Bool ?? false
            )
            return SchemaRowModel(id: id, kind: .stepper(data))

        case "text":
            let data = SchemaTextData(
                label: dict["label"] as? String ?? "",
                description: nonEmpty(dict["description"] as? String),
                value: dict["value"] as? String ?? "",
                placeholder: nonEmpty(dict["placeholder"] as? String),
                monospace: dict["monospace"] as? Bool ?? false,
                inputType: dict["inputType"] as? String ?? "text",
                cancelLabel: dict["cancelLabel"] as? String ?? "Cancel",
                confirmLabel: dict["confirmLabel"] as? String ?? "Save",
                resetLabel: nonEmpty(dict["resetLabel"] as? String),
                disabled: dict["disabled"] as? Bool ?? false
            )
            return SchemaRowModel(id: id, kind: .text(data))

        case "copy":
            let value = dict["value"] as? String ?? ""
            let data = SchemaCopyData(
                label: dict["label"] as? String ?? "",
                description: nonEmpty(dict["description"] as? String),
                value: value,
                copyValue: nonEmpty(dict["copyValue"] as? String) ?? value,
                monospace: dict["monospace"] as? Bool ?? false,
                copiedLabel: nonEmpty(dict["copiedLabel"] as? String)
            )
            return SchemaRowModel(id: id, kind: .copy(data))

        case "subpage":
            guard let pageDict = dict["page"] as? [String: Any],
                  let subpage = parsePage(pageDict) else {
                return nil
            }
            let data = SchemaSubpageData(
                label: dict["label"] as? String ?? subpage.title,
                description: nonEmpty(dict["description"] as? String),
                valueLabel: nonEmpty(dict["valueLabel"] as? String),
                icon: nonEmpty(dict["icon"] as? String),
                page: subpage
            )
            return SchemaRowModel(id: id, kind: .subpage(data))

        case "sheetForm":
            guard let sheetDict = dict["sheet"] as? [String: Any],
                  let sheet = parseSheet(sheetDict) else {
                return nil
            }
            let data = SchemaSheetFormData(
                label: dict["label"] as? String ?? sheet.title,
                description: nonEmpty(dict["description"] as? String),
                actionLabel: nonEmpty(dict["actionLabel"] as? String),
                sheet: sheet
            )
            return SchemaRowModel(id: id, kind: .sheetForm(data))

        case "action":
            let data = SchemaActionData(
                label: dict["label"] as? String ?? "",
                description: nonEmpty(dict["description"] as? String),
                actionLabel: nonEmpty(dict["actionLabel"] as? String),
                icon: nonEmpty(dict["icon"] as? String),
                url: nonEmpty(dict["url"] as? String),
                loading: dict["loading"] as? Bool ?? false,
                disabled: dict["disabled"] as? Bool ?? false,
                destructiveAction: dict["destructiveAction"] as? Bool ?? false,
                avatarUrl: nonEmpty(dict["avatarUrl"] as? String),
                avatarFallback: nonEmpty(dict["avatarFallback"] as? String),
                confirm: parseConfirm(dict["confirm"])
            )
            return SchemaRowModel(id: id, kind: .action(data))

        case "destructive":
            let data = SchemaDestructiveData(
                label: dict["label"] as? String ?? "",
                description: nonEmpty(dict["description"] as? String),
                icon: nonEmpty(dict["icon"] as? String),
                loading: dict["loading"] as? Bool ?? false,
                disabled: dict["disabled"] as? Bool ?? false,
                confirm: parseConfirm(dict["confirm"])
            )
            return SchemaRowModel(id: id, kind: .destructive(data))

        case "info":
            let rawLabel = dict["label"] as? String ?? ""
            let isMarkdown = dict["markdown"] as? Bool ?? false
            let data = SchemaInfoData(
                label: rawLabel,
                value: nonEmpty(dict["value"] as? String),
                description: nonEmpty(dict["description"] as? String),
                monospace: dict["monospace"] as? Bool ?? false,
                markdown: isMarkdown,
                markdownBlocks: isMarkdown ? SchemaMarkdownParser.parseBlocks(from: rawLabel) : []
            )
            return SchemaRowModel(id: id, kind: .info(data))

        default:
            return nil
        }
    }

    private static func parseInlineEdit(_ any: Any?) -> SchemaInlineTextEdit? {
        guard let dict = any as? [String: Any],
              let actionId = dict["actionId"] as? String,
              let title = dict["title"] as? String else {
            return nil
        }
        return SchemaInlineTextEdit(
            actionId: actionId,
            title: title,
            value: dict["value"] as? String ?? "",
            placeholder: nonEmpty(dict["placeholder"] as? String),
            cancelLabel: dict["cancelLabel"] as? String ?? "Cancel",
            confirmLabel: dict["confirmLabel"] as? String ?? "Save"
        )
    }

    private static func parseConfirm(_ any: Any?) -> SchemaActionConfirm? {
        guard let dict = any as? [String: Any],
              let title = dict["title"] as? String else {
            return nil
        }
        return SchemaActionConfirm(
            title: title,
            message: nonEmpty(dict["message"] as? String),
            confirmLabel: dict["confirmLabel"] as? String ?? "Confirm",
            cancelLabel: dict["cancelLabel"] as? String ?? "Cancel"
        )
    }

    private static func parseSheet(_ dict: [String: Any]) -> SchemaSheetModel? {
        guard let id = dict["id"] as? String,
              let title = dict["title"] as? String else {
            return nil
        }
        let rawFields = dict["fields"] as? [[String: Any]] ?? []
        let fields: [SchemaSheetFieldModel] = rawFields.compactMap { item in
            guard let fieldId = item["id"] as? String,
                  let label = item["label"] as? String else { return nil }
            return SchemaSheetFieldModel(
                id: fieldId,
                label: label,
                kind: item["kind"] as? String ?? "text",
                placeholder: nonEmpty(item["placeholder"] as? String),
                required: item["required"] as? Bool ?? false,
                matchFieldId: nonEmpty(item["matchFieldId"] as? String),
                mismatchMessage: nonEmpty(item["mismatchMessage"] as? String)
            )
        }
        return SchemaSheetModel(
            id: id,
            title: title,
            description: nonEmpty(dict["description"] as? String),
            submitLabel: dict["submitLabel"] as? String ?? "Save",
            cancelLabel: dict["cancelLabel"] as? String ?? "Cancel",
            submitting: dict["submitting"] as? Bool ?? false,
            errorMessage: nonEmpty(dict["errorMessage"] as? String),
            closeSignal: Int(numberVal(dict["closeSignal"], fallback: 0)),
            fields: fields
        )
    }

    private static func nonEmpty(_ str: String?) -> String? {
        guard let trimmed = str?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    private static func numberVal(_ any: Any?, fallback: Double) -> Double {
        if let v = any as? Double { return v }
        if let v = any as? Int { return Double(v) }
        if let v = any as? CGFloat { return Double(v) }
        if let v = any as? NSNumber { return v.doubleValue }
        return fallback
    }
}

// MARK: - Observable Schema Bridge Store

@MainActor
@Observable
final class SchemaBridgeStore {

    private(set) var pages: [String: SchemaPageModel] = [:]
    private var optimisticStrings: [String: String] = [:]
    private var optimisticBools: [String: Bool] = [:]
    private var optimisticNumbers: [String: Double] = [:]

    @ObservationIgnored
    var onAction: (([String: Any]) -> Void)?

    @ObservationIgnored
    private var activeHosts: [WeakSchemaHost] = []

    @ObservationIgnored
    private var activePickers: [WeakSchemaPicker] = []

    private struct WeakSchemaHost {
        weak var controller: NativeSchemaPageHostController?
    }

    private struct WeakSchemaPicker {
        weak var controller: NativeSchemaSelectPickerController?
    }

    func registerHost(_ host: NativeSchemaPageHostController) {
        activeHosts.removeAll { $0.controller == nil || $0.controller === host }
        activeHosts.append(WeakSchemaHost(controller: host))
    }

    func registerPicker(_ picker: NativeSchemaSelectPickerController) {
        activePickers.removeAll { $0.controller == nil || $0.controller === picker }
        activePickers.append(WeakSchemaPicker(controller: picker))
    }

    func applyPageSnapshot(_ rawDict: [String: Any]) {
        guard var incoming = SchemaProtocolParser.parsePage(rawDict) else { return }

        // Keep already-mounted sections visible during background refetches;
        // only show initial loading skeleton when no sections exist yet.
        if incoming.loading && incoming.sections.isEmpty,
           let existing = pages[incoming.id],
           !existing.sections.isEmpty {
            incoming = SchemaPageModel(
                id: incoming.id,
                title: incoming.title.isEmpty ? existing.title : incoming.title,
                loading: false,
                footer: incoming.footer ?? existing.footer,
                sections: existing.sections
            )
        }

        reconcileOptimisticValues(for: incoming)
        pages[incoming.id] = incoming

        activeHosts.removeAll { $0.controller == nil }
        for entry in activeHosts where entry.controller?.rootPageId == incoming.id {
            entry.controller?.syncNavigationTitle()
        }

        activePickers.removeAll { $0.controller == nil }
        for entry in activePickers where entry.controller?.rootPageId == incoming.id {
            entry.controller?.refreshFromStore()
        }
    }

    func resolvePage(rootPageId: String, subpagePath: [String]) -> SchemaPageModel? {
        guard var current = pages[rootPageId] else { return nil }
        for subRowId in subpagePath {
            var found: SchemaPageModel?
            for section in current.sections {
                for row in section.rows where row.id == subRowId {
                    if case let .subpage(sub) = row.kind {
                        found = sub.page
                        break
                    }
                }
                if found != nil { break }
            }
            guard let next = found else { return nil }
            current = next
        }
        return current
    }

    func resolveSelectData(rootPageId: String, subpagePath: [String], rowId: String) -> SchemaSelectData? {
        guard let page = resolvePage(rootPageId: rootPageId, subpagePath: subpagePath) else { return nil }
        for section in page.sections {
            for row in section.rows where row.id == rowId {
                if case let .select(data) = row.kind {
                    return data
                }
            }
        }
        return nil
    }

    func resolveSheet(rootPageId: String, subpagePath: [String], rowId: String) -> SchemaSheetModel? {
        guard let page = resolvePage(rootPageId: rootPageId, subpagePath: subpagePath) else { return nil }
        for section in page.sections {
            for row in section.rows where row.id == rowId {
                if case let .sheetForm(data) = row.kind {
                    return data.sheet
                }
            }
        }
        return nil
    }

    private func stateKey(rootPageId: String, subpagePath: [String], rowId: String) -> String {
        let prefix = ([rootPageId] + subpagePath).joined(separator: "/")
        return "\(prefix)#\(rowId)"
    }

    func stringValue(rootPageId: String, subpagePath: [String], rowId: String, fallback: String) -> String {
        return optimisticStrings[stateKey(rootPageId: rootPageId, subpagePath: subpagePath, rowId: rowId)] ?? fallback
    }

    func setStringValue(
        rootPageId: String,
        subpagePath: [String],
        rowId: String,
        kind: String,
        value: String
    ) {
        optimisticStrings[stateKey(rootPageId: rootPageId, subpagePath: subpagePath, rowId: rowId)] = value
        sendAction([
            "pageId": rootPageId,
            "rowId": rowId,
            "kind": kind,
            "stringValue": value,
        ])
    }

    func boolValue(rootPageId: String, subpagePath: [String], rowId: String, fallback: Bool) -> Bool {
        return optimisticBools[stateKey(rootPageId: rootPageId, subpagePath: subpagePath, rowId: rowId)] ?? fallback
    }

    func setBoolValue(
        rootPageId: String,
        subpagePath: [String],
        rowId: String,
        value: Bool
    ) {
        optimisticBools[stateKey(rootPageId: rootPageId, subpagePath: subpagePath, rowId: rowId)] = value
        sendAction([
            "pageId": rootPageId,
            "rowId": rowId,
            "kind": "toggle",
            "booleanValue": value,
        ])
    }

    func numberValue(rootPageId: String, subpagePath: [String], rowId: String, fallback: Double) -> Double {
        return optimisticNumbers[stateKey(rootPageId: rootPageId, subpagePath: subpagePath, rowId: rowId)] ?? fallback
    }

    func setNumberValue(
        rootPageId: String,
        subpagePath: [String],
        rowId: String,
        value: Double
    ) {
        optimisticNumbers[stateKey(rootPageId: rootPageId, subpagePath: subpagePath, rowId: rowId)] = value
        sendAction([
            "pageId": rootPageId,
            "rowId": rowId,
            "kind": "stepper",
            "numberValue": value,
        ])
    }

    func sendAction(_ payload: [String: Any]) {
        var full = payload
        full["type"] = "schemaAction"
        onAction?(full)
    }

    private func reconcileOptimisticValues(for page: SchemaPageModel, path: [String] = []) {
        for section in page.sections {
            for row in section.rows {
                let key = stateKey(rootPageId: page.id, subpagePath: path, rowId: row.id)
                switch row.kind {
                case let .segmented(d):
                    if optimisticStrings[key] == d.value { optimisticStrings.removeValue(forKey: key) }
                case let .select(d):
                    if optimisticStrings[key] == d.value { optimisticStrings.removeValue(forKey: key) }
                case let .toggle(d):
                    if optimisticBools[key] == d.value { optimisticBools.removeValue(forKey: key) }
                case let .stepper(d):
                    if let cur = optimisticNumbers[key], abs(cur - d.value) < 0.001 {
                        optimisticNumbers.removeValue(forKey: key)
                    }
                case let .subpage(sub):
                    reconcileOptimisticValues(for: sub.page, path: path + [row.id])
                default:
                    break
                }
            }
        }
    }
}

// MARK: - UIHostingController Host for Schema Pages & Nested Subpages

@MainActor
final class NativeSchemaPageHostController: UIHostingController<NativeSchemaPageView> {

    let store: SchemaBridgeStore
    let rootPageId: String
    let subpagePath: [String]
    private var fallbackTitle: String

    var isRootSchemaPage: Bool {
        subpagePath.isEmpty
    }

    init(
        store: SchemaBridgeStore,
        rootPageId: String,
        subpagePath: [String] = [],
        fallbackTitle: String
    ) {
        self.store = store
        self.rootPageId = rootPageId
        self.subpagePath = subpagePath
        self.fallbackTitle = fallbackTitle

        weak var weakSelf: NativeSchemaPageHostController?
        let rootView = NativeSchemaPageView(
            store: store,
            rootPageId: rootPageId,
            subpagePath: subpagePath,
            onPushSubpage: { subRowId, subTitle in
                weakSelf?.pushSubpage(rowId: subRowId, fallbackTitle: subTitle)
            },
            onPushSelectPicker: { rowId, selectData in
                weakSelf?.pushSelectPicker(rowId: rowId, selectData: selectData)
            },
            onOpenURL: { urlString in
                weakSelf?.presentExternalURL(urlString)
            }
        )
        super.init(rootView: rootView)
        weakSelf = self

        navigationItem.backButtonDisplayMode = .minimal
        if #available(iOS 26.0, *) {
            navigationItem.largeTitleDisplayMode = .never
        }
        store.registerHost(self)
        syncNavigationTitle()
    }

    @available(*, unavailable)
    required dynamic init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        extendedLayoutIncludesOpaqueBars = true
        view.backgroundColor = .systemGroupedBackground
        syncNavigationTitle()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        syncNavigationTitle()
    }

    func updateFallbackTitle(_ title: String) {
        self.fallbackTitle = title
        syncNavigationTitle()
    }

    func syncNavigationTitle() {
        let resolved = store.resolvePage(rootPageId: rootPageId, subpagePath: subpagePath)?.title ?? ""
        let target = resolved.isEmpty ? fallbackTitle : resolved
        if navigationItem.title != target {
            navigationItem.title = target
        }
    }

    private func pushSubpage(rowId: String, fallbackTitle: String) {
        guard let nav = navigationController else { return }
        let nextPath = subpagePath + [rowId]
        if let top = nav.topViewController as? NativeSchemaPageHostController,
           top.rootPageId == rootPageId && top.subpagePath == nextPath {
            return
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        let childVC = NativeSchemaPageHostController(
            store: store,
            rootPageId: rootPageId,
            subpagePath: nextPath,
            fallbackTitle: fallbackTitle
        )
        nav.pushViewController(childVC, animated: true)
    }

    private func pushSelectPicker(rowId: String, selectData: SchemaSelectData) {
        guard let nav = navigationController,
              !(nav.topViewController is NativeSchemaSelectPickerController) else {
            return
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        let currentVal = store.stringValue(
            rootPageId: rootPageId,
            subpagePath: subpagePath,
            rowId: rowId,
            fallback: selectData.value
        )
        let picker = NativeSchemaSelectPickerController(
            store: store,
            rootPageId: rootPageId,
            subpagePath: subpagePath,
            rowId: rowId,
            selectData: selectData,
            selectedValue: currentVal
        ) { [weak self] pickedValue in
            guard let self else { return }
            self.store.setStringValue(
                rootPageId: self.rootPageId,
                subpagePath: self.subpagePath,
                rowId: rowId,
                kind: "select",
                value: pickedValue
            )
        }
        store.registerPicker(picker)
        nav.pushViewController(picker, animated: true)
    }

    private func presentExternalURL(_ rawUrl: String) {
        guard let url = URL(string: rawUrl) else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        let scheme = url.scheme?.lowercased() ?? ""
        if scheme == "http" || scheme == "https" {
            var presenter: UIViewController = view.window?.rootViewController ?? navigationController ?? self
            while let next = presenter.presentedViewController, !next.isBeingDismissed {
                presenter = next
            }
            if !(presenter is SFSafariViewController) {
                // Keep SFSafariViewController's default modalPresentationStyle untouched per Apple HIG
                // so SFBrowserRemoteViewController attaches cleanly with full Safari chrome & Done button.
                let safari = SFSafariViewController(url: url)
                safari.dismissButtonStyle = .done
                presenter.present(safari, animated: true)
                return
            }
        }
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }
}

// MARK: - Declarative SwiftUI Schema Page View

struct NativeSchemaPageView: View {

    let store: SchemaBridgeStore
    let rootPageId: String
    let subpagePath: [String]
    let onPushSubpage: (String, String) -> Void
    let onPushSelectPicker: (String, SchemaSelectData) -> Void
    let onOpenURL: (String) -> Void

    @State private var activeTextSheet: ActiveTextEditorItem?
    @State private var activeFormSheet: ActiveFormSheetItem?
    @State private var activeConfirmDialog: ActiveConfirmItem?
    @State private var copiedRowId: String?
    @State private var copyResetTask: Task<Void, Never>?

    struct ActiveTextEditorItem: Identifiable {
        let id: String
        let rowId: String
        let kind: String
        let actionId: String?
        let title: String
        let initialValue: String
        let placeholder: String?
        let monospace: Bool
        let inputType: String
        let cancelLabel: String
        let confirmLabel: String
        let resetLabel: String?
    }

    struct ActiveFormSheetItem: Identifiable {
        var id: String { rowId }
        let rowId: String
    }

    struct ActiveConfirmItem: Identifiable {
        let id = UUID()
        let rowId: String
        let actionKind: String
        let confirm: SchemaActionConfirm
        let isDestructive: Bool
    }

    var body: some View {
        let page = store.resolvePage(rootPageId: rootPageId, subpagePath: subpagePath)

        Form {
            if let page {
                if page.loading && page.sections.isEmpty {
                    Section {
                        HStack {
                            Spacer()
                            ProgressView()
                                .padding(.vertical, 24)
                            Spacer()
                        }
                    }
                } else {
                    ForEach(page.sections) { section in
                        Section {
                            ForEach(section.rows) { row in
                                renderRow(row)
                            }
                        } header: {
                            if let title = section.title {
                                Text(title)
                            }
                        } footer: {
                            if let footer = section.footer {
                                Text(footer)
                            }
                        }
                    }

                    if let footerText = page.footer {
                        Section {
                            EmptyView()
                        } footer: {
                            SchemaPageFooterView(footer: footerText)
                        }
                    }
                }
            } else {
                Section {
                    HStack {
                        Spacer()
                        ProgressView()
                            .padding(.vertical, 24)
                        Spacer()
                    }
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .sheet(item: $activeTextSheet) { item in
            SchemaTextEditorSheet(item: item) { nextValue in
                var payload: [String: Any] = [
                    "pageId": rootPageId,
                    "rowId": item.rowId,
                    "kind": item.kind,
                    "stringValue": nextValue,
                ]
                if let actionId = item.actionId {
                    payload["actionId"] = actionId
                }
                store.sendAction(payload)
            }
        }
        .sheet(item: $activeFormSheet) { item in
            SchemaFormSheetContainer(
                store: store,
                rootPageId: rootPageId,
                subpagePath: subpagePath,
                rowId: item.rowId
            )
        }
        .alert(
            activeConfirmDialog?.confirm.title ?? "",
            isPresented: Binding(
                get: { activeConfirmDialog != nil },
                set: { if !$0 { activeConfirmDialog = nil } }
            ),
            presenting: activeConfirmDialog
        ) { item in
            Button(item.confirm.cancelLabel, role: .cancel) {
                activeConfirmDialog = nil
            }
            Button(
                item.confirm.confirmLabel,
                role: item.isDestructive ? .destructive : nil
            ) {
                store.sendAction([
                    "pageId": rootPageId,
                    "rowId": item.rowId,
                    "kind": item.actionKind,
                ])
                activeConfirmDialog = nil
            }
        } message: { item in
            if let message = item.confirm.message {
                Text(message)
            }
        }
    }

    @ViewBuilder
    private func renderRow(_ row: SchemaRowModel) -> some View {
        switch row.kind {
        case let .identity(data):
            SchemaIdentityCardRow(
                rowId: row.id,
                data: data,
                onEditPrimary: { spec in
                    openInlineEdit(rowId: row.id, spec: spec, inputType: "text")
                },
                onEditSecondary: { spec in
                    openInlineEdit(rowId: row.id, spec: spec, inputType: "url")
                },
                onOpenURL: onOpenURL
            )

        case let .segmented(data):
            let currentVal = store.stringValue(
                rootPageId: rootPageId,
                subpagePath: subpagePath,
                rowId: row.id,
                fallback: data.value
            )
            VStack(alignment: .leading, spacing: 10) {
                SchemaRowLabel(label: data.label, description: data.description)
                Picker(
                    data.label,
                    selection: Binding(
                        get: { currentVal },
                        set: { next in
                            guard next != currentVal else { return }
                            UISelectionFeedbackGenerator().selectionChanged()
                            store.setStringValue(
                                rootPageId: rootPageId,
                                subpagePath: subpagePath,
                                rowId: row.id,
                                kind: "segmented",
                                value: next
                            )
                        }
                    )
                ) {
                    ForEach(data.options) { opt in
                        Text(opt.label).tag(opt.value)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .disabled(data.disabled)
                .accessibilityIdentifier("schema.segmented.\(row.id)")
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("schema.row.\(row.id)")

        case let .select(data):
            let currentVal = store.stringValue(
                rootPageId: rootPageId,
                subpagePath: subpagePath,
                rowId: row.id,
                fallback: data.value
            )
            if data.options.count <= 6 {
                Picker(
                    selection: Binding(
                        get: { currentVal },
                        set: { next in
                            guard next != currentVal else { return }
                            UISelectionFeedbackGenerator().selectionChanged()
                            store.setStringValue(
                                rootPageId: rootPageId,
                                subpagePath: subpagePath,
                                rowId: row.id,
                                kind: "select",
                                value: next
                            )
                        }
                    )
                ) {
                    ForEach(data.options) { option in
                        if let swatch = SchemaSwatchRenderer.image(bgHex: option.swatchBg, fgHex: option.swatchFg) {
                            Label {
                                Text(option.label)
                            } icon: {
                                Image(uiImage: swatch)
                            }
                            .tag(option.value)
                        } else {
                            Text(option.label).tag(option.value)
                        }
                    }
                } label: {
                    SchemaRowLabel(label: data.label, description: data.description)
                }
                .pickerStyle(.menu)
                .tint(Color(uiColor: .secondaryLabel))
                .disabled(data.disabled)
                .accessibilityIdentifier("schema.row.\(row.id)")
            } else {
                let activeOption = data.options.first(where: { $0.value == currentVal })
                let displayText = data.valueLabel ?? activeOption?.label ?? data.placeholder ?? ""
                let hasMatch = (activeOption != nil || data.valueLabel != nil)
                Button {
                    onPushSelectPicker(row.id, data)
                } label: {
                    HStack(spacing: 10) {
                        SchemaRowLabel(label: data.label, description: data.description)
                        Spacer(minLength: 8)
                        if let swatch = SchemaSwatchRenderer.image(
                            bgHex: activeOption?.swatchBg,
                            fgHex: activeOption?.swatchFg
                        ) {
                            Image(uiImage: swatch)
                        }
                        if !displayText.isEmpty {
                            Text(displayText)
                                .font(.subheadline)
                                .foregroundStyle(Color(uiColor: hasMatch ? .secondaryLabel : .tertiaryLabel))
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(uiColor: .tertiaryLabel))
                    }
                    .contentShape(.rect)
                }
                .tint(.primary)
                .disabled(data.disabled || data.options.isEmpty)
                .accessibilityIdentifier("schema.row.\(row.id)")
            }

        case let .toggle(data):
            let currentVal = store.boolValue(
                rootPageId: rootPageId,
                subpagePath: subpagePath,
                rowId: row.id,
                fallback: data.value
            )
            Toggle(
                isOn: Binding(
                    get: { currentVal },
                    set: { next in
                        guard next != currentVal else { return }
                        store.setBoolValue(
                            rootPageId: rootPageId,
                            subpagePath: subpagePath,
                            rowId: row.id,
                            value: next
                        )
                    }
                )
            ) {
                SchemaRowLabel(label: data.label, description: data.description)
            }
            .disabled(data.disabled)
            .accessibilityIdentifier("schema.row.\(row.id)")

        case let .stepper(data):
            let currentVal = store.numberValue(
                rootPageId: rootPageId,
                subpagePath: subpagePath,
                rowId: row.id,
                fallback: data.value
            )
            let formatted = Self.formatStepperNumber(currentVal, step: data.step, unit: data.unit)
            Stepper(
                value: Binding(
                    get: { currentVal },
                    set: { next in
                        let clamped = min(data.max, max(data.min, next))
                        guard abs(clamped - currentVal) >= 0.0005 else { return }
                        UISelectionFeedbackGenerator().selectionChanged()
                        store.setNumberValue(
                            rootPageId: rootPageId,
                            subpagePath: subpagePath,
                            rowId: row.id,
                            value: clamped
                        )
                    }
                ),
                in: data.min...data.max,
                step: data.step
            ) {
                HStack(spacing: 8) {
                    SchemaRowLabel(label: data.label, description: data.description)
                    Spacer(minLength: 6)
                    Text(formatted)
                        .font(.body.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("schema.stepper.value.\(row.id)")
                }
            }
            .disabled(data.disabled)
            .accessibilityIdentifier("schema.row.\(row.id)")

        case let .text(data):
            let isEmpty = data.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            let displayVal = isEmpty ? (data.placeholder ?? "") : data.value
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                activeTextSheet = ActiveTextEditorItem(
                    id: "text:\(row.id)",
                    rowId: row.id,
                    kind: "text",
                    actionId: nil,
                    title: data.label,
                    initialValue: data.value,
                    placeholder: data.placeholder,
                    monospace: data.monospace,
                    inputType: data.inputType,
                    cancelLabel: data.cancelLabel,
                    confirmLabel: data.confirmLabel,
                    resetLabel: data.resetLabel
                )
            } label: {
                HStack(spacing: 10) {
                    SchemaRowLabel(label: data.label, description: data.description)
                    Spacer(minLength: 8)
                    if !displayVal.isEmpty {
                        Text(displayVal)
                            .font(data.monospace ? .footnote.monospaced() : .subheadline)
                            .foregroundStyle(Color(uiColor: isEmpty ? .tertiaryLabel : .secondaryLabel))
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(uiColor: .tertiaryLabel))
                }
                .contentShape(.rect)
            }
            .tint(.primary)
            .disabled(data.disabled)
            .accessibilityIdentifier("schema.row.\(row.id)")

        case let .copy(data):
            let isCopied = (copiedRowId == row.id)
            Button {
                UIPasteboard.general.string = data.copyValue
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                copiedRowId = row.id
                copyResetTask?.cancel()
                copyResetTask = Task { @MainActor in
                    try? await Task.sleep(for: .seconds(2))
                    if !Task.isCancelled && copiedRowId == row.id {
                        copiedRowId = nil
                    }
                }
                store.sendAction([
                    "pageId": rootPageId,
                    "rowId": row.id,
                    "kind": "copy",
                    "stringValue": data.copyValue,
                ])
            } label: {
                HStack(spacing: 10) {
                    SchemaRowLabel(label: data.label, description: data.description)
                    Spacer(minLength: 8)
                    Text(isCopied ? (data.copiedLabel ?? data.value) : data.value)
                        .font(data.monospace ? .footnote.monospaced() : .subheadline)
                        .foregroundStyle(isCopied ? Color(uiColor: .systemGreen) : Color(uiColor: .secondaryLabel))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(isCopied ? Color(uiColor: .systemGreen) : Color(uiColor: .secondaryLabel))
                }
                .contentShape(.rect)
            }
            .tint(.primary)
            .accessibilityIdentifier("schema.row.\(row.id)")

        case let .subpage(data):
            Button {
                onPushSubpage(row.id, data.page.title)
            } label: {
                HStack(spacing: 12) {
                    if let iconKey = data.icon {
                        SchemaSemanticIconView(iconKey: iconKey)
                            .foregroundStyle(Color(uiColor: .secondaryLabel))
                    }
                    SchemaRowLabel(label: data.label, description: data.description)
                    Spacer(minLength: 8)
                    if let valueLabel = data.valueLabel {
                        Text(valueLabel)
                            .font(.subheadline)
                            .foregroundStyle(Color(uiColor: .secondaryLabel))
                            .lineLimit(1)
                    }
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(uiColor: .tertiaryLabel))
                }
                .contentShape(.rect)
            }
            .tint(.primary)
            .accessibilityIdentifier("schema.row.\(row.id)")

        case let .sheetForm(data):
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                activeFormSheet = ActiveFormSheetItem(rowId: row.id)
            } label: {
                HStack(spacing: 10) {
                    SchemaRowLabel(label: data.label, description: data.description)
                    Spacer(minLength: 8)
                    if let actionLabel = data.actionLabel {
                        Text(actionLabel)
                            .font(.subheadline)
                            .foregroundStyle(Color(uiColor: .secondaryLabel))
                            .lineLimit(1)
                    }
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(uiColor: .tertiaryLabel))
                }
                .contentShape(.rect)
            }
            .tint(.primary)
            .accessibilityIdentifier("schema.row.\(row.id)")

        case let .action(data):
            Button {
                if let confirm = data.confirm {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    activeConfirmDialog = ActiveConfirmItem(
                        rowId: row.id,
                        actionKind: "action",
                        confirm: confirm,
                        isDestructive: data.destructiveAction
                    )
                } else if let url = data.url {
                    onOpenURL(url)
                } else {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    store.sendAction([
                        "pageId": rootPageId,
                        "rowId": row.id,
                        "kind": "action",
                    ])
                }
            } label: {
                HStack(spacing: 12) {
                    if data.avatarUrl != nil || data.avatarFallback != nil {
                        SchemaAvatarView(
                            urlString: data.avatarUrl,
                            fallback: data.avatarFallback ?? "?",
                            shape: "circle",
                            size: 34
                        )
                    } else if let iconKey = data.icon {
                        SchemaSemanticIconView(iconKey: iconKey)
                            .foregroundStyle(Color(uiColor: .secondaryLabel))
                    }

                    SchemaRowLabel(label: data.label, description: data.description)
                    Spacer(minLength: 8)

                    if data.loading {
                        ProgressView()
                            .controlSize(.small)
                    }
                    if let actionLabel = data.actionLabel {
                        Text(actionLabel)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(data.destructiveAction ? Color(uiColor: .systemRed) : Color.accentColor)
                            .lineLimit(1)
                    }
                    if data.url != nil {
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color(uiColor: .tertiaryLabel))
                    }
                }
                .contentShape(.rect)
            }
            .disabled(data.disabled || data.loading)
            .accessibilityIdentifier("schema.row.\(row.id)")

        case let .destructive(data):
            Button(role: .destructive) {
                if let confirm = data.confirm {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    activeConfirmDialog = ActiveConfirmItem(
                        rowId: row.id,
                        actionKind: "destructive",
                        confirm: confirm,
                        isDestructive: true
                    )
                } else {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    store.sendAction([
                        "pageId": rootPageId,
                        "rowId": row.id,
                        "kind": "destructive",
                    ])
                }
            } label: {
                HStack(spacing: 10) {
                    if let iconKey = data.icon {
                        SchemaSemanticIconView(iconKey: iconKey)
                            .foregroundStyle(.red)
                    }
                    SchemaRowLabel(
                        label: data.label,
                        description: data.description,
                        primaryColor: .red
                    )
                    Spacer(minLength: 8)
                    if data.loading {
                        ProgressView()
                            .controlSize(.small)
                    }
                }
                .contentShape(.rect)
            }
            .disabled(data.disabled || data.loading)
            .accessibilityIdentifier("schema.row.\(row.id)")

        case let .info(data):
            if data.markdown {
                SchemaMarkdownBlockView(blocks: data.markdownBlocks, onOpenURL: onOpenURL)
                    .accessibilityIdentifier("schema.row.\(row.id)")
            } else {
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(data.label)
                            .font(data.monospace ? .footnote.monospaced() : .body)
                            .foregroundStyle(Color(uiColor: .label))
                            .fixedSize(horizontal: false, vertical: true)
                        if let description = data.description {
                            Text(description)
                                .font(.footnote)
                                .foregroundStyle(Color(uiColor: .secondaryLabel))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    if let value = data.value {
                        Spacer(minLength: 8)
                        Text(value)
                            .font(data.monospace ? .footnote.monospaced() : .subheadline)
                            .foregroundStyle(Color(uiColor: .secondaryLabel))
                    }
                }
                .accessibilityIdentifier("schema.row.\(row.id)")
            }
        }
    }

    private func openInlineEdit(rowId: String, spec: SchemaInlineTextEdit, inputType: String) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        activeTextSheet = ActiveTextEditorItem(
            id: "inline:\(rowId):\(spec.actionId)",
            rowId: rowId,
            kind: "inlineEdit",
            actionId: spec.actionId,
            title: spec.title,
            initialValue: spec.value,
            placeholder: spec.placeholder,
            monospace: inputType == "url",
            inputType: inputType,
            cancelLabel: spec.cancelLabel,
            confirmLabel: spec.confirmLabel,
            resetLabel: nil
        )
    }

    private static func formatStepperNumber(_ val: Double, step: Double, unit: String?) -> String {
        let numText: String
        if step.truncatingRemainder(dividingBy: 1) == 0 && val.truncatingRemainder(dividingBy: 1) == 0 {
            numText = "\(Int(val.rounded()))"
        } else {
            numText = String(format: "%.1f", val)
        }
        if let unit {
            return "\(numText)\(unit)"
        }
        return numText
    }
}

// MARK: - Reusable Row Subviews

private struct SchemaRowLabel: View {
    let label: String
    let description: String?
    var primaryColor: Color = Color(uiColor: .label)

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.body)
                .foregroundStyle(primaryColor)
                .lineLimit(2)
                .truncationMode(.middle)
            if let description {
                Text(description)
                    .font(.caption)
                    .foregroundStyle(Color(uiColor: .secondaryLabel))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct SchemaPageFooterView: View {
    let footer: String

    var body: some View {
        let lines = footer
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        VStack(spacing: 4) {
            ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                Text(line)
                    .font(index == 0 ? .caption : .caption2.monospaced())
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .multilineTextAlignment(.center)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }
}

private struct SchemaIdentityCardRow: View {
    let rowId: String
    let data: SchemaIdentityData
    let onEditPrimary: (SchemaInlineTextEdit) -> Void
    let onEditSecondary: (SchemaInlineTextEdit) -> Void
    let onOpenURL: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 14) {
                if let secondary = data.secondaryEditAction {
                    Button {
                        onEditSecondary(secondary)
                    } label: {
                        ZStack(alignment: .bottomTrailing) {
                            SchemaAvatarView(
                                urlString: data.avatarUrl,
                                fallback: data.avatarFallback ?? String(data.title.prefix(1)).uppercased(),
                                shape: data.avatarShape,
                                size: 56
                            )
                            Image(systemName: "pencil")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Color(uiColor: .secondaryLabel))
                                .frame(width: 20, height: 20)
                                .background(Color(uiColor: .tertiarySystemGroupedBackground), in: .circle)
                                .overlay {
                                    Circle().strokeBorder(Color(uiColor: .separator).opacity(0.5), lineWidth: 0.5)
                                }
                                .offset(x: 2, y: 2)
                        }
                    }
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier("schema.identity.avatarEdit.\(secondary.actionId)")
                } else {
                    SchemaAvatarView(
                        urlString: data.avatarUrl,
                        fallback: data.avatarFallback ?? String(data.title.prefix(1)).uppercased(),
                        shape: data.avatarShape,
                        size: 56
                    )
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .center, spacing: 8) {
                        Text(data.title)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(Color(uiColor: .label))
                            .lineLimit(1)

                        if let badge = data.badge {
                            Text(badge)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(Color(uiColor: .secondaryLabel))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2.5)
                                .background(Color(uiColor: .tertiarySystemFill), in: .capsule)
                                .accessibilityIdentifier("schema.identity.badge.\(rowId)")
                        }

                        Spacer(minLength: 0)

                        if let edit = data.editAction {
                            Button {
                                onEditPrimary(edit)
                            } label: {
                                Image(systemName: "pencil")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Color(uiColor: .secondaryLabel))
                                    .frame(width: 34, height: 34)
                                    .background(Color(uiColor: .tertiarySystemFill), in: .circle)
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel(edit.title)
                            .accessibilityIdentifier("schema.identity.edit.\(edit.actionId)")
                        }
                    }

                    if let subtitle = data.subtitle {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(Color(uiColor: .secondaryLabel))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            if let description = data.description {
                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(Color(uiColor: .secondaryLabel))
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !data.links.isEmpty {
                SchemaWrappingHStack(spacing: 8, lineSpacing: 8) {
                    ForEach(data.links) { chip in
                        Button {
                            onOpenURL(chip.url)
                        } label: {
                            HStack(spacing: 6) {
                                if let iconKey = chip.icon {
                                    SchemaSemanticIconView(iconKey: iconKey, pointSize: 13)
                                }
                                Text(chip.label)
                                    .font(.footnote.weight(.medium))
                            }
                            .foregroundStyle(Color(uiColor: .label))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(
                                Color(uiColor: .tertiarySystemFill),
                                in: .rect(cornerRadius: 9, style: .continuous)
                            )
                        }
                        .buttonStyle(.borderless)
                        .accessibilityIdentifier("schema.link.\(chip.id)")
                    }
                }
                .padding(.top, 2)
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("schema.row.\(rowId)")
    }
}

// MARK: - Wrapping Horizontal Flow Layout for Link Chips

private struct SchemaWrappingHStack: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0
        var usedWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > 0 && currentX + size.width > maxWidth {
                usedWidth = max(usedWidth, currentX - spacing)
                currentX = 0
                currentY += lineHeight + lineSpacing
                lineHeight = 0
            }
            currentX += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        usedWidth = max(usedWidth, max(0, currentX - spacing))
        return CGSize(width: proposal.width ?? usedWidth, height: currentY + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var currentX = bounds.minX
        var currentY = bounds.minY
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > bounds.minX && currentX + size.width > bounds.maxX {
                currentX = bounds.minX
                currentY += lineHeight + lineSpacing
                lineHeight = 0
            }
            subview.place(
                at: CGPoint(x: currentX, y: currentY),
                anchor: .topLeading,
                proposal: ProposedViewSize(size)
            )
            currentX += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}

// MARK: - Native Text Edit Sheet (`Font Family`, `Display Name`, `Avatar URL`)

private struct SchemaTextEditorSheet: View {
    let item: NativeSchemaPageView.ActiveTextEditorItem
    let onCommit: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var draft: String
    @FocusState private var isFocused: Bool

    init(item: NativeSchemaPageView.ActiveTextEditorItem, onCommit: @escaping (String) -> Void) {
        self.item = item
        self.onCommit = onCommit
        _draft = State(initialValue: item.initialValue)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 8) {
                        TextField(item.placeholder ?? "", text: $draft)
                            .font(item.monospace ? .body.monospaced() : .body)
                            .textInputAutocapitalization(
                                (item.monospace || item.inputType == "url" || item.inputType == "email") ? .never : .words
                            )
                            .autocorrectionDisabled(item.monospace || item.inputType == "url" || item.inputType == "email")
                            .keyboardType(item.inputType == "url" ? .URL : (item.inputType == "email" ? .emailAddress : .default))
                            .focused($isFocused)
                            .submitLabel(.done)
                            .onSubmit {
                                commitAndDismiss()
                            }
                            .accessibilityIdentifier("schema.textSheet.input")

                        if !draft.isEmpty {
                            Button {
                                draft = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(Color(uiColor: .tertiaryLabel))
                            }
                            .buttonStyle(.borderless)
                            .accessibilityIdentifier("schema.textSheet.clear")
                        }
                    }
                }

                if let resetLabel = item.resetLabel, !draft.isEmpty {
                    Section {
                        Button(resetLabel) {
                            draft = ""
                            commitAndDismiss()
                        }
                        .accessibilityIdentifier("schema.textSheet.reset")
                    }
                }
            }
            .navigationTitle(item.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(item.cancelLabel) {
                        dismiss()
                    }
                    .accessibilityIdentifier("schema.textSheet.cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(item.confirmLabel) {
                        commitAndDismiss()
                    }
                    .fontWeight(.semibold)
                    .accessibilityIdentifier("schema.textSheet.confirm")
                }
            }
            .onAppear {
                isFocused = true
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    private func commitAndDismiss() {
        onCommit(draft.trimmingCharacters(in: .whitespacesAndNewlines))
        dismiss()
    }
}

// MARK: - Native Multi-Field Sheet (`Change Password` & Structured Modal Forms)

private struct SchemaFormSheetContainer: View {
    let store: SchemaBridgeStore
    let rootPageId: String
    let subpagePath: [String]
    let rowId: String

    @Environment(\.dismiss) private var dismiss
    @State private var fieldValues: [String: String] = [:]
    @State private var initialCloseSignal: Int?
    @FocusState private var focusedFieldId: String?

    var body: some View {
        let sheet = store.resolveSheet(rootPageId: rootPageId, subpagePath: subpagePath, rowId: rowId)

        NavigationStack {
            if let sheet {
                let validation = validate(sheet: sheet)
                Form {
                    if let description = sheet.description {
                        Section {
                            Text(description)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Section {
                        ForEach(sheet.fields) { field in
                            let binding = Binding<String>(
                                get: { fieldValues[field.id] ?? "" },
                                set: { fieldValues[field.id] = $0 }
                            )
                            VStack(alignment: .leading, spacing: 6) {
                                Text(field.label)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)

                                if field.kind == "password" {
                                    SecureField(field.placeholder ?? field.label, text: binding)
                                        .textContentType(.password)
                                        .focused($focusedFieldId, equals: field.id)
                                        .accessibilityIdentifier("schema.sheet.field.\(field.id)")
                                } else {
                                    TextField(field.placeholder ?? field.label, text: binding)
                                        .focused($focusedFieldId, equals: field.id)
                                        .accessibilityIdentifier("schema.sheet.field.\(field.id)")
                                }

                                if let mismatch = mismatchError(for: field) {
                                    Text(mismatch)
                                        .font(.caption)
                                        .foregroundStyle(.red)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    } footer: {
                        if let errorMessage = sheet.errorMessage {
                            Text(errorMessage)
                                .foregroundStyle(.red)
                        }
                    }
                }
                .navigationTitle(sheet.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(sheet.cancelLabel) {
                            dismiss()
                        }
                        .disabled(sheet.submitting)
                        .accessibilityIdentifier("schema.sheet.cancel")
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            guard validation.canSubmit, !sheet.submitting else { return }
                            focusedFieldId = nil
                            store.sendAction([
                                "pageId": rootPageId,
                                "rowId": rowId,
                                "kind": "submitSheet",
                                "actionId": sheet.id,
                                "fields": fieldValues,
                            ])
                        } label: {
                            if sheet.submitting {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                Text(sheet.submitLabel)
                                    .fontWeight(.semibold)
                            }
                        }
                        .disabled(!validation.canSubmit || sheet.submitting)
                        .accessibilityIdentifier("schema.sheet.submit")
                    }
                }
                .onAppear {
                    if initialCloseSignal == nil {
                        initialCloseSignal = sheet.closeSignal
                    }
                    if focusedFieldId == nil {
                        focusedFieldId = sheet.fields.first?.id
                    }
                }
                .onChange(of: sheet.closeSignal) { _, nextSignal in
                    if let base = initialCloseSignal, nextSignal > base {
                        dismiss()
                    }
                }
            } else {
                ProgressView()
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func mismatchError(for field: SchemaSheetFieldModel) -> String? {
        guard let targetId = field.matchFieldId else { return nil }
        let val = fieldValues[field.id] ?? ""
        let targetVal = fieldValues[targetId] ?? ""
        guard !val.isEmpty, !targetVal.isEmpty, val != targetVal else { return nil }
        return field.mismatchMessage ?? "Values do not match"
    }

    private func validate(sheet: SchemaSheetModel) -> (canSubmit: Bool, hasMismatch: Bool) {
        var hasMismatch = false
        for field in sheet.fields {
            let val = (fieldValues[field.id] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if field.required && val.isEmpty {
                return (false, false)
            }
            if let targetId = field.matchFieldId {
                let rawVal = fieldValues[field.id] ?? ""
                let rawTarget = fieldValues[targetId] ?? ""
                if rawVal != rawTarget {
                    hasMismatch = true
                }
            }
        }
        return (!hasMismatch, hasMismatch)
    }
}

// MARK: - Searchable Pushed Single-Select List (`> 6` Options — Zero Scrolling UIMenu Rim Warp)

@MainActor
final class NativeSchemaSelectPickerController: UIViewController, UITableViewDataSource, UITableViewDelegate, UISearchResultsUpdating {

    let store: SchemaBridgeStore
    let rootPageId: String
    let subpagePath: [String]
    let rowId: String

    private var allOptions: [SchemaSelectOption]
    private var selectedValue: String
    private var searchPlaceholder: String
    private var emptyText: String
    private let onSelect: (String) -> Void

    private struct DisplaySection {
        let title: String?
        let items: [SchemaSelectOption]
    }

    private var displaySections: [DisplaySection] = []
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private var searchController: UISearchController?
    private var hasCommittedSelection = false
    private var hasScrolledToInitialSelection = false

    init(
        store: SchemaBridgeStore,
        rootPageId: String,
        subpagePath: [String],
        rowId: String,
        selectData: SchemaSelectData,
        selectedValue: String,
        onSelect: @escaping (String) -> Void
    ) {
        self.store = store
        self.rootPageId = rootPageId
        self.subpagePath = subpagePath
        self.rowId = rowId
        self.allOptions = selectData.options
        self.selectedValue = selectedValue
        self.searchPlaceholder = selectData.searchPlaceholder ?? "Search"
        self.emptyText = selectData.emptyText ?? "No results"
        self.onSelect = onSelect
        super.init(nibName: nil, bundle: nil)

        navigationItem.title = selectData.label
        navigationItem.backButtonDisplayMode = .minimal
        if #available(iOS 26.0, *) {
            navigationItem.largeTitleDisplayMode = .never
        }
        rebuildSections(query: "")
    }

    @available(*, unavailable)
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
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "SchemaOptionCell")
        view.addSubview(tableView)
        setContentScrollView(tableView, for: [.top, .bottom])

        configureSearchController()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if !hasScrolledToInitialSelection {
            hasScrolledToInitialSelection = true
            scrollToSelectedIfNeeded()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        searchController?.searchBar.resignFirstResponder()
    }

    private func configureSearchController() {
        let sc = UISearchController(searchResultsController: nil)
        sc.obscuresBackgroundDuringPresentation = false
        sc.hidesNavigationBarDuringPresentation = false
        sc.searchResultsUpdater = self
        sc.searchBar.placeholder = searchPlaceholder
        sc.searchBar.accessibilityIdentifier = "schema.picker.\(rowId).searchBar"
        sc.searchBar.searchTextField.accessibilityIdentifier = "schema.picker.\(rowId).search"
        searchController = sc
        navigationItem.searchController = sc
        navigationItem.hidesSearchBarWhenScrolling = false
    }

    func refreshFromStore() {
        guard !hasCommittedSelection,
              let data = store.resolveSelectData(rootPageId: rootPageId, subpagePath: subpagePath, rowId: rowId) else {
            return
        }
        if navigationItem.title != data.label {
            navigationItem.title = data.label
        }
        let nextPlaceholder = data.searchPlaceholder ?? "Search"
        if searchPlaceholder != nextPlaceholder {
            searchPlaceholder = nextPlaceholder
            searchController?.searchBar.placeholder = nextPlaceholder
        }
        emptyText = data.emptyText ?? "No results"
        if allOptions != data.options || selectedValue != data.value {
            allOptions = data.options
            selectedValue = data.value
            rebuildSections(query: searchController?.searchBar.text ?? "")
            if isViewLoaded {
                tableView.reloadData()
            }
        }
    }

    func updateSearchResults(for searchController: UISearchController) {
        rebuildSections(query: searchController.searchBar.text ?? "")
        if isViewLoaded {
            tableView.reloadData()
        }
    }

    private func rebuildSections(query rawQuery: String) {
        let q = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered: [SchemaSelectOption]
        if q.isEmpty {
            filtered = allOptions
        } else {
            filtered = allOptions.filter { opt in
                if opt.label.localizedCaseInsensitiveContains(q) { return true }
                if opt.value.localizedCaseInsensitiveContains(q) { return true }
                if let sub = opt.subtitle, sub.localizedCaseInsensitiveContains(q) { return true }
                if let grp = opt.group, grp.localizedCaseInsensitiveContains(q) { return true }
                return opt.keywords.contains { $0.localizedCaseInsensitiveContains(q) }
            }
        }

        guard !filtered.isEmpty else {
            displaySections = []
            return
        }

        let distinctGroups = Set(filtered.compactMap(\.group))
        if q.isEmpty && distinctGroups.count > 1 {
            var buckets: [DisplaySection] = []
            var ungrouped: [SchemaSelectOption] = []
            var groupOrder: [String] = []
            var groupedMap: [String: [SchemaSelectOption]] = [:]

            for opt in filtered {
                if let grp = opt.group {
                    if groupedMap[grp] == nil {
                        groupOrder.append(grp)
                        groupedMap[grp] = []
                    }
                    groupedMap[grp]?.append(opt)
                } else {
                    ungrouped.append(opt)
                }
            }
            if !ungrouped.isEmpty {
                buckets.append(DisplaySection(title: nil, items: ungrouped))
            }
            for grp in groupOrder {
                if let items = groupedMap[grp], !items.isEmpty {
                    buckets.append(DisplaySection(title: grp, items: items))
                }
            }
            displaySections = buckets
        } else {
            displaySections = [DisplaySection(title: nil, items: filtered)]
        }
    }

    private func scrollToSelectedIfNeeded() {
        for (secIdx, sec) in displaySections.enumerated() {
            if let rowIdx = sec.items.firstIndex(where: { $0.value == selectedValue }) {
                if secIdx > 0 || rowIdx >= 6 {
                    tableView.layoutIfNeeded()
                    tableView.scrollToRow(
                        at: IndexPath(row: rowIdx, section: secIdx),
                        at: .middle,
                        animated: false
                    )
                }
                return
            }
        }
    }

    func numberOfSections(in tableView: UITableView) -> Int {
        return max(1, displaySections.count)
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if displaySections.isEmpty {
            return 1
        }
        return displaySections[section].items.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        guard !displaySections.isEmpty else { return nil }
        return displaySections[section].title
    }

    func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
        return !displaySections.isEmpty
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "SchemaOptionCell", for: indexPath)
        if displaySections.isEmpty {
            var content = UIListContentConfiguration.cell()
            content.text = emptyText
            content.textProperties.font = .preferredFont(forTextStyle: .subheadline)
            content.textProperties.color = .secondaryLabel
            content.textProperties.alignment = .center
            cell.contentConfiguration = content
            cell.accessoryType = .none
            cell.selectionStyle = .none
            cell.accessibilityIdentifier = "schema.picker.\(rowId).empty"
            return cell
        }

        let opt = displaySections[indexPath.section].items[indexPath.row]
        let isSelected = (opt.value == selectedValue)
        var content = UIListContentConfiguration.valueCell()
        content.text = opt.label
        content.textProperties.font = .preferredFont(forTextStyle: .body)
        content.textProperties.color = .label
        content.textProperties.numberOfLines = 1
        if let subtitle = opt.subtitle {
            content.secondaryText = subtitle
            content.secondaryTextProperties.font = .monospacedDigitSystemFont(ofSize: 13, weight: .regular)
            content.secondaryTextProperties.color = .secondaryLabel
        }
        if let swatch = SchemaSwatchRenderer.image(bgHex: opt.swatchBg, fgHex: opt.swatchFg) {
            content.image = swatch
        }
        cell.contentConfiguration = content
        cell.accessoryType = isSelected ? .checkmark : .none
        cell.selectionStyle = .default
        cell.accessibilityIdentifier = "schema.picker.\(rowId).option.\(opt.value)"
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard !hasCommittedSelection,
              indexPath.section < displaySections.count,
              indexPath.row < displaySections[indexPath.section].items.count else {
            tableView.deselectRow(at: indexPath, animated: true)
            return
        }
        hasCommittedSelection = true
        tableView.deselectRow(at: indexPath, animated: true)

        let picked = displaySections[indexPath.section].items[indexPath.row]
        selectedValue = picked.value
        for visiblePath in (tableView.indexPathsForVisibleRows ?? [])
            where visiblePath.section < displaySections.count && visiblePath.row < displaySections[visiblePath.section].items.count {
            if let visibleCell = tableView.cellForRow(at: visiblePath) {
                let rowOpt = displaySections[visiblePath.section].items[visiblePath.row]
                visibleCell.accessoryType = (rowOpt.value == picked.value) ? .checkmark : .none
            }
        }

        onSelect(picked.value)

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

// MARK: - Cached Avatar, Swatch & Semantic Icon Renderers

@MainActor
private enum SchemaImageCache {
    static let shared = NSCache<NSString, UIImage>()

    static func cachedImage(for urlString: String) -> UIImage? {
        if let hit = shared.object(forKey: urlString as NSString) {
            return hit
        }
        if urlString.hasPrefix("data:image/"),
           let commaIndex = urlString.firstIndex(of: ",") {
            let b64 = String(urlString[urlString.index(after: commaIndex)...])
            if let data = Data(base64Encoded: b64, options: .ignoreUnknownCharacters),
               let img = UIImage(data: data) {
                shared.setObject(img, forKey: urlString as NSString)
                return img
            }
        }
        return nil
    }
}

private struct SchemaAvatarView: View {
    let urlString: String?
    let fallback: String
    let shape: String
    let size: CGFloat

    @State private var remoteImage: UIImage?

    var body: some View {
        let resolvedImage = urlString.flatMap { SchemaImageCache.cachedImage(for: $0) } ?? remoteImage
        let isRounded = (shape == "rounded")

        Group {
            if isRounded {
                ZStack {
                    RoundedRectangle(cornerRadius: size * 0.25, style: .continuous)
                        .fill(Color(uiColor: .secondarySystemGroupedBackground))
                        .overlay {
                            RoundedRectangle(cornerRadius: size * 0.25, style: .continuous)
                                .strokeBorder(Color(uiColor: .separator).opacity(0.45), lineWidth: 0.75)
                        }

                    if let resolvedImage {
                        Image(uiImage: resolvedImage)
                            .resizable()
                            .scaledToFit()
                            .frame(width: size * 0.66, height: size * 0.66)
                    } else {
                        Text(fallback)
                            .font(.system(size: size * 0.36, weight: .semibold))
                            .foregroundStyle(Color(uiColor: .secondaryLabel))
                    }
                }
            } else {
                ZStack {
                    Circle()
                        .fill(Color(uiColor: .tertiarySystemFill))

                    if let resolvedImage {
                        Image(uiImage: resolvedImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: size, height: size)
                            .clipShape(.circle)
                    } else {
                        Text(fallback)
                            .font(.system(size: size * 0.34, weight: .semibold))
                            .foregroundStyle(Color(uiColor: .label))
                    }
                }
            }
        }
        .frame(width: size, height: size)
        .task(id: urlString) {
            remoteImage = nil
            guard let raw = urlString,
                  SchemaImageCache.cachedImage(for: raw) == nil,
                  let url = URL(string: raw),
                  let scheme = url.scheme?.lowercased(),
                  scheme == "http" || scheme == "https" else {
                return
            }
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                guard !Task.isCancelled else { return }
                if let decoded = UIImage(data: data) {
                    SchemaImageCache.shared.setObject(decoded, forKey: raw as NSString)
                    remoteImage = decoded
                }
            } catch {
                // Keep clean initials fallback
            }
        }
    }
}

@MainActor
private enum SchemaSwatchRenderer {
    private static var cache: [String: UIImage] = [:]

    static func image(bgHex: String?, fgHex: String?) -> UIImage? {
        guard let bgHex, let bgColor = UIColor(hexString: bgHex) else { return nil }
        let key = "\(bgHex)|\(fgHex ?? "")"
        if let hit = cache[key] { return hit }

        let size = CGSize(width: 20, height: 20)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3.0
        format.opaque = false
        let img = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            let rect = CGRect(origin: .zero, size: size)
            let path = UIBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), cornerRadius: 5)
            bgColor.setFill()
            path.fill()

            UIColor.separator.withAlphaComponent(0.55).setStroke()
            path.lineWidth = 0.75
            path.stroke()

            if let fgHex, let fgColor = UIColor(hexString: fgHex) {
                let paragraph = NSMutableParagraphStyle()
                paragraph.alignment = .center
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 10, weight: .semibold),
                    .foregroundColor: fgColor,
                    .paragraphStyle: paragraph,
                ]
                let text = "Aa" as NSString
                let textSize = text.size(withAttributes: attrs)
                let textRect = CGRect(
                    x: 0,
                    y: (size.height - textSize.height) / 2,
                    width: size.width,
                    height: textSize.height
                )
                text.draw(in: textRect, withAttributes: attrs)
            }
        }.withRenderingMode(.alwaysOriginal)

        cache[key] = img
        return img
    }
}

private struct SchemaSemanticIconView: View {
    let iconKey: String
    var pointSize: CGFloat = 17

    var body: some View {
        let symbol: String = switch iconKey {
        case "sliders": "slider.horizontal.3"
        case "github": "chevron.left.forwardslash.chevron.right"
        case "docs": "book"
        case "feedback": "bubble.left"
        case "refresh": "arrow.clockwise"
        case "external": "arrow.up.right"
        case "link": "link"
        case "logout": "rectangle.portrait.and.arrow.right"
        default: iconKey
        }
        Image(systemName: symbol)
            .font(.system(size: pointSize, weight: .medium))
    }
}

// MARK: - Generic Structured Markdown Parser & Native SwiftUI Renderer

private enum SchemaMarkdownParser {

    static func parseBlocks(from raw: String) -> [SchemaMarkdownBlock] {
        let decoded = decodeHtmlEntities(raw)
        let lines = decoded.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")

        var blocks: [SchemaMarkdownBlock] = []
        var nextId = 0
        var inCodeFence = false
        var codeBuffer: [String] = []

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.hasPrefix("```") {
                if inCodeFence {
                    blocks.append(.codeBlock(id: nextId, code: codeBuffer.joined(separator: "\n")))
                    nextId += 1
                    codeBuffer.removeAll()
                    inCodeFence = false
                } else {
                    inCodeFence = true
                    codeBuffer.removeAll()
                }
                continue
            }

            if inCodeFence {
                codeBuffer.append(line)
                continue
            }

            if trimmed.isEmpty {
                continue
            }

            if trimmed == "---" || trimmed == "***" || trimmed == "___" {
                blocks.append(.divider(id: nextId))
                nextId += 1
                continue
            }

            if let (level, headingBody) = parseHeading(trimmed) {
                blocks.append(.heading(id: nextId, level: level, text: parseInline(headingBody)))
                nextId += 1
                continue
            }

            if let (indent, marker, itemBody) = parseListItem(line) {
                blocks.append(.bullet(id: nextId, indent: indent, marker: marker, text: parseInline(itemBody)))
                nextId += 1
                continue
            }

            if trimmed.hasPrefix(">") {
                var quoteBody = String(trimmed.dropFirst())
                if quoteBody.hasPrefix(" ") { quoteBody.removeFirst() }
                blocks.append(.quote(id: nextId, text: parseInline(quoteBody)))
                nextId += 1
                continue
            }

            blocks.append(.paragraph(id: nextId, text: parseInline(trimmed)))
            nextId += 1
        }

        if inCodeFence && !codeBuffer.isEmpty {
            blocks.append(.codeBlock(id: nextId, code: codeBuffer.joined(separator: "\n")))
        }

        return blocks
    }

    private static func decodeHtmlEntities(_ input: String) -> String {
        return input
            .replacingOccurrences(of: "&nbsp;", with: " ", options: .caseInsensitive)
            .replacingOccurrences(of: "&amp;", with: "&", options: .caseInsensitive)
            .replacingOccurrences(of: "&lt;", with: "<", options: .caseInsensitive)
            .replacingOccurrences(of: "&gt;", with: ">", options: .caseInsensitive)
            .replacingOccurrences(of: "&quot;", with: "\"", options: .caseInsensitive)
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&#x27;", with: "'", options: .caseInsensitive)
    }

    private static func parseHeading(_ trimmed: String) -> (Int, String)? {
        var count = 0
        for ch in trimmed {
            if ch == "#" { count += 1 } else { break }
        }
        guard count >= 1 && count <= 6 else { return nil }
        let rest = trimmed.dropFirst(count)
        guard rest.first?.isWhitespace == true else { return nil }
        let title = rest.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return nil }
        return (count, title)
    }

    private static func parseListItem(_ line: String) -> (Int, String, String)? {
        var spaceCount = 0
        for ch in line {
            if ch == " " {
                spaceCount += 1
            } else if ch == "\t" {
                spaceCount += 2
            } else {
                break
            }
        }
        let rest = line.drop(while: { $0 == " " || $0 == "\t" })
        let indent = min(3, spaceCount / 2)

        if rest.hasPrefix("- ") || rest.hasPrefix("* ") || rest.hasPrefix("+ ") {
            let body = rest.dropFirst(2).trimmingCharacters(in: .whitespaces)
            guard !body.isEmpty else { return nil }
            return (indent, indent == 0 ? "•" : "◦", body)
        }

        var digits = ""
        var idx = rest.startIndex
        while idx < rest.endIndex, rest[idx].isNumber {
            digits.append(rest[idx])
            idx = rest.index(after: idx)
        }
        if !digits.isEmpty, idx < rest.endIndex, rest[idx] == "." {
            let afterDot = rest.index(after: idx)
            if afterDot < rest.endIndex, rest[afterDot].isWhitespace {
                let body = rest[afterDot...].trimmingCharacters(in: .whitespaces)
                if !body.isEmpty {
                    return (indent, "\(digits).", body)
                }
            }
        }

        return nil
    }

    private static func parseInline(_ raw: String) -> AttributedString {
        let normalized = raw.replacingOccurrences(of: "  -  ", with: " · ")
        if let parsed = try? AttributedString(
            markdown: normalized,
            options: AttributedString.MarkdownParsingOptions(
                interpretedSyntax: .inlineOnlyPreservingWhitespace
            )
        ) {
            return parsed
        }
        return AttributedString(normalized)
    }
}

private struct SchemaMarkdownBlockView: View {
    let blocks: [SchemaMarkdownBlock]
    let onOpenURL: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(blocks.enumerated()), id: \.element.id) { index, block in
                switch block {
                case let .heading(_, level, text):
                    Text(text)
                        .font(level <= 2 ? .headline : .subheadline.weight(.semibold))
                        .foregroundStyle(Color(uiColor: .label))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, index == 0 ? 0 : 6)

                case let .bullet(_, indent, marker, text):
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(marker)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color(uiColor: .secondaryLabel))
                        Text(text)
                            .font(.subheadline)
                            .foregroundStyle(Color(uiColor: .label))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.leading, CGFloat(indent) * 14)

                case let .quote(_, text):
                    HStack(spacing: 10) {
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(Color(uiColor: .tertiaryLabel))
                            .frame(width: 3)
                        Text(text)
                            .font(.subheadline)
                            .foregroundStyle(Color(uiColor: .secondaryLabel))
                            .fixedSize(horizontal: false, vertical: true)
                    }

                case let .codeBlock(_, code):
                    ScrollView(.horizontal, showsIndicators: false) {
                        Text(code)
                            .font(.footnote.monospaced())
                            .foregroundStyle(Color(uiColor: .label))
                            .padding(10)
                    }
                    .background(
                        Color(uiColor: .tertiarySystemFill),
                        in: .rect(cornerRadius: 8, style: .continuous)
                    )

                case let .paragraph(_, text):
                    Text(text)
                        .font(.subheadline)
                        .foregroundStyle(Color(uiColor: .label))
                        .fixedSize(horizontal: false, vertical: true)

                case .divider:
                    Divider()
                        .padding(.vertical, 2)
                }
            }
        }
        .padding(.vertical, 6)
        .environment(\.openURL, OpenURLAction { url in
            onOpenURL(url.absoluteString)
            return .handled
        })
    }
}
