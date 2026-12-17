import AppKit
import XCTest
@testable import Fanito

@MainActor
final class PowerFlowGraphicTests: XCTestCase {
    func testBatterySupplyFlowsFromBatteryToComputerWithoutCurrentReading() {
        let power = PowerUsage(
            batteryPercent: 80,
            isCharging: false,
            isExternalPowerConnected: false,
            systemLoadWatts: 17
        )

        let state = PowerFlowGraphic.flowState(for: power)

        XCTAssertEqual(state.directions, [0, -1])
        XCTAssertTrue(state.draining)
        XCTAssertFalse(state.charging)
    }

    func testPowerFlowStateCoversChargingAndPluggedIdle() {
        let charging = PowerUsage(
            batteryPercent: 80,
            isCharging: true,
            isExternalPowerConnected: true,
            voltageVolts: 12,
            currentAmps: 0
        )
        XCTAssertEqual(PowerFlowGraphic.flowState(for: charging).directions, [1, 1])
        XCTAssertTrue(PowerFlowGraphic.flowState(for: charging).charging)

        let pluggedIdle = PowerUsage(
            batteryPercent: 80,
            isCharging: false,
            isExternalPowerConnected: true,
            voltageVolts: 12,
            currentAmps: 0
        )
        XCTAssertEqual(PowerFlowGraphic.flowState(for: pluggedIdle).directions, [1, 0])
        XCTAssertFalse(PowerFlowGraphic.flowState(for: pluggedIdle).draining)
    }

    func testBatterySupplyAddsPulseAndArrivalAnimations() throws {
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            throw XCTSkip("Reduce Motion disables the flow animations")
        }
        let view = PowerFlowGraphic(frame: NSRect(x: 0, y: 0, width: 168, height: 24))
        let power = PowerUsage(
            batteryPercent: 80,
            isCharging: false,
            isExternalPowerConnected: false,
            systemLoadWatts: 17
        )

        view.update(power: power, cursor: nil, active: true, tip: ChartTooltipView(frame: .zero))

        let lines = try XCTUnwrap(view.layer?.sublayers).compactMap { $0 as? CAShapeLayer }
        XCTAssertEqual(lines.count, 2)
        XCTAssertTrue(lines.contains { line in
            (line.sublayers ?? []).contains { $0.animation(forKey: "current") != nil }
        })
        XCTAssertTrue(view.subviews.compactMap(\.layer).contains { $0.animation(forKey: "arrival") != nil })
    }
}
