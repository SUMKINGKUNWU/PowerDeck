import AppKit
import XCTest
@testable import Fanito

@MainActor
final class PanelColorsTests: XCTestCase {
    private let suite = "com.seaony.FanitoTests.panelColors"
    private var defaults: UserDefaults!

    override func setUp() async throws {
        defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
    }

    func testThemesPersistAndScheduleSwatchMatchesPreset() {
        XCTAssertEqual(PanelColors.Area.allCases.count, 12)
        var colors = PanelColors(defaults: defaults)
        XCTAssertEqual(colors.theme, .aurora)
        let aurora = colors.swatch(.cpuTemp).usingColorSpace(.sRGB)!
        XCTAssertEqual(aurora.redComponent, CGFloat(0x24) / 255, accuracy: 0.001)
        XCTAssertEqual(aurora.greenComponent, CGFloat(0x6D) / 255, accuracy: 0.001)
        XCTAssertEqual(aurora.blueComponent, CGFloat(0xDD) / 255, accuracy: 0.001)

        colors.select(.sunset, defaults: defaults)
        XCTAssertEqual(PanelColors(defaults: defaults).theme, .sunset)
        colors.select(.monochrome, defaults: defaults)
        let neutral = colors.swatch(.cpuTemp)
        XCTAssertEqual(neutral.redComponent, neutral.greenComponent, accuracy: 0.001)
        XCTAssertEqual(neutral.redComponent, CGFloat(0x16) / 255, accuracy: 0.001)
        XCTAssertEqual(neutral.blueComponent, CGFloat(0x1A) / 255, accuracy: 0.001)
    }

    func testMonochromeUsesOriginalInkFallback() {
        var colors = PanelColors(defaults: defaults)
        colors.select(.monochrome, defaults: defaults)
        let fallback = NSColor.systemPink
        XCTAssertEqual(colors.ink(.cpuTemp, fallback: fallback), fallback)
        XCTAssertEqual(colors.ink(.leftFan, fallback: fallback), fallback)
    }

    func testCustomColorSurvivesThemeSwitchAndReload() throws {
        var colors = PanelColors(defaults: defaults)
        let picked = NSColor(srgbRed: 0.25, green: 0.5, blue: 0.75, alpha: 1)
        colors.set(picked, for: .cpuTemp, defaults: defaults)

        XCTAssertEqual(colors.theme, .custom)
        let reloaded = PanelColors(defaults: defaults)
        XCTAssertEqual(reloaded, colors)
        let saved = try XCTUnwrap(reloaded.swatch(.cpuTemp).usingColorSpace(.sRGB))
        XCTAssertEqual(saved.redComponent, 0.25, accuracy: 0.01)
        XCTAssertEqual(saved.greenComponent, 0.5, accuracy: 0.01)
        XCTAssertEqual(saved.blueComponent, 0.75, accuracy: 0.01)

        let untouched = reloaded.swatch(.gpuTemp)
        colors.select(.sunset, defaults: defaults)
        XCTAssertNotEqual(colors.swatch(.gpuTemp), untouched)
        colors.select(.custom, defaults: defaults)
        XCTAssertEqual(colors.swatch(.cpuTemp).usingColorSpace(.sRGB)?.redComponent ?? 0, 0.25, accuracy: 0.01)
        XCTAssertEqual(untouched, colors.swatch(.gpuTemp))
    }

    func testSettingOneAreaFromPresetKeepsOtherAreasAtThatPreset() {
        var colors = PanelColors(defaults: defaults)
        colors.select(.sunset, defaults: defaults)
        let originalSsd = colors.swatch(.ssdTemp)
        colors.set(.systemPink, for: .cpuTemp, defaults: defaults)

        XCTAssertEqual(colors.swatch(.ssdTemp), originalSsd)
        XCTAssertEqual(colors.theme, .custom)
        XCTAssertNotEqual(colors.swatch(.cpuTemp), originalSsd)
    }

    func testEveryBlockHasAnAccentArea() {
        let expected: [SystemBlockID: PanelColors.Area] = [
            .cpu: .cpu, .memory: .memory, .gpu: .gpu, .network: .network, .storage: .storage, .power: .power,
        ]
        for block in SystemBlockID.allCases {
            XCTAssertEqual(block.accentArea, expected[block])
        }
    }
}
