import Darwin
import Foundation

/// `nettop` 的 `bytes_in` / `bytes_out` 是进程自启动以来的累计值，两次采样相减得到速率。
nonisolated struct ProcessNetwork: Sendable {
    private struct Counts: Sendable {
        var received: UInt64
        var sent: UInt64
    }

    private var previous: [Int32: Counts] = [:]
    private var previousTime: UInt64 = 0

    mutating func sample() -> [UsageItem]? {
        let now = DispatchTime.now().uptimeNanoseconds
        guard let current = Self.readCounts() else { return [] }
        defer {
            previous = current
            previousTime = now
        }
        guard previousTime > 0, now > previousTime else { return [] }
        let elapsed = Double(now - previousTime)
        return current.compactMap { pid, counts in
            guard let old = previous[pid] else { return nil }
            let received = counts.received > old.received ? counts.received - old.received : 0
            let sent = counts.sent > old.sent ? counts.sent - old.sent : 0
            let total = Double(received + sent) / elapsed
            guard total > 0 else { return nil }
            return UsageItem(name: Self.name(pid), value: total, pid: pid)
        }
    }

    /// 解析 `nettop -P -L 1 -x -J bytes_in,bytes_out -n` 的 CSV。首行是表头。
    static func parse(_ output: String) -> [Int32: (received: UInt64, sent: UInt64)] {
        var result: [Int32: (received: UInt64, sent: UInt64)] = [:]
        for line in output.split(whereSeparator: \.isNewline).dropFirst() {
            let fields = line.split(separator: ",", omittingEmptySubsequences: false)
            guard fields.count >= 3 else { continue }
            let label = fields[0]
            guard let dot = label.lastIndex(of: "."), let pid = Int32(label[label.index(after: dot)...]) else { continue }
            guard let received = UInt64(fields[1]), let sent = UInt64(fields[2]) else { continue }
            let old = result[pid] ?? (0, 0)
            result[pid] = (old.received + received, old.sent + sent)
        }
        return result
    }

    private static func readCounts() -> [Int32: Counts]? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/nettop")
        process.arguments = ["-P", "-L", "1", "-x", "-J", "bytes_in,bytes_out", "-n"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return nil
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        let parsed = parse(String(decoding: data, as: UTF8.self))
        return parsed.mapValues { Counts(received: $0.received, sent: $0.sent) }
    }

    private static func name(_ pid: Int32) -> String {
        var buffer = [CChar](repeating: 0, count: 256)
        if proc_name(pid, &buffer, 256) > 0 { return String(cString: buffer) }
        return "PID \(pid)"
    }
}
