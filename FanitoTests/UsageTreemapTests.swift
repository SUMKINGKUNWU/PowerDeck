import AppKit
import XCTest
@testable import Fanito

@MainActor
final class UsageTreemapTests: XCTestCase {
    func testGroupingPreservesTotalAndHandlesInvalidSamples() {
        let items = [995.0, 2, 1, 1, 1, .nan, .infinity, -1, 0].enumerated().map {
            UsageItem(name: String($0.offset), value: $0.element, pid: Int32($0.offset))
        }
        let map = UsageTreemap(items)
        XCTAssertEqual(map.count, 5)
        XCTAssertEqual(map.total, 1000)
        XCTAssertEqual(map.items.map(\.value), [995, 3, 2])
        XCTAssertNil(map.items[1].pid)
        XCTAssertEqual(map.items.last?.pid, 1)
        XCTAssertTrue(UsageTreemap([]).frames(in: CGRect(x: 0, y: 0, width: 10, height: 10)).isEmpty)
    }

    func testLayoutFillsBoundsWithoutOverlapAndPreservesShares() {
        for count in [1, 2, 17, 100] {
            let map = UsageTreemap((1...count).map { UsageItem(name: "app", value: Double(100 + $0), pid: Int32($0)) })
            XCTAssertEqual(map.items.count, min(count, 81))
            let bounds = CGRect(x: 4, y: 8, width: 504, height: 290)
            let frames = map.frames(in: bounds)
            XCTAssertEqual(frames.count, map.items.count)
            for (i, frame) in frames.enumerated() {
                XCTAssertTrue(bounds.insetBy(dx: -0.001, dy: -0.001).contains(frame))
                XCTAssertEqual(frame.width * frame.height / (bounds.width * bounds.height), map.items[i].value / map.total, accuracy: 0.000001)
                for other in frames.prefix(i) {
                    XCTAssertFalse(frame.insetBy(dx: 0.001, dy: 0.001).intersects(other))
                }
            }
        }
    }

    func testClickAndDragUseTheSameThreshold() {
        XCTAssertFalse(SystemBlockView.isDrag(from: .zero, to: CGPoint(x: 3, y: 0)))
        XCTAssertTrue(SystemBlockView.isDrag(from: .zero, to: CGPoint(x: 3, y: -1)))
    }

    func testPlacementOnSecondaryScreenAtBothEdges() {
        let visible = CGRect(x: -1440, y: -500, width: 1440, height: 850)
        for x in [-1440.0, -400] {
            let host = CGRect(x: x, y: -480, width: 400, height: 790)
            for y in [-480.0, 240] {
                let anchor = CGRect(x: x, y: y, width: 192, height: 68)
                let frame = UsagePanel.placement(host: host, anchor: anchor, visible: visible)
                XCTAssertTrue(visible.contains(frame))
                XCTAssertFalse(frame.intersects(host))
            }
        }
    }

    func testProcessNetworkParsesCSVAndSumsSamePID() {
        let output = """
        ,bytes_in,bytes_out,
        syslogd.364,0,1135,
        foo.42,100,50,
        bar.42,5,2,
        not-a-pid,1,2,
        """
        let parsed = ProcessNetwork.parse(output)
        XCTAssertEqual(parsed[42]?.received, 105)
        XCTAssertEqual(parsed[42]?.sent, 52)
        XCTAssertEqual(parsed[364]?.received, 0)
        XCTAssertEqual(parsed[364]?.sent, 1135)
        XCTAssertNil(parsed[-1])
    }

    func testProcessUsageSamplesMemoryAndCPUAfterBaseline() throws {
        var usage = ProcessUsage()
        let memory = try XCTUnwrap(usage.sample("memory"))
        XCTAssertFalse(memory.isEmpty)
        XCTAssertTrue(memory.contains { $0.value > 0 })
        _ = usage.sample("cpu")
        Thread.sleep(forTimeInterval: 0.3)
        let cpu = try XCTUnwrap(usage.sample("cpu"))
        XCTAssertFalse(cpu.isEmpty)
        XCTAssertTrue(cpu.contains { $0.value > 0 })
    }

    func testCPUTimebaseMatchesMachAbsoluteTime() {
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        XCTAssertEqual(ProcessUsage.cpuTimebase, Double(info.numer) / Double(info.denom))
    }

    func testFolderUsageScansTopLevelFoldersAndSkipsSymlinks() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let folder = root.appendingPathComponent("Project", isDirectory: true)
        try FileManager.default.createDirectory(at: folder.appendingPathComponent("Sources"), withIntermediateDirectories: true)
        try Data(repeating: 1, count: 8192).write(to: folder.appendingPathComponent("Sources/main.bin"))
        try Data(repeating: 1, count: 4096).write(to: root.appendingPathComponent("Notes.txt"))
        try FileManager.default.createSymbolicLink(at: root.appendingPathComponent("Link"), withDestinationURL: folder)
        let items = FolderUsage.scan(root: root) ?? []
        XCTAssertEqual(Set(items.map(\.name)), ["Project", "Notes.txt"])
        XCTAssertTrue(items.allSatisfy { $0.value > 0 && $0.pid == nil })
    }
}
