import Foundation
import CoreGraphics

nonisolated struct UsageItem: Sendable {
    let name: String
    let value: Double
    let pid: Int32?
}

nonisolated struct UsageTreemap {
    let total: Double
    let count: Int
    let items: [UsageItem]

    init(_ readings: [UsageItem]) {
        let sorted = readings.filter { $0.value.isFinite && $0.value > 0 }.sorted { $0.value > $1.value }
        count = sorted.count
        let sum = sorted.reduce(0) { $0 + $1.value }
        total = sum
        var visible = Array(sorted.prefix(80).prefix { $0.value >= sum * 0.002 })
        let rest = sorted.dropFirst(visible.count)
        if !rest.isEmpty {
            let name = FanitoLocalization.format("Other (%d)", rest.count)
            visible.append(UsageItem(name: name, value: rest.reduce(0) { $0 + $1.value }, pid: nil))
            visible.sort { $0.value > $1.value }
        }
        items = visible
    }

    /// 沿短边排一行，加入下一项会让最差长宽比变大时结束这一行。
    func frames(in bounds: CGRect) -> [CGRect] {
        guard total > 0, !bounds.isEmpty else { return [] }
        let scale = bounds.width * bounds.height / total
        let areas = items.map { $0.value * scale }
        var remaining = bounds
        var frames: [CGRect] = []
        while frames.count < areas.count {
            let first = frames.count
            let vertical = remaining.width >= remaining.height
            let side = min(remaining.width, remaining.height)
            func worst(_ sum: CGFloat, last: Int) -> CGFloat {
                let depth = sum / side
                return max(areas[first] / (depth * depth), depth * depth / areas[last])
            }
            var end = first + 1
            var sum = areas[first]
            while end < areas.count, worst(sum + areas[end], last: end) <= worst(sum, last: end - 1) {
                sum += areas[end]
                end += 1
            }
            let depth = end == areas.count ? max(remaining.width, remaining.height) : sum / side
            var strip: CGRect
            (strip, remaining) = remaining.divided(atDistance: depth, from: vertical ? .minXEdge : .minYEdge)
            for index in first..<end {
                let length = index == end - 1 ? side : areas[index] / depth
                let (tile, rest) = strip.divided(atDistance: length, from: vertical ? .minYEdge : .minXEdge)
                frames.append(tile)
                strip = rest
            }
        }
        return frames
    }
}
