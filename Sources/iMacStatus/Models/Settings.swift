import Foundation

/// 设置变更通知
extension Notification.Name {
    static let settingsDidChange = Notification.Name("settingsDidChange")
}

/// 设置管理类
@MainActor
final class Settings: ObservableObject {
    static let shared = Settings()

    // MARK: - 刷新间隔
    @Published var cpuRefreshInterval: TimeInterval {
        didSet {
            UserDefaults.standard.set(cpuRefreshInterval, forKey: "cpuRefreshInterval")
            postChangeNotification()
        }
    }

    @Published var memoryRefreshInterval: TimeInterval {
        didSet {
            UserDefaults.standard.set(memoryRefreshInterval, forKey: "memoryRefreshInterval")
            postChangeNotification()
        }
    }

    @Published var networkRefreshInterval: TimeInterval {
        didSet {
            UserDefaults.standard.set(networkRefreshInterval, forKey: "networkRefreshInterval")
            postChangeNotification()
        }
    }

    @Published var diskRefreshInterval: TimeInterval {
        didSet {
            UserDefaults.standard.set(diskRefreshInterval, forKey: "diskRefreshInterval")
            postChangeNotification()
        }
    }

    // MARK: - 通用设置
    @Published var launchAtLogin: Bool {
        didSet {
            UserDefaults.standard.set(launchAtLogin, forKey: "launchAtLogin")
            postChangeNotification()
        }
    }

    // MARK: - 显示设置
    @Published var iconStyle: IconStyle {
        didSet {
            UserDefaults.standard.set(iconStyle.rawValue, forKey: "iconStyle")
            postChangeNotification()
        }
    }

    @Published var decimalPlaces: Int {
        didSet {
            UserDefaults.standard.set(decimalPlaces, forKey: "decimalPlaces")
            postChangeNotification()
        }
    }

    @Published var cpuMenuBarDisplayMode: MenuBarDisplayMode {
        didSet { persist(cpuMenuBarDisplayMode, forKey: "cpuMenuBarDisplayMode") }
    }

    @Published var memoryMenuBarDisplayMode: MenuBarDisplayMode {
        didSet { persist(memoryMenuBarDisplayMode, forKey: "memoryMenuBarDisplayMode") }
    }

    @Published var networkMenuBarDisplayMode: MenuBarDisplayMode {
        didSet { persist(networkMenuBarDisplayMode, forKey: "networkMenuBarDisplayMode") }
    }

    @Published var diskMenuBarDisplayMode: MenuBarDisplayMode {
        didSet { persist(diskMenuBarDisplayMode, forKey: "diskMenuBarDisplayMode") }
    }

    @Published var powerMenuBarDisplayMode: MenuBarDisplayMode {
        didSet { persist(powerMenuBarDisplayMode, forKey: "powerMenuBarDisplayMode") }
    }

    @Published var powerItemVisible: Bool {
        didSet {
            UserDefaults.standard.set(powerItemVisible, forKey: "powerItemVisible")
            postChangeNotification()
        }
    }

    @Published var networkFixedWidth: Bool {
        didSet {
            UserDefaults.standard.set(networkFixedWidth, forKey: "networkFixedWidth")
            postChangeNotification()
        }
    }

    // MARK: - 图表设置
    @Published var historyDataPoints: Int {
        didSet {
            UserDefaults.standard.set(historyDataPoints, forKey: "historyDataPoints")
            postChangeNotification()
        }
    }

    // MARK: - 初始化
    private init() {
        let defaults = UserDefaults.standard

        // 刷新间隔默认值
        self.cpuRefreshInterval = defaults.object(forKey: "cpuRefreshInterval") as? TimeInterval ?? 2.0
        self.memoryRefreshInterval = defaults.object(forKey: "memoryRefreshInterval") as? TimeInterval ?? 2.0
        self.networkRefreshInterval = defaults.object(forKey: "networkRefreshInterval") as? TimeInterval ?? 1.0
        self.diskRefreshInterval = defaults.object(forKey: "diskRefreshInterval") as? TimeInterval ?? 3.0

        // 通用设置默认值
        self.launchAtLogin = defaults.bool(forKey: "launchAtLogin")

        // 显示设置默认值
        let iconStyleRaw = defaults.string(forKey: "iconStyle") ?? IconStyle.emoji.rawValue
        self.iconStyle = IconStyle(rawValue: iconStyleRaw) ?? .emoji
        self.decimalPlaces = defaults.object(forKey: "decimalPlaces") as? Int ?? 1
        self.cpuMenuBarDisplayMode = Self.displayMode(defaults, key: "cpuMenuBarDisplayMode")
        self.memoryMenuBarDisplayMode = Self.displayMode(defaults, key: "memoryMenuBarDisplayMode")
        self.networkMenuBarDisplayMode = Self.displayMode(defaults, key: "networkMenuBarDisplayMode")
        self.diskMenuBarDisplayMode = Self.displayMode(defaults, key: "diskMenuBarDisplayMode")
        self.powerMenuBarDisplayMode = Self.displayMode(defaults, key: "powerMenuBarDisplayMode")
        self.powerItemVisible = Self.bool(defaults, key: "powerItemVisible", defaultValue: true)
        self.networkFixedWidth = Self.bool(defaults, key: "networkFixedWidth", defaultValue: true)

        // 图表设置默认值
        self.historyDataPoints = defaults.object(forKey: "historyDataPoints") as? Int ?? 60
    }

    // MARK: - 通知
    private func postChangeNotification() {
        NotificationCenter.default.post(name: .settingsDidChange, object: nil)
    }

    private func persist(_ mode: MenuBarDisplayMode, forKey key: String) {
        UserDefaults.standard.set(mode.rawValue, forKey: key)
        postChangeNotification()
    }

    private static func displayMode(_ defaults: UserDefaults, key: String) -> MenuBarDisplayMode {
        guard let rawValue = defaults.string(forKey: key) else {
            return .text
        }
        return MenuBarDisplayMode(rawValue: rawValue) ?? .text
    }

    private static func bool(_ defaults: UserDefaults, key: String, defaultValue: Bool) -> Bool {
        guard defaults.object(forKey: key) != nil else {
            return defaultValue
        }
        return defaults.bool(forKey: key)
    }

    // MARK: - 嵌套类型
    enum IconStyle: String, CaseIterable {
        case emoji = "Emoji"
        case sfSymbols = "SF Symbols"

        var displayName: String {
            return self.rawValue
        }
    }

    enum MenuBarDisplayMode: String, CaseIterable {
        case text
        case sparkline
        case bar

        var displayName: String {
            switch self {
            case .text: return "文字"
            case .sparkline: return "趋势线"
            case .bar: return "柱状图"
            }
        }
    }
}
