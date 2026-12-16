import AppKit

enum DeckIcon: String, CaseIterable {
    case gaugeDark, gaugeLight, fanDark, fanLight, sunsetDark, sunsetLight
    case boltDark, boltLight, catDark, catLight

    static func selected(in defaults: UserDefaults) -> Self {
        Self(rawValue: defaults.string(forKey: PreferenceKey.appIcon) ?? "") ?? .gaugeDark
    }

    var image: NSImage? {
        NSImage(named: "Deck" + rawValue.prefix(1).uppercased() + rawValue.dropFirst())
    }

    var title: String {
        let name: String = switch self {
        case .gaugeDark, .gaugeLight: "Aurora gauge"
        case .fanDark, .fanLight: "Aurora fan"
        case .sunsetDark, .sunsetLight: "Sunset gauge"
        case .boltDark, .boltLight: "Power bolt"
        case .catDark, .catLight: "Cooling cat"
        }
        return FanitoLocalization.string(name) + " · " + FanitoLocalization.string(rawValue.hasSuffix("Dark") ? "Dark" : "Light")
    }
}

final class DeckIconPicker: NSView {
    private let defaults: UserDefaults
    private var buttons: [NSButton] = []

    init(defaults: UserDefaults) {
        self.defaults = defaults
        super.init(frame: NSRect(x: 0, y: 0, width: DeckIcon.allCases.count * 42 - 4, height: 38))
        for (index, icon) in DeckIcon.allCases.enumerated() {
            let button = NSButton(frame: NSRect(x: index * 42 + 4, y: 4, width: 30, height: 30))
            button.isBordered = false
            button.imagePosition = .imageOnly
            button.imageScaling = .scaleProportionallyDown
            button.image = icon.image
            button.toolTip = icon.title
            button.setAccessibilityLabel(icon.title)
            button.target = self
            button.action = #selector(selectIcon(_:))
            button.tag = index
            buttons.append(button)
            addSubview(button)
        }
        refresh()
    }

    required init?(coder: NSCoder) { nil }

    @objc private func selectIcon(_ sender: NSButton) {
        defaults.set(DeckIcon.allCases[sender.tag].rawValue, forKey: PreferenceKey.appIcon)
        refresh()
    }

    func refresh() {
        let selected = DeckIcon.selected(in: defaults)
        for button in buttons {
            button.setAccessibilityValue(DeckIcon.allCases[button.tag] == selected)
        }
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let index = DeckIcon.allCases.firstIndex(of: DeckIcon.selected(in: defaults)) else { return }
        let border = NSBezierPath(roundedRect: buttons[index].frame.insetBy(dx: -3, dy: -3), xRadius: 9, yRadius: 9)
        FanitoSettingsTheme.accent.setStroke()
        border.lineWidth = 2
        border.stroke()
    }
}
