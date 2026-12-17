import AppKit
import Combine
import Darwin
import SwiftUI

/// 父面板失去键盘焦点就会关闭，详情窗口只接受鼠标事件。
final class UsagePanel: NSPanel {
    let id: SystemBlockID
    private var sampling: Task<Void, Never>?
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    static func placement(host: CGRect, anchor: CGRect, visible: CGRect) -> CGRect {
        let size = CGSize(width: 540, height: 414)
        let left = host.minX - size.width - 8
        let right = host.maxX + 8
        let x = right + size.width <= visible.maxX || left < visible.minX && host.midX < visible.midX ? right : left
        return CGRect(x: max(visible.minX, min(x, visible.maxX - size.width)),
                      y: max(visible.minY, min(anchor.midY - size.height / 2, visible.maxY - size.height)),
                      width: size.width, height: size.height)
    }

    init(id: SystemBlockID, host: NSWindow, anchor: CGRect, visible: CGRect) {
        self.id = id
        let rect = Self.placement(host: host.frame, anchor: anchor, visible: visible)
        super.init(contentRect: rect, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        isReleasedWhenClosed = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        acceptsMouseMovedEvents = true
        level = host.level
        appearance = host.effectiveAppearance
        let model = UsageModel()
        let view = NSHostingView(rootView: UsageCard(id: id, model: model))
        view.sizingOptions = []
        view.frame = CGRect(origin: .zero, size: rect.size)
        contentView = view
        let kind = id.rawValue
        sampling = Task.detached(priority: .utility) { [weak model] in
            var processes = ProcessUsage()
            var network = ProcessNetwork()
            var first = true
            while !Task.isCancelled {
                let start = ContinuousClock.now
                let readings: [UsageItem]?
                switch kind {
                case "storage": readings = FolderUsage.scan()
                case "network": readings = network.sample()
                default: readings = processes.sample(kind)
                }
                guard !Task.isCancelled, model != nil else { return }
                // 累积计数器需要两帧才能算出速率。
                if !first || kind == "memory" || kind == "storage" || readings?.isEmpty == false {
                    await model?.update(readings.map(UsageTreemap.init))
                }
                if kind == "storage" { return }
                first = false
                let interval: Duration = .milliseconds(500)
                try? await Task.sleep(until: start + interval, clock: .continuous)
            }
        }
    }

    override func close() {
        sampling?.cancel()
        sampling = nil
        super.close()
    }
}

private final class UsageModel: ObservableObject {
    @Published var map: UsageTreemap?
    @Published var loading = true
    @Published var icons: [Int32: NSImage] = [:]
    private var cache: [String: NSImage] = [:]

    func update(_ next: UsageTreemap?) async {
        guard !Task.isCancelled else { return }
        map = next
        loading = false
        var visible: [Int32: NSImage] = [:]
        var used: Set<String> = []
        for item in (next?.items ?? []).prefix(12) {
            await Task.yield()
            guard !Task.isCancelled, let pid = item.pid,
                  let (key, image) = Self.processIcon(pid: pid, cache: cache) else { continue }
            used.insert(key)
            cache[key] = image
            visible[pid] = image
        }
        cache = cache.filter { used.contains($0.key) }
        icons = visible
    }

    /// NSRunningApplication 对那些以 App 内嵌 helper 运行的进程返回 nil；以可执行文件路径
    /// 找到它所属的 .app，再用该 App 的图标，避免大瓦片一直显示 app.dashed。
    private static func processIcon(pid: Int32, cache: [String: NSImage]) -> (key: String, image: NSImage)? {
        if let app = NSRunningApplication(processIdentifier: pid),
           let key = app.bundleIdentifier ?? app.bundleURL?.path {
            if let cached = cache[key] { return (key, cached) }
            if let image = app.icon ?? app.bundleURL.map({ NSWorkspace.shared.icon(forFile: $0.path) }) {
                return (key, image)
            }
        }
        // PROC_PIDPATHINFO_MAXSIZE is a C macro unavailable in Swift: 4 * MAXPATHLEN.
        var path = [CChar](repeating: 0, count: 4096)
        guard proc_pidpath(pid, &path, UInt32(path.count)) > 0 else { return nil }
        let executable = String(cString: path)
        let appPath = Self.applicationPath(from: executable) ?? executable
        if let cached = cache[appPath] { return (appPath, cached) }
        return (appPath, NSWorkspace.shared.icon(forFile: appPath))
    }

    private static func applicationPath(from executable: String) -> String? {
        var path = ""
        for component in executable.split(separator: "/") {
            path += "/" + component
            if component.lowercased().hasSuffix(".app") { return path }
        }
        return nil
    }
}

private extension SystemBlockID {
    var usageTitle: String {
        switch self {
        case .cpu: "CPU Usage"
        case .memory: "Memory Usage"
        case .gpu: "GPU Usage"
        case .network: "Network Traffic"
        case .storage: "Storage Usage"
        case .power: "Power Draw"
        }
    }

    var areaLabel: String {
        switch self {
        case .cpu: "CPU time · 100% per core"
        case .memory: "Physical footprint"
        case .gpu: "GPU time by process"
        case .network: "Download + upload"
        case .storage: "Home folders"
        case .power: "Process power estimate"
        }
    }

    var usageFootnote: String {
        switch self {
        case .cpu: "Area = CPU usage share"
        case .memory: "Area = physical memory usage"
        case .gpu: "Area = GPU usage share"
        case .network: "Area = current network throughput"
        case .storage: "Area = folder usage"
        case .power: "Area = current power share"
        }
    }

    func formatUsage(_ value: Double) -> String {
        switch self {
        case .cpu, .gpu: value < 0.1 && value > 0 ? "<0.1%" : String(format: "%.1f%%", value)
        case .network: PanelFormat.rate(value)
        case .memory: PanelFormat.capacity(Int64(value), style: .memory)
        case .storage: PanelFormat.capacity(Int64(value))
        case .power: value < 1 ? String(format: "%.1f mW", value * 1000) : String(format: "%.2f W", value)
        }
    }
}

private enum FolderCategory: String, CaseIterable {
    case system = "System", apps = "Applications", development = "Development", documents = "Documents", media = "Media", other = "Other"

    init(folder: String) {
        switch folder.lowercased() {
        case "library": self = .system
        case "applications": self = .apps
        case "projects", "developer", "code", "src", "workspace": self = .development
        case "desktop", "documents", "downloads": self = .documents
        case "pictures", "music", "movies": self = .media
        default: self = .other
        }
    }

    var color: Color {
        switch self {
        case .system: .indigo
        case .apps: .blue
        case .development: .green
        case .documents: .orange
        case .media: .pink
        case .other: .gray
        }
    }
}

private struct UsageCard: View {
    let id: SystemBlockID
    @ObservedObject var model: UsageModel
    @State private var cursor: CGPoint?
    private var accent: Color { Color(nsColor: PanelColors.current.ink(id.accentArea)) }
    private func text(_ key: String) -> String { FanitoLocalization.string(key) }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: id.symbol).font(.system(size: 21, weight: .medium))
                    .frame(width: 44, height: 44).foregroundStyle(accent)
                    .background(accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 3) {
                    Text(text(id.usageTitle)).font(Font(NSFont.fanito(ofSize: 20, weight: .bold)))
                    Text(text(id.areaLabel)).foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(model.map.map { id.formatUsage($0.total) } ?? "—")
                        .font(Font(NSFont.fanitoDigits(ofSize: 26, weight: .bold))).foregroundStyle(accent)
                    Text(summary).font(.caption).foregroundStyle(.secondary)
                }
            }.lineLimit(1).minimumScaleFactor(0.7).frame(height: 48)
            GeometryReader { proxy in
                if let map = model.map, !map.items.isEmpty {
                    chart(map, size: proxy.size)
                } else {
                    VStack(spacing: 10) {
                        if model.loading { ProgressView().controlSize(.small) }
                        Text(message).foregroundStyle(.secondary)
                    }.frame(maxWidth: .infinity, maxHeight: .infinity).background(accent.opacity(0.06))
                }
            }.clipShape(RoundedRectangle(cornerRadius: 10))
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                switch phase {
                case .active(let point): cursor = point
                case .ended: cursor = nil
                }
            }
            .onTapGesture(count: 2) {
                if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.ActivityMonitor") {
                    NSWorkspace.shared.open(url)
                }
            }
            HStack(spacing: 8) {
                if id == .storage {
                    ForEach(FolderCategory.allCases, id: \.self) { category in
                        RoundedRectangle(cornerRadius: 2).fill(category.color).frame(width: 8, height: 8)
                        Text(text(category.rawValue))
                    }
                } else {
                    RoundedRectangle(cornerRadius: 2).fill(accent).frame(width: 8, height: 8)
                    Text(text(id.usageFootnote))
                    Spacer()
                    Text(text("Hover for details · Double-click for Activity Monitor"))
                }
            }.font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.75).frame(height: 16)
        }
        .padding(18)
        .background(Color(nsColor: .windowBackgroundColor))
        .overlay(alignment: .topLeading) { Capsule().fill(accent).frame(width: 58, height: 3).padding(.leading, 50) }
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(.primary.opacity(0.12)))
    }

    private var summary: String {
        if id == .storage { return text("Accessible folders only") }
        guard let map = model.map else { return text("Live · 0.5s") }
        return FanitoLocalization.format("%d processes", map.count) + " · " + text("Live · 0.5s")
    }

    private var message: String {
        if model.loading { return text(id == .storage ? "Measuring folders…" : "Sampling…") }
        if model.map == nil { return text("Usage data unavailable") }
        return text(id == .storage ? "No measurable folders" : "No activity detected")
    }

    private func chart(_ map: UsageTreemap, size: CGSize) -> some View {
        let frames = map.frames(in: CGRect(origin: .zero, size: size))
        let focus = cursor.flatMap { point in frames.firstIndex { $0.contains(point) } }
        return ZStack(alignment: .topLeading) {
            ForEach(frames.indices, id: \.self) { i in
                let rect = frames[i]
                let item = map.items[i]
                let tint = id == .storage ? FolderCategory(folder: item.name).color : accent
                let opacity = id == .storage ? 0.24 : 0.13 + 0.32 * sqrt(item.value / map.items[0].value)
                tile(item, size: rect.size)
                    .frame(width: max(0, rect.width - 3), height: max(0, rect.height - 3), alignment: .topLeading)
                    .background(tint.opacity(opacity), in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(tint.opacity(i == focus ? 1 : 0), lineWidth: 2))
                    .clipped().position(x: rect.midX, y: rect.midY)
                    .accessibilityElement(children: .ignore).accessibilityLabel(detail(item))
            }
            if let focus, let cursor {
                Text(detail(map.items[focus])).font(.callout.weight(.medium)).lineLimit(1).truncationMode(.middle)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(.regularMaterial, in: Capsule()).shadow(color: .black.opacity(0.15), radius: 4)
                    .padding(6).frame(width: size.width, height: size.height, alignment: cursor.y < size.height / 2 ? .bottom : .top)
                    .allowsHitTesting(false)
            }
        }.frame(width: size.width, height: size.height)
    }

    private func detail(_ item: UsageItem) -> String {
        item.name + (item.pid.map { " · PID \($0)" } ?? "") + " · " + id.formatUsage(item.value)
    }

    @ViewBuilder private func tile(_ item: UsageItem, size: CGSize) -> some View {
        if size.width >= 42 && size.height >= 21 {
            let large = size.width >= 138 && size.height >= 76
            let compact = size.width < 88 || size.height < 50
            VStack(alignment: .leading, spacing: compact ? 1 : 3) {
                HStack(spacing: 4) {
                    if !compact, let pid = item.pid {
                        if let icon = model.icons[pid] {
                            Image(nsImage: icon).resizable().frame(width: 16, height: 16)
                        } else {
                            Image(systemName: "app.dashed").font(.system(size: 13))
                        }
                    }
                    Text(item.name).font(Font(NSFont.fanito(ofSize: large ? 18 : compact ? 10 : 13, weight: .bold)))
                }
                if size.height >= 36 {
                    Text(id.formatUsage(item.value)).font(Font(NSFont.fanitoDigits(ofSize: large ? 15 : compact ? 10 : 12, weight: .semibold)))
                        .foregroundStyle(.secondary).minimumScaleFactor(0.7)
                }
            }.lineLimit(1).padding(compact ? 3 : 7)
        }
    }
}
