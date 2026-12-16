import AppKit

struct PanelColors: Equatable {
    enum Theme: String, CaseIterable {
        case aurora = "Aurora", sunset = "Sunset", monochrome = "Monochrome", custom = "Custom"
    }

    enum Area: String, CaseIterable {
        case leftFan = "Left fan", rightFan = "Right fan"
        case cpuTemp = "CPU temperature", gpuTemp = "GPU temperature"
        case ssdTemp = "SSD temperature", batteryTemp = "Battery temperature"
        case cpu = "CPU", memory = "Memory", gpu = "GPU", network = "Network", storage = "Storage", power = "Power"

        var presets: (aurora: Int, sunset: Int) {
            switch self {
            case .leftFan, .network: (0x008C9B, 0x167CA5)
            case .rightFan: (0x3376DC, 0xBF406B)
            case .cpuTemp, .cpu: (0x246DDD, 0xCE413F)
            case .gpuTemp, .gpu: (0x8152CF, 0x9B54B3)
            case .ssdTemp, .storage: (0xC4780D, 0xC5890E)
            case .batteryTemp, .power: (0x008665, 0x128476)
            case .memory: (0xD54E79, 0xCA527B)
            }
        }
    }

    private(set) var theme: Theme
    private var custom: [String: Int]
    private var colors: [Area: NSColor] = [:]
    @MainActor static var current = Self(defaults: .standard)

    init(defaults: UserDefaults) {
        theme = Theme(rawValue: defaults.string(forKey: PreferenceKey.panelTheme) ?? "") ?? .aurora
        custom = (defaults.dictionary(forKey: PreferenceKey.panelColors) as? [String: Int] ?? [:])
            .filter { Area(rawValue: $0.key) != nil && (0...0xFFFFFF).contains($0.value) }
        rebuild()
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.theme == rhs.theme && lhs.custom == rhs.custom
    }

    mutating func select(_ theme: Theme, defaults: UserDefaults) {
        self.theme = theme
        rebuild()
        defaults.set(theme.rawValue, forKey: PreferenceKey.panelTheme)
    }

    mutating func set(_ color: NSColor, for area: Area, defaults: UserDefaults) {
        guard let rgb = color.usingColorSpace(.sRGB) else { return }
        if theme != .custom {
            custom = Dictionary(uniqueKeysWithValues: Area.allCases.map { ($0.rawValue, base($0)) })
        }
        custom[area.rawValue] = [rgb.redComponent, rgb.greenComponent, rgb.blueComponent].reduce(0) {
            ($0 << 8) | Int((min(1, max(0, $1)) * 255).rounded())
        }
        defaults.set(custom, forKey: PreferenceKey.panelColors)
        select(.custom, defaults: defaults)
    }

    private func base(_ area: Area) -> Int {
        switch theme {
        case .aurora: area.presets.aurora
        case .sunset: area.presets.sunset
        case .monochrome: 0x16161A
        case .custom: custom[area.rawValue] ?? area.presets.aurora
        }
    }

    func swatch(_ area: Area) -> NSColor {
        let hex = base(area)
        return NSColor(srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat((hex >> 8) & 255) / 255,
                       blue: CGFloat(hex & 255) / 255, alpha: 1)
    }

    private mutating func rebuild() {
        for area in Area.allCases {
            let rgb = swatch(area).usingColorSpace(.sRGB)!
            let brightness = 0.213 * rgb.redComponent + 0.715 * rgb.greenComponent + 0.072 * rgb.blueComponent
            let light = brightness > 0.6 ? rgb.blended(withFraction: 1 - 0.6 / brightness, of: .black) ?? rgb : rgb
            let dark = brightness < 0.65 ? rgb.blended(withFraction: (0.65 - brightness) / (1 - brightness), of: .white) ?? rgb : rgb
            colors[area] = NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light }
        }
    }

    func ink(_ area: Area, fallback: NSColor = FanitoPalette.foreground) -> NSColor {
        theme == .monochrome ? fallback : colors[area] ?? fallback
    }
}

extension SystemBlockID {
    var accentArea: PanelColors.Area {
        switch self {
        case .cpu: .cpu
        case .gpu: .gpu
        case .memory: .memory
        case .network: .network
        case .storage: .storage
        case .power: .power
        }
    }
}
