import AppKit

@MainActor
final class PanelColorControls {
    private let defaults: UserDefaults
    private var colors: PanelColors
    private var wells: [PanelColors.Area: NSColorWell] = [:]
    private lazy var picker = FanitoMenuPicker(
        title: FanitoLocalization.string("Color theme"), selection: colors.theme,
        options: PanelColors.Theme.allCases.map { ($0, FanitoLocalization.string($0.rawValue)) }
    ) { [weak self] theme in
        guard let self else { return }
        colors.select(theme, defaults: defaults)
        updateControls()
    }

    init(defaults: UserDefaults) {
        self.defaults = defaults
        colors = PanelColors(defaults: defaults)
    }

    lazy var section: FanitoFormSection = {
        let theme = FanitoSideRow(FanitoLocalization.string("Color theme"), control: picker)
        let fans = grid([.leftFan, .rightFan])
        let temperatures = grid([.cpuTemp, .gpuTemp, .ssdTemp, .batteryTemp])
        let blocks = grid([.cpu, .memory, .gpu, .network, .storage, .power])
        updateControls()
        return FanitoFormSection(title: FanitoLocalization.string("Panel colors"),
            rows: [theme, fans, temperatures, blocks],
            footer: FanitoLocalization.string("Pick a color to customize the current theme. Select Custom to return to your saved colors."))
    }()

    private func grid(_ areas: [PanelColors.Area]) -> NSView {
        let height = areas.count / 2 * 34
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 572, height: height))
        for (index, area) in areas.enumerated() {
            let x = CGFloat(index % 2 * 302)
            let y = CGFloat(height - 17 - index / 2 * 34)
            let title = FanitoLocalization.string(area.rawValue)
            let label = SettingsLabel(title)
            label.setFrameOrigin(NSPoint(x: x - label.alignmentRectInsets.left, y: y - label.frame.height / 2))
            let well = NSColorWell(frame: NSRect(x: x + 226, y: y - 12, width: 44, height: 24))
            well.colorWellStyle = .minimal
            well.setAccessibilityLabel(title)
            well.toolTip = title
            well.target = self
            well.action = #selector(changeColor(_:))
            wells[area] = well
            view.addSubview(label)
            view.addSubview(well)
        }
        return view
    }

    @objc private func changeColor(_ sender: NSColorWell) {
        guard let area = wells.first(where: { $0.value === sender })?.key else { return }
        colors.set(sender.color, for: area, defaults: defaults)
        updateControls()
    }

    func refresh() {
        let next = PanelColors(defaults: defaults)
        guard next != colors else { return }
        colors = next
        updateControls()
    }

    private func updateControls() {
        picker.updateSelection(PanelColors.Theme.allCases.firstIndex(of: colors.theme))
        for (area, well) in wells {
            let color = colors.swatch(area)
            if well.color != color { well.color = color }
        }
    }
}
